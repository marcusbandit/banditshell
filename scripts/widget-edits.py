#!/usr/bin/env python3
import contextlib
import fcntl
import hashlib
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from datetime import date
from pathlib import Path

HERE = Path(__file__).resolve().parent
HOME = Path.home()
STATE = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state") / "banditshell"
ROOT = Path(os.environ.get("BANDITSHELL_WIDGET_EDITS") or STATE / "widget-edits")
STORE = ROOT / "store.git"
EDITS = ROOT / "edits"
ENGINE = ROOT / "engine"
LEDGER = ROOT / "landed.json"
MAIN = "refs/remotes/origin/main"
RECORD = "banditshell-widgets.json"
LEFT_OUT = ("docs/", "tests/", "cli/", ".scratch/", ".github/")
ENDED = {"completed", "failed", "error", "interrupted", "cancelled"}
PASSED_ON = ("PATH", "SSH_AUTH_SOCK", "XDG_STATE_HOME", "XDG_CONFIG_HOME", "XDG_DATA_HOME", "BANDITSHELL_WIDGET_EDITS")
TICK = float(os.environ.get("BANDITSHELL_WIDGET_TICK") or 0.7)
LINGER = float(os.environ.get("BANDITSHELL_WIDGET_LINGER") or 1800)
MERGE_WAIT = 2700
REFUSALS = 20
MENDS = 2
LEDGER_DAYS = 60


class Failed(Exception):
    pass


class Offline(Exception):
    pass


class Refused(Offline):
    pass


def run(args, cwd=None, data=None, env=None, timeout=120, check=True, text=True):
    full = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    full.update(env or {})
    try:
        done = subprocess.run([str(a) for a in args], cwd=cwd, input=data, capture_output=True, text=text, env=full, timeout=timeout)
    except subprocess.TimeoutExpired as late:
        if check:
            raise Offline(f"{args[0]} {args[1]} took over {timeout}s") from late
        return subprocess.CompletedProcess(args, 124, "" if text else b"", "timed out")
    except FileNotFoundError as gone:
        if check:
            raise Failed(str(gone)) from gone
        return subprocess.CompletedProcess(args, 127, "" if text else b"", str(gone))
    if check and done.returncode:
        raise Failed(f"{' '.join(str(a) for a in args[:6])}: {(done.stderr or done.stdout)[-1500:]}")
    return done


def git(*args, **more):
    return run(["git", "--git-dir", STORE, *args], **more).stdout.strip()


def git_in(folder, *args, **more):
    return run(["git", "-C", folder, *args], **more).stdout.strip()


@contextlib.contextmanager
def locked(name, wait=True):
    ROOT.mkdir(parents=True, exist_ok=True)
    with open(ROOT / f"{name}.lock", "w") as held:
        try:
            fcntl.flock(held, fcntl.LOCK_EX | (0 if wait else fcntl.LOCK_NB))
        except BlockingIOError:
            yield False
            return
        yield True


def read_json(path, otherwise):
    try:
        return json.loads(Path(path).read_text())
    except (OSError, ValueError):
        return otherwise


def write_json(path, value):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    part = path.with_name(f".{path.name}.{os.getpid()}")
    part.write_text(json.dumps(value, indent=2) + "\n")
    part.replace(path)


def project_of(folder):
    common = run(["git", "-C", folder, "rev-parse", "--path-format=absolute", "--git-common-dir"], check=False)
    path = Path(common.stdout.strip()) if common.returncode == 0 and common.stdout.strip() else None
    return path.parent if path and path.name == ".git" else None


def ensure_store(project):
    if not (STORE / "HEAD").exists():
        ROOT.mkdir(parents=True, exist_ok=True)
        run(["git", "init", "-q", "--bare", STORE])
        git("config", "gc.auto", "0")
        (STORE / "info/exclude").write_text("/bin\n__pycache__/\n")
    (STORE / "objects/info/alternates").write_text(f"{project}/.git/objects\n")
    git("config", "banditshell.project", str(project))
    for key, fallback in (("remote.origin.url", ""), ("user.name", "banditshell"), ("user.email", "banditshell@localhost")):
        value = run(["git", "-C", project, "config", key], check=False).stdout.strip() or fallback
        if value:
            git("config", key, value)
    known = run(["git", "-C", project, "rev-parse", "-q", "--verify", MAIN], check=False).stdout.strip() or git_in(project, "rev-parse", "HEAD")
    mine = run(["git", "--git-dir", STORE, "rev-parse", "-q", "--verify", MAIN], check=False).stdout.strip()
    if not mine or ancestor(mine, known):
        git("update-ref", MAIN, known)


def store_project():
    return Path(git("config", "banditshell.project"))


def fetch(timeout=60):
    try:
        git("fetch", "--quiet", "--no-tags", "origin", f"+refs/heads/main:{MAIN}", timeout=timeout)
    except Failed as why:
        raise Offline(str(why)) from why


def ancestor(old, new):
    return run(["git", "--git-dir", STORE, "merge-base", "--is-ancestor", old, new], check=False).returncode == 0


