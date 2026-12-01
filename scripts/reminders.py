import json
import os
import sys
import tomllib
import urllib.error
import urllib.request

HOME = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "diablo")


def hub_url():
    try:
        with open(os.path.join(HOME, "config.toml"), "rb") as config:
            fallback = str(tomllib.load(config).get("hub_url") or "").rstrip("/")
    except (OSError, tomllib.TOMLDecodeError):
        fallback = ""
    try:
        with open(os.path.join(HOME, "local.env"), encoding="utf-8") as env:
            for line in env:
                key, _, value = line.strip().partition("=")
                if key == "DIABLO_HUB_URL" and value:
                    return value.strip().strip('"').rstrip("/")
    except OSError:
        pass
    return fallback


def hub_token():
    try:
        with open(os.path.join(HOME, "config.toml"), "rb") as config:
            return str(tomllib.load(config).get("hub_token") or "")
    except (OSError, tomllib.TOMLDecodeError):
        return ""


def main():
    url, token = hub_url(), hub_token()
    if not url or not token:
        return 3
    request = urllib.request.Request(f"{url}/v1/reminders", headers={"X-Diablo-Token": token})
    try:
        with urllib.request.urlopen(request, timeout=5) as reply:
            body = json.load(reply)
    except (urllib.error.URLError, OSError, ValueError):
        return 1
    rows = body.get("reminders") if isinstance(body, dict) else None
    if not isinstance(rows, list):
        return 1
    print(json.dumps([{k: row.get(k) for k in ("id", "text", "kind", "next_due_utc")} for row in rows if isinstance(row, dict)]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
