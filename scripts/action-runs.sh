#!/usr/bin/env bash
set -u

usage() {
    echo "usage: action-runs.sh repos <count>"
    echo "       action-runs.sh runs <owner/name>..."
    echo "       action-runs.sh history <owner/name> <workflow id> [runs]"
    exit 2
}

command -v gh >/dev/null 2>&1 || exit 3

token=""
if [ -z "${GH_HOST:-}" ] && command -v curl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
    token="$(gh auth token --hostname github.com 2>/dev/null)"
    [[ "$token" =~ ^[A-Za-z0-9_.-]+$ ]] || token=""
fi
[ -n "$token" ] || gh auth token >/dev/null 2>&1 || exit 4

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

RUNS='([.workflow_runs[] | select(.status != "completed" or ((.updated_at | fromdateiso8601) > (now - 900))) | {id, repo: .repository.full_name, name, path, title: .display_title, workflow: .workflow_id, branch: .head_branch, pr: ((.pull_requests[0].number) // 0), status, conclusion, created: .created_at, started: .run_started_at, updated: .updated_at}] | tojson), (.workflow_runs[] | select(.status == "in_progress") | .id)'
JOBS='[.jobs[] | {name, status, conclusion, started: .started_at, completed: .completed_at, steps: (.steps | length), done: ([.steps[] | select(.status == "completed")] | length), step: ([.steps[] | select(.status == "in_progress") | .name][0] // "")}] | tojson'
HISTORY='[.jobs[] | {name, conclusion, started: .started_at, completed: .completed_at}] | tojson'

curl_config() {
    printf 'header = "Authorization: Bearer %s"\nheader = "Accept: application/vnd.github+json"\n' "$token"
    while [ $# -gt 0 ]; do
        printf 'url = "https://api.github.com/%s"\noutput = "%s/raw-%s"\n' "$2" "$work" "$1"
        shift 2
    done
}

fetch() {
    local filter="$1" name
    shift
    [ $# -gt 0 ] || return 0
    if [ -n "$token" ]; then
        curl_config "$@" | curl -q -sS --fail --globoff --compressed --max-time 20 --parallel --remove-on-error -K - 2>/dev/null
    fi
    while [ $# -gt 0 ]; do
        name="$1"
        if [ -z "$token" ]; then
            gh api "$2" --jq "$filter" >"$work/$name" 2>/dev/null || rm -f "$work/$name" &
        elif [ -s "$work/raw-$name" ]; then
            jq -r "$filter" "$work/raw-$name" >"$work/$name" 2>/dev/null || rm -f "$work/$name"
        fi
        shift 2
    done
    wait
}

list_runs() {
    local n=0 repo file id sep="" want=() repos=()
    [ $# -gt 0 ] || usage
    for repo in "$@"; do
        repo_ok "$repo" || continue
        n=$((n + 1))
        want+=("runs-$n" "repos/$repo/actions/runs?per_page=20")
        repos[n]="$repo"
    done
    fetch "$RUNS" ${want[@]+"${want[@]}"}
    ls "$work"/runs-* >/dev/null 2>&1 || exit 1
    want=()
    for file in "$work"/runs-*; do
        repo="${repos[${file##*/runs-}]}"
        for id in $(tail -n +2 "$file"); do
            [[ "$id" =~ ^[0-9]+$ ]] && want+=("jobs-$id" "repos/$repo/actions/runs/$id/jobs?per_page=100")
        done
    done
    fetch "$JOBS" ${want[@]+"${want[@]}"}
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
    local repo="${1:-}" workflow="${2:-}" count="${3:-10}" id want=()
    repo_ok "$repo" && [[ "$workflow" =~ ^[0-9]+$ ]] && [[ "$count" =~ ^[0-9]+$ ]] || usage
    fetch '.workflow_runs[].id' ids "repos/$repo/actions/workflows/$workflow/runs?status=success&per_page=$count"
    [ -e "$work/ids" ] || exit 1
    for id in $(cat "$work/ids"); do
        [[ "$id" =~ ^[0-9]+$ ]] && want+=("history-$id" "repos/$repo/actions/runs/$id/jobs?per_page=100")
    done
    fetch "$HISTORY" ${want[@]+"${want[@]}"}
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
