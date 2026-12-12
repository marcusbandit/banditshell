#!/usr/bin/env bash
set -u

case "${1:-}" in
-h | --help | "")
    echo "usage: assistant-request.sh <url> <auth-prefix> <get|follow|post|stream> [header...]"
    echo "       assistant-request.sh <url> <auth-prefix> <upload|fetch> <file> [header...]"
    echo "  follow keeps a get open for an event stream;"
    echo "  the body comes on stdin for post and stream; upload sends <file> and"
    echo "  fetch saves into it, skipping one already there; the key comes from"
    echo "  BANDITSHELL_ASSISTANT_KEY and is handed to curl on a file descriptor,"
    echo "  so it never shows in a process list"
    exit 0
    ;;
esac

url=$1 auth=$2 method=$3
shift 3
file=""
case "$method" in
upload | fetch)
    file=${1:-}
    shift
    [ -n "$file" ] || exit 2
    ;;
esac

key=${BANDITSHELL_ASSISTANT_KEY:-}
unset BANDITSHELL_ASSISTANT_KEY

options=(-sS -N --connect-timeout 5 -w '\n@@status %{http_code}\n')
for header in "$@"; do
    options+=(-H "$header")
done
case "$method" in
get) options+=(--max-time 15) ;;
post) options+=(--max-time 300 --data-binary @-) ;;
stream) options+=(--data-binary @-) ;;
upload)
    if [ "$(stat -c %s -- "$file" 2>/dev/null || echo 0)" -gt 20971520 ]; then
        printf '\n@@status 413\n'
        exit 0
    fi
    options+=(--max-time 300 --data-binary "@$file")
    ;;
fetch)
    if [ -s "$file" ]; then
        printf '\n@@status 200\n'
        exit 0
    fi
    mkdir -p -- "$(dirname -- "$file")"
    options+=(--max-time 60 --fail -o "$file.part")
    ;;
esac

if [ "$method" = fetch ]; then
    if curl "${options[@]}" -H @/dev/fd/3 "$url" 3<<EOF; then
$auth$key
EOF
        mv -f -- "$file.part" "$file"
        exit 0
    fi
    rm -f -- "$file.part"
    exit 1
fi

if [ -n "$auth" ]; then
    exec curl "${options[@]}" -H @/dev/fd/3 "$url" 3<<EOF
$auth$key
EOF
fi
exec curl "${options[@]}" "$url"
