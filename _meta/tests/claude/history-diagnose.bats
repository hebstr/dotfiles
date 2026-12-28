#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

bats_require_minimum_version 1.5.0

# Pins diagnose.sh and citations.sh of the history skill. HOME is private, since
# the folders searched for consumers are named under it, and gh is always a stub:
# no case may reach GitHub. The stub fails on the verb named in GH_FAILS.

SCRIPTS="$BATS_TEST_DIRNAME/../../../claude/.claude/skills/history/scripts"

setup() {
  mapfile -t git_env < <(git rev-parse --local-env-vars)
  unset "${git_env[@]}"
  export HOME="$BATS_TEST_TMPDIR/home" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
  export GIT_AUTHOR_NAME=ann GIT_AUTHOR_EMAIL=ann@example.org
  export GIT_COMMITTER_NAME=ann GIT_COMMITTER_EMAIL=ann@example.org
  mkdir -p "$HOME/Documents/user" "$HOME/dotfiles" "$BATS_TEST_TMPDIR/stub"
  cat >"$BATS_TEST_TMPDIR/stub/gh" <<'SH'
#!/bin/sh
printf '%s\n' "$*" >>"$GH_LOG"
if [ -n "$GH_FAILS" ]; then
  case "$*" in
  "$GH_FAILS"*)
    echo 'HTTP 403: nope' >&2
    exit 1
    ;;
  esac
fi
case "$*" in
'release list'*) echo 'v1.0  Latest  v1.0' ;;
'api repos/me/proj/hooks'*) printf '11\n12\n' ;;
esac
SH
  chmod +x "$BATS_TEST_TMPDIR/stub/gh"
  export PATH="$BATS_TEST_TMPDIR/stub:$PATH" GH_LOG="$BATS_TEST_TMPDIR/gh.log" GH_FAILS=''
  REPO="$HOME/Documents/proj"
  git init -q -b main "$REPO"
  cd "$REPO" || return 1
  printf 'a\n' >a
  git add a
  git commit -q -m first
  FIRST=$(git rev-parse HEAD)
}

second() {
  printf 'b\n' >b
  git add b
  git commit -q -m "${1:-second}"
}

diagnose() {
  bash "$SCRIPTS/diagnose.sh" "$REPO"
}

field() {
  sed -n "s/^$1: *//p" <<<"$output"
}

@test "reports the state without writing anything" {
  second 'fixup! first'
  git tag v1
  git branch other
  printf 'x\n' >dirty
  before=$(find .git -type f -printf '%p %T@\n' | sort)
  run -0 diagnose
  [ "$(find .git -type f -printf '%p %T@\n' | sort)" = "$before" ]
  [ "$(field tags)" = 1 ]
  [ "$(field 'local branches')" = 2 ]
  [ "$(field 'merge commits')" = 0 ]
  [ "$(field 'uncommitted entries')" = 1 ]
  [ "$(field 'other refs')" = none ]
  [ "$(field 'linked worktrees')" = 0 ]
  [ "$(field 'signed commits')" = 0 ]
  [ "$(field 'fixup or squash commits')" = 1 ]
}

@test "counts untracked files whatever status.showUntrackedFiles says" {
  git config status.showUntrackedFiles no
  printf 'x\n' >untracked
  run -0 diagnose
  [ "$(field 'uncommitted entries')" = 1 ]
}

@test "lists as unpushed only the commits no remote branch holds" {
  git init -q --bare "$BATS_TEST_TMPDIR/remote.git"
  git remote add origin "$BATS_TEST_TMPDIR/remote.git"
  git push -q -u origin main
  second 'not pushed'
  run -0 diagnose
  [[ $output == *'not pushed'* ]]
  [[ $output != *"${FIRST:0:7} first"* ]]
}

@test "reports the upstream, and none when it is absent or gone" {
  run -0 diagnose
  [ "$(field upstream)" = none ]
  git init -q --bare "$BATS_TEST_TMPDIR/remote.git"
  git remote add origin "$BATS_TEST_TMPDIR/remote.git"
  git push -q -u origin main
  run -0 diagnose
  [ "$(field upstream)" = origin/main ]
  git push -q origin main:other
  git branch -q --set-upstream-to=origin/other
  git push -q origin :other
  git fetch -q --prune
  run -0 diagnose
  [ "$(field upstream)" = none ]
  [[ $output != *'@{u}'* ]]
}

