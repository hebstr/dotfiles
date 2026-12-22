#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

bats_require_minimum_version 1.5.0

# Pins the behaviours of the installed filter-repo-rs that rewrite.sh of the
# history skill is built on. The tool carries no pinned version, so a failure here
# after an upgrade means the script has to be re-read, not the test relaxed.
# Every repository is built under BATS_TEST_TMPDIR with a private git config.

ZERO=0000000000000000000000000000000000000000

setup() {
  command -v filter-repo-rs >/dev/null || skip 'filter-repo-rs is not installed'
  mapfile -t git_env < <(git rev-parse --local-env-vars)
  unset "${git_env[@]}"
  export HOME="$BATS_TEST_TMPDIR/home" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
  export GIT_AUTHOR_NAME=a GIT_AUTHOR_EMAIL=a@example.org
  export GIT_COMMITTER_NAME=a GIT_COMMITTER_EMAIL=a@example.org
  mkdir -p "$HOME"
  git init -q -b main "$BATS_TEST_TMPDIR/repo"
  cd "$BATS_TEST_TMPDIR/repo" || return 1
  N=0
}

commit() {
  N=$((N + 1))
  git add -A
  GIT_AUTHOR_DATE="@$((1700000000 + N)) +0000" GIT_COMMITTER_DATE="@$((1700000000 + N)) +0000" \
    git commit -q --allow-empty -m "$1"
}

put() {
  mkdir -p -- "$(dirname -- "$1")"
  printf '%s\n' "$2" >"$1"
}

purge() {
  filter-repo-rs --partial --force --invert-paths "$@" >/dev/null 2>&1
}

mapped() {
  awk -v old="$1" '$1 == old { print $2 }' .git/filter-repo/commit-map
}

tip_files() {
  git -c core.quotePath=false ls-tree -r --name-only HEAD
}

@test "the commit-map holds one line per commit, a pruned one mapped to zeros" {
  put keep k
  commit keep
  put gone s1
  commit 'only purged'
  put gone s2
  commit 'only purged again'
  put keep k2
  commit 'keep again'
  git rm -q gone
  commit 'tip removes the purged file'
  mapfile -t old < <(git rev-list --reverse HEAD)
  purge --path-regex '^gone$'
  [ "$(wc -l <.git/filter-repo/commit-map)" -eq 5 ]
  [ "$(mapped "${old[1]}")" = "$ZERO" ]
  [ "$(mapped "${old[2]}")" = "$ZERO" ]
  [ "$(mapped "${old[4]}")" = "$ZERO" ]
  [ "$(mapped "${old[3]}")" = "$(git rev-parse HEAD)" ]
}

@test "a commit the purge does not touch is listed in the commit-map under its own hash" {
  put keep k
  commit untouched
  put gone s
  put keep k2
  commit touched
  untouched=$(git rev-parse HEAD~1)
  purge --path-regex '^gone$'
  [ "$(mapped "$untouched")" = "$untouched" ]
}

@test "--path is a raw string prefix and takes the neighbours" {
  put gone x
  put gone.bak b
  put gonex/f c
  put keep k
  commit all
  put keep k2
  commit more
  purge --path gone
  [ "$(tip_files)" = keep ]
}

@test "an anchored --path-regex takes the named file or directory alone" {
  put gone x
  put gone.bak b
  put 'sp é/a+b (1).txt' d
  put 'sp é/a+b (1).txt2' e
  put 'dir/in' i
  put 'dirx/out' o
  commit all
  put 'dirx/out' o2
  commit more
  purge --path-regex '^gone$' --path-regex '^sp é/a\+b \(1\)\.txt$' --path-regex '^dir/'
  [ "$(tip_files)" = $'dirx/out\ngone.bak\nsp é/a+b (1).txt2' ]
}

@test "a commit that was already empty is kept, the purge having nothing to do with it" {
  put keep k
  put gone s
  commit first
  commit 'empty on purpose'
  empty=$(git rev-parse HEAD)
  put keep k2
  commit last
  purge --path-regex '^gone$'
  new=$(mapped "$empty")
  [ "${#new}" -eq 40 ]
  [ "$new" != "$ZERO" ]
  [ "$(git rev-list --count HEAD)" -eq 3 ]
}

@test "a root commit the purge empties is kept" {
  put gone s
  commit root
  root=$(git rev-parse HEAD)
  put keep k
  commit next
  purge --path-regex '^gone$'
  [ "$(mapped "$root")" != "$ZERO" ]
  [ "$(git rev-list --count HEAD)" -eq 2 ]
}

@test "a hash cited in a message becomes the new one, the rest of the message keeping its bytes" {
  put keep k
  put gone s
  commit first
  cited=$(git rev-parse HEAD)
  put keep k2
  commit "$(printf 'subject  \n\nsee %s   \n# not a comment' "$cited")"
  before=$(git cat-file commit HEAD | sed '1,/^$/d')
  purge --path-regex '^gone$'
  new=$(mapped "$cited")
  [ "$new" != "$cited" ]
  [ "$(git cat-file commit HEAD | sed '1,/^$/d' | od -c)" = "$(printf '%s\n' "${before//"$cited"/$new}" | od -c)" ]
}
