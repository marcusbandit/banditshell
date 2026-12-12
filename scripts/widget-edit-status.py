#!/usr/bin/env python3
import json
import os
import sqlite3
import sys
from datetime import datetime
from urllib.parse import quote


def database():
    return os.path.join(os.path.expanduser("~"), ".t3", "userdata", "statev2.sqlite")


def parse_json(text):
    if not text:
        return None
    try:
        return json.loads(text)
    except ValueError:
        return None


def epoch_ms(stamp):
    if not stamp:
        return 0
    try:
        return int(datetime.fromisoformat(str(stamp).replace("Z", "+00:00")).timestamp() * 1000)
    except ValueError:
        return 0


def extract_tool_questions(db, thread_id, native_id):
    if not native_id:
        return []
    rows = db.execute(
        "SELECT payload_json FROM orchestration_v2_projection_turn_items "
        "WHERE thread_id = ? AND payload_json LIKE ? ORDER BY ordinal DESC LIMIT 3",
        (thread_id, f"%{native_id}%"),
    ).fetchall()
    for (raw,) in rows:
        data = parse_json(raw)
        if not isinstance(data, dict):
            continue
        inp = data.get("input")
        if not isinstance(inp, dict):
            continue
        raw_qs = inp.get("questions")
        if not isinstance(raw_qs, list):
            continue
        out = []
        for q in raw_qs:
            if not isinstance(q, dict):
                continue
            text = str(q.get("question") or "").strip()
            if not text:
                continue
            opts = []
            for o in q.get("options") or []:
                if isinstance(o, str) and o.strip():
                    opts.append({"label": o.strip(), "description": ""})
                elif isinstance(o, dict) and str(o.get("label") or "").strip():
                    opts.append({
                        "label": str(o.get("label")).strip(),
                        "description": str(o.get("description") or "").strip(),
                    })
            out.append({
                "question": text,
                "header": str(q.get("header") or "").strip(),
                "multiSelect": bool(q.get("multiSelect") or q.get("is_multi_select")),
                "options": opts,
            })
        if out:
            return out
    return []


def read_threads(path, thread_ids):
    if not os.path.isfile(path) or not thread_ids:
        return {}
    db = sqlite3.connect("file:" + quote(os.path.abspath(path)) + "?mode=ro", uri=True, timeout=2)
    try:
        out = {}
        for tid in thread_ids:
            trow = db.execute(
                "SELECT payload_json FROM orchestration_v2_projection_threads WHERE thread_id = ? AND deleted_at IS NULL",
                (tid,),
            ).fetchone()
            if not trow:
                out[tid] = {"found": False}
                continue
            t_payload = parse_json(trow[0]) or {}
            latest_run = db.execute(
                "SELECT run_id, status, ordinal, requested_at, completed_at FROM orchestration_v2_projection_runs "
                "WHERE thread_id = ? ORDER BY ordinal DESC LIMIT 1",
                (tid,),
            ).fetchone()
            run_id = str(latest_run[0]) if latest_run else ""
            run_status = str(latest_run[1]) if latest_run else ""
            run_ordinal = int(latest_run[2]) if latest_run and latest_run[2] is not None else 0
            run_requested = epoch_ms(latest_run[3]) if latest_run else 0
            run_completed = epoch_ms(latest_run[4]) if latest_run else 0

            pending_req = db.execute(
                "SELECT runtime_request_id, kind, payload_json FROM orchestration_v2_projection_runtime_requests "
                "WHERE thread_id = ? AND status = 'pending' ORDER BY created_at DESC LIMIT 1",
                (tid,),
            ).fetchone()
            blocking = False
            tool_questions = []
            if pending_req:
                req_kind = str(pending_req[1] or "")
                req_payload = parse_json(pending_req[2]) or {}
                native_id = ((req_payload.get("nativeRequestRef") or {}).get("nativeId") or "")
                if req_kind == "user_input":
                    blocking = True
                    tool_questions = extract_tool_questions(db, tid, str(native_id))

            msg_row = db.execute(
                "SELECT run_id, payload_json, search_text FROM orchestration_v2_projection_messages "
                "WHERE thread_id = ? AND role = 'assistant' ORDER BY created_at DESC, rowid DESC LIMIT 1",
                (tid,),
            ).fetchone()
            last_text = ""
            last_msg_run = ""
            if msg_row:
                last_msg_run = str(msg_row[0] or "")
                mp = parse_json(msg_row[1]) or {}
                last_text = str(mp.get("text") or msg_row[2] or "")

            out[tid] = {
                "found": True,
                "threadStatus": run_status,
                "runId": run_id,
                "runStatus": run_status,
                "runOrdinal": run_ordinal,
                "runRequestedAt": run_requested,
                "runCompletedAt": run_completed,
                "blockingRequest": blocking,
                "toolQuestions": tool_questions,
                "lastMessage": last_text[:4000],
                "lastMessageRunId": last_msg_run,
                "settled": t_payload.get("settledOverride") == "settled",
                "link": str(t_payload.get("link") or ""),
            }
        return out
    finally:
        db.close()


def main(argv):
    try:
        ask = json.loads(argv[1]) if len(argv) > 1 else {}
    except ValueError:
        ask = {}
    ids = [t for t in ask.get("threads", []) if isinstance(t, str) and t][:32]
    try:
        result = read_threads(database(), ids)
    except sqlite3.Error:
        result = {}
    json.dump({"threads": result}, sys.stdout)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
