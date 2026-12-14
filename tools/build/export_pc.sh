#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd -- "$script_dir/../.." && pwd)"
game="$root/game"
target=all
godot="${GODOT_BIN:-}"
version=
out="$root/build"

usage() {
    echo "Usage: $0 --version <ver> [--target linux|windows|all] [--godot /path/to/godot] [--out <dir>]"
}

while (($#)); do
    case "$1" in
        --target|--godot|--version|--out)
            if (($# < 2)) || [[ "$2" == --* ]]; then
                usage >&2
                exit 2
            fi
            case "$1" in
                --target) target="$2" ;;
                --godot) godot="$2" ;;
                --version) version="$2" ;;
                --out) out="$2" ;;
            esac
            shift 2 ;;
        --help|-h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done

if [[ ! "$target" =~ ^(linux|windows|all)$ || ! "$version" =~ ^[[:alnum:]][[:alnum:].+_-]*$ ]]; then
    usage >&2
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
if ! command -v zip >/dev/null; then
    echo "zip is required to package the PC exports." >&2
    exit 1
fi

engine_version="$("$godot" --version)"
if [[ ! "$engine_version" =~ ^(4\.[0-9]+(\.[0-9]+)?\.[[:alnum:]]+) ]]; then
    echo "Godot 4 is required; found: $engine_version" >&2
    exit 1
fi
template_version="${BASH_REMATCH[1]}"
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$template_version"
required=()
if [[ "$target" != windows ]]; then required+=(linux_release.x86_64); fi
if [[ "$target" != linux ]]; then required+=(windows_release_x86_64.exe); fi
for template in "${required[@]}"; do
    if [[ ! -f "$templates/$template" ]]; then
        printf 'Missing Godot export template: %s\n' "$templates/$template" >&2
        printf 'Install the matching %s templates via Godot > Editor > Manage Export Templates, or extract the official .tpz into %s.\n' "$template_version" "$templates" >&2
        exit 1
    fi
done

preset="$game/export_presets.cfg"
if [[ -e "$preset" || -L "$preset" ]]; then
    printf 'Cannot generate %s: a preset already exists. Move it aside before running this script.\n' "$preset" >&2
    exit 1
fi
mkdir -p -- "$out"
out="$(cd -- "$out" && pwd)"
staging="$(mktemp -d "$out/.exodia-export.XXXXXX")"
owns_preset=0
cleanup() {
    if ((owns_preset)); then rm -f -- "$preset"; fi
    rm -rf -- "$staging"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
if ! (set -o noclobber; : > "$preset"); then
    printf 'Could not create temporary preset: %s\n' "$preset" >&2
    exit 1
fi
owns_preset=1
cat -- "$script_dir/export_presets.cfg.template" > "$preset"

"$godot" --headless --path "$game" --import

export_archive() {
    local platform="$1" preset_name="$2" binary="$3"
    local payload="$staging/$platform"
    local archive="exodia-$version-$platform-x86_64.zip"
    mkdir -- "$payload"
    "$godot" --headless --path "$game" --export-release "$preset_name" "$payload/$binary"
    if [[ ! -s "$payload/$binary" ]]; then
        printf 'Export did not produce %s.\n' "$payload/$binary" >&2
        return 1
    fi
    (cd -- "$payload" && zip -q -r "$staging/$archive" .)
    mv -f -- "$staging/$archive" "$out/$archive"
    printf 'Packaged %s\n' "$out/$archive"
}

if [[ "$target" != windows ]]; then export_archive linux "Linux/X11" Exodia.x86_64; fi
if [[ "$target" != linux ]]; then export_archive windows "Windows Desktop" Exodia.exe; fi
