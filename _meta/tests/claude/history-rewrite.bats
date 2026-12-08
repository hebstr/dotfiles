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
  printf '#!/bin/sh\n[ "$PWD" = "%s" ] && exit 9\nexec "%s" "$@"\n' "$REPO" "$real" >"$BATS_TEST_TMPDIR/stub/filter-repo-rs"
  chmod +x "$BATS_TEST_TMPDIR/stub/filter-repo-rs"
  PATH="$BATS_TEST_TMPDIR/stub:$PATH" run ! typed proj run "$REPO" "$NEW" "$BACKUP"
  [[ $output == *'stopped after the backup'* ]]
  restore=$(sed -n '/Restore with:/{n;p;}' <<<"$output" | tr -d '\r')
  eval "$restore"
  [ "$(git rev-parse HEAD)" = "$HEAD_BEFORE" ]
  [ -z "$(git status --porcelain)" ]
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
