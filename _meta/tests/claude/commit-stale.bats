#!/usr/bin/env bats

SCRIPT="$BATS_TEST_DIRNAME/../../../claude/.claude/hooks/commit-stale.sh"

setup() {
  mapfile -t git_env < <(git rev-parse --local-env-vars)
  unset "${git_env[@]}"
  WORK=$(realpath "$(mktemp -d)")
  STUB_DIR="$WORK/.stubs"
  RUNTIME="$WORK/runtime"
  PROJECT="$WORK/proj"
  FAKE_HOME="$WORK/home"
  export WORK STUB_DIR RUNTIME PROJECT FAKE_HOME
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

  mkdir -p "$STUB_DIR" "$RUNTIME" "$PROJECT/.claude" "$FAKE_HOME/.claude/memory"
  git init -q "$WORK"
  printf '%s\n' .stubs/ runtime/ >>"$WORK/.git/info/exclude"
  for cmd in realpath git stat rm sha256sum readlink; do
    ln -sf "$(command -v "$cmd")" "$STUB_DIR/$cmd"
  done
}

teardown() {
  chmod -R u+rw "$WORK" 2>/dev/null
  rm -rf "$WORK"
}

run_stale() {
  local session=${1:-s1} root=${2:-$PROJECT}
  run env -u CLAUDE_PROJECT_DIR PATH="$STUB_DIR" XDG_RUNTIME_DIR="$RUNTIME" HOME="$FAKE_HOME" \
    /bin/bash "$SCRIPT" "$session" "$root"
}

run_only() {
  # shellcheck disable=SC2016
  run env -u CLAUDE_PROJECT_DIR PATH="$STUB_DIR" XDG_RUNTIME_DIR="$RUNTIME" HOME="$FAKE_HOME" \
    /bin/bash -c 'printf "%s\0" "${@:3}" | /bin/bash "$1" --only s1 "$2"' _ "$SCRIPT" "$PROJECT" "$@"
}

write_at() {
  printf '%s\t%s\n' "$1" "$2" >>"$RUNTIME/claude-code-writes-s1.log"
}

peer_write() {
  printf '100\t%s\n' "$1" >>"$RUNTIME/claude-code-writes-s2.log"
}

peer_write_at() {
  printf '%s\t%s\n' "$1" "$2" >>"$RUNTIME/claude-code-writes-s2.log"
}

stamp() {
  printf '%s\n' "$1" >"$RUNTIME/claude-code-writes-s1.stamp"
}

# The .claude exemption holds only while the repository ignores those notes,
# which is what a nested tracking repository implies. A test relying on the
# exemption declares the ignore rule the convention puts in place.
ignore_claude() {
  printf '%s\n' .claude/ >>"$WORK/.git/info/exclude"
}

ignore_agents() {
  printf '%s\n' .agents/ >>"$WORK/.git/info/exclude"
}

seal_only() {
  local value=$1
  shift
  # shellcheck disable=SC2016
  env PATH="$STUB_DIR" XDG_RUNTIME_DIR="$RUNTIME" HOME="$FAKE_HOME" \
    /bin/bash -c 'printf "%s\0" "${@:3}" | /bin/bash "$1" --seal s1 "$2"' _ "$SCRIPT" "$value" "$@"
}

seal() {
  seal_only "$@"
  stamp "$1"
}

seal_carry() {
  local value=$1
  shift
  # shellcheck disable=SC2016
  env PATH="$STUB_DIR" XDG_RUNTIME_DIR="$RUNTIME" HOME="$FAKE_HOME" \
    /bin/bash -c 'printf "%s\0" "${@:3}" | /bin/bash "$1" --seal s1 "$2" --carry' _ "$SCRIPT" "$value" "$@"
}

commit_file() {
  mkdir -p "$(dirname "$WORK/$1")"
  printf 'v1\n' >"$WORK/$1"
  git -C "$WORK" add -- "$1"
  git -C "$WORK" -c user.name=t -c user.email=t@t commit -qm init
}

