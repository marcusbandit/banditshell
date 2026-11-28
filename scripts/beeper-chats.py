import json
import os
import sqlite3
import sys


def main():
    if len(sys.argv) != 4:
        print("usage: beeper-chats.py <config dir> <since ms> <until ms>", file=sys.stderr)
        return 2
    root, since, until = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    path = os.path.join(root, "index.db")
    if not os.path.exists(path):
        print("[]")
        return 0
    db = sqlite3.connect(f"file:{path}?mode=ro", uri=True, timeout=2)
    rows = db.execute(
        """
        select t.accountID, coalesce(json_extract(t.thread, '$.title'), ''), m.timestamp, m.message
        from mx_room_messages m join threads t on t.threadID = m.roomID
        where m.isSentByMe = 0 and m.isDeleted = 0 and m.timestamp between ? and ?
        order by m.timestamp desc limit 200
        """,
        (since, until),
    ).fetchall()
    out = []
    for account, title, stamp, raw in rows:
        picture = ""
        try:
            for attachment in json.loads(raw).get("attachments") or []:
                if attachment.get("type") != "img":
                    continue
                url = str(attachment.get("id") or attachment.get("srcURL") or "")
                if url.startswith("mxc://"):
                    file = os.path.join(root, "media", url[len("mxc://"):])
                    if os.path.isfile(file):
                        picture = file
                        break
        except (ValueError, AttributeError):
            pass
        out.append({"account": account or "", "title": title, "time": stamp, "picture": picture})
    print(json.dumps(out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