def tree_of(rev):
    return git("rev-parse", f"{rev}^{{tree}}")


def commit_of(tree, parents, message="widget edit"):
    return git("commit-tree", tree, *[a for p in parents for a in ("-p", p)], "-F", "-", data=message)


def changed_between(old, new):
    out = git("diff-tree", "-r", "--name-only", "--no-renames", "-z", old, new)
    return [p for p in out.split("\0") if p]


def entries(rev, paths=()):
    found = {}
    out = git("ls-tree", "-r", "-z", rev, *(["--", *paths] if paths else []))
    for line in out.split("\0"):
        if line:
            meta, path = line.split("\t", 1)
            mode, _, sha = meta.split()
            found[path] = (mode, sha)
    return found


def blob(sha):
    return run(["git", "--git-dir", STORE, "cat-file", "blob", sha], text=False).stdout if sha else b""


def with_paths_from(tree, source, paths):
    have = entries(source, paths)
    lines = []
    for path in paths:
        mode, sha = have.get(path, ("0", "0" * 40))
        lines.append(f"{mode} {sha}\t{path}")
    with tempfile.TemporaryDirectory() as room:
        env = {"GIT_INDEX_FILE": f"{room}/index"}
        git("read-tree", tree, env=env)
        git("update-index", "-z", "--index-info", data="".join(f"{line}\0" for line in lines), env=env)
        return git("write-tree", env=env)


def merge(base, ours, theirs, favour=False):
    args = ["merge-tree", "--write-tree", "--name-only", "--no-messages", f"--merge-base={base}"]
    if favour:
        args.append("-Xtheirs")
    done = run(["git", "--git-dir", STORE, *args, ours, theirs], check=False)
    if done.returncode not in (0, 1):
        raise Failed(f"merge-tree: {done.stderr[-800:]}")
    lines = done.stdout.split("\n")
    return lines[0], sorted({line for line in lines[1:] if line}) if done.returncode else []


def trimmed(base, theirs):
    out = [p for p in changed_between(base, theirs) if p.startswith(LEFT_OUT)]
    return commit_of(with_paths_from(theirs, base, out), [base]) if out else theirs


def loads(tree):
    note = ROOT / "loads" / tree
    if note.exists():
        return note.read_text() == ""
    with tempfile.TemporaryDirectory() as room:
        packed = run(["git", "--git-dir", STORE, "archive", tree], text=False).stdout
        run(["tar", "-x", "-C", room], data=packed, text=False)
        trouble = compile_trouble(room)
    note.parent.mkdir(parents=True, exist_ok=True)
    note.write_text(trouble)
    return trouble == ""


def compile_trouble(folder):
    script = Path(folder) / "scripts/qml-compile-check.sh"
    if not script.exists() or not shutil.which("qs"):
        return ""
    done = run(["bash", script, folder], check=False)
    return "" if done.returncode == 0 else tail(done)


def tail(done, lines=40):
    said = re.sub(r"\x1b\[[0-9;]*m", "", f"{done.stdout}\n{done.stderr}").strip()
    return "\n".join(said.split("\n")[-lines:]) or f"exit {done.returncode}"


def edit_file(edit_id):
    return EDITS / edit_id / "edit.json"


def load_edit(edit_id):
    return read_json(edit_file(edit_id), None)


def all_edits():
    found = [load_edit(p.name) for p in EDITS.iterdir()] if EDITS.exists() else []
    return sorted((e for e in found if e), key=lambda e: e["created"])


def save_edit(edit):
    write_json(edit_file(edit["id"]), edit)
    for name in ("base", "snap", "work"):
        if edit.get(name):
            git("update-ref", f"refs/edits/{edit['id']}/{name}", edit[name])


def round_id(edit):
    return edit["id"] if edit["round"] == 1 else f"{edit['id']}-{edit['round']}"


def ledger():
    return read_json(LEDGER, [])


def remember_landed(landed_id, label, commit):
    with locked("ledger"):
        kept = [e for e in ledger() if e["id"] != landed_id and time.time() - e["at"] < LEDGER_DAYS * 86400]
        write_json(LEDGER, kept + [{"id": landed_id, "label": label, "commit": commit, "at": int(time.time())}])


def missing_from(head, but=""):
    landed = ledger()
    done = {e["id"] for e in landed}
    out = []
    for e in landed:
        if not ancestor(e["commit"], head):
            out.append({"label": e["label"], "base": git("rev-parse", f"{e['commit']}^1"), "snap": e["commit"], "landed": True})
    for e in all_edits():
        if e.get("snap") and e["id"] != but and round_id(e) not in done:
            out.append({"label": e["label"], "base": e["base"], "snap": e["snap"], "landed": False})
    return out


def from_main(head, current, paths):
    fork = git("merge-base", head, MAIN)
    if set(paths) & set(changed_between(fork, head)):
        return None
    return with_paths_from(current, MAIN, paths)