@test "lists every fetched remote branch with the commits HEAD lacks" {
  git init -q --bare "$BATS_TEST_TMPDIR/remote.git"
  git remote add origin "$BATS_TEST_TMPDIR/remote.git"
  run -0 diagnose
  [ "$(field 'fetched remote branch')" = none ]
  git push -q -u origin main
  git switch -q -c feature
  second 'only on feature'
  git push -q origin feature
  git switch -q main
  git branch -q -D feature
  second 'ahead of main'
  git push -q origin main
  git reset -q --hard HEAD~1
  git remote set-head origin main
  run -0 diagnose
  [ "$(field 'fetched remote branch')" = "origin/feature, commits HEAD lacks: 1
origin/main, commits HEAD lacks: 1" ]
}

@test "a failed read stops the diagnosis instead of counting zero" {
  printf 'garbage' >.git/index
  run ! diagnose
  [[ $output != *'uncommitted entries:'* ]]
  git read-tree HEAD
  printf '1111111111111111111111111111111111111111\n' >.git/refs/heads/broken
  run ! diagnose
  [[ $output != *'commits in all refs:'* ]]
}

@test "a stash adds no commit and no merge to the counts" {
  printf 'x\n' >>a
  git stash -q
  run -0 diagnose
  [ "$(field 'commits in all refs')" = 1 ]
  [ "$(field 'merge commits')" = 0 ]
  [ "$(field 'other refs')" = refs/stash ]
}

@test "says that only HEAD is looked at for unpushed commits" {
  run -0 diagnose
  [[ $output == *'== Unpushed (commits of HEAD on no remote branch'* ]]
}

@test "reads the whole GitHub inventory and names what it leaves out" {
  git remote add origin https://github.com/me/proj.git
  run -0 diagnose
  [ "$(field webhooks)" = 2 ]
  grep -qE '^release list .*--limit 1000' "$GH_LOG"
  grep -qE '^api repos/me/proj/hooks .*--paginate' "$GH_LOG"
  grep -qE '^secret list .*--app dependabot' "$GH_LOG"
  grep -qE '^secret list .*--app codespaces' "$GH_LOG"
  [[ $output == *'NOT CHECKED: environments'* ]]
  GH_FAILS='api' run -0 diagnose
  [ "$(field webhooks)" = 'NOT CHECKED (HTTP 403: nope)' ]
}

@test "finds mentions and hashes in the searched folders, ignored files included" {
  git remote add origin git@github.com:me/proj.git
  printf '*.lock\n' >"$HOME/Documents/user/.gitignore"
  git init -q "$HOME/Documents/user"
  printf '"url": "me/proj@v1"\n' >"$HOME/Documents/user/pin.lock"
  printf 'sha = "%s"\n' "$FIRST" >"$HOME/dotfiles/other.toml"
  printf 'see %s\nnot a commit: deadbeef1\n' "${FIRST:0:8}" >"$HOME/Documents/user/note.md"
  printf '%s\n' "$FIRST" >"$HOME/Documents/user/history-map.tsv"
  run -0 diagnose
  [[ $output == *'pin.lock:1:'*'me/proj@v1'* ]]
  [[ $output == *"other.toml:1"$'\t'"$FIRST"$'\t'"${FIRST:0:12}"* ]]
  [[ $output == *"note.md:1"$'\t'"${FIRST:0:8}"* ]]
  [[ $output != *deadbeef1* ]]
  [[ $output != *history-map.tsv* ]]
}

@test "searches a repository that sits outside the two folders" {
  outside="$BATS_TEST_TMPDIR/elsewhere"
  git clone -q "$REPO" "$outside"
  printf '%s\n' "$FIRST" >"$outside/notes.txt"
  run -0 bash "$SCRIPTS/citations.sh" "$outside"
  [[ $output == *"$outside/notes.txt:1"* ]]
}

@test "says what it could not check rather than nothing" {
  run -0 diagnose
  [[ $output == *'no origin on github.com'* ]]
  [[ $output == *'NOT CHECKED: no origin URL'* ]]
  git remote add origin https://github.com/me/proj.git
  GH_FAILS='secret list' run -0 diagnose
  [ "$(field 'actions secrets')" = 'NOT CHECKED (HTTP 403: nope)' ]
  [ "$(field 'deploy keys')" = none ]
  [[ $(field releases) == v1.0* ]]
}

@test "calls gh for reads only" {
  git remote add origin https://github.com/me/proj.git
  run -0 diagnose
  run ! grep -vE '^(repo view|issue list|pr list|release list|secret list|variable list|repo deploy-key list|api repos/me/proj/hooks) ' "$GH_LOG"
}

@test "an unreadable file is reported as an incomplete search" {
  [ "$(id -u)" -ne 0 ] || skip 'root reads everything'
  printf 'x\n' >"$HOME/dotfiles/locked"
  chmod 000 "$HOME/dotfiles/locked"
  run -0 bash "$SCRIPTS/citations.sh" "$REPO"
  [[ $output == *INCOMPLETE* ]]
}

@test "names what the search does not reach" {
  printf '\0%s\n' "$FIRST" >"$HOME/Documents/user/blob.bin"
  mkdir "$BATS_TEST_TMPDIR/away"
  printf '%s\n' "$FIRST" >"$BATS_TEST_TMPDIR/away/far.md"
  ln -s "$BATS_TEST_TMPDIR/away" "$HOME/Documents/user/linked"
  run -0 bash "$SCRIPTS/citations.sh" "$REPO"
  [[ $output == *'NOT CHECKED: binary files'* ]]
  [[ $output != *blob.bin* ]]
  [[ $output != *far.md* ]]
}

@test "finds the commits cited in commit messages, the stash aside" {
  second "undo $FIRST"
  citing=$(git rev-parse --short=12 HEAD)
  printf 'x\n' >>a
  git stash -q
  run -0 bash "$SCRIPTS/citations.sh" "$REPO"
  [[ $output == *"commit $citing:1"$'\t'"$FIRST"$'\t'"${FIRST:0:12}"* ]]
  [ "$(grep -c '^commit ' <<<"$output")" = 1 ]
  printf 'old\tnew\n%s\t%040d\n' "$FIRST" 1 >"$BATS_TEST_TMPDIR/map.tsv"
  run -0 bash "$SCRIPTS/citations.sh" "$REPO" "$BATS_TEST_TMPDIR/map.tsv"
  [[ $output == *"commit $citing:1"$'\t'"$FIRST"$'\t'000000000000* ]]
}

@test "finds a mention written in another case" {
  git remote add origin git@github.com:me/proj.git
  printf 'ref: Me/Proj@v1\n' >"$HOME/Documents/user/pin.yml"
  run -0 bash "$SCRIPTS/citations.sh" "$REPO"
  [[ $output == *'pin.yml:1:'*'Me/Proj@v1'* ]]
}

@test "no ripgrep configuration file thins the lists" {
  printf 'see %s\n' "$FIRST" >"$HOME/Documents/user/note.md"
  printf -- '--max-columns=5\n' >"$BATS_TEST_TMPDIR/ripgreprc"
  RIPGREP_CONFIG_PATH="$BATS_TEST_TMPDIR/ripgreprc" run -0 bash "$SCRIPTS/citations.sh" "$REPO"
  [[ $output == *"note.md:1"$'\t'"$FIRST"* ]]
}

@test "after a rewrite, lists the citations of the changed commits only" {
  changed=$(printf '1%.0s' {1..40}) kept=$(printf '3%.0s' {1..40}) gone=$(printf '4%.0s' {1..40})
  {
    printf 'old\tnew\n'
    printf '%s\t%s\n' "$changed" "$(printf '2%.0s' {1..40})" "$kept" "$kept" "$gone" pruned
    printf 'aaaaaaa%033d\t%040d\n' 1 5 2 6
  } >"$BATS_TEST_TMPDIR/map.tsv"
  printf '%s\n' "${changed:0:9}" "$kept" "$gone" aaaaaaa >"$HOME/Documents/user/note.md"
  run -0 bash "$SCRIPTS/citations.sh" "$REPO" "$BATS_TEST_TMPDIR/map.tsv"
  [[ $output == *"note.md:1"$'\t'"${changed:0:9}"$'\t'222222222222* ]]
  [[ $output != *note.md:2* ]]
  [[ $output == *"note.md:3"$'\t'"$gone"$'\t'pruned* ]]
  [[ $output == *"note.md:4"$'\t'aaaaaaa$'\t'ambiguous* ]]
}

@test "refuses a directory that is not the top of a repository" {
  mkdir sub
  run -1 bash "$SCRIPTS/diagnose.sh" "$REPO/sub"
  [[ $output == *'not the top'* ]]
  run -1 bash "$SCRIPTS/diagnose.sh" "$HOME/dotfiles"
}
