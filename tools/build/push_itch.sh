#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd -- "$script_dir/../.." && pwd)"
target=all
version=
out="$root/build"
dry_run=0
butler="${BUTLER_BIN:-butler}"

usage() {
    echo "Usage: ITCH_TARGET=account/game $0 --version <ver> [--target linux|windows|all] [--out <dir>] [--dry-run]"
}

while (($#)); do
    case "$1" in
        --target|--version|--out)
            if (($# < 2)) || [[ "$2" == --* ]]; then
                usage >&2
                exit 2
            fi
            case "$1" in
                --target) target="$2" ;;
                --version) version="$2" ;;
                --out) out="$2" ;;
            esac
            shift 2 ;;
        --dry-run) dry_run=1; shift ;;
        --help|-h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done

if [[ ! "$target" =~ ^(linux|windows|all)$ || ! "$version" =~ ^[[:alnum:]][[:alnum:].+_-]*$ ]]; then
    usage >&2
    exit 2
fi
if [[ ! "${ITCH_TARGET:-}" =~ ^[[:alnum:]_-]+/[[:alnum:]_-]+$ ]]; then
    echo "Set ITCH_TARGET to the itch.io account/game slug (without a channel)." >&2
    exit 2
fi

if [[ ! -d "$out" ]]; then
    printf 'Archive directory not found: %s. Run export_pc.sh first.\n' "$out" >&2
    exit 1
fi
out="$(cd -- "$out" && pwd)"
channels=()
if [[ "$target" != windows ]]; then channels+=(linux); fi
if [[ "$target" != linux ]]; then channels+=(windows); fi
for channel in "${channels[@]}"; do
    archive="$out/exodia-$version-$channel-x86_64.zip"
    if [[ ! -s "$archive" ]]; then
        printf 'Archive not found or empty: %s. Run export_pc.sh first.\n' "$archive" >&2
        exit 1
    fi
done

if ((!dry_run)) && ! command -v "$butler" >/dev/null; then
    echo "Install itch.io butler and run butler login before publishing (or pass --dry-run)." >&2
    exit 1
fi
for channel in "${channels[@]}"; do
    args=(push "$out/exodia-$version-$channel-x86_64.zip" "$ITCH_TARGET:$channel" --userversion "$version")
    if ((dry_run)); then
        printf '%q ' "$butler" "${args[@]}"
        printf '\n'
    else
        "$butler" "${args[@]}"
    fi
done
