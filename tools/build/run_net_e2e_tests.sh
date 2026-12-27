#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
game="$(cd -- "$script_dir/../../game" && pwd)"
godot="${GODOT_BIN:-$HOME/godot/Godot_v4.8-stable_linux.x86_64}"
port="${EXODIA_E2E_PORT:-17778}"
cache="${XDG_CACHE_HOME:-$HOME/.cache}"
mkdir -p -- "$cache"
logs="$(mktemp -d "$cache/exodia-network-e2e.XXXXXX")"
export XDG_DATA_HOME="$logs/user-data"
pids=()

cleanup() {
    if (("${#pids[@]}")); then kill "${pids[@]}" 2>/dev/null || true; fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

printf 'Logs: %s\n' "$logs"
if ! "$godot" --headless --path "$game" --import >"$logs/import.log" 2>&1 ||
    grep -qE '^(ERROR:|SCRIPT ERROR:)' "$logs/import.log"; then
    cat "$logs/import.log" >&2
    exit 1
fi

run_role() {
    timeout 150s "$godot" --headless --max-fps 120 --path "$game" \
        --script res://net/network_full_e2e_test.gd -- "$@"
}

await_file() {
    for ((attempt = 0; attempt < 200; attempt++)); do
        if [[ -f "$1" ]] && { [[ "$1" != *.log ]] || grep -q '^JOIN_ADDRESS=' "$1"; }; then return 0; fi
        if ! kill -0 "$2" 2>/dev/null; then break; fi
        sleep 0.05
    done
    return 1
}

for phase in campaign load; do
    phase_logs="$logs/$phase"
    mkdir -p -- "$phase_logs"
    run_role host "$port" "$phase" "$logs" >"$phase_logs/host.log" 2>&1 &
    pids=("$!")
    statuses=(1 1 1)
    if await_file "$phase_logs/host.log" "${pids[0]}"; then
        address="$(sed -n 's/^JOIN_ADDRESS=//p' "$phase_logs/host.log")"
        run_role guest-a "$address" "$phase" "$logs" >"$phase_logs/guest-a.log" 2>&1 &
        pids+=("$!")
        if await_file "$phase_logs/guest-a.joined" "${pids[1]}"; then
            run_role guest-b "$address" "$phase" "$logs" >"$phase_logs/guest-b.log" 2>&1 &
            pids+=("$!")
        fi
    fi
    if (("${#pids[@]}" != 3)); then
        echo "Les trois processus n’ont pas pu rejoindre le salon ($phase)." >&2
        cleanup
    fi
    for i in "${!pids[@]}"; do
        statuses[i]=0
        wait "${pids[i]}" || statuses[i]=$?
        if ((i == 0 && statuses[i] != 0)); then
            for guest_pid in "${pids[@]:1}"; do kill "$guest_pid" 2>/dev/null || true; done
        fi
    done
    pids=()
    roles=(host guest-a guest-b)
    for i in "${!roles[@]}"; do
        role="${roles[i]}"
        log="$phase_logs/$role.log"
        if [[ -f "$log" ]]; then
            if grep -qE '^(ERROR:|SCRIPT ERROR:|handle_crash:|FAIL )' "$log" ||
                ! grep -q "^PASS $role:" "$log"; then
                cat "$log" >&2
                if ((statuses[i] == 0)); then statuses[i]=1; fi
            else
                grep -E "^(PASS $role:|ÉTAPE )" "$log"
            fi
        fi
    done
    printf 'Exit codes (%s): host=%s guest-a=%s guest-b=%s\n' "$phase" "${statuses[@]}"
    ((statuses[0] == 0 && statuses[1] == 0 && statuses[2] == 0)) || exit 1
done
