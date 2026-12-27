#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
game="$script_dir/../game"
godot="${GODOT_BIN:-$HOME/godot/Godot_v4.8-stable_linux.x86_64}"
shopt -s nullglob
tests=("$game"/systems/tests/test_*.gd)
if (("${#tests[@]}" == 0)); then
    echo "Aucun test de zone trouvé." >&2
    exit 1
fi

failed=0
for test in "${tests[@]}"; do
    status=0
    output=$(timeout 60s "$godot" --headless --path "$game" --script "res://systems/tests/${test##*/}" 2>&1) || status=$?
    printf '%s\n' "$output"
    if ((status != 0)) || [[ "$output" == *"SCRIPT ERROR"* ]]; then
        printf 'Échec : %s (code %d)\n' "${test##*/}" "$status" >&2
        failed=1
    fi
done
exit "$failed"
