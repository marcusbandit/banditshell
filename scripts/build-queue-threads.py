#!/usr/bin/env python3
import json
import os
import socket
import sqlite3
import sys
from urllib.parse import quote

THREADS = """
SELECT t.title, w.path, p.workspace_root, t.updated_at,
       EXISTS (SELECT 1 FROM orchestration_v2_projection_runs r WHERE r.thread_id = t.thread_id AND r.status = 'running'),
       json_extract(t.payload_json, '$.lineage.relationshipToParent') = 'subagent',
       t.project_id, t.thread_id
FROM orchestration_v2_projection_threads t
JOIN (SELECT thread_id, CASE WHEN json_valid(payload_json) THEN json_extract(payload_json, '$.worktreePath') END AS path
      FROM orchestration_v2_projection_threads WHERE deleted_at IS NULL AND archived_at IS NULL) w ON w.thread_id = t.thread_id
LEFT JOIN projection_projects p ON p.project_id = t.project_id
WHERE t.thread_id IN ({ids})
   OR w.path IN ({marks})
   OR (w.path IS NULL AND p.workspace_root IN ({marks})
       AND (t.updated_at >= ? OR EXISTS (SELECT 1 FROM orchestration_v2_projection_runs r WHERE r.thread_id = t.thread_id AND r.status = 'running')))
"""

AGENTS = """
SELECT a.native, c.title, o.title, o.project_id
FROM (SELECT thread_id, child_thread_id,
             CASE WHEN json_valid(payload_json) THEN json_extract(payload_json, '$.nativeTaskRef.nativeId') END AS native
      FROM orchestration_v2_projection_subagents) a
LEFT JOIN orchestration_v2_projection_threads c ON c.thread_id = a.child_thread_id
LEFT JOIN orchestration_v2_projection_threads o ON o.thread_id = a.thread_id
WHERE a.native IN ({marks})
"""

PROJECTS = """
SELECT project_id, title, workspace_root, favicon_path, project_icon_json
FROM projection_projects
WHERE deleted_at IS NULL
"""

ICON_DIRS = ("", "public", "static", "assets", ".github/assets", "web/public", "site", "src/assets")
ICON_STEMS = ("favicon", "icon", "app-icon", "logo")
ICON_TYPES = (".svg", ".png", ".ico")
ICON_EXTRAS = (
    ".idea/icon.svg",
    "app/src/main/res/mipmap-xxxhdpi/ic_launcher.png",
    "app/src/main/res/mipmap-xxxhdpi/ic_launcher.webp",
    "fastlane/metadata/android/en-US/images/icon.png",
)


def database():
    return os.path.join(os.path.expanduser("~"), ".t3", "userdata", "statev2.sqlite")


def icon(text):
    try:
        data = json.loads(text) if text else None
    except ValueError:
        return None
    if not isinstance(data, dict):
        return None
    return {k: data[k] for k in ("kind", "name", "color", "emoji") if isinstance(data.get(k), str)}


def own_names(folder):
    words = os.path.basename(folder.rstrip("/")).split("-")
    return ["-".join(words[:n]) for n in range(len(words), 0, -1) if words[0]]


def find_icon(folder):
    if not folder or not os.path.isdir(folder):
        return ""
    for stem in own_names(folder) + list(ICON_STEMS):
        for where in ICON_DIRS:
            for kind in ICON_TYPES:
                path = os.path.join(folder, where, stem + kind)
                if os.path.isfile(path):
                    return path
    return next((p for p in (os.path.join(folder, e) for e in ICON_EXTRAS) if os.path.isfile(p)), "")


def main_checkout(folder):
    if os.path.isdir(os.path.join(folder, ".git")):
        return folder
    try:
        with open(os.path.join(folder, ".git"), encoding="utf-8") as f:
            line = f.readline().strip()
    except (OSError, UnicodeDecodeError):
        return ""
    if not line.startswith("gitdir:"):
        return ""
    gitdir = os.path.normpath(os.path.join(folder, line[len("gitdir:"):].strip()))
    root, found, _ = gitdir.partition("/.git/worktrees/")
    return root if found else folder


def folders(paths):
    out = []
    for path in paths:
        home = main_checkout(path)
        shown = find_icon(path) or find_icon(home)
        if home or shown:
            out.append({"path": path, "home": home, "icon": shown})
    return out


def read(path, paths, agents, ids, since):
    if not os.path.isfile(path):
        return [], [], []
    db = sqlite3.connect("file:" + quote(os.path.abspath(path)) + "?mode=ro", uri=True, timeout=2)
    try:
        threads, natives, projects = [], [], []
        if paths:
            query = THREADS.format(ids=",".join("?" * len(ids)) or "NULL", marks=",".join("?" * len(paths)))
            for title, worktree, root, updated, running, child, project, thread in db.execute(query, ids + paths + paths + [since]):
                threads.append({"id": thread, "title": title, "worktree": worktree or "", "root": root or "", "updated": updated,
                                "running": bool(running), "child": bool(child), "project": project or ""})
        if agents:
            marks = ",".join("?" * len(agents))
            for native, title, parent, project in db.execute(AGENTS.format(marks=marks), agents):
                natives.append({"native": native, "title": title or "", "parent": parent or "", "project": project or ""})
        for pid, title, root, favicon, shown in db.execute(PROJECTS):
            chosen = icon(shown)
            if not (favicon and os.path.isfile(favicon)):
                favicon = "" if chosen and chosen.get("kind") == "emoji" else find_icon(root)
            projects.append({"id": pid, "title": title or "", "root": root or "", "favicon": favicon, "icon": chosen})
        return threads, natives, projects
    finally:
        db.close()


def main(argv):
    try:
        ask = json.loads(argv[1]) if len(argv) > 1 else {}
    except ValueError:
        ask = {}
    paths = [p for p in ask.get("paths", []) if isinstance(p, str) and p][:200]
    agents = [a for a in ask.get("agents", []) if isinstance(a, str) and a][:200]
    ids = [t for t in ask.get("threads", []) if isinstance(t, str) and t][:200]
    since = ask.get("since") if isinstance(ask.get("since"), str) else ""
    try:
        threads, natives, projects = read(database(), paths, agents, ids, since)
    except sqlite3.Error:
        threads, natives, projects = [], [], []
    json.dump({"host": socket.gethostname(), "threads": threads, "agents": natives, "projects": projects,
               "folders": folders(paths)}, sys.stdout)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