def overlay(head, but="", clean_only=False):
    edits = [dict(e, theirs=trimmed(e["base"], e["snap"])) for e in missing_from(head, but)]

    def apply(current, edit):
        tree, conflicts = merge(edit["base"], current, edit["theirs"])
        if not conflicts:
            return [tree]
        if clean_only:
            return []
        tries = [merge(edit["base"], current, edit["theirs"], favour=True)[0]]
        if edit["landed"]:
            tries.append(from_main(head, current, changed_between(edit["base"], edit["theirs"])))
        return [t for t in tries if t]

    def stack(check):
        current, left = head, []
        for edit in edits:
            for tree in apply(current, edit):
                if tree == tree_of(current):
                    break
                if not check or loads(tree):
                    current = commit_of(tree, [current])
                    break
            else:
                left.append(edit["label"])
        return current, left

    current, left = stack(False)
    if current == head or loads(tree_of(current)) or not loads(tree_of(head)):
        return current, left
    return stack(True)


def git_dir_of(folder):
    return Path(git_in(folder, "rev-parse", "--absolute-git-dir"))


def sha_of(data):
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


def read_bytes(path):
    try:
        return path.read_bytes()
    except OSError:
        return None


def mixed(base, ours, theirs):
    with tempfile.TemporaryDirectory() as room:
        names = []
        for name, data in (("ours", ours), ("base", base), ("theirs", theirs)):
            Path(room, name).write_bytes(data)
            names.append(f"{room}/{name}")
        plain = run(["git", "merge-file", "-p", *names], check=False, text=False)
        if plain.returncode == 0:
            return plain.stdout, False
        forced = run(["git", "merge-file", "-p", "--theirs", *names], check=False, text=False)
        return (forced.stdout if forced.returncode == 0 else theirs), True


def in_the_middle(git_dir):
    return any((git_dir / name).exists() for name in ("index.lock", "rebase-merge", "rebase-apply", "MERGE_HEAD", "CHERRY_PICK_HEAD"))


def write_order(path):
    rank = {".js": 2, ".qml": 3}.get(Path(path).suffix, 1 if Path(path).name == "qmldir" else 0)
    return rank, path


def put(target, data, mode):
    target.parent.mkdir(parents=True, exist_ok=True)
    part = target.with_name(f".{target.name}.{os.getpid()}")
    part.write_bytes(data)
    part.chmod(0o755 if mode == "100755" else 0o644)
    part.replace(target)


def sync(folder, drop=False, force=False):
    folder = Path(folder)
    if not (STORE / "HEAD").exists() or project_of(folder) != store_project():
        return [], []
    with locked("live"):
        git_dir = git_dir_of(folder)
        if in_the_middle(git_dir) and not force:
            return [], []
        head = git_in(folder, "rev-parse", "HEAD")
        want, left = (head, []) if drop else overlay(head)
        carried = read_json(git_dir / RECORD, {})
        paths = sorted(set(changed_between(head, want)) | set(carried), key=write_order)
        before, after = (entries(head, paths), entries(want, paths)) if paths else ({}, {})
        wrote, gone = [], []
        for path in paths:
            target = folder / path
            if target.is_symlink():
                continue
            mode, new = after.get(path, ("100644", None))
            old = before.get(path, ("", None))[1]
            data = read_bytes(target)
            now = sha_of(data) if data is not None else None
            if now == new:
                continue
            if now == old or (path in carried and now == carried[path]):
                if new is None:
                    gone.append(target)
                else:
                    put(target, blob(new), mode)
            elif data is None or new is None:
                continue
            else:
                result, clash = mixed(blob(carried.get(path, old)), data, blob(new))
                if result == data:
                    continue
                if clash:
                    keep = ROOT / "saved" / f"{int(time.time())}-{target.name}"
                    put(keep, data, "100644")
                    print(f"{path}: the widget edit won over uncommitted lines here; the file as it was is in {keep}", file=sys.stderr)
                put(target, result, mode)
            wrote.append(path)
        for target in gone:
            target.unlink(missing_ok=True)
        now_carried = {p: after.get(p, ("", None))[1] for p in paths if after.get(p, ("", None))[1] != before.get(p, ("", None))[1]}
        if now_carried:
            write_json(git_dir / RECORD, now_carried)
        else:
            (git_dir / RECORD).unlink(missing_ok=True)
        return wrote, left


def own_changes(folder):
    folder = Path(folder)
    carried = read_json(git_dir_of(folder) / RECORD, {})
    out = run(["git", "-C", folder, "status", "--porcelain", "-z", "-uall", "--no-renames"]).stdout
    mine = []
    for line in out.split("\0"):
        path = line[3:]
        if not path:
            continue
        data = read_bytes(folder / path)
        if path in carried and (sha_of(data) if data is not None else None) == carried[path]:
            continue
        mine.append(path)
    return mine


def live_folder():
    try:
        named = Path((STATE / "live").read_text().strip())
        if str(named) != "." and named.is_dir():
            return named
    except OSError:
        pass
    return store_project()


def shell_pid(folder):
    pid = ""
    for line in run(["qs", "list", "--all"], check=False, timeout=10).stdout.splitlines():
        key, _, value = line.strip().partition(":")
        if key == "Process ID":
            pid = value.strip()
        elif key == "Config path" and value.strip() == f"{folder}/shell.qml":
            return pid
    return ""


