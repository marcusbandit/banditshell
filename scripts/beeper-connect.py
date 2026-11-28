import base64
import hashlib
import http.server
import json
import os
import secrets
import sys
import threading
import urllib.parse
import urllib.request

API = "http://127.0.0.1:23373"
WAIT = 300


def say(**fields):
    print(json.dumps(fields), flush=True)


def post(path, body, form=False):
    data = urllib.parse.urlencode(body).encode() if form else json.dumps(body).encode()
    kind = "application/x-www-form-urlencoded" if form else "application/json"
    request = urllib.request.Request(API + path, data=data, headers={"content-type": kind})
    with urllib.request.urlopen(request, timeout=10) as reply:
        return json.load(reply)


def connect(token_file, page):
    try:
        with urllib.request.urlopen(API + "/v1/info", timeout=3):
            pass
    except OSError:
        say(state="closed")
        return 1

    caught = {}
    done = threading.Event()

    class Landing(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            query = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
            if self.path.startswith("/done"):
                caught.update({k: v[0] for k, v in query.items()})
                done.set()
            self.send_response(200)
            self.send_header("content-type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(page.encode())

        def log_message(self, *args):
            pass

    server = http.server.HTTPServer(("127.0.0.1", 0), Landing)
    redirect = f"http://127.0.0.1:{server.server_address[1]}/done"
    threading.Thread(target=server.serve_forever, daemon=True).start()

    client = post("/oauth/register", {"client_name": "banditshell", "redirect_uris": [redirect], "token_endpoint_auth_method": "none"})
    verifier = secrets.token_urlsafe(48)
    challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).rstrip(b"=").decode()
    state = secrets.token_urlsafe(16)
    query = urllib.parse.urlencode({
        "client_id": client["client_id"],
        "redirect_uri": redirect,
        "state": state,
        "scope": "read",
        "response_type": "code",
        "code_challenge": challenge,
        "code_challenge_method": "S256",
    })
    say(state="open", url=f"{API}/oauth/authorize?{query}")

    if not done.wait(WAIT):
        server.shutdown()
        say(state="timeout")
        return 1
    server.shutdown()
    if caught.get("state") != state or not caught.get("code"):
        say(state="refused")
        return 1

    token = post("/oauth/token", {
        "grant_type": "authorization_code",
        "code": caught["code"],
        "code_verifier": verifier,
        "client_id": client["client_id"],
        "redirect_uri": redirect,
    }, form=True)
    os.makedirs(os.path.dirname(token_file), exist_ok=True)
    fd = os.open(token_file, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as out:
        json.dump({"token": token["access_token"]}, out)
    say(state="connected")
    return 0


def main():
    if len(sys.argv) != 3:
        print("usage: beeper-connect.py <token file> <landing page html>", file=sys.stderr)
        return 2
    return connect(sys.argv[1], sys.argv[2])


if __name__ == "__main__":
    sys.exit(main())
