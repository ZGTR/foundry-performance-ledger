#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf '%s\n' "$*" >&2
  exit 1
}

[[ $# -eq 0 || ( $# -eq 1 && $1 == --check ) ]] ||
  fail 'Usage: scripts/promote.sh [--check]'

cd "$(dirname "${BASH_SOURCE[0]}")/.."
repo=ZGTR/foundry-performance-ledger
url="$(git remote get-url origin)"
case "${url%.git}" in
  "https://github.com/$repo"|"git@github.com:$repo"|"ssh://git@github.com/$repo") ;;
  *) fail 'Origin must resolve to ZGTR/foundry-performance-ledger' ;;
esac

head="$(git ls-remote --heads origin refs/heads/develop)"
develop="$(awk '$2 == "refs/heads/develop" {print $1}' <<< "$head")"
[[ $develop =~ ^[0-9a-f]{40}$ ]] || fail 'Live develop ref is unavailable'

runs="$(gh run list --repo "$repo" --workflow ci.yml --branch develop \
  --commit "$develop" --event push --status success --json databaseId)"
while IFS= read -r run; do
  [[ -n $run ]] || continue
  receipt="$(gh run view "$run" --repo "$repo" \
    --json headSha,headBranch,event,status,conclusion,jobs)"
  if jq -e --arg commit "$develop" '
    .headSha == $commit and .headBranch == "develop" and .event == "push" and
    .status == "completed" and .conclusion == "success" and
    ([.jobs[] | select(.status == "completed" and .conclusion == "success") |
      .name] | sort) == ["test (22)", "test (24)"]
  ' <<< "$receipt" >/dev/null; then
    printf 'Develop %s passed the Node 22 and 24 matrix in run %s\n' "$develop" "$run"
    git ls-remote --heads --exit-code origin refs/heads/develop | cmp -s - <(printf '%s\n' "$head") ||
      fail 'Live develop moved during verification'
    exit 0
  fi
done < <(jq -r '.[].databaseId' <<< "$runs")
fail 'No successful develop push passed both Node versions at this exact commit'
