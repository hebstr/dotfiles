#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

bats_require_minimum_version 1.5.0

# Pins rewrite.sh of the history skill. Three traps drive the harness:
#   1. the script judges a backup against the Syncthing configuration under HOME,
#      so HOME is private and carries a minimal config naming one synced folder,
#      plus the bare "~" of a defaults block that must not count;
#   2. "run" asks for its confirmation at a terminal, which bats does not give:
#      the successful path goes through script(1), which fabricates one, the
#      answer being fed on its standard input;
#   3. every git write happens in a repository under BATS_TEST_TMPDIR with a
#      private git config, and TMPDIR is private so a leftover copy shows.

SCRIPT="$BATS_TEST_DIRNAME/../../../claude/.claude/skills/history/scripts/rewrite.sh"

setup() {
  command -v filter-repo-rs >/dev/null || skip 'filter-repo-rs is not installed'
  mapfile -t git_env < <(git rev-parse --local-env-vars)
  unset "${git_env[@]}"
  export HOME="$BATS_TEST_TMPDIR/home" TMPDIR="$BATS_TEST_TMPDIR/tmp"
  export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
  export GIT_AUTHOR_NAME=ann GIT_AUTHOR_EMAIL=ann@example.org
  export GIT_COMMITTER_NAME=ann GIT_COMMITTER_EMAIL=ann@example.org
  mkdir -p "$HOME/.config/syncthing" "$HOME/synced" "$TMPDIR"
  printf '<configuration>\n  <folder id="a" label="a" path="~/synced" type="sendreceive">\n  </folder>\n  <defaults>\n    <folder id="" label="" path="~">\n  </defaults>\n</configuration>\n' \
    >"$HOME/.config/syncthing/config.xml"
  REPO="$BATS_TEST_TMPDIR/work/proj"
  BACKUP="$HOME/backup"
  git init -q -b main "$REPO"
  cd "$REPO" || return 1
  N=0
}

commit() {
  N=$((N + 1))
  git add -A
  GIT_AUTHOR_DATE="@$((1700000000 + N * 100)) +0200" GIT_COMMITTER_DATE="@$((1700000050 + N * 100)) +0100" \
    git commit -q --allow-empty -m "$1"
}

put() {
  mkdir -p -- "$(dirname -- "$1")"
  printf '%s\n' "$2" >"$1"
}

at() {
  git rev-parse "HEAD~$1"
}

fixture() {
  printf '.claude/\nlocal/\n' >.gitignore
  put a 1
  put secret.txt s1
  put secret.txt.bak neighbour
  put data/x d
  commit .
  put a 2
  commit .
  put secret.txt s2
  commit 'only a purged file'
  put b 1
  commit wip
  put c 1
  commit 'bad message'
  git rm -q -r secret.txt data
  commit 'remove the files'
  put d 1
  commit 'feat: kept'
}

plan() {
  mkdir -p .claude
  printf '%s\n' "$@" >.claude/history-plan
}

full_plan() {
  plan "tip $(at 0)" "squash $(at 6) $(at 5) feat: start" "reword $(at 2) docs: add c" \
    'purge secret.txt' 'purge data/'
}

rehearse() {
  bash "$SCRIPT" rehearse "$REPO"
}

announced() {
  sed -n 's/^ok: both runs end on //p' <<<"$1"
}

typed() {
  local answer=$1
  shift
  script -qec "$(printf '%q ' bash "$SCRIPT" "$@")" /dev/null <<<"$answer"
}

untouched() {
  [ "$(git rev-parse HEAD)" = "$HEAD_BEFORE" ]
  [ ! -e "$BACKUP" ]
  [ ! -e .claude/history-map.tsv ]
}

subjects() {
  git log --reverse --format=%s
}

rehearsed() {
  HEAD_BEFORE=$(git rev-parse HEAD)
  run -0 rehearse
  NEW=$(announced "$output")
  [ "${#NEW}" -eq 40 ]
}

# --- rehearsal ---

@test "rehearse passes, leaves the real repository and no temporary copy" {
  fixture
  full_plan
  rehearsed
  [[ $output == *'REHEARSAL PASSED'* ]]
  [[ $output == *'ok: refused (backup in a synced folder)'* ]]
  [[ $output == *'commits: 7 -> 4'* ]]
  [[ $output == *'pruned: '*'only a purged file'* ]]
  [[ $output == *'pruned: '*'remove the files'* ]]
  untouched
  [ -z "$(ls -A "$TMPDIR")" ]
  [ ! -e "$HOME/synced/history-rehearsal-refusal" ]
}

