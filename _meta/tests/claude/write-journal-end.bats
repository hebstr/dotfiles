#!/usr/bin/env bats

SCRIPT="$BATS_TEST_DIRNAME/../../../claude/.claude/hooks/write-journal-end.sh"
STALE="$BATS_TEST_DIRNAME/../../../claude/.claude/hooks/commit-stale.sh"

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

  mkdir -p "$STUB_DIR" "$RUNTIME" "$PROJECT" "$FAKE_HOME/.claude/memory"
  for cmd in cat jq rm realpath git stat sha256sum readlink; do
    ln -sf "$(command -v "$cmd")" "$STUB_DIR/$cmd"
  done
}

teardown() {
  chmod -R u+rwx "$WORK" 2>/dev/null
  rm -rf "$WORK"
}

run_hook() {
  # shellcheck disable=SC2016
  run env PATH="$STUB_DIR" XDG_RUNTIME_DIR="$RUNTIME" \
    /bin/bash -c 'printf "%s" "$1" | /bin/bash "$2"' _ "$1" "$SCRIPT"
}

payload() {
  jq -nc --arg s "$1" --arg r "${2:-other}" '{session_id: $s, hook_event_name: "SessionEnd", reason: $r, cwd: "/x"}'
}

state_of() {
  local prefix="$RUNTIME/claude-code-writes-$1"
  printf '100\t/x/a.sh\n' >"$prefix.log"
  printf '200\n' >"$prefix.stamp"
  printf '200\n' >"$prefix.200.seen"
  printf '150\n' >"$prefix.150.seen"
}

listing() {
  ls -A "$RUNTIME"
}

count_of() {
  local name n=0
  for name in "$RUNTIME"/claude-code-writes-"$1".*; do
    [[ -e $name ]] && n=$((n + 1))
  done
  printf '%s' "$n"
}

run_only() {
  # shellcheck disable=SC2016
  run env -u CLAUDE_PROJECT_DIR PATH="$STUB_DIR" XDG_RUNTIME_DIR="$RUNTIME" HOME="$FAKE_HOME" \
    /bin/bash -c 'printf "%s\0" "$3" | /bin/bash "$1" --only s1 "$2"' _ "$STALE" "$PROJECT" "$1"
}

@test "deletes the ending session's journal, stamp and snapshots" {
  state_of s1
  run_hook "$(payload s1)"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ -z "$(listing)" ]
}

@test "deletes the state on every reason the event carries" {
  for reason in clear resume logout prompt_input_exit other; do
    state_of s1
    run_hook "$(payload s1 "$reason")"
    [ "$status" -eq 0 ]
    [ -z "$(listing)" ]
  done
}

@test "leaves another session's journal, stamp and snapshots intact" {
  state_of s1
  state_of s2
  before=$(cat "$RUNTIME"/claude-code-writes-s2.*)
  run_hook "$(payload s1)"
  [ "$status" -eq 0 ]
  [ "$(listing)" = "$(printf '%s\n' claude-code-writes-s2.150.seen claude-code-writes-s2.200.seen claude-code-writes-s2.log claude-code-writes-s2.stamp)" ]
  [ "$(cat "$RUNTIME"/claude-code-writes-s2.*)" = "$before" ]
}

@test "leaves the state of a session whose id extends the ending one's" {
  state_of s1
  state_of s1-b
  state_of s1b
  run_hook "$(payload s1)"
  [ "$status" -eq 0 ]
  [ "$(count_of s1)" -eq 0 ]
  [ "$(count_of s1-b)" -eq 4 ]
  [ "$(count_of s1b)" -eq 4 ]
}

@test "leaves the other runtime files of the ending session" {
  state_of s1
  : >"$RUNTIME/claude-code-rules-s1"
  : >"$RUNTIME/claude-code-peers-s1"
  run_hook "$(payload s1)"
  [ "$(listing)" = "$(printf '%s\n' claude-code-peers-s1 claude-code-rules-s1)" ]
}

@test "deletes nothing for a session id outside the pattern" {
  sids=('' '*' 's1*' '../s1' 's1.150' 's 1')
  mkdir "$RUNTIME/claude-code-writes-.."
  state_of s1
  for sid in "${sids[@]}"; do
    state_of "$sid"
  done
  before=$(find "$RUNTIME" -type f | sort)
  for sid in "${sids[@]}"; do
    run_hook "$(payload "$sid")"
    [ "$status" -eq 0 ]
    [ "$(find "$RUNTIME" -type f | sort)" = "$before" ]
  done
}

@test "deletes nothing for a payload with no session id" {
  state_of s1
  run_hook '{"hook_event_name":"SessionEnd","reason":"other"}'
  [ "$status" -eq 0 ]
  [ "$(count_of s1)" -eq 4 ]
}

@test "exits 0 silently on malformed JSON" {
  state_of s1
  run_hook 'not json'
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ "$(count_of s1)" -eq 4 ]
}

@test "exits 0 silently when jq is missing" {
  state_of s1
  rm -f "$STUB_DIR/jq"
  run_hook "$(payload s1)"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ "$(count_of s1)" -eq 4 ]
}

@test "exits 0 silently when the session left no state" {
  run_hook "$(payload s1)"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "exits 0 silently when the runtime directory is not writable" {
  state_of s1
  chmod 500 "$RUNTIME"
  run_hook "$(payload s1)"
  chmod 700 "$RUNTIME"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "a file an ended session wrote stops being reported unsealed" {
  git init -q "$WORK"
  printf '%s\n' .stubs/ runtime/ home/ >>"$WORK/.git/info/exclude"
  printf 'v1\n' >"$PROJECT/a.sh"
  git -C "$WORK" add -- proj/a.sh
  git -C "$WORK" -c user.name=t -c user.email=t@t commit -qm init
  printf 'v2\n' >"$PROJECT/a.sh"
  value=$(date +%s%N)
  # shellcheck disable=SC2016
  env PATH="$STUB_DIR" XDG_RUNTIME_DIR="$RUNTIME" HOME="$FAKE_HOME" \
    /bin/bash -c 'printf "" | /bin/bash "$1" --seal s1 "$2"' _ "$STALE" "$value"
  printf '%s\n' "$value" >"$RUNTIME/claude-code-writes-s1.stamp"
  printf '%s\t%s\n' "$((value + 1000))" "$PROJECT/a.sh" >"$RUNTIME/claude-code-writes-s2.log"

  run_only "$PROJECT/a.sh"
  [ "$output" = "unsealed"$'\t'"$PROJECT/a.sh" ]

  run_hook "$(payload s2)"
  [ "$status" -eq 0 ]

  run_only "$PROJECT/a.sh"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ -f "$RUNTIME/claude-code-writes-s1.stamp" ]
}
