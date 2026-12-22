# CLAUDE.md

Repo-level guidance for agents working in banditshell. `DESIGN.md` carries the
visual and architectural intent; read it before changing anything the user sees.

## Comments

The code carries close to no comments. Do not add any unless the user asks for
one, and never add file-header essays, section banners, or narration of what
the next block does. This was a hard-won correction: the codebase had filled
with comment prose until it was stripped clean on 2026-09-30. If something is
genuinely non-obvious, the fix is clearer naming or structure, not a comment.

## Layout

Four buckets: `config/` (singletons backing config.json and the theme),
`services/` (state that outlives any widget), `components/` (reusable, know
nothing about the shell), `modules/` (actual UI, one subfolder per feature).
Standalone windows live in `previews/`, reached through the `preview.qml`
router at the root with `BANDITSHELL_PREVIEW=<Name>`; `shell.qml`,
`preview.qml`, `diablo.qml` and `settings.qml` are the only QML files at the
root. `diablo.qml` is Diablo's chat window and `settings.qml` is the settings
app, each a process of its own: work on them with `banditshell diablo try
<worktree-name>` and `banditshell settings try <worktree-name>`, which leave the
shell alone. A service the settings app loads must stay quiet there: check
`Host.guest` before it runs, watches or writes anything, and share or ask
through a `SharedService`. Names are full words a
person would search for - no abbreviations, no product-name jokes. Every QML
folder carries a `qmldir`; after adding, moving or renaming a file run
`scripts/qmldirs.sh`, or the LSP stops resolving `qs.*` imports.

Every file belongs to one package, named in a `module.json` (see
`docs/architecture/modules.md`), and packages may only reach for the packages
they list. A new file needs an owner and a new cross-package reach needs a
`requires` entry; `banditshell dev modules` runs the check and `--explain
<package>` shows what a package reaches for.

## Worktrees

Agents work in worktrees, headless; the user feels the result on the live
session before any PR. Do not restart or replace the live shell yourself.
End worktree work with the one command that puts it in front of them:
`banditshell dev try <worktree-name>`, and `banditshell dev back` to return.
A tried worktree reloads as its files change, so further edits land without
another `try`.

`<worktree-name>` is the worktree's current branch name, named
`<type>/<issue>-<slug>` like `fix/66-wallpaper-browse-reveal` (see
`CONTRIBUTING.md` for branch, commit and PR naming). Run `git branch --show-current` in
the worktree right before handing over, and put exactly what it prints after
`try`. The opening git status of a session is a stale snapshot: T3 starts each
worktree on a placeholder branch like `t3/e9329e47` and renames it once the
work has a name, so that placeholder reads like a commit hash and matches
nothing. `try` runs the files as they are, so nothing has to be committed
first.

`try` locks the worktree it starts (`git worktree lock`, reason "banditshell is
running from here"), so `git worktree remove` and `gh pr merge --delete-branch`
refuse to delete the folder under the live shell. `dev back`, `dev tidy` and the
merge watcher let go of it. Never unlock it or `remove -f -f` it by hand: the
shell reads its files while it runs. Merge with `gh pr merge --squash
--delete-branch` from the main checkout, then `banditshell dev tidy`.

The live folder also carries the owner's right-click widget edits that your
branch does not have yet, as uncommitted changes that are not yours. Never
commit, stash or discard them. `python3 scripts/widget-edits.py own <folder>`
lists the changes that are really yours; when git refuses a pull or merge
because of the others, run `banditshell dev widgets drop <worktree-name>`, do it,
then `banditshell dev widgets sync <worktree-name>`. See "Editing a widget from
the desktop" in `docs/architecture/desktop-widgets.md`.

A worktree ends with its PR. Once the PR is merged, run `banditshell dev tidy`
from the main checkout: it removes every worktree whose work is on main, with
its local branch, and keeps anything with changes and the one you are standing
in. A merged one that is running sends the live session back to the checkout
first, and `try` leaves a watcher that does this on its own within two minutes
of the merge. A bare `banditshell dev try` tidies the same way before it lists. A
closed, unmerged PR is not tidied; remove that worktree by hand
(`git worktree remove <path>` from the main checkout) and delete its branch.

## Agent skills

### Issue tracker

Local markdown under `.scratch/` by default, GitHub issues
(`marcusbandit/banditshell`, via `gh`) for anything release-facing or already
filed there, with a `Public:` flag that inverts the default once the repo goes
public. See `docs/agents/issue-tracker.md`.

### Triage labels

The five canonical roles, unchanged: `needs-triage`, `needs-info`,
`ready-for-agent`, `ready-for-human`, `wontfix`. See
`docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `CONTEXT.md` and one `docs/adr/` at the repo root, alongside
the existing `DESIGN.md`. See `docs/agents/domain.md`.

### Testing

Tests go where a bug would cost the user something they cannot see at once:
writes outside the shell, parsed tool output, built command lines, secrets,
time math, ranking, and every bug fix. Test lines stay at or under 40% of code
lines, a ceiling and never a target. Logic in QML gets a test by moving its
pure functions into a `.js` sibling. See `docs/agents/testing.md`, and
`.scratch/test-gaps/` for the ranked list of untested code.

### What's new

Every push writes its entry in `docs/whats-new.json` at push time - the log
the shell itself reads out to the user, so it is written for the recipient,
not the commit log. Each change is one short bullet, 70 characters at most:
what is different now, never why or how. The owner does not read paragraphs.
The Major bar is hard, and agents inflate it: reread the last ten entries
before classifying. See `docs/agents/whats-new.md`.