# --- run ---

@test "rehearse writes nothing through a link that HEAD holds on a purged path" {
  printf '.claude/\n' >.gitignore
  put a 1
  put data/x.csv v
  put here/y v
  put moved/y v
  commit first
  git rm -q -r data here
  mkdir -p "$BATS_TEST_TMPDIR/outside"
  ln -s "$BATS_TEST_TMPDIR/outside" data
  ln -s moved here
  commit linked
  plan "tip $(at 0)" 'purge data/'
  rehearsed
  plan "tip $(at 0)" 'purge data/x.csv' 'purge here/y'
  rehearsed
  [ -z "$(ls -A "$BATS_TEST_TMPDIR/outside")" ]
}

@test "run without a terminal is refused and writes nothing" {
  fixture
  full_plan
  rehearsed
  run -1 bash "$SCRIPT" run "$REPO" "$NEW" "$BACKUP" <<<proj
  [[ $output == *'run needs a terminal'* ]]
  untouched
}

@test "run at a terminal rewrites as planned and keeps what was not named" {
  fixture
  full_plan
  put local/untracked u
  put secret.txt leftover
  printf 'secret.txt\n' >>.git/info/exclude
  old=("$(at 6)" "$(at 5)" "$(at 4)" "$(at 3)" "$(at 2)" "$(at 1)" "$(at 0)")
  tree=$(git rev-parse 'HEAD^{tree}')
  mkdir -p "$HOME/Documents"
  printf 'pinned at %s\nalso %s\n' "${old[3]:0:9}" "${old[2]}" >"$HOME/Documents/notes.md"
  rehearsed
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  [ "$(git rev-parse HEAD)" = "$NEW" ]
  [ "$(git rev-parse 'HEAD^{tree}')" = "$tree" ]
  [ "$(subjects)" = $'feat: start\nwip\ndocs: add c\nfeat: kept' ]
  [ -z "$(git log --all --format= --name-only -- secret.txt data)" ]
  [ "$(git show 'HEAD:secret.txt.bak')" = neighbour ]
  [ "$(cat local/untracked)" = u ]
  [ "$(cat secret.txt)" = leftover ]
  [ -z "$(git status --porcelain)" ]
  run ! git cat-file -e "${old[0]}"
  [ "$(git for-each-ref --format='%(refname)')" = refs/heads/main ]
  [ ! -e .git/filter-repo ]
}

@test "a purge keeps the local content git status does not show" {
  fixture
  full_plan
  git config filter.local.clean "sed '/^LOCAL/d'"
  printf 'b filter=local\n' >>.git/info/attributes
  printf 'LOCAL line\n' >>b
  git add b
  touch -d 2020-01-01 b
  git update-index --assume-unchanged a
  printf 'assumed edit\n' >a
  git update-index --skip-worktree c
  printf 'skipped edit\n' >c
  [ -z "$(git --no-optional-locks status --porcelain)" ]
  rehearsed
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  [ "$(cat a)" = 'assumed edit' ]
  [ "$(cat b)" = $'1\nLOCAL line' ]
  [ "$(cat c)" = 'skipped edit' ]
  [ "$(git ls-files -v a c)" = $'h a\nS c' ]
}

@test "a resolve-undo entry does not keep a purged blob alive" {
  fixture
  full_plan
  purged=$(git rev-parse "$(at 4):secret.txt")
  kept=$(git rev-parse HEAD:a)
  printf '0 %040d\ta\n100644 %s 1\ta\n100644 %s 2\ta\n100644 %s 3\ta\n' 0 "$kept" "$kept" "$purged" |
    git update-index --index-info
  git add a
  [ -n "$(git ls-files --resolve-undo)" ]
  rehearsed
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  run ! git cat-file -e "$purged"
}

@test "a purge removes what fsck --lost-found wrote, the backup keeping it" {
  fixture
  full_plan
  purged=$(git rev-parse "$(at 4):secret.txt")
  mkdir -p .git/lost-found/other
  git cat-file blob "$purged" >".git/lost-found/other/$purged"
  rehearsed
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  [ ! -e .git/lost-found ]
  [ -f "$BACKUP/.git/lost-found/other/$purged" ]
}

