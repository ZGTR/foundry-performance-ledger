#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf '%s\n' "$*" >&2
  exit 1
}

mode=${1:---check}
[[ $# -le 1 && ( $mode == --check || $mode == --apply ) ]] ||
  fail 'Usage: scripts/promote.sh [--check|--apply]'

cd "$(dirname "${BASH_SOURCE[0]}")/.."
repo=ZGTR/foundry-performance-ledger
for url in "$(git remote get-url origin)" "$(git remote get-url --push --all origin)"; do
  case "${url%.git}" in
    "https://github.com/$repo"|"git@github.com:$repo"|"ssh://git@github.com/$repo") ;;
    *) fail 'Origin must resolve to ZGTR/foundry-performance-ledger' ;;
  esac
done

heads="$(git ls-remote --heads origin refs/heads/main refs/heads/develop)"
main="$(awk '$2 == "refs/heads/main" {print $1}' <<< "$heads")"
develop="$(awk '$2 == "refs/heads/develop" {print $1}' <<< "$heads")"
[[ $main =~ ^[0-9a-f]{40}$ && $develop =~ ^[0-9a-f]{40}$ ]] ||
  fail 'Both live release refs must exist'
git merge-base --is-ancestor "$main" "$develop" ||
  fail 'Fetch main and develop, then reconcile divergent history through a reviewed PR'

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
    [[ $mode == --apply && $main != "$develop" ]] || exit 0
    [[ $(git rev-parse "$develop:scripts/promote.sh") == $(git hash-object "${BASH_SOURCE[0]}") ]] ||
      fail 'Run the approved promoter from the exact live develop revision'
    [[ $(git ls-remote --heads origin refs/heads/main refs/heads/develop) == "$heads" ]] ||
      fail 'A live trunk moved during verification'
    git push origin "$develop:refs/heads/main"
    [[ $(git ls-remote --heads origin refs/heads/main) == "$develop"$'\t'refs/heads/main ]] ||
      fail 'Live main did not verify the promoted revision'
    exit 0
  fi
done < <(jq -r '.[].databaseId' <<< "$runs")
fail 'No successful develop push passed both Node versions at this exact commit'
