#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cache="${XDG_CACHE_HOME:-$HOME/.cache}"
run_user="$(id -un)"
namespace=

cleanup() {
    if [[ -n "$namespace" ]]; then
        sudo -n ip netns del "$namespace" || return 1
        namespace=
    fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

run_profile() {
    local profile="$1" delay="$2" jitter="$3" loss="$4" rtt="$5"
    local name="exodia-netem-$$-$profile"
    local suite result failed=0
    sudo -n ip netns add "$name" || return 1
    namespace="$name"
    if ! sudo -n ip -n "$namespace" link set dev lo up ||
        ! sudo -n ip netns exec "$namespace" tc qdisc add dev lo root netem delay "$delay" "$jitter" loss "$loss"; then
        cleanup
        return 1
    fi
    printf '\nProfil %s : %s ± %s, perte %s par paquet (aller ou retour) ; RTT nominal %s.\n' \
        "$profile" "$delay" "$jitter" "$loss" "$rtt"
    sudo -n ip netns exec "$namespace" tc qdisc show dev lo || failed=1

    for suite in run_net_tests.sh run_net_e2e_tests.sh; do
        result=0
        sudo -n ip netns exec "$namespace" runuser -u "$run_user" -- env \
            HOME="$HOME" XDG_CACHE_HOME="$cache" GODOT_BIN="${GODOT_BIN:-}" \
            bash "$script_dir/$suite" || result=$?
        printf 'Profil %s — %s : code %d\n' "$profile" "$suite" "$result"
        if ((result != 0)); then failed=1; fi
    done

    sudo -n ip netns exec "$namespace" tc -s qdisc show dev lo || failed=1
    cleanup || return 1
    return "$failed"
}

status=0
run_profile A 60ms 10ms 1% 120ms || status=1
[[ -z "$namespace" ]] || exit 1
run_profile B 125ms 15ms 2.5% 250ms || status=1
exit "$status"