@test "the map pairs every old commit with its new one, pruned ones named" {
  fixture
  full_plan
  old=("$(at 6)" "$(at 5)" "$(at 4)" "$(at 3)" "$(at 2)" "$(at 1)" "$(at 0)")
  mkdir -p "$HOME/Documents"
  printf 'pinned at %s\n\ngone: %s\n' "${old[3]:0:9}" "${old[2]}" >"$HOME/Documents/notes.md"
  rehearsed
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  mapfile -t new < <(git rev-list --reverse HEAD)
  expected=$(
    printf 'old\tnew\n'
    printf '%s\t%s\n' "${old[0]}" "${new[0]}" "${old[1]}" "${new[0]}" "${old[2]}" pruned \
      "${old[3]}" "${new[1]}" "${old[4]}" "${new[2]}" "${old[5]}" pruned "${old[6]}" "${new[3]}"
  )
  [ "$(cat .claude/history-map.tsv)" = "$expected" ]
  [[ $output == *"notes.md:1"*"${old[3]:0:9}"*"${new[1]:0:12}"* ]]
  [[ $output == *"notes.md:3"*"${old[2]}"*pruned* ]]
  [ "$(cat "$HOME/Documents/notes.md")" = "$(printf 'pinned at %s\n\ngone: %s\n' "${old[3]:0:9}" "${old[2]}")" ]
}

@test "kept commits keep identity and dates, and the backup restores the old history" {
  fixture
  full_plan
  kept=$(git log -1 --date=raw --format='%an %ae %ad %cn %ce %cd %B')
  rehearsed
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  [ "$(git log -1 --date=raw --format='%an %ae %ad %cn %ce %cd %B')" = "$kept" ]
  [ "$(git --git-dir="$BACKUP/.git" rev-parse HEAD)" = "$HEAD_BEFORE" ]
  [ "$(stat -c %a "$BACKUP")" = 700 ]
}

@test "a wrong confirmation writes nothing" {
  fixture
  full_plan
  rehearsed
  run -1 typed yes run "$REPO" "$NEW" "$BACKUP"
  [[ $output == *'not confirmed'* ]]
  untouched
}

@test "a HEAD the plan does not give is refused before any write" {
  fixture
  full_plan
  rehearsed
  plan "tip $(at 0)" 'purge secret.txt'
  run -1 typed proj run "$REPO" "$NEW" "$BACKUP"
  [[ $output == *'rehearse again'* ]]
  untouched
}

@test "a backup in a synced folder, inside the repository or existing is refused" {
  fixture
  full_plan
  rehearsed
  run -1 typed proj run "$REPO" "$NEW" "$HOME/synced/b"
  [[ $output == *'inside the synced folder'* ]]
  run -1 typed proj run "$REPO" "$NEW" "$REPO/local/b"
  [[ $output == *'cannot sit inside the repository'* ]]
  run -1 typed proj run "$REPO" "$NEW" "$HOME"
  [[ $output == *'already exists'* ]]
  [ ! -e "$HOME/synced/b" ]
  untouched
}

@test "a synced folder whose name Syncthing escapes in its XML still refuses" {
  fixture
  full_plan
  printf '<configuration>\n  <folder id="a" label="a" path="~/q&#34;&lt;&gt;&#39;&amp;lt;" type="sendreceive">\n  </folder>\n</configuration>\n' \
    >"$HOME/.config/syncthing/config.xml"
  mkdir -p "$HOME/q\"<>'&lt;"
  rehearsed
  run -1 typed proj run "$REPO" "$NEW" "$HOME/q\"<>'&lt;/b"
  [[ $output == *'inside the synced folder'* ]]
  untouched
}

@test "a share of the whole home refuses, unlike the bare path of the defaults block" {
  fixture
  full_plan
  rehearsed
  printf '<configuration>\n  <folder id="a" label="a" path="~/synced" type="sendreceive">\n  </folder>\n  <folder id="h" label="h" path="~" type="sendreceive">\n  </folder>\n</configuration>\n' \
    >"$HOME/.config/syncthing/config.xml"
  run -1 typed proj run "$REPO" "$NEW" "$BACKUP"
  [[ $output == *'inside the synced folder'* ]]
  untouched
}

