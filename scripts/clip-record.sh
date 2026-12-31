#!/usr/bin/env bash

set -uo pipefail
umask 077

store="${BANDITSHELL_CLIP_STORE:-${XDG_STATE_HOME:-$HOME/.local/state}/banditshell/clipboard}"

maxText="${BANDITSHELL_CLIP_MAXTEXT:-1048576}"
maxBlob="${BANDITSHELL_CLIP_MAXBLOB:-33554432}"

mkdir -p "$store" || exit 1

have_jq() { command -v jq >/dev/null 2>&1; }
have_jq || exit 1

readTimeout="${BANDITSHELL_CLIP_TIMEOUT:-5}"
clip() { timeout -k 1 "$readTimeout" wl-paste "$@"; }

emit() {
    printf '%s' "$3" | jq -c --arg state "$1" --argjson types "$2" '{state: $state, types: $types} + .'
}

state="${CLIPBOARD_STATE:-data}"

if [ "$state" != "data" ]; then
    emit "$state" '[]' '{}'
    exit 0
fi

mapfile -t typeList < <(clip --list-types 2>/dev/null)
types=$(printf '%s\n' "${typeList[@]}" | jq -R . | jq -sc 'map(select(length > 0))')

has() {
    local want="$1" t
    for t in "${typeList[@]}"; do
        [ "$t" = "$want" ] && return 0
    done
    return 1
}

if has "x-kde-passwordManagerHint"; then
    emit sensitive '[]' '{}'
    exit 0
fi

firstLike() {
    local prefix="$1" t
    for t in "${typeList[@]}"; do
        case "$t" in
        "$prefix"*) printf '%s' "$t"; return 0 ;;
        esac
    done
    return 1
}

if has "text/uri-list"; then
    uris=$(clip -n -t text/uri-list 2>/dev/null | tr -d '\r')
    body=$(printf '%s' "$uris" | jq -Rsc '
        {
            text: .,
            uris: (split("\n") | map(select(startswith("file://") or (test("^[a-z][a-z0-9+.-]*://")))))
        }')
    paths=()
    mimes=()
    while IFS= read -r uri; do
        [ -n "$uri" ] || continue
        case "$uri" in
        file://*) ;;
        *) continue ;;
        esac
        p=${uri#file://}
        p=$(printf '%b' "${p//%/\\x}")
        [ -n "$p" ] || continue
        paths+=("$p")
        if [ -e "$p" ]; then
            mimes+=("$(file --mime-type -b -- "$p" 2>/dev/null || echo "application/octet-stream")")
        else
            mimes+=("")
        fi
    done < <(printf '%s\n' "$uris")

    pathsJson=$(jq -nc '$ARGS.positional' --args ${paths[@]+"${paths[@]}"})
    mimesJson=$(jq -nc '$ARGS.positional' --args ${mimes[@]+"${mimes[@]}"})
    body=$(printf '%s' "$body" | jq -c --slurpfile paths <(printf '%s' "$pathsJson") --slurpfile mimes <(printf '%s' "$mimesJson") \
        '. + {paths: $paths[0], mimes: $mimes[0]}')
    emit "$state" "$types" "$body"
    exit 0
fi

if img=$(firstLike "image/"); then
    tmp="$store/.incoming.$$"
    if ! clip -t "$img" >"$tmp" 2>/dev/null; then
        rm -f "$tmp"
        emit "$state" "$types" '{}'
        exit 0
    fi
    bytes=$(stat -c %s "$tmp" 2>/dev/null || echo 0)
    if [ "$bytes" -eq 0 ] || [ "$bytes" -gt "$maxBlob" ]; then
        rm -f "$tmp"
        emit "$state" "$types" "$(jq -c -n --argjson bytes "$bytes" '{bytes: $bytes, dropped: true}')"
        exit 0
    fi
    ext=${img#image/}
    ext=${ext%%+*}
    ext=${ext//[^a-zA-Z0-9]/}
    [ -n "$ext" ] || ext=bin
    sum=$(sha256sum <"$tmp" | cut -c1-32)
    out="$store/$sum.$ext"
    mv -f "$tmp" "$out" 2>/dev/null || { rm -f "$tmp"; emit "$state" "$types" '{}'; exit 0; }

    read -r w h < <(file -b -- "$out" 2>/dev/null | sed -nE 's/.*[^0-9]([0-9]+) ?x ?([0-9]+).*/\1 \2/p' | head -1)
    if [ -n "${w:-}" ] && [ -n "${h:-}" ]; then
        emit "$state" "$types" "$(jq -c -n --arg file "$out" --argjson bytes "$bytes" --argjson w "$w" --argjson h "$h" '{file: $file, bytes: $bytes, w: $w, h: $h}')"
    else
        emit "$state" "$types" "$(jq -c -n --arg file "$out" --argjson bytes "$bytes" '{file: $file, bytes: $bytes}')"
    fi
    exit 0
fi

dehtml() {
    python3 -c '
import re, sys
from html.parser import HTMLParser

BLOCK = {"p", "div", "li", "tr", "h1", "h2", "h3", "h4", "h5", "h6", "ul", "ol",
         "table", "section", "article", "header", "footer", "blockquote", "pre",
         "dl", "dt", "dd", "figure", "figcaption", "address", "main", "nav", "aside"}

class Harvester(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.parts = []

    def handle_starttag(self, tag, attrs):
        if tag == "br" or tag in BLOCK:
            self.parts.append("\n")

    def handle_endtag(self, tag):
        if tag in BLOCK:
            self.parts.append("\n")

    def handle_data(self, data):
        self.parts.append(data)

p = Harvester()
p.feed(sys.stdin.read())
p.close()
text = "".join(p.parts).replace("\r\n", "\n").replace("\r", "\n")
sys.stdout.write(re.sub(r"\n{3,}", "\n\n", text).strip())
'
}

if txt=$(firstLike "text/plain") || txt=$(firstLike "text/") || has "UTF8_STRING" || has "STRING" || has "TEXT"; then
    text=$(clip -n ${txt:+-t "$txt"} 2>/dev/null)
    size=${#text}
    if [ "$size" -gt "$maxText" ]; then
        emit "$state" "$types" "$(jq -c -n --argjson bytes "$size" '{bytes: $bytes, dropped: true}')"
        exit 0
    fi
    case $(printf '%s' "$text" | head -c 64 | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]') in
    '<metahttp-equiv'* | '<!doctype'* | '<html'*)
        text=$(printf '%s' "$text" | dehtml)
        ;;
    esac
    rich=""
    if has "text/html"; then
        rich=$(clip -n -t text/html 2>/dev/null | head -c "$maxText" | python3 "$(dirname "$0")/rich-text.py" 2>/dev/null)
    fi
    emit "$state" "$types" "$(printf '%s' "$text" | jq -Rsc --rawfile rich <(printf '%s' "$rich") '{text: .} + (if $rich == "" then {} else {html: $rich} end)')"
    exit 0
fi

emit "$state" "$types" '{}'