def shell_log(pid):
    return run(["qs", "log", "--pid", pid], check=False, timeout=10).stdout.splitlines() if pid else []


def screen_locked():
    session = run(["loginctl", "show-user", str(os.getuid()), "-p", "Display", "--value"], check=False, timeout=5).stdout.strip()
    return bool(session) and run(["loginctl", "show-session", session, "-p", "LockedHint", "--value"], check=False, timeout=5).stdout.strip() == "yes"


def show(folder):
    pid = shell_pid(folder)
    seen = len(shell_log(pid))
    wrote, _ = sync(folder)
    if not wrote or not pid:
        return ""
    for _ in range(12):
        time.sleep(0.5)
        fresh = re.sub(r"\x1b\[[0-9;]*m", "", "\n".join(shell_log(pid)[seen:]))
        if "Failed to load configuration" in fresh:
            return fresh[-3000:]
        if "Configuration Loaded" in fresh:
            return ""
    return ""


def begin(ask):
    folder = Path(ask["live"])
    project = project_of(folder)
    if not project:
        return {"direct": True}
    with locked("store"):
        ensure_store(project)
        with contextlib.suppress(Offline):
            fetch(timeout=6)
    ENGINE.mkdir(parents=True, exist_ok=True)
    for name in ("widget-edits.py", "widget-edit-status.py"):
        if HERE != ENGINE:
            shutil.copy2(HERE / name, ENGINE / f".{name}")
            (ENGINE / f".{name}").replace(ENGINE / name)
    key = re.sub(r"[^a-z0-9]+", "-", str(ask.get("key") or "").lower()).strip("-")
    key = "new" if ask.get("mode") == "create" or not key else key[:24].strip("-")
    edit_id = f"{key}-{int(time.time() * 1000):x}"
    base, _ = overlay(git("rev-parse", MAIN), clean_only=True)
    tree = EDITS / edit_id / "tree"
    git("worktree", "add", "-q", "--detach", tree, base)
    if (project / "bin").is_dir():
        (tree / "bin").symlink_to(project / "bin")
    save_edit({
        "id": edit_id,
        "label": str(ask.get("label") or "New widget"),
        "mode": str(ask.get("mode") or "widget"),
        "feedback": str(ask.get("feedback") or ""),
        "mender": ask.get("mender") or {},
        "thread": "",
        "created": time.time(),
        "round": 1,
        "stage": "working",
        "work": base,
        "base": base,
        "snap": "",
        "mends": 0,
        "handled": "",
    })
    return {"id": edit_id, "dir": str(tree), "project": str(project), "check": f"python3 {ENGINE}/widget-edits.py check {edit_id}"}


def remove_folders(edit_id):
    for name in ("gate", "tree"):
        run(["git", "--git-dir", STORE, "worktree", "remove", "--force", EDITS / edit_id / name], check=False)


def discard(edit_id):
    edit = load_edit(edit_id)
    if edit and edit.get("snap"):
        edit["snap"] = ""
        write_json(edit_file(edit_id), edit)
        sync(live_folder())
    remove_folders(edit_id)
    for ref in git("for-each-ref", "--format=%(refname)", f"refs/edits/{edit_id}/").split():
        git("update-ref", "-d", ref)
    shutil.rmtree(EDITS / edit_id, ignore_errors=True)


def spawn(edit_id):
    command = ["python3", ENGINE / "widget-edits.py", "follow", edit_id]
    if os.environ.get("BANDITSHELL_WIDGET_SPAWN") == "0":
        return
    passed = [f"--setenv={k}={os.environ[k]}" for k in PASSED_ON if os.environ.get(k)]
    unit = f"--unit=banditshell-widget-{edit_id}-{int(time.time())}"
    started = run(["systemd-run", "--user", "--collect", "--quiet", unit, *passed, *command], cwd=HOME, check=False, timeout=15)
    if started.returncode:
        with open(EDITS / edit_id / "log", "a") as log:
            subprocess.Popen([str(c) for c in command], cwd=HOME, stdin=subprocess.DEVNULL, stdout=log, stderr=log, start_new_session=True)


def attach(edit_id, thread):
    edit = load_edit(edit_id)
    if edit:
        edit["thread"] = thread
        save_edit(edit)
        spawn(edit_id)


def resume():
    for edit in all_edits():
        if edit["stage"] == "stuck" or not (EDITS / edit["id"] / "tree").exists():
            continue
        if edit["thread"]:
            spawn(edit["id"])
        elif time.time() - edit["created"] > 3600:
            discard(edit["id"])


def marked(folder, paths):
    bad = []
    for path in paths:
        data = read_bytes(Path(folder) / path) or b""
        if re.search(rb"^(<{7} |>{7} )", data, re.M):
            bad.append(path)
    return bad


def tidy_generated(folder):
    if (Path(folder) / "scripts/qmldirs.sh").exists():
        run(["bash", "scripts/qmldirs.sh"], cwd=folder, env={"BANDITSHELL_DIR": str(folder)}, check=False)
    graph = Path(folder) / "docs/architecture/dependency-graph.md"
    if graph.exists():
        drawn = run(["node", "scripts/check-modules.js", "--graph"], cwd=folder, check=False)
        if drawn.returncode == 0 and drawn.stdout.strip():
            graph.write_text(drawn.stdout)


