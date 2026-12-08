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

@test "lists as unpushed only the commits no remote branch holds" {
  git init -q --bare "$BATS_TEST_TMPDIR/remote.git"
  git remote add origin "$BATS_TEST_TMPDIR/remote.git"
  git push -q -u origin main
  second 'not pushed'
  run -0 diagnose
  [[ $output == *'not pushed'* ]]
  [[ $output != *"${FIRST:0:7} first"* ]]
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

@test "refuses a directory that is not the top of a repository" {
  mkdir sub
  run -1 bash "$SCRIPTS/diagnose.sh" "$REPO/sub"
  [[ $output == *'not the top'* ]]
  run -1 bash "$SCRIPTS/diagnose.sh" "$HOME/dotfiles"
}
