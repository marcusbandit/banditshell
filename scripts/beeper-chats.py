import json
import os
import sqlite3
import sys
import urllib.error
import urllib.parse
import urllib.request

API = "http://127.0.0.1:23373"


def local(root, url):
    if not url.startswith("mxc://"):
        return ""
    file = os.path.join(root, "media", url[len("mxc://"):])
    for candidate in (file, file + ".avatar"):
        if os.path.isfile(candidate):
            return candidate
    return ""


def rows(root, since, until):
    path = os.path.join(root, "index.db")
    if not os.path.exists(path):
        return []
    db = sqlite3.connect(f"file:{path}?mode=ro", uri=True, timeout=2)
    found = db.execute(
        """
        select t.accountID, coalesce(json_extract(t.thread, '$.title'), ''), m.timestamp, m.message,
            coalesce(json_extract(t.thread, '$.imgURL'),
                (select p.img_url from participants p where p.room_id = t.threadID and coalesce(p.is_self, 0) = 0
                    and p.img_url is not null limit 1), ''),
            coalesce(s.full_name, ''), coalesce(s.img_url, '')
        from mx_room_messages m join threads t on t.threadID = m.roomID
        left join participants s on s.room_id = m.roomID and s.id = m.senderContactID
        where m.isSentByMe = 0 and m.isDeleted = 0 and m.timestamp between ? and ?
        order by m.timestamp desc limit 200
        """,
        (since, until),
    ).fetchall()
    out = []
    for account, title, stamp, raw, avatar, sender, sender_avatar in found:
        media = ""
        try:
            for attachment in json.loads(raw).get("attachments") or []:
                if attachment.get("type") == "img":
                    media = str(attachment.get("id") or attachment.get("srcURL") or "")
                    break
        except (ValueError, AttributeError):
            pass
        out.append({"account": account or "", "title": title, "time": stamp, "media": media, "picture": local(root, media),
                    "avatar": avatar or "", "face": local(root, avatar or ""),
                    "sender": sender or "", "senderAvatar": sender_avatar or "", "senderFace": local(root, sender_avatar or "")})
    return out


def fetch(root, token_file, urls):
    try:
        with open(token_file) as source:
            token = json.load(source)["token"]
    except (OSError, ValueError, KeyError):
        return {"state": "signed-out", "pictures": {}}
    pictures = {}
    for url in urls:
        file = local(root, url)
        if not file:
            request = urllib.request.Request(
                API + "/v1/assets/download",
                data=json.dumps({"url": url}).encode(),
                headers={"content-type": "application/json", "authorization": f"Bearer {token}"},
            )
            try:
                with urllib.request.urlopen(request, timeout=20) as reply:
                    got = json.load(reply)
            except urllib.error.HTTPError as error:
                if error.code == 401:
                    return {"state": "signed-out", "pictures": pictures}
                continue
            except (OSError, ValueError):
                return {"state": "closed", "pictures": pictures}
            src = str(got.get("srcURL") or "")
            file = urllib.parse.unquote(urllib.parse.urlparse(src).path) if src.startswith("file:") else src
        if file and os.path.isfile(file):
            pictures[url] = file
    return {"state": "ok", "pictures": pictures}


def main():
    if len(sys.argv) == 5 and sys.argv[1] == "rows":
        print(json.dumps(rows(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]))))
        return 0
    if len(sys.argv) >= 4 and sys.argv[1] == "fetch":
        print(json.dumps(fetch(sys.argv[2], sys.argv[3], sys.argv[4:])))
        return 0
    print("usage: beeper-chats.py rows <config dir> <since ms> <until ms>\n"
          "       beeper-chats.py fetch <config dir> <token file> <mxc url>...", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main())
