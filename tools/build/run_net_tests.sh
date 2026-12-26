#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
game="$(cd -- "$script_dir/../../game" && pwd)"
godot="${GODOT_BIN:-}"
port="${EXODIA_TEST_PORT:-17777}"

usage() {
    echo "Usage: $0 [--godot /path/to/godot] [--port <port>]"
}

while (($#)); do
    case "$1" in
        --godot|--port)
            if (($# < 2)) || [[ "$2" == --* ]]; then
                usage >&2
                exit 2
            fi
            if [[ "$1" == --godot ]]; then godot="$2"; else port="$2"; fi
            shift 2 ;;
        --help|-h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done
if [[ ! "$port" =~ ^[0-9]{1,5}$ ]] || ((10#$port < 1 || 10#$port > 65535)); then
    printf 'Invalid ENet port: %s\n' "$port" >&2
    exit 2
fi

if [[ -z "$godot" ]]; then
    if command -v godot4 >/dev/null; then
        godot=godot4
    elif command -v godot >/dev/null; then
        godot=godot
    else
        godot="$HOME/godot/Godot_v4.8-stable_linux.x86_64"
    fi
fi
if ! godot="$(command -v "$godot")"; then
    echo "Godot 4 not found. Supply --godot /path/to/godot or set GODOT_BIN." >&2
    exit 1
fi

cache="${XDG_CACHE_HOME:-$HOME/.cache}"
mkdir -p -- "$cache"
logs="$(mktemp -d "$cache/exodia-network.XXXXXX")"
host_pid=
guest_a_pid=
guest_b_pid=

cleanup() {
    local pid
    for pid in "$host_pid" "$guest_a_pid" "$guest_b_pid"; do
        if [[ -n "$pid" ]]; then kill "$pid" 2>/dev/null || true; fi
    done
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
printf 'Logs: %s\n' "$logs"

if ! "$godot" --headless --path "$game" --import >"$logs/import.log" 2>&1; then
    cat "$logs/import.log" >&2
    exit 1
fi
if grep -E '^(ERROR:|SCRIPT ERROR:)' "$logs/import.log" >&2; then exit 1; fi

script=res://net/network_smoke_test.gd
run_role() {
    timeout 30s "$godot" --headless --path "$game" --script "$script" -- "$@"
}

export XDG_DATA_HOME="$logs/user-data"

solo_result=0
run_role solo "$port" >"$logs/solo.log" 2>&1 || solo_result=$?
if ! grep '^PASS solo:' "$logs/solo.log" || grep -qE '^(ERROR:|SCRIPT ERROR:|handle_crash:)' "$logs/solo.log"; then
    cat "$logs/solo.log" >&2
    ((solo_result != 0)) || solo_result=1
fi

for scenario in play load z1; do
    if [[ "$scenario" == z1 ]]; then script=res://net/network_z1_test.gd; fi
    scenario_logs="$logs/$scenario"
    mkdir -p -- "$scenario_logs"
    run_role host "$port" "$scenario" >"$scenario_logs/host.log" 2>&1 &
    host_pid=$!
    address=
    for ((attempt = 0; attempt < 100; attempt++)); do
        if [[ -f "$scenario_logs/host.log" ]]; then
            address="$(sed -n 's/^JOIN_ADDRESS=//p' "$scenario_logs/host.log")"
        fi
        if [[ -n "$address" ]] || ! kill -0 "$host_pid" 2>/dev/null; then break; fi
        sleep 0.1
    done

    host_result=0
    guest_a_result=1
    guest_b_result=1
    if [[ -n "$address" ]]; then
        run_role guest-a "$address" "$scenario" >"$scenario_logs/guest-a.log" 2>&1 &
        guest_a_pid=$!
        run_role guest-b "$address" "$scenario" >"$scenario_logs/guest-b.log" 2>&1 &
        guest_b_pid=$!
        guest_a_result=0
        guest_b_result=0
        wait "$guest_a_pid" || guest_a_result=$?
        guest_a_pid=
        wait "$guest_b_pid" || guest_b_result=$?
        guest_b_pid=
    else
        echo "Host did not publish a join address." >&2
        kill "$host_pid" 2>/dev/null || true
    fi
    wait "$host_pid" || host_result=$?
    host_pid=

    for role in host guest-a guest-b; do
        if [[ ! -f "$scenario_logs/$role.log" ]]; then continue; fi
        if ! grep "^PASS $role:" "$scenario_logs/$role.log" || grep -qE '^(ERROR:|SCRIPT ERROR:|handle_crash:)' "$scenario_logs/$role.log"; then
            cat "$scenario_logs/$role.log" >&2
            case "$role" in
                host) ((host_result != 0)) || host_result=1 ;;
                guest-a) ((guest_a_result != 0)) || guest_a_result=1 ;;
                guest-b) ((guest_b_result != 0)) || guest_b_result=1 ;;
            esac
        fi
    done
    if ((solo_result != 0 || host_result != 0 || guest_a_result != 0 || guest_b_result != 0)); then
        grep -h -A2 -E '^(ERROR:|SCRIPT ERROR:|handle_crash:|timeout:)' "$scenario_logs"/*.log >&2 || true
    fi
    printf 'Exit codes (%s): solo=%s host=%s guest-a=%s guest-b=%s\n' "$scenario" "$solo_result" "$host_result" "$guest_a_result" "$guest_b_result"
    ((solo_result == 0 && host_result == 0 && guest_a_result == 0 && guest_b_result == 0)) || exit 1
done