@test "an unreadable or empty Syncthing configuration refuses" {
  fixture
  full_plan
  HEAD_BEFORE=$(git rev-parse HEAD)
  printf '<configuration></configuration>\n' >"$HOME/.config/syncthing/config.xml"
  run -1 rehearse
  [[ $output == *'cannot be trusted'* ]]
  rm "$HOME/.config/syncthing/config.xml"
  run -1 rehearse
  [[ $output == *'cannot read'* ]]
  untouched
}

@test "a failure after the backup prints a restore command that works" {
  fixture
  full_plan
  rehearsed
  real=$(command -v filter-repo-rs)
  mkdir -p "$BATS_TEST_TMPDIR/stub"
  # shellcheck disable=SC2016
  printf '#!/bin/sh\n[ -e "%s/.git" ] && exit 9\nexec "%s" "$@"\n' "$BACKUP" "$real" >"$BATS_TEST_TMPDIR/stub/filter-repo-rs"
  chmod +x "$BATS_TEST_TMPDIR/stub/filter-repo-rs"
  PATH="$BATS_TEST_TMPDIR/stub:$PATH" run ! typed proj run "$REPO" "$NEW" "$BACKUP"
  [[ $output == *'stopped after the backup'* ]]
  restore=$(sed -n '/Restore with:/{n;p;}' <<<"$output" | tr -d '\r')
  eval "$restore"
  [ "$(git rev-parse HEAD)" = "$HEAD_BEFORE" ]
  [ -z "$(git status --porcelain)" ]
}

commits_before() {
  local tool=$1 pattern=$2 status=$3 when=${4:-true} real
  real=$(command -v "$tool")
  mkdir -p "$BATS_TEST_TMPDIR/stub"
  cat >"$BATS_TEST_TMPDIR/stub/$tool" <<EOF
#!/bin/sh
case "\$PWD \$*" in
$pattern)
  $when || exec "$real" "\$@"
  "$(command -v git)" -C "$REPO" commit -q --allow-empty -m concurrent
  $status
  ;;
esac
exec "$real" "\$@"
EOF
  chmod +x "$BATS_TEST_TMPDIR/stub/$tool"
}

@test "a commit made before the branch moves stops the run with no restore to follow" {
  fixture
  full_plan
  rehearsed
  commits_before git "*\" -C $REPO \"*\" update-ref -m \"*" ''
  PATH="$BATS_TEST_TMPDIR/stub:$PATH" run ! typed proj run "$REPO" "$NEW" "$BACKUP"
  [[ $output == *'nothing was rewritten'* ]]
  [[ $output != *'Restore with'* ]]
  [ "$(git log -1 --format=%s)" = concurrent ]
}

@test "the restore command sets the current .git aside instead of removing it" {
  fixture
  full_plan
  rehearsed
  commits_before filter-repo-rs '*' 'exit 9' "[ -e \"$BACKUP/.git\" ]"
  PATH="$BATS_TEST_TMPDIR/stub:$PATH" run ! typed proj run "$REPO" "$NEW" "$BACKUP"
  eval "$(sed -n '/Restore with:/{n;p;}' <<<"$output" | tr -d '\r')"
  [ "$(git rev-parse HEAD)" = "$HEAD_BEFORE" ]
  [ "$(git --git-dir="$BACKUP/replaced.git" log -1 --format=%s)" = concurrent ]
}

@test "a commit made between the regrouping and the purge fails the purge, and the restore keeps it" {
  fixture
  full_plan
  rehearsed
  commits_before git "*\" -C $REPO \"*\" update-ref -m history purge \"*" ''
  PATH="$BATS_TEST_TMPDIR/stub:$PATH" run ! typed proj run "$REPO" "$NEW" "$BACKUP"
  [[ $output == *'Restore with'* ]]
  eval "$(sed -n '/Restore with:/{n;p;}' <<<"$output" | tr -d '\r')"
  [ "$(git rev-parse HEAD)" = "$HEAD_BEFORE" ]
  [ "$(git --git-dir="$BACKUP/replaced.git" log -1 --format=%s)" = concurrent ]
}

