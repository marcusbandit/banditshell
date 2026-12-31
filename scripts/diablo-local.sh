#!/usr/bin/env bash
set -u

case "${1:-}" in
-h | --help)
    echo "usage: diablo-local.sh < message"
    echo "       diablo-local.sh --sync"
    echo "  sends one message to Diablo's local core on 127.0.0.1, starting it when it"
    echo "  is down, and streams the turn as ndjson; one session is kept between calls"
    echo "  and starts from the offline snapshot, so he stays himself"
    echo "  --sync  fetches that snapshot from the hub and keeps it on this box"
    exit 0
    ;;
esac

core=http://127.0.0.1:8766
state=${XDG_STATE_HOME:-$HOME/.local/state}/banditshell
remembered=$state/diablo-local-session
token=$HOME/.local/state/diablo/core/token
snapshot=${DIABLO_OFFLINE_SNAPSHOT:-${XDG_DATA_HOME:-$HOME/.local/share}/diablo/offline.json}
bin=$(command -v diablo-core || echo "$HOME/.local/bin/diablo-core")

fail() {
    python3 -c 'import json,sys; print(json.dumps({"type": "error", "message": sys.argv[1]}))' "$1"
    exit 1
}

if [ "${1:-}" = --sync ]; then
    [ -x "$bin" ] || exit 1
    exec "$bin" sync
fi

mkdir -p "$state"

auth() { [ -r "$token" ] && printf 'Authorization: Bearer %s\n' "$(<"$token")"; }

up() { curl -sf -m 2 -H @<(auth) "$core/sessions" >/dev/null; }

if ! up; then
    [ -x "$bin" ] || fail "diablo-core is not installed"
    setsid "$bin" serve </dev/null >/dev/null 2>&1 &
    for _ in $(seq 60); do
        up && break
        sleep 0.25
    done
    up || fail "Diablo's local core did not start"
fi

made=$(python3 -c 'import json,sys
try:
    print(json.load(open(sys.argv[1])).get("made") or 0)
except Exception:
    print(0)' "$snapshot")
{ read -r session kept_made <"$remembered"; } 2>/dev/null || session=
known() {
    curl -sf -m 10 -H @<(auth) "$core/sessions/$1" | python3 -c 'import json,sys; sys.exit("error" in json.load(sys.stdin))'
}

if [ -z "$session" ] || [ "${kept_made:-}" != "$made" ] || ! known "$session"; then
    session=$(python3 -c 'import json,os,sys
body = {"cwd": os.environ["HOME"]}
try:
    body["system"] = json.load(open(sys.argv[1]))["prompt"]
except Exception:
    pass
print(json.dumps(body))' "$snapshot" |
        curl -sf -m 60 -H @<(auth) -H 'Content-Type: application/json' --data-binary @- "$core/sessions" |
        python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])') || fail "Diablo's local core could not start a session"
    printf '%s %s\n' "$session" "$made" >"$remembered"
fi

python3 -c 'import json,socket,sys,time
said = sys.stdin.read()
when = time.strftime("%A %d %B %Y, %H:%M")
print(json.dumps({"text": f"[{when}, typed in the launcher on {socket.gethostname()}, the hub is unreachable]\n{said}"}))' |
    exec curl -sS -N -w '\n@@status %{http_code}\n' -H @<(auth) -H 'Content-Type: application/json' --data-binary @- "$core/sessions/$session/turn/stream"
