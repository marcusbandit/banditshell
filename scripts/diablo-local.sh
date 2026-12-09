#!/usr/bin/env bash
set -u

case "${1:-}" in
-h | --help)
    echo "usage: diablo-local.sh < message"
    echo "  sends one message to Diablo's local core on 127.0.0.1, starting it when it"
    echo "  is down, and streams the turn as ndjson; one session is kept between calls"
    exit 0
    ;;
esac

core=http://127.0.0.1:8766
state=${XDG_STATE_HOME:-$HOME/.local/state}/banditshell
remembered=$state/diablo-local-session
mkdir -p "$state"

fail() {
    python3 -c 'import json,sys; print(json.dumps({"type": "error", "message": sys.argv[1]}))' "$1"
    exit 1
}

up() { curl -sf -m 2 "$core/sessions" >/dev/null; }

if ! up; then
    bin=$(command -v diablo-core || echo "$HOME/.local/bin/diablo-core")
    [ -x "$bin" ] || fail "diablo-core is not installed"
    setsid "$bin" serve </dev/null >/dev/null 2>&1 &
    for _ in $(seq 60); do
        up && break
        sleep 0.25
    done
    up || fail "Diablo's local core did not start"
fi

session=$(cat "$remembered" 2>/dev/null)
known() {
    curl -sf -m 10 "$core/sessions/$1" | python3 -c 'import json,sys; sys.exit("error" in json.load(sys.stdin))'
}

if [ -z "$session" ] || ! known "$session"; then
    session=$(python3 -c 'import json,os; print(json.dumps({"cwd": os.environ["HOME"]}))' |
        curl -sf -m 60 -H 'Content-Type: application/json' --data-binary @- "$core/sessions" |
        python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])') || fail "Diablo's local core could not start a session"
    printf '%s\n' "$session" >"$remembered"
fi

python3 -c 'import json,sys; print(json.dumps({"text": sys.stdin.read()}))' |
    exec curl -sS -N -w '\n@@status %{http_code}\n' -H 'Content-Type: application/json' --data-binary @- "$core/sessions/$session/turn/stream"
