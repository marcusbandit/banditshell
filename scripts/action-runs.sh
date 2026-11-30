#!/usr/bin/env bash
set -u

usage() {
    echo "usage: action-runs.sh repos <count>"
    echo "       action-runs.sh runs <owner/name>..."
    echo "       action-runs.sh history <owner/name> <workflow id> [runs]"
    exit 2
}

command -v gh >/dev/null 2>&1 || exit 3
gh auth token >/dev/null 2>&1 || exit 4

repo_ok() {
    [[ "$1" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]
}

join_files() {
    local sep="" file
    for file in "$@"; do
        [ -s "$file" ] || continue
        printf '%s%s' "$sep" "$(head -n 1 "$file")"
        sep=","
    done
}

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

list_repos() {
    local count="${1:-5}"
    [[ "$count" =~ ^[0-9]+$ ]] || usage
    gh api "user/repos?sort=pushed&per_page=$count" --jq '.[] | select(.archived | not) | .full_name'
}

jobs_of() {
    gh api "repos/$1/actions/runs/$2/jobs?per_page=100" --jq '[.jobs[] | {name, status, conclusion, started: .started_at, completed: .completed_at, steps: (.steps | length), done: ([.steps[] | select(.status == "completed")] | length), step: ([.steps[] | select(.status == "in_progress") | .name][0] // "")}]' >"$work/jobs-$2" 2>/dev/null
}

runs_of() {
    local repo="$1" file="$work/runs-$2" id
    gh api "repos/$repo/actions/runs?per_page=20" --jq '([.workflow_runs[] | select(.status != "completed" or ((.updated_at | fromdateiso8601) > (now - 900))) | {id, repo: .repository.full_name, name, path, title: .display_title, workflow: .workflow_id, branch: .head_branch, pr: ((.pull_requests[0].number) // 0), status, conclusion, created: .created_at, started: .run_started_at, updated: .updated_at}] | tojson), (.workflow_runs[] | select(.status == "in_progress") | .id)' >"$file" 2>/dev/null || {
        rm -f "$file"
        return
    }
    for id in $(tail -n +2 "$file"); do
        [[ "$id" =~ ^[0-9]+$ ]] && jobs_of "$repo" "$id" &
    done
    wait
}

list_runs() {
    local n=0 repo file id sep=""
    [ $# -gt 0 ] || usage
    for repo in "$@"; do
        repo_ok "$repo" || continue
        n=$((n + 1))
        runs_of "$repo" "$n" &
    done
    wait
    ls "$work"/runs-* >/dev/null 2>&1 || exit 1
    printf '{"repos":[%s],"jobs":{' "$(join_files "$work"/runs-*)"
    for file in "$work"/jobs-*; do
        [ -s "$file" ] || continue
        id="${file##*/jobs-}"
        printf '%s"%s":%s' "$sep" "$id" "$(head -n 1 "$file")"
        sep=","
    done
    printf '}}\n'
}

learn_history() {
    local repo="${1:-}" workflow="${2:-}" count="${3:-10}" id
    repo_ok "$repo" && [[ "$workflow" =~ ^[0-9]+$ ]] && [[ "$count" =~ ^[0-9]+$ ]] || usage
    gh api "repos/$repo/actions/workflows/$workflow/runs?status=success&per_page=$count" --jq '.workflow_runs[].id' >"$work/ids" 2>/dev/null || exit 1
    for id in $(cat "$work/ids"); do
        [[ "$id" =~ ^[0-9]+$ ]] || continue
        gh api "repos/$repo/actions/runs/$id/jobs?per_page=100" --jq '[.jobs[] | {name, conclusion, started: .started_at, completed: .completed_at}]' >"$work/history-$id" 2>/dev/null &
    done
    wait
    printf '{"repo":"%s","workflow":%s,"runs":[%s]}\n' "$repo" "$workflow" "$(join_files "$work"/history-*)"
}

case "${1:-}" in
repos) list_repos "${2:-5}" ;;
runs)
    shift
    list_runs "$@"
    ;;
history)
    shift
    learn_history "$@"
    ;;
*) usage ;;
esac