@test "prints nothing and exits 0 with no journal and a clean tree" {
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "terminates on a journalled relative path whose leading component is no directory" {
  write_at 200 'a.sh'
  write_at 200 'nowhere/b.sh'
  run timeout 5 env -u CLAUDE_PROJECT_DIR PATH="$STUB_DIR" XDG_RUNTIME_DIR="$RUNTIME" HOME="$FAKE_HOME" \
    /bin/bash "$SCRIPT" s1 "$PROJECT"
  [ "$status" -ne 124 ]
}

@test "prints a modified file newer than the stamp, one path per line" {
  commit_file proj/a.sh
  commit_file proj/b.sh
  stamp "$(date +%s%N)"
  sleep 0.05
  printf 'v2\n' >"$PROJECT/a.sh"
  printf 'v2\n' >"$PROJECT/b.sh"
  run_stale
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
  [[ $output == *"$PROJECT/a.sh"* ]]
  [[ $output == *"$PROJECT/b.sh"* ]]
}

@test "prints nothing when every change predates the stamp" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  write_at 100 "$PROJECT/a.sh"
  sleep 0.05
  stamp "$(date +%s%N)"
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "prints a journaled code write newer than the stamp" {
  mkdir -p "$PROJECT/src"
  printf 'x\n' >"$PROJECT/src/a.sh"
  git -C "$WORK" add -- proj/src/a.sh
  git -C "$WORK" -c user.name=t -c user.email=t@t commit -qm init
  stamp 100
  write_at 200 "$PROJECT/src/a.sh"
  run_stale
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/src/a.sh" ]
}

@test "leaves out the project's ignored .claude directory and the memory directory" {
  ignore_claude
  stamp 100
  write_at 200 "$PROJECT/.claude/PLAN.md"
  write_at 200 "$FAKE_HOME/.claude/memory/x.md"
  printf 'x\n' >"$PROJECT/.claude/NOTE.md"
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "leaves out the repository's own ignored .claude directory when the root is a subdirectory of it" {
  ignore_claude
  stamp 100
  write_at 200 "$WORK/.claude/NOTE.md"
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "counts a .claude note the repository does not ignore, the memory directory staying out" {
  stamp 100
  write_at 200 "$PROJECT/.claude/PLAN.md"
  write_at 200 "$FAKE_HOME/.claude/memory/x.md"
  run_stale
  [ "$status" -eq 0 ]
  [ "$output" = "changed	$PROJECT/.claude/PLAN.md" ]
}

@test "leaves out the project's ignored .agents note folders and the memory directory" {
  ignore_agents
  mkdir -p "$PROJECT/.agents/design"
  stamp 100
  write_at 200 "$PROJECT/.agents/plan/PLAN.md"
  write_at 200 "$FAKE_HOME/.claude/memory/x.md"
  printf 'x\n' >"$PROJECT/.agents/design/NOTE.md"
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "counts a .agents note the repository does not ignore, the memory directory staying out" {
  stamp 100
  write_at 200 "$PROJECT/.agents/plan/PLAN.md"
  write_at 200 "$FAKE_HOME/.claude/memory/x.md"
  run_stale
  [ "$status" -eq 0 ]
  [ "$output" = "changed	$PROJECT/.agents/plan/PLAN.md" ]
}

@test "--only leaves out an ignored .agents note, the gate's sole filter in that mode" {
  ignore_agents
  mkdir -p "$PROJECT/.agents/plan"
  stamp 100
  printf 'x\n' >"$PROJECT/.agents/plan/PLAN-X.md"
  run_only "$PROJECT/.agents/plan/PLAN-X.md"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "--only keeps an ignored .agents path outside the four note folders" {
  ignore_agents
  mkdir -p "$PROJECT/.agents/skills"
  stamp 100
  printf 'x\n' >"$PROJECT/.agents/skills/SKILL.md"
  run_only "$PROJECT/.agents/skills/SKILL.md"
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/.agents/skills/SKILL.md" ]
}

@test "leaves out a journalled path git ignores" {
  stamp 100
  write_at 200 "$RUNTIME/scratch.log"
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "reads a staged rename as two paths rather than one garbled one" {
  commit_file proj/a.sh
  git -C "$WORK" mv proj/a.sh proj/b.sh
  run_stale
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
  [[ $output == *"$PROJECT/a.sh"* ]]
  [[ $output == *"$PROJECT/b.sh"* ]]
}

@test "checks the files of a .claude commit when .claude itself is the root" {
  stamp 100
  write_at 200 "$PROJECT/.claude/PLAN.md"
  run_stale s1 "$PROJECT/.claude"
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/.claude/PLAN.md" ]
}

@test "treats a malformed stamp as absent and exits non-zero" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  stamp 'not-a-number'
  run_stale
  [ "$status" -ne 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "treats an unreadable stamp as absent and exits non-zero" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  stamp "$(date +%s%N)"
  chmod 000 "$RUNTIME/claude-code-writes-s1.stamp"
  run_stale
  [ "$status" -ne 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "exits non-zero on an unreadable journal" {
  write_at 200 "$PROJECT/a.sh"
  chmod 000 "$RUNTIME/claude-code-writes-s1.log"
  run_stale
  [ "$status" -ne 0 ]
}

@test "--only exits non-zero on an unreadable journal" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  write_at 100 "$PROJECT/a.sh"
  seal 200 "$PROJECT/b.sh"
  chmod 000 "$RUNTIME/claude-code-writes-s1.log"
  run_only "$PROJECT/a.sh"
  [ "$status" -ne 0 ]
}

@test "--only exits non-zero when another session's journal is unreadable" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  seal "$(date +%s%N)"
  peer_write "$PROJECT/a.sh"
  chmod 000 "$RUNTIME/claude-code-writes-s2.log"
  run_only "$PROJECT/a.sh"
  [ "$status" -ne 0 ]
}

@test "exits non-zero and keeps the journal paths when git status fails" {
  mkdir -p "$PROJECT/src"
  printf 'x\n' >"$PROJECT/src/a.sh"
  git -C "$WORK" add -- proj/src/a.sh
  git -C "$WORK" -c user.name=t -c user.email=t@t commit -qm init
  write_at 200 "$PROJECT/src/a.sh"
  real_git=$(command -v git)
  rm "$STUB_DIR/git"
  # shellcheck disable=SC2016
  printf '#!/bin/bash\nfor a in "$@"; do [[ $a == status ]] && exit 128; done\nexec %q "$@"\n' "$real_git" >"$STUB_DIR/git"
  chmod +x "$STUB_DIR/git"
  run_stale
  [ "$status" -ne 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/src/a.sh" ]
}

@test "--seal writes the stamp value as the snapshot header, then one digest per path" {
  commit_file proj/a.sh
  seal 123 "$PROJECT/a.sh"
  mapfile -t snapshot <"$RUNTIME/claude-code-writes-s1.123.seen"
  [ "${snapshot[0]}" = 123 ]
  [ "${#snapshot[@]}" -eq 2 ]
  [[ ${snapshot[1]} == f:*$'\t'"$PROJECT/a.sh" ]]
}

@test "passes a rewrite that keeps the sealed content although its ctime moved" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  seal "$(date +%s%N)" "$PROJECT/a.sh"
  sleep 0.05
  printf 'v2\n' >"$PROJECT/a.sh"
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "prints a file whose content differs from the sealed snapshot" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  seal "$(date +%s%N)" "$PROJECT/a.sh"
  printf 'v3\n' >"$PROJECT/a.sh"
  run_stale
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "prints a file the snapshot does not hold, even when its ctime predates the stamp" {
  printf 'x\n' >"$PROJECT/new.sh"
  peer_write "$PROJECT/new.sh"
  sleep 0.05
  seal "$(date +%s%N)"
  run_stale
  [ "$status" -eq 0 ]
  [ "$output" = "unsealed"$'\t'"$PROJECT/new.sh" ]
}

@test "counts a change of the executable bit" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  seal "$(date +%s%N)" "$PROJECT/a.sh"
  chmod +x "$PROJECT/a.sh"
  run_stale
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "passes a journaled write that restored the sealed content" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  value=$(date +%s%N)
  seal "$value" "$PROJECT/a.sh"
  write_at "$((value + 1000))" "$PROJECT/a.sh"
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "falls back to ctime when the snapshot belongs to another stamp" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  seal 100 "$PROJECT/a.sh"
  stamp "$(date +%s%N)"
  sleep 0.05
  printf 'v2\n' >"$PROJECT/a.sh"
  run_stale
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "keeps comparing content against the stamp's snapshot after a seal whose stamp was never written" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  value=$(date +%s%N)
  seal "$value" "$PROJECT/a.sh"
  seal_only "$((value + 1000))" "$PROJECT/a.sh"
  sleep 0.05
  printf 'v2\n' >"$PROJECT/a.sh"
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "--seal removes the snapshots of values that are neither sealed nor stamped" {
  commit_file proj/a.sh
  seal 100 "$PROJECT/a.sh"
  seal_only 200 "$PROJECT/a.sh"
  seal_only 300 "$PROJECT/a.sh"
  [ -e "$RUNTIME/claude-code-writes-s1.100.seen" ]
  [ ! -e "$RUNTIME/claude-code-writes-s1.200.seen" ]
  [ -e "$RUNTIME/claude-code-writes-s1.300.seen" ]
}

@test "--only checks the given paths alone" {
  commit_file proj/a.sh
  commit_file proj/b.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  printf 'v2\n' >"$PROJECT/b.sh"
  seal "$(date +%s%N)" "$PROJECT/a.sh" "$PROJECT/b.sh"
  printf 'v3\n' >"$PROJECT/a.sh"
  printf 'v3\n' >"$PROJECT/b.sh"
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "--only labels a path the snapshot does not hold unsealed, and every path changed without a snapshot" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  seal "$(date +%s%N)" "$PROJECT/a.sh"
  printf 'v3\n' >"$PROJECT/a.sh"
  printf 'x\n' >"$PROJECT/new.md"
  peer_write "$PROJECT/new.md"
  run_only "$PROJECT/a.sh" "$PROJECT/new.md"
  [ "$status" -eq 0 ]
  [ "$output" = "$(printf 'changed\t%s\nunsealed\t%s' "$PROJECT/a.sh" "$PROJECT/new.md")" ]
  stamp 1
  run_only "$PROJECT/a.sh" "$PROJECT/new.md"
  [ "$status" -eq 0 ]
  [ "$output" = "$(printf 'changed\t%s\nchanged\t%s' "$PROJECT/a.sh" "$PROJECT/new.md")" ]
}

@test "--only passes a dirty path no journal names, as the user's own edit" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  seal "$(date +%s%N)"
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "--only labels a dirty path another session's journal names unsealed" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  seal "$(date +%s%N)"
  peer_write "$PROJECT/a.sh"
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "unsealed"$'\t'"$PROJECT/a.sh" ]
}

@test "--only labels a path this session journaled after the seal changed" {
  commit_file proj/a.sh
  value=$(date +%s%N)
  seal "$value"
  printf 'v2\n' >"$PROJECT/a.sh"
  write_at "$((value + 1000))" "$PROJECT/a.sh"
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "--only labels a path this session wrote changed although an earlier session's journal names it" {
  commit_file proj/a.sh
  value=$(date +%s%N)
  seal "$value"
  printf 'v2\n' >"$PROJECT/a.sh"
  write_at "$((value + 1000))" "$PROJECT/a.sh"
  printf '100\t%s\n' "$PROJECT/a.sh" >>"$RUNTIME/claude-code-writes-s0.log"
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "--only labels a sealed path another session wrote after the seal unsealed" {
  commit_file proj/a.sh
  value=$(date +%s%N)
  seal "$value" "$PROJECT/a.sh"
  printf 'v2\n' >"$PROJECT/a.sh"
  peer_write_at "$((value + 1000))" "$PROJECT/a.sh"
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "unsealed"$'\t'"$PROJECT/a.sh" ]
}

@test "--only keeps a sealed path changed when the other session's entry predates the seal" {
  commit_file proj/a.sh
  value=$(date +%s%N)
  seal "$value" "$PROJECT/a.sh"
  printf 'v2\n' >"$PROJECT/a.sh"
  peer_write "$PROJECT/a.sh"
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "--only labels a path both journals name unsealed when the other session's entry postdates the seal" {
  commit_file proj/a.sh
  value=$(date +%s%N)
  seal "$value"
  printf 'v2\n' >"$PROJECT/a.sh"
  write_at "$((value + 1000))" "$PROJECT/a.sh"
  peer_write_at "$((value + 2000))" "$PROJECT/a.sh"
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "unsealed"$'\t'"$PROJECT/a.sh" ]
}

@test "--only still reports an unreadable stamp" {
  commit_file proj/a.sh
  stamp 'not-a-number'
  run_only
  [ "$status" -ne 0 ]
}

@test "prints a sealed file deleted since, and passes a path sealed absent that is still absent" {
  commit_file proj/a.sh
  commit_file proj/b.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  rm "$PROJECT/b.sh"
  seal "$(date +%s%N)" "$PROJECT/a.sh" "$PROJECT/b.sh"
  rm "$PROJECT/a.sh"
  run_stale
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "counts an absent path the snapshot does not hold when git status lists it, not when only the journal does" {
  commit_file proj/a.sh
  value=$(date +%s%N)
  seal "$value"
  rm "$PROJECT/a.sh"
  peer_write "$PROJECT/a.sh"
  write_at "$((value + 1000))" "$PROJECT/tmp.sh"
  run_stale
  [ "$status" -eq 0 ]
  [ "$output" = "unsealed"$'\t'"$PROJECT/a.sh" ]
}

@test "passes a staged git mv source that only a pre-seal peer entry names" {
  commit_file proj/a.sh
  peer_write "$PROJECT/a.sh"
  git -C "$WORK" mv proj/a.sh proj/b.sh
  seal "$(date +%s%N)" "$PROJECT/b.sh"
  run_only "$PROJECT/a.sh" "$PROJECT/b.sh"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "passes a staged git rm that only a pre-seal peer entry names" {
  commit_file proj/a.sh
  peer_write "$PROJECT/a.sh"
  seal "$(date +%s%N)"
  git -C "$WORK" rm -q proj/a.sh
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "keeps a staged deletion unsealed when the peer entry postdates the seal" {
  commit_file proj/a.sh
  value=$(date +%s%N)
  seal "$value"
  git -C "$WORK" rm -q proj/a.sh
  peer_write_at "$((value + 1000))" "$PROJECT/a.sh"
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "unsealed"$'\t'"$PROJECT/a.sh" ]
}

@test "keeps a path dropped from the index but still on disk unsealed" {
  commit_file proj/a.sh
  peer_write "$PROJECT/a.sh"
  seal "$(date +%s%N)"
  git -C "$WORK" rm -q --cached proj/a.sh
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "unsealed"$'\t'"$PROJECT/a.sh" ]
}

@test "counts a symlink whose target changed since the seal" {
  ln -s one "$PROJECT/link"
  seal "$(date +%s%N)" "$PROJECT/link"
  ln -sfn two "$PROJECT/link"
  run_stale
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/link" ]
}

@test "prints a sealed file it cannot read and exits non-zero" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  seal "$(date +%s%N)" "$PROJECT/a.sh"
  chmod 000 "$PROJECT/a.sh"
  run_stale
  [ "$status" -ne 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "--only leaves out tracking paths and prints each path once" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  printf 'x\n' >"$PROJECT/.claude/NOTE.md"
  peer_write "$PROJECT/a.sh"
  seal "$(date +%s%N)"
  run_only "$PROJECT/.claude/NOTE.md" "$PROJECT/a.sh" "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "unsealed"$'\t'"$PROJECT/a.sh" ]
}

@test "round-trips a path with spaces and glob characters through the snapshot" {
  commit_file 'proj/a b[1]*.sh'
  printf 'v2\n' >"$PROJECT/a b[1]*.sh"
  seal "$(date +%s%N)" "$PROJECT/a b[1]*.sh"
  sleep 0.05
  printf 'v2\n' >"$PROJECT/a b[1]*.sh"
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  printf 'v3\n' >"$PROJECT/a b[1]*.sh"
  run_stale
  [ "$output" = "changed"$'\t'"$PROJECT/a b[1]*.sh" ]
}

@test "counts a path holding a tab, which the seal cannot record and reports as not recorded" {
  printf 'x\n' >"$PROJECT/t"$'\t'"ab.sh"
  value=$(date +%s%N)
  run seal_only "$value" "$PROJECT/t"$'\t'"ab.sh"
  [ "$status" -eq 4 ]
  stamp "$value"
  [ "$(wc -l <"$RUNTIME/claude-code-writes-s1.$value.seen")" -eq 1 ]
  run_stale
  [ "$status" -eq 0 ]
  [ "$output" = "unsealed"$'\t'"$PROJECT/t"$'\t'"ab.sh" ]
}

@test "--seal exits 2 on a value that is not a number, writing nothing" {
  run seal_only 'not-a-number'
  [ "$status" -eq 2 ]
  shopt -s nullglob
  snapshots=("$RUNTIME"/*.seen)
  [ "${#snapshots[@]}" -eq 0 ]
}

@test "--seal exits non-zero when the snapshot cannot be written, and keeps the previous one" {
  commit_file proj/a.sh
  seal 100 "$PROJECT/a.sh"
  chmod 500 "$RUNTIME"
  run seal_only 200 "$PROJECT/a.sh"
  [ "$status" -eq 1 ]
  [ -e "$RUNTIME/claude-code-writes-s1.100.seen" ]
}

@test "--seal --carry succeeds when a resealed path is the last entry of the previous snapshot" {
  commit_file proj/a.sh
  commit_file proj/b.sh
  seal 100 "$PROJECT/a.sh" "$PROJECT/b.sh"
  run seal_carry 200 "$PROJECT/b.sh"
  [ "$status" -eq 0 ]
  run grep -c . "$RUNTIME/claude-code-writes-s1.200.seen"
  [ "$output" = "3" ]
}

@test "--seal --carry keeps one entry per path when a resealed path was carried before" {
  commit_file proj/a.sh
  commit_file proj/b.sh
  seal 100 "$PROJECT/a.sh" "$PROJECT/b.sh"
  seal_carry 200 "$PROJECT/b.sh"
  run grep -c -- "$PROJECT/b.sh" "$RUNTIME/claude-code-writes-s1.200.seen"
  [ "$output" = "1" ]
}

@test "--seal normalises a relative path, so resealing from the project root clears the file" {
  commit_file proj/a.sh
  printf 'v2\n' >"$PROJECT/a.sh"
  write_at 100 "$PROJECT/a.sh"
  value=$(date +%s%N)
  # shellcheck disable=SC2016
  (cd "$PROJECT" && env PATH="$STUB_DIR" XDG_RUNTIME_DIR="$RUNTIME" HOME="$FAKE_HOME" \
    /bin/bash -c 'printf "%s\0" a.sh | /bin/bash "$1" --seal s1 "$2" --carry' _ "$SCRIPT" "$value")
  stamp "$value"
  run_stale
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "--seal --carry keeps the previous seal of a named path whose digest fails" {
  commit_file proj/a.sh
  commit_file proj/b.sh
  seal 100 "$PROJECT/a.sh" "$PROJECT/b.sh"
  chmod 000 "$PROJECT/b.sh"
  seal_carry 200 "$PROJECT/b.sh" || true
  run grep -c . "$RUNTIME/claude-code-writes-s1.200.seen"
  [ "$output" = "3" ]
  run grep -c -- "$PROJECT/b.sh" "$RUNTIME/claude-code-writes-s1.200.seen"
  [ "$output" = "1" ]
}

@test "--seal exits non-zero when a named path was not recorded" {
  commit_file proj/a.sh
  commit_file proj/b.sh
  seal 100 "$PROJECT/a.sh" "$PROJECT/b.sh"
  chmod 000 "$PROJECT/b.sh"
  run seal_carry 200 "$PROJECT/b.sh"
  [ "$status" -eq 4 ]
}

@test "--seal keeps the previous snapshot when a named path was not recorded" {
  commit_file proj/a.sh
  seal 100 "$PROJECT/a.sh"
  chmod 000 "$PROJECT/a.sh"
  seal_carry 200 "$PROJECT/a.sh" || true
  [ -e "$RUNTIME/claude-code-writes-s1.100.seen" ]
}

@test "--seal --carry clears a sealed path that vanished, at exit 0" {
  commit_file proj/a.sh
  value=$(date +%s%N)
  seal "$value" "$PROJECT/a.sh"
  rm "$PROJECT/a.sh"
  run seal_carry "$((value + 1000))" "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  stamp "$((value + 1000))"
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "--only normalises a relative path, so a modified sealed file is still reported" {
  commit_file proj/a.sh
  seal 100 "$PROJECT/a.sh"
  printf 'v2\n' >"$PROJECT/a.sh"
  # shellcheck disable=SC2016
  run env -u CLAUDE_PROJECT_DIR PATH="$STUB_DIR" XDG_RUNTIME_DIR="$RUNTIME" HOME="$FAKE_HOME" \
    /bin/bash -c 'cd "$3" && printf "%s\0" a.sh | /bin/bash "$1" --only s1 "$2"' _ "$SCRIPT" "$PROJECT" "$PROJECT"
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "the seal keys a path named through a symlinked directory as the symlink, so the resolved path the journal names stays reported" {
  commit_file proj/a.sh
  ln -s "$PROJECT" "$WORK/link"
  printf 'v2\n' >"$PROJECT/a.sh"
  write_at 200 "$PROJECT/a.sh"
  seal 100 "$WORK/link/a.sh"
  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "changed"$'\t'"$PROJECT/a.sh" ]
}

@test "rejects a session id carrying a path separator" {
  run_stale '../s1'
  [ "$status" -eq 2 ]
  [ -z "$output" ]
}