@test "a commit-map that lacks a commit stops the purge, and the restore is printed" {
  fixture
  full_plan
  rehearsed
  real=$(command -v filter-repo-rs)
  mkdir -p "$BATS_TEST_TMPDIR/stub"
  # shellcheck disable=SC2016
  printf '#!/bin/sh\n"%s" "$@" || exit\n[ ! -e "%s/.git" ] || : >.git/filter-repo/commit-map\n' "$real" "$BACKUP" >"$BATS_TEST_TMPDIR/stub/filter-repo-rs"
  chmod +x "$BATS_TEST_TMPDIR/stub/filter-repo-rs"
  PATH="$BATS_TEST_TMPDIR/stub:$PATH" run ! typed proj run "$REPO" "$NEW" "$BACKUP"
  [[ $output == *'the commit-map of filter-repo-rs lacks'* ]]
  [[ $output == *'Restore with'* ]]
}

# The stub signals its whole process group. script(1) gives the rewrite a group
# of its own, and the stub refuses to signal when it finds itself in the one of
# bats. The outer shell of script ignores the signal so the output survives it.
signalled() {
  local command
  command="trap : INT HUP TERM; $(printf '%q ' bash "$SCRIPT" run "$REPO" "$NEW" "$BACKUP")"
  PATH="$BATS_TEST_TMPDIR/stub:$PATH" script -qec "$command" /dev/null <<<proj
}

@test "a signal after the backup still prints the restore command" {
  fixture
  full_plan
  rehearsed
  real=$(command -v filter-repo-rs)
  mine=$(ps -o pgid= $$ | tr -d ' ')
  mkdir -p "$BATS_TEST_TMPDIR/stub"
  cat >"$BATS_TEST_TMPDIR/stub/filter-repo-rs" <<EOF
#!/bin/sh
if [ -e "$BACKUP/.git" ]; then
  [ "\$(ps -o pgid= \$\$ | tr -d ' ')" != "$mine" ] || exit 7
  kill -"\$SIG" 0
  sleep 2
fi
exec "$real" "\$@"
EOF
  chmod +x "$BATS_TEST_TMPDIR/stub/filter-repo-rs"
  for SIG in INT HUP TERM; do
    export SIG
    run signalled
    [[ $output == *'Restore with'* ]]
    eval "$(sed -n '/Restore with:/{n;p;}' <<<"$output" | tr -d '\r')"
    [ "$(git rev-parse HEAD)" = "$HEAD_BEFORE" ]
    rm -rf -- "$BACKUP"
  done
}

@test "a tool that takes a neighbouring path is caught by the verification" {
  fixture
  plan "tip $(at 0)" 'purge secret.txt'
  real=$(command -v filter-repo-rs)
  mkdir -p "$BATS_TEST_TMPDIR/stub"
  printf '#!/bin/sh\nexec "%s" --partial --force --invert-paths --path secret.txt\n' "$real" >"$BATS_TEST_TMPDIR/stub/filter-repo-rs"
  chmod +x "$BATS_TEST_TMPDIR/stub/filter-repo-rs"
  HEAD_BEFORE=$(git rev-parse HEAD)
  PATH="$BATS_TEST_TMPDIR/stub:$PATH" run -1 rehearse
  [[ $output == *'the tree of HEAD changed'* ]]
  untouched
}

@test "a purge gone wrong leaves the work tree whole, so the restore is complete" {
  fixture
  plan "tip $(at 0)" 'purge secret.txt'
  rehearsed
  real=$(command -v filter-repo-rs)
  mkdir -p "$BATS_TEST_TMPDIR/stub"
  # shellcheck disable=SC2016
  printf '#!/bin/sh\n[ -e "%s/.git" ] && exec "%s" --partial --force --invert-paths --path secret.txt\nexec "%s" "$@"\n' \
    "$BACKUP" "$real" "$real" >"$BATS_TEST_TMPDIR/stub/filter-repo-rs"
  chmod +x "$BATS_TEST_TMPDIR/stub/filter-repo-rs"
  PATH="$BATS_TEST_TMPDIR/stub:$PATH" run ! typed proj run "$REPO" "$NEW" "$BACKUP"
  [[ $output == *'the tree of HEAD changed'* ]]
  [ "$(cat secret.txt.bak)" = neighbour ]
  eval "$(sed -n '/Restore with:/{n;p;}' <<<"$output" | tr -d '\r')"
  [ "$(git rev-parse HEAD)" = "$HEAD_BEFORE" ]
  [ -z "$(git status --porcelain)" ]
}

