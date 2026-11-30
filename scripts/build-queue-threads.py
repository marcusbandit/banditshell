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
       t.project_id
FROM orchestration_v2_projection_threads t
JOIN (SELECT thread_id, CASE WHEN json_valid(payload_json) THEN json_extract(payload_json, '$.worktreePath') END AS path
      FROM orchestration_v2_projection_threads WHERE deleted_at IS NULL AND archived_at IS NULL) w ON w.thread_id = t.thread_id
LEFT JOIN projection_projects p ON p.project_id = t.project_id
WHERE w.path IN ({marks})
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
WHERE deleted_at IS NULL AND (project_id IN ({ids}) OR workspace_root IN ({marks}))
"""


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


def read(path, paths, agents, since):
    if not os.path.isfile(path):
        return [], [], []
    db = sqlite3.connect("file:" + quote(os.path.abspath(path)) + "?mode=ro", uri=True, timeout=2)
    try:
        threads, natives, projects = [], [], []
        if paths:
            marks = ",".join("?" * len(paths))
            for title, worktree, root, updated, running, child, project in db.execute(THREADS.format(marks=marks), paths + paths + [since]):
                threads.append({"title": title, "worktree": worktree or "", "root": root or "", "updated": updated,
                                "running": bool(running), "child": bool(child), "project": project or ""})
        if agents:
            marks = ",".join("?" * len(agents))
            for native, title, parent, project in db.execute(AGENTS.format(marks=marks), agents):
                natives.append({"native": native, "title": title or "", "parent": parent or "", "project": project or ""})
        ids = sorted({r["project"] for r in threads + natives if r["project"]})
        if ids or paths:
            query = PROJECTS.format(ids=",".join("?" * len(ids)) or "NULL", marks=",".join("?" * len(paths)) or "NULL")
            for pid, title, root, favicon, shown in db.execute(query, ids + paths):
                projects.append({"id": pid, "title": title or "", "root": root or "",
                                 "favicon": favicon if favicon and os.path.isfile(favicon) else "", "icon": icon(shown)})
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
    since = ask.get("since") if isinstance(ask.get("since"), str) else ""
    try:
        threads, natives, projects = read(database(), paths, agents, since)
    except sqlite3.Error:
        threads, natives, projects = [], [], []
    json.dump({"host": socket.gethostname(), "threads": threads, "agents": natives, "projects": projects}, sys.stdout)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
