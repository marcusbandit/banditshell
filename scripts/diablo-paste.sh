#!/usr/bin/env bash
set -u

case "${1:-}" in
-h | --help)
    echo "usage: diablo-paste.sh <folder>"
    echo "  prints one path a line for what the clipboard holds: copied files as"
    echo "  they are, a copied picture saved into <folder>; exits 1 when it holds"
    echo "  neither, so the caller pastes text instead"
    exit 0
    ;;
esac

folder=${1:-}
[ -n "$folder" ] || exit 2
types=$(timeout 2 wl-paste --list-types 2>/dev/null) || exit 1

if grep -qx 'text/uri-list' <<<"$types"; then
    found=0
    while IFS= read -r line; do
        line=${line%$'\r'}
        case "$line" in
        file://*)
            path=$(python3 -I -c 'import sys, urllib.parse; print(urllib.parse.unquote(sys.argv[1][7:]))' "$line")
            if [ -f "$path" ]; then
                printf '%s\n' "$path"
                found=1
            fi
            ;;
        esac
    done < <(timeout 2 wl-paste --type text/uri-list 2>/dev/null)
    [ "$found" = 1 ] && exit 0
fi

kind=$(grep -m1 -E '^image/(png|jpeg|webp|gif)$' <<<"$types") || exit 1
case "$kind" in
image/jpeg) ext=jpg ;;
*) ext=${kind#image/} ;;
esac
mkdir -p -- "$folder"
file="$folder/pasted-$(date +%Y%m%d-%H%M%S)-$$.$ext"
timeout 5 wl-paste --type "$kind" >"$file" 2>/dev/null && [ -s "$file" ] || {
    rm -f -- "$file"
    exit 1
}
printf '%s\n' "$file"