@test "a hash cited in a message follows the commit it names, and the verification accepts it" {
  fixture
  put e 1
  commit "docs: follows $(git rev-parse HEAD)"
  cited=$(git rev-parse HEAD~1)
  plan "tip $(at 0)" 'purge secret.txt' 'purge data/'
  rehearsed
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  new_cited=$(awk -v old="$cited" '$1 == old { print $2 }' .claude/history-map.tsv)
  [ "${#new_cited}" -eq 40 ]
  [ "$new_cited" != "$cited" ]
  [ "$(git log -1 --format=%B)" = "docs: follows $new_cited" ]
}

@test "a message that loses its final newline is caught by the verification" {
  fixture
  full_plan
  real=$(command -v git)
  mkdir -p "$BATS_TEST_TMPDIR/stub"
  # shellcheck disable=SC2016
  printf '#!/bin/sh\ncase " $* " in\n*" commit-tree "*)\n  head -c -1 | "%s" "$@"\n  exit\n  ;;\nesac\nexec "%s" "$@"\n' \
    "$real" "$real" >"$BATS_TEST_TMPDIR/stub/git"
  chmod +x "$BATS_TEST_TMPDIR/stub/git"
  HEAD_BEFORE=$(git rev-parse HEAD)
  PATH="$BATS_TEST_TMPDIR/stub:$PATH" run -1 rehearse
  [[ $output == *'has not the expected identity, dates or message'* ]]
  untouched
}

# --- plans and repositories ---

refuses() {
  HEAD_BEFORE=$(git rev-parse HEAD)
  run -1 rehearse
  [[ $output == *"$1"* ]]
  untouched
}

@test "refuses a malformed or empty plan" {
  fixture
  mkdir -p .claude
  refuses 'no plan file'
  plan "tip $(at 0)"
  refuses 'changes nothing'
  plan 'purge secret.txt'
  refuses 'has no tip'
  plan "tip $(at 0)" 'drop abc'
  refuses "unknown instruction 'drop'"
  plan "tip $(at 0)" "squash $(at 1) feat: x"
  refuses "expected 'squash"
  plan "tip $(at 0)" 'purge secret.txt' 'identity Bo <bo@example.org>'
  refuses 'identity applies to squashed commits'
}

@test "an early failure removes nothing the environment names" {
  fixture
  plan 'purge secret.txt'
  mkdir -p "$BATS_TEST_TMPDIR/precious"
  tmp="$BATS_TEST_TMPDIR/precious" restore_backup=x restore_repo=y run -1 rehearse
  [[ $output == *'has no tip'* ]]
  [[ $output != *'Restore with'* ]]
  [ -d "$BATS_TEST_TMPDIR/precious" ]
}

@test "refuses a plan the history does not bear" {
  fixture
  plan "tip $(at 1)" 'purge secret.txt'
  refuses 'HEAD is not at the tip'
  plan "tip $(at 0)" "squash $(at 1) $(at 2) feat: x"
  refuses 'older than the first'
  plan "tip $(at 0)" "squash $(at 4) $(at 2) feat: x" "squash $(at 2) $(at 1) feat: y"
  refuses 'overlaps another squash'
  plan "tip $(at 0)" "squash $(at 4) $(at 2) feat: x" "reword $(at 3) feat: y"
  refuses 'inside a squash'
  plan "tip $(at 0)" 'purge nothing'
  refuses 'no commit holds it'
  plan "tip $(at 0)" 'purge data'
  refuses 'trailing slash'
  plan "tip $(at 0)" 'purge secret.txt.bak'
  refuses 'still in the tip'
}

@test "refuses a dirty tree, an unignored plan, an earlier map" {
  fixture
  full_plan
  put a 3
  refuses 'not clean'
  git checkout -q -- a
  put .claude/history-map.tsv old
  HEAD_BEFORE=$(git rev-parse HEAD)
  run -1 rehearse
  [[ $output == *'from an earlier rewrite'* ]]
  rm .claude/history-map.tsv
  printf 'local/\n' >.gitignore
  commit 'unignore'
  full_plan
  refuses 'is not ignored by git'
}