def tests_about(folder, paths):
    names = {Path(p).name for p in paths if not p.startswith("docs/") or p == "docs/whats-new.json"}
    found = {p for p in paths if p.startswith("tests/") and p.endswith(".test.js") and (Path(folder) / p).exists()}
    for test in sorted((Path(folder) / "tests").glob("*.test.js")):
        text = test.read_text(errors="replace")
        if any(name in text for name in names):
            found.add(f"tests/{test.name}")
    return sorted(found)


def trouble_in(folder, paths):
    bad = marked(folder, paths)
    if bad:
        return f"conflict markers are left in {', '.join(bad)}"
    said = compile_trouble(folder)
    if said:
        return f"the shell does not load:\n{said}"
    for script in ("scripts/check-modules.js", "scripts/lint-rules.js"):
        if (Path(folder) / script).exists():
            done = run(["node", script], cwd=folder, check=False)
            if done.returncode:
                return f"node {script} fails:\n{tail(done)}"
    tests = tests_about(folder, paths)
    if tests:
        done = run(["node", "--test", "--test-reporter=tap", *tests], cwd=folder, check=False, timeout=600)
        if done.returncode:
            at = [m.start() for m in re.finditer(r"^\s*not ok ", done.stdout, re.M)]
            return f"tests fail:\n{done.stdout[at[0]:at[0] + 4000] if at else tail(done)}"
    return ""


def snapshot(edit):
    folder = EDITS / edit["id"] / "tree"
    env = {"GIT_INDEX_FILE": str(EDITS / edit["id"] / "index")}
    if not Path(env["GIT_INDEX_FILE"]).exists():
        git_in(folder, "read-tree", edit["work"], env=env)
    git_in(folder, "add", "-A", env=env)
    tops = set(git("ls-tree", "--name-only", edit["work"]).split("\n"))
    added = git_in(folder, "diff-index", "--cached", "--name-only", "--diff-filter=A", "-z", edit["work"], env=env).split("\0")
    stray = [p for p in added if p and p.split("/")[0] not in tops]
    if stray:
        git_in(folder, "rm", "-q", "--cached", "--", *stray, env=env)
    return git_in(folder, "write-tree", env=env)


def check(edit_id):
    edit = load_edit(edit_id)
    folder = EDITS / edit_id / "tree"
    tidy_generated(folder)
    trouble = trouble_in(folder, changed_between(edit["work"], snapshot(edit)))
    print(trouble or "ok")
    return 1 if trouble else 0


def said_in_short(text, label):
    line = next((part.strip() for part in str(text or "").split("\n") if part.strip()), "")
    line = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", line)
    line = re.sub(r"[`*_#>]", "", line).replace("\u2014", ",").replace("\u2013", "-").strip()
    line = re.split(r"(?<=[.!])\s", line)[0].rstrip(".!").strip()
    if 8 <= len(line) <= 70 and "/" not in line:
        return line[0].upper() + line[1:]
    return f"{label} updated with your change"[:70]


def log_entry(text, entry_id, line):
    entry = {"id": entry_id, "date": date.today().isoformat(), "changes": [{"type": "ui", "severity": "minor", "text": line}]}
    body = "\n".join(f"    {row}" for row in json.dumps(entry, indent=2, ensure_ascii=False).split("\n"))
    return re.sub(r'("entries": \[\n)', lambda m: f"{m.group(1)}{body},\n", text, count=1)


