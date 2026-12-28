#!/usr/bin/env bash
set -Eeuo pipefail
export LC_ALL=C

die() {
  printf 'diagnose: %s\n' "$*" >&2
  exit 1
}

g() {
  git --no-optional-locks -C "$repo" -c core.quotePath=false "$@"
}

count() {
  local out
  out=$("$@") || return
  if [[ -z $out ]]; then
    printf '0'
  else
    wc -l <<<"$out"
  fi
}

line() {
  printf '%-28s %s\n' "$1:" "$2"
}

report() {
  local label=$1 value
  shift
  value=$("$@")
  line "$label" "$value"
}

probe() {
  local label=$1 out
  shift
  if out=$("$@" 2>&1); then
    line "$label" "${out:-none}"
  else
    line "$label" "NOT CHECKED (${out%%$'\n'*})"
  fi
}

[[ $# -eq 1 ]] || die 'usage: diagnose.sh <repository>'
repo=$(realpath -e -- "$1")
mapfile -t local_env < <(git rev-parse --local-env-vars)
unset "${local_env[@]}"
top=$(g rev-parse --show-toplevel) || die "$repo is not a work tree"
[[ $top == "$repo" ]] || die "$repo is not the top of a work tree"
g rev-parse --verify -q HEAD >/dev/null || die 'the repository has no commit'

printf '== State\n'
line 'branch' "$(g symbolic-ref --short -q HEAD || printf 'DETACHED')"
report 'HEAD' g rev-parse HEAD
report 'commits in all refs' g rev-list --exclude=refs/stash --all --count
report 'uncommitted entries' count g status --porcelain --untracked-files=normal
line 'upstream' "$(g rev-parse --verify -q --abbrev-ref '@{u}' 2>/dev/null || printf 'none')"
report 'merge commits' g rev-list --exclude=refs/stash --all --merges --count
report 'local branches' count g for-each-ref --format='%(refname:short)' refs/heads
tracked=$(g for-each-ref --format='%(refname) %(symref)' refs/remotes)
[[ -n $tracked ]] || line 'fetched remote branch' 'none'
while read -r ref symref; do
  [[ -n $ref && -z $symref ]] || continue
  lacking=$(g rev-list --count "HEAD..$ref")
  line 'fetched remote branch' "${ref#refs/remotes/}, commits HEAD lacks: $lacking"
done <<<"$tracked"
report 'tags' count g for-each-ref --format='%(refname)' refs/tags
refs=$(g for-each-ref --format='%(refname)')
other=$(grep -vE '^refs/(heads|tags|remotes)/' <<<"$refs" || true)
other=${other//$'\n'/ }
line 'other refs' "${other:-none}"
worktrees=$(count g worktree list)
line 'linked worktrees' "$((worktrees - 1))"
report 'shallow' g rev-parse --is-shallow-repository

signed=0
encoded=0
all=$(g rev-list --all)
mapfile -t commits <<<"$all"
for commit in "${commits[@]}"; do
  header=$(g cat-file commit "$commit" | sed -n '1,/^$/p')
  [[ $header != *$'\ngpgsig'* ]] || signed=$((signed + 1))
  [[ $header != *$'\nencoding '* ]] || encoded=$((encoded + 1))
done
line 'signed commits' "$signed"
line 'commits with an encoding' "$encoded"

printf '\n== Unpushed (commits of HEAD on no remote branch, as of the last fetch)\n'
unpushed=$(g log --format='%h %s' HEAD --not --remotes)
if [[ -z $unpushed ]]; then
  printf 'none\n'
else
  printf '%s\n' "$unpushed"
  line 'fixup or squash commits' "$(grep -cE '^[0-9a-f]+ (fixup|squash|amend)! ' <<<"$unpushed" || true)"
fi

printf '\n== GitHub (what a deletion of the repository would lose)\n'
url=$(g remote get-url origin 2>/dev/null || true)
if [[ $url =~ github\.com[:/]([^/]+/[^/]+)/?$ ]]; then
  slug=${BASH_REMATCH[1]%.git}
  line 'repository' "$slug"
  if command -v gh >/dev/null; then
    probe 'visibility, forks, stars' gh repo view "$slug" --json visibility,forkCount,stargazerCount \
      --jq '"\(.visibility), \(.forkCount) forks, \(.stargazerCount) stars"'
    probe 'issues' gh issue list -R "$slug" --state all --limit 1000 --json number --jq length
    probe 'pull requests' gh pr list -R "$slug" --state all --limit 1000 --json number --jq length
    probe 'releases' gh release list -R "$slug" --limit 1000
    probe 'actions secrets' gh secret list -R "$slug"
    probe 'dependabot secrets' gh secret list -R "$slug" --app dependabot
    probe 'codespaces secrets' gh secret list -R "$slug" --app codespaces
    probe 'actions variables' gh variable list -R "$slug"
    probe 'deploy keys' gh repo deploy-key list -R "$slug"
    probe 'webhooks' count gh api "repos/$slug/hooks" --paginate --jq '.[].id'
    printf 'NOT CHECKED: environments and their secrets and variables, Pages, wiki, discussions, rulesets\n'
  else
    printf 'NOT CHECKED: gh is not installed\n'
  fi
else
  printf 'no origin on github.com: nothing checked\n'
fi

printf '\n'
bash "$(dirname -- "${BASH_SOURCE[0]}")/citations.sh" "$repo"

printf '\n== Not detectable from here\n'
printf 'Other clones, other machines, forks made by others, and any consumer outside the folders searched.\n'