@test "refuses tags, other branches, stashes, detached HEAD and linked worktrees" {
  fixture
  full_plan
  git tag v1
  refuses 'unsupported ref: refs/tags/v1'
  git tag -d v1
  git branch other
  refuses 'unsupported ref: refs/heads/other'
  git branch -q -D other
  put a 9
  git stash push -q
  refuses 'unsupported ref: refs/stash'
  git stash drop -q
  git worktree add -q --detach "$BATS_TEST_TMPDIR/linked"
  refuses 'linked worktree'
  git worktree remove "$BATS_TEST_TMPDIR/linked"
  git checkout -q --detach
  refuses 'HEAD is detached'
}

@test "refuses a link inside .git before any copy, hooks excepted" {
  fixture
  full_plan
  mv .git/objects "$BATS_TEST_TMPDIR/store"
  ln -s "$BATS_TEST_TMPDIR/store" .git/objects
  refuses 'is a link inside .git'
  git cat-file -e "$HEAD_BEFORE"
  rm .git/objects
  mv "$BATS_TEST_TMPDIR/store" .git/objects
  mv .git/hooks "$BATS_TEST_TMPDIR/hooks"
  ln -s "$BATS_TEST_TMPDIR/hooks" .git/hooks
  rehearsed
}

@test "refuses a merge, a declared encoding, a shallow clone and LFS content" {
  fixture
  git checkout -q -b side
  put side 1
  commit side
  git checkout -q main
  git merge -q --no-ff -m merge side
  git branch -q -D side
  plan "tip $(at 0)" 'purge secret.txt'
  refuses 'holds a merge'
  git reset -q --hard HEAD~1
  mkdir -p .git/lfs
  plan "tip $(at 0)" 'purge secret.txt'
  refuses 'Git LFS'
  rm -r .git/lfs
  git -c i18n.commitEncoding=ISO-8859-1 commit -q --allow-empty -m latin
  plan "tip $(at 0)" 'purge secret.txt'
  refuses 'declares a message encoding'
  git reset -q --hard HEAD~1
  git rev-parse HEAD~3 >.git/shallow
  plan "tip $(at 0)" 'purge secret.txt'
  refuses 'shallow'
}

@test "refuses a remote branch holding commits HEAD does not, and drops one that is behind" {
  fixture
  git init -q --bare "$BATS_TEST_TMPDIR/remote.git"
  git remote add origin "$BATS_TEST_TMPDIR/remote.git"
  put e 1
  commit ahead
  git push -q -u origin main
  git reset -q --hard HEAD~1
  plan "tip $(at 0)" 'purge secret.txt'
  refuses 'holds commits HEAD does not'
  git reset -q --hard origin/main
  git remote set-head origin main
  plan "tip $(at 0)" 'purge secret.txt'
  rehearsed
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  [ "$(git for-each-ref --format='%(refname)')" = refs/heads/main ]
  [ "$(git remote get-url origin)" = "$BATS_TEST_TMPDIR/remote.git" ]
}

theirs() {
  git clone -q "$BATS_TEST_TMPDIR/remote.git" "$BATS_TEST_TMPDIR/other"
  git -C "$BATS_TEST_TMPDIR/other" commit -q --allow-empty -m theirs
  git -C "$BATS_TEST_TMPDIR/other" push -q
}

@test "refuses a commit the remote holds and this clone never fetched" {
  fixture
  git init -q -b main --bare "$BATS_TEST_TMPDIR/remote.git"
  git remote add origin "$BATS_TEST_TMPDIR/remote.git"
  git push -q -u origin main
  full_plan
  rehearsed
  theirs
  run -1 typed proj run "$REPO" "$NEW" "$BACKUP"
  [[ $output == *'origin holds commits HEAD does not'* ]]
  untouched
  refuses 'origin holds commits HEAD does not'
}

@test "refuses a remote it cannot ask, and accepts one that lacks the branch" {
  fixture
  full_plan
  git remote add origin "$BATS_TEST_TMPDIR/nowhere.git"
  refuses 'cannot ask origin'
  git init -q --bare "$BATS_TEST_TMPDIR/nowhere.git"
  rehearsed
}

# --- what a rewrite changes ---