def status_reader():
    spec = importlib.util.spec_from_file_location("widget_edit_status", HERE / "widget-edit-status.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def slug_of_origin():
    found = re.search(r"[:/]([^/:]+/[^/]+?)(?:\.git)?/?$", git("config", "remote.origin.url"))
    return found.group(1) if found else ""


def gh(*args, check=True, cwd=None):
    done = run(["gh", *args], cwd=cwd or HOME, check=False, timeout=90)
    if check and done.returncode:
        raise Refused(f"gh {args[0]} {args[1]}: {done.stderr[-800:]}")
    return done


class Mend(Exception):
    pass


class Follower:
    def __init__(self, edit_id):
        self.edit = load_edit(edit_id)
        self.folder = EDITS / edit_id / "tree"
        self.gate = EDITS / edit_id / "gate"
        self.reader = status_reader()
        self.seen = self.judged = ""
        self.since = self.active = time.time()
        self.fault = ""
        self.lived_in = None
        self.unshown = False

    def say(self, text):
        print(f"{time.strftime('%F %T')} {self.edit['id']}: {text}", flush=True)

    def put(self, **fields):
        self.edit.update(fields)
        save_edit(self.edit)

    def thread(self):
        try:
            return self.reader.read_threads(self.reader.database(), [self.edit["thread"]]).get(self.edit["thread"]) or {}
        except Exception:
            return {}

    def mirror(self):
        live = live_folder()
        if live != self.lived_in:
            if self.lived_in and self.edit["snap"]:
                sync(live)
            self.lived_in = live
        if self.unshown and not screen_locked():
            self.unshown = False
            sync(live)
        tree = snapshot(self.edit)
        if tree != self.seen:
            self.seen, self.since, self.active = tree, time.time(), time.time()
            return
        if tree == self.judged or time.time() - self.since < TICK:
            return
        self.judged, self.fault = tree, ""
        if tree == tree_of(self.edit["work"]):
            if self.edit["snap"]:
                self.put(snap="")
                show(live)
            return
        if self.edit["snap"] and tree == tree_of(self.edit["snap"]) and self.edit["base"] == self.edit["work"]:
            return
        left = marked(self.folder, changed_between(self.edit["work"], tree))
        if left or not loads(tree):
            self.fault = f"conflict markers are left in {', '.join(left)}" if left else f"the shell does not load:\n{(ROOT / 'loads' / tree).read_text()}"
            return
        before = self.edit["base"], self.edit["snap"]
        self.put(base=self.edit["work"], snap=commit_of(tree, [self.edit["work"]]))
        if screen_locked():
            self.unshown = True
            return
        trouble = show(live)
        if not trouble:
            self.say("shown on the desktop")
            return
        mine = self.edit["base"], self.edit["snap"]
        self.put(base=before[0], snap=before[1])
        if show(live):
            self.put(base=mine[0], snap=mine[1])
            sync(live)
            self.say("the live folder does not load for another reason")
            return
        self.fault = f"the live shell refused it:\n{trouble}"
        self.say("the live shell refused it, went back")

    def pause(self, seconds):
        until = time.time() + seconds
        while time.time() < until:
            self.mirror()
            time.sleep(min(TICK, max(0.05, until - time.time())))

    def settled(self):
        return self.seen and self.seen == self.judged

    def follow(self):
        while True:
            self.mirror()
            state = self.thread()
            run_id = state.get("runId") or ""
            ended = state.get("runStatus") in ENDED and not state.get("blockingRequest")
            if run_id and not ended:
                self.active = time.time()
            fresh = run_id and ended and run_id != self.edit["handled"]
            if fresh:
                self.mirror()
            if fresh and self.settled():
                self.active = time.time()
                self.put(handled=run_id)
                self.finish(state)
            elif self.edit["stage"] == "landing" and self.settled():
                self.finish(state)
            if self.edit["stage"] == "stuck":
                return
            if self.edit["stage"] == "dropped":
                discard(self.edit["id"])
                return
            if time.time() - self.active > LINGER:
                if self.edit["stage"] == "kept":
                    remove_folders(self.edit["id"])
                    return
                if not self.edit["snap"]:
                    discard(self.edit["id"])
                    return
                self.active = time.time()
                self.finish({"runStatus": "completed"})
            time.sleep(TICK)

    def finish(self, state):
        status = state.get("runStatus")
        try:
            if status == "cancelled":
                self.put(stage="dropped")
            elif status != "completed" and self.edit["stage"] != "landing":
                raise Mend("your last run stopped before the edit was finished")
            elif self.fault:
                raise Mend(self.fault)
            elif not self.edit["snap"]:
                self.put(stage="idle")
            else:
                self.land(said_in_short(state.get("lastMessage"), self.edit["label"]))
        except Mend as why:
            self.mend(str(why), state)

    def land(self, line):
        self.put(stage="landing")
        refused = 0
        while True:
            with locked("land", wait=False) as mine:
                if mine:
                    try:
                        return self.land_now(line)
                    except Offline as why:
                        refused = refused + 1 if isinstance(why, Refused) else 0
                        self.say(f"trying again: {why}")
                        if refused >= REFUSALS:
                            return self.give_up()
            self.pause(30 if mine else 3)

    def land_now(self, line):
        slug = slug_of_origin()
        allowed = gh("api", f"repos/{slug}", "--jq", ".permissions.push // false").stdout.strip() if slug else "false"
        if allowed != "true":
            self.say("no push access, so the edit stays on this machine")
            self.put(stage="kept")
            return
        for _ in range(6):
            fetch()
            main = git("rev-parse", MAIN)
            base, snap = self.edit["base"], self.edit["snap"]
            tree, conflicts = merge(base, main, snap)
            if conflicts:
                self.open_conflict(base, snap, main)
                raise Mend(f"main has moved and your edit conflicts with it in {', '.join(conflicts)}. The folder now holds both versions with conflict markers. Keep what main changed and keep what the owner asked for")
            if tree == tree_of(main):
                self.landed(main, snap, known=False)
                return
            commit = self.prepare(tree, main, line)
            number = self.publish(commit, line)
            self.boot()
            merged = self.wait_for(number, line)
            if merged:
                fetch()
                self.landed(merged, snap)
                self.say(f"landed as {merged[:8]} in #{number}")
                return
        raise Mend("main kept moving while this edit was landing")

    def prepare(self, tree, main, line):
        rid = round_id(self.edit)
        run(["git", "--git-dir", STORE, "worktree", "remove", "--force", self.gate], check=False)
        git("worktree", "add", "-q", "--detach", self.gate, commit_of(tree, [main]))
        if (self.folder / "bin").exists():
            (self.gate / "bin").symlink_to((self.folder / "bin").resolve())
        log = self.gate / "docs/whats-new.json"
        if log.exists():
            log.write_text(log_entry(log.read_text(), f"{date.today().isoformat()}-{rid}", line))
        tidy_generated(self.gate)
        git_in(self.gate, "add", "-A")
        final = git_in(self.gate, "write-tree")
        trouble = trouble_in(self.gate, changed_between(main, final))
        if trouble:
            raise Mend(trouble)
        tip = self.edit.get("tip")
        return commit_of(final, [tip, main] if tip else [main], self.message(line))

    def message(self, line):
        return f"{self.title(line)}\n\nMade from the desktop by right-clicking the widget.\n\nWidget-Edit: {round_id(self.edit)}\n"

    def title(self, line):
        return f"feat(desktop): {line[0].lower() + line[1:] if line[1:2].islower() else line}"

    def publish(self, commit, line):
        branch = f"feat/widget-{round_id(self.edit)}"
        pushed = run(["git", "--git-dir", STORE, "push", "--quiet", "origin", f"{commit}:refs/heads/{branch}"], check=False, timeout=180)
        if pushed.returncode:
            if "leakguard" in pushed.stderr.lower():
                raise Mend(f"the push was blocked because the change holds private data. Take it out of the code and out of your closing sentence:\n{pushed.stderr[-1500:]}")
            raise Refused(pushed.stderr[-800:])
        self.put(tip=commit)
        if not self.edit.get("pr"):
            body = f"## What changed\n{line}.\n\nMade from the desktop by right-clicking the widget. `scripts/widget-edits.py` commits it, opens this PR and merges it once the checks pass.\n\n## How it was checked\nCompile check, module check, lint and the tests about the changed files. The whole shell also boots headless before this merges."
            made = gh("pr", "create", "--repo", slug_of_origin(), "--base", "main", "--head", branch, "--title", self.title(line), "--label", "enhancement", "--body", body)
            self.put(pr=int(re.search(r"/pull/(\d+)", made.stdout).group(1)))
        return self.edit["pr"]

    def boot(self):
        if not (self.gate / "cli/banditshell").exists() or not shutil.which("gamescope"):
            return
        out = EDITS / self.edit["id"] / "boot"
        for _ in range(2):
            done = run(["bash", "cli/banditshell", "dev", "check", "boot", out], cwd=self.gate, env={"BANDITSHELL_DIR": str(self.gate)}, check=False, timeout=300)
            if done.returncode == 0:
                return
            self.mirror()
        raise Mend(f"the shell boots with errors:\n{tail(done)}")

    def wait_for(self, number, line):
        repo = ["--repo", slug_of_origin()]
        ask = ["pr", "merge", str(number), *repo, "--squash", "--subject", f"{self.title(line)} (#{number})", "--body", self.message(line).split("\n\n", 1)[1]]
        if gh(*ask, "--auto", check=False).returncode:
            gh(*ask, check=False)
        until, again = time.time() + MERGE_WAIT, False
        while time.time() < until:
            view = json.loads(gh("pr", "view", str(number), *repo, "--json", "state,mergeable,mergeCommit").stdout)
            if view["state"] == "MERGED":
                return view["mergeCommit"]["oid"]
            if view["state"] == "CLOSED":
                raise Mend(f"pull request #{number} was closed without merging")
            if view["mergeable"] == "CONFLICTING":
                return ""
            checks = gh("pr", "checks", str(number), *repo, "--required", "--json", "name,bucket,link", check=False).stdout
            listed = json.loads(checks) if checks.strip().startswith("[") else []
            red = [c for c in listed if c["bucket"] == "fail"]
            if red:
                found = re.search(r"/runs/(\d+)", red[0]["link"])
                if found and not again:
                    again = True
                    gh("run", "rerun", found.group(1), *repo, "--failed", check=False)
                    self.pause(20)
                    continue
                said = tail(gh("run", "view", found.group(1), *repo, "--log-failed", check=False), 60) if found else ""
                raise Mend(f"the {red[0]['name']} check fails on GitHub:\n{said}")
            if listed and all(c["bucket"] in ("pass", "skipping") for c in listed):
                gh(*ask, check=False)
            self.pause(10 * TICK)
        raise Mend("the checks on GitHub never finished")

    def open_conflict(self, base, snap, main):
        tree, _ = merge(base, main, snap)
        self.lay_out(main, tree)

    def lay_out(self, commit, tree):
        git_in(self.folder, "checkout", "-q", "-f", "--detach", commit)
        git_in(self.folder, "read-tree", "-u", "--reset", tree)
        (EDITS / self.edit["id"] / "index").unlink(missing_ok=True)
        self.put(work=commit)
        self.seen = self.judged = ""

    def landed(self, commit, snap, known=True):
        if known:
            remember_landed(round_id(self.edit), self.edit["label"], commit)
        now = commit_of(snapshot(self.edit), [snap])
        tree = merge(snap, commit, now, favour=True)[0]
        run(["git", "--git-dir", STORE, "worktree", "remove", "--force", self.gate], check=False)
        self.put(stage="landed", round=self.edit["round"] + 1, mends=0, pr=0, tip="", base=commit, snap="")
        self.lay_out(commit, tree)
        if tree != tree_of(commit):
            self.put(snap=commit_of(tree, [commit]))
        self.active = time.time()
        sync(live_folder())

    def mend(self, why, state):
        self.say(f"needs a repair: {why[:300]}")
        target = self.edit["mender"]
        while self.edit["mends"] < MENDS:
            self.put(stage="mending", mends=self.edit["mends"] + 1)
            if self.edit["mends"] == 1:
                sent = run(["t3", "thread", "send", "--json", self.edit["thread"], "-"], cwd=HOME, data=self.mend_prompt(why, False), check=False)
                if sent.returncode == 0:
                    return
                continue
            command = ["t3", "thread", "start", "--json", "--title", f"Finish the {self.edit['label']} widget edit"]
            if target.get("provider") and target.get("model"):
                command += ["--provider", target["provider"], "--model", target["model"]]
                if target.get("option"):
                    command += ["--option", target["option"]]
            made = run([*command, store_project(), "-"], cwd=HOME, data=self.mend_prompt(why, True), check=False)
            with contextlib.suppress(ValueError, KeyError):
                if made.returncode == 0:
                    self.put(thread=json.loads(made.stdout)["threadId"], handled="")
                    return
        self.give_up()

    def give_up(self):
        self.put(stage="stuck")
        self.say("gave up")
        run(["notify-send", "-a", "banditshell", "-u", "critical", f"{self.edit['label']} change wasn't saved to the main version", "It's still on your desktop and nothing is lost"], check=False, timeout=10)

    def mend_prompt(self, why, fresh):
        lines = []
        if fresh:
            lines += [f"Another agent edited the desktop widget \"{self.edit['label']}\" in Banditshell and could not finish. Finish it.", "", "What the owner asked for:", self.edit["feedback"], ""]
        lines += [
            f"The edit cannot go to main yet: {why}",
            "",
            f"Fix it in `{self.folder}` and change nothing outside that folder. Keep what the owner asked for.",
            f"Run `python3 {ENGINE}/widget-edits.py check {self.edit['id']}` until it prints `ok`.",
            "Do not commit, push, open a pull request or restart the shell; that happens by itself when you stop.",
            "Never ask a question: the owner does not read this thread.",
            "Your last tool call is `t3_thread_organize` with `{\"action\": \"settle\"}`. Then reply with one plain sentence of at most 70 characters that says what is different on the widget now.",
        ]
        return "\n".join(lines) + "\n"


def follow(edit_id):
    with locked(f"follow-{edit_id}", wait=False) as mine:
        if not mine or not load_edit(edit_id):
            return
        Follower(edit_id).follow()
    (ROOT / f"follow-{edit_id}.lock").unlink(missing_ok=True)


def retry(edit_id):
    edit = load_edit(edit_id)
    if not edit:
        raise Failed(f"no widget edit called {edit_id}")
    edit.update(stage="landing", mends=0)
    save_edit(edit)
    spawn(edit_id)


def adopt(commit, label, folder):
    project = project_of(folder)
    if not project:
        raise Failed("this folder is not a git checkout")
    with locked("store"):
        ensure_store(project)
        fetch()
    full = git("rev-parse", f"{commit}^{{commit}}")
    if not ancestor(full, MAIN):
        raise Failed(f"{commit} is not on main")
    trailer = git("log", "-1", "--format=%(trailers:key=Widget-Edit,valueonly)", full).strip()
    remember_landed(trailer or full[:12], label, full)


def listing():
    for e in all_edits():
        pr = f"  #{e['pr']}" if e.get("pr") else ""
        print(f"{e['id']}  {e['stage']}  {e['label']}{pr}")


def main(argv):
    verb, rest = (argv[1] if len(argv) > 1 else "list"), argv[2:]
    try:
        if verb == "begin":
            print(json.dumps(begin(json.loads(sys.stdin.read()))))
        elif verb == "attach":
            attach(*rest)
        elif verb == "discard":
            discard(*rest)
        elif verb == "check":
            return check(*rest)
        elif verb == "follow":
            follow(*rest)
        elif verb == "resume":
            resume()
        elif verb == "retry":
            retry(*rest)
        elif verb == "adopt":
            adopt(*rest)
        elif verb in ("sync", "drop"):
            wrote, left = sync(rest[0], drop=verb == "drop", force=verb == "drop")
            for label in left:
                print(f"{label}: this branch is too far from main to show it")
            if wrote and verb == "sync":
                print(f"brought widget edits along: {len(wrote)} file{'s' if len(wrote) > 1 else ''}")
        elif verb == "own":
            for path in own_changes(rest[0]):
                print(path)
        elif verb == "list":
            listing()
        else:
            print(f"unknown: {verb}", file=sys.stderr)
            return 2
    except (Failed, Offline) as why:
        print(why, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