@test "an identity applies to the squashed commits alone, without any purge" {
  fixture
  plan "tip $(at 0)" "squash $(at 6) $(at 4) feat: start" 'identity Bo Li <bo@example.org>'
  date=$(git log -1 --date=raw --format='%ad|%cd' "$(at 4)")
  rehearsed
  [[ $output != *'purged blobs'* ]]
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  mapfile -t new < <(git rev-list --reverse HEAD)
  [ "$(git log -1 --format='%an <%ae>|%cn <%ce>' "${new[0]}")" = 'Bo Li <bo@example.org>|Bo Li <bo@example.org>' ]
  [ "$(git log -1 --date=raw --format='%ad|%cd' "${new[0]}")" = "$date" ]
  [ "$(git log -1 --format=%an "${new[1]}")" = ann ]
}

sign_head() {
  local signed
  signed=$(git cat-file commit HEAD |
    awk '!done && /^$/ { print "gpgsig -----BEGIN PGP SIGNATURE-----\n \n fake\n -----END PGP SIGNATURE-----"; done = 1 } { print }' |
    git hash-object -t commit -w --stdin)
  git update-ref refs/heads/main "$signed"
}

@test "a signature is dropped from a recreated commit only, and counted" {
  printf '.claude/\n' >.gitignore
  put a 1
  commit early
  sign_head
  early=$(git rev-parse HEAD)
  put a 2
  commit middle
  put a 3
  commit late
  sign_head
  plan "tip $(at 0)" "reword $(at 1) feat: middle"
  rehearsed
  [[ $output == *'signatures dropped: 1'* ]]
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  [ "$(at 2)" = "$early" ]
  run ! grep -q '^gpgsig' <(git cat-file commit HEAD)
}

tag_head() {
  local tagged
  tagged=$(git cat-file commit HEAD |
    awk '!done && /^$/ { print "change-id zzzzkkkkllll"; done = 1 } { print }' |
    git hash-object -t commit -w --stdin)
  git update-ref refs/heads/main "$tagged"
}

@test "a header other than the identities is dropped from a recreated commit only, and counted" {
  printf '.claude/\n' >.gitignore
  put a 1
  commit early
  tag_head
  early=$(git rev-parse HEAD)
  put a 2
  commit middle
  put a 3
  commit late
  tag_head
  plan "tip $(at 0)" "reword $(at 1) feat: middle"
  rehearsed
  [[ $output == *'recreated commits holding other headers (not kept): 1'* ]]
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  [ "$(at 2)" = "$early" ]
  run ! grep -q '^change-id' <(git cat-file commit HEAD)
}

@test "a message with no final newline keeps its bytes" {
  fixture
  odd=$(printf 'tree %s\nparent %s\nauthor ann <ann@example.org> 1700009000 +0000\ncommitter ann <ann@example.org> 1700009000 +0000\n\nno newline  ' \
    "$(git rev-parse 'HEAD^{tree}')" "$(git rev-parse HEAD)" | git hash-object -t commit -w --stdin)
  git update-ref refs/heads/main "$odd"
  plan "tip $(at 0)" "reword $(at 5) feat: second"
  before=$(git cat-file commit HEAD | sed '1,/^$/d' | od -c)
  rehearsed
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  [ "$(git cat-file commit HEAD | sed '1,/^$/d' | od -c)" = "$before" ]
}

@test "purges paths with spaces, accents, quotes and regex characters exactly" {
  printf '.claude/\n' >.gitignore
  put 'sp é/a+b (1).txt' gone
  put 'sp é/a+b (1).txt2' kept
  put 'quo"te' gone2
  put 'back\slash[1]' gone3
  commit all
  rm 'sp é/a+b (1).txt' 'quo"te' 'back\slash[1]'
  commit removed
  put z 1
  commit last
  plan "tip $(at 0)" 'purge sp é/a+b (1).txt' 'purge quo"te' 'purge back\slash[1]'
  rehearsed
  run -0 typed proj run "$REPO" "$NEW" "$BACKUP"
  [ "$(git -c core.quotePath=false log --all --format= --name-only | sort -u | sed '/^$/d')" = $'.gitignore\nsp é/a+b (1).txt2\nz' ]
}

@test "names the purged content that survives under a kept path" {
  printf '.claude/\n' >.gitignore
  put secret.txt same
  put copy.txt same
  put other.txt unique
  commit all
  git rm -q secret.txt other.txt
  commit removed
  plan "tip $(at 0)" 'purge secret.txt' 'purge other.txt'
  rehearsed
  [[ $output == *'purged blobs gone: 1'* ]]
  [[ $output == *'SURVIVES'*'copy.txt'* ]]
}
