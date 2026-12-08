#!/usr/bin/env bats

SCRIPT="$BATS_TEST_DIRNAME/../../../claude/.claude/hooks/sweep-stale-consolidate-locks.sh"

setup() {
  TMPHOME=$(mktemp -d)
  PROJECT="-home-user-proj"
  MEMDIR="$TMPHOME/.claude/projects/$PROJECT/memory"
  LOCK="$MEMDIR/.consolidate-lock"
  export TMPHOME PROJECT MEMDIR LOCK
  mkdir -p "$MEMDIR"
  LIVE_PID=""
  STUBS=""
}

teardown() {
  if [ -n "$LIVE_PID" ]; then
    kill "$LIVE_PID" 2>/dev/null || true
  fi
  rm -rf "$TMPHOME"
  if [ -n "$STUBS" ]; then
    rm -rf "$STUBS"
  fi
}

make_lock() {
  printf '%s' "$1" >"$LOCK"
}

spawn_live() {
  sleep 300 &
  LIVE_PID=$!
}

run_hook() {
  run env HOME="$TMPHOME" /bin/bash "$SCRIPT"
}

# The PID-reuse guard reads the holder's start through ps and the lock's mtime
# through stat; a command that always fails is the only way to reach the branch
# that keeps the lock when one of them cannot be read.
stub_failing() {
  STUBS=$(mktemp -d)
  printf '%s\n' '#!/usr/bin/env bash' 'exit 1' >"$STUBS/$1"
  chmod +x "$STUBS/$1"
}

run_hook_stubbed() {
  run env HOME="$TMPHOME" PATH="$STUBS:$PATH" /bin/bash "$SCRIPT"
}

log_contents() {
  cat "$TMPHOME/.claude/logs/dream-sweeper.log" 2>/dev/null
}

@test "with no lock, exits 0 silently, creates the log dir and logs nothing" {
  run_hook
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ -d "$TMPHOME/.claude/logs" ]
  [ ! -e "$TMPHOME/.claude/logs/dream-sweeper.log" ]
}

@test "removes a lock held by a dead PID" {
  dead_pid=$(bash -c 'echo $$')
  make_lock "$dead_pid"
  run_hook
  [ "$status" -eq 0 ]
  [ ! -e "$LOCK" ]
  [[ "$(log_contents)" == *stale* ]]
}

@test "removes a lock with empty content and logs its project and lock date" {
  make_lock ""
  touch -d '2020-01-02 03:04:05' "$LOCK"
  run_hook
  [ "$status" -eq 0 ]
  [ ! -e "$LOCK" ]
  [[ "$(log_contents)" == *" removed $PROJECT (pid=empty, stale, locked since 2020-01-02 03:04:05)" ]]
}

@test "removes a lock with non-numeric content" {
  make_lock "garbage"
  run_hook
  [ "$status" -eq 0 ]
  [ ! -e "$LOCK" ]
}

@test "keeps a lock held by a live PID that started before the lock" {
  spawn_live
  make_lock "$LIVE_PID"
  run_hook
  [ "$status" -eq 0 ]
  [ -e "$LOCK" ]
}

@test "keeps a live holder's lock when the hook runs seconds after it was taken" {
  spawn_live
  make_lock "$LIVE_PID"
  sleep 3
  run_hook
  [ "$status" -eq 0 ]
  [ -e "$LOCK" ]
}

@test "sweeps a later project after keeping a live holder's lock" {
  later_dir="$TMPHOME/.claude/projects/-z-later/memory"
  mkdir -p "$later_dir"
  : >"$later_dir/.consolidate-lock"
  spawn_live
  make_lock "$LIVE_PID"
  run_hook
  [ "$status" -eq 0 ]
  [ -e "$LOCK" ]
  [ ! -e "$later_dir/.consolidate-lock" ]
}

@test "removes a lock whose live PID is a recycled one (process started after the lock)" {
  spawn_live
  make_lock "$LIVE_PID"
  touch -d '1 hour ago' "$LOCK"
  run_hook
  [ "$status" -eq 0 ]
  [ ! -e "$LOCK" ]
  [[ "$(log_contents)" == *recycled* ]]
}

@test "keeps a live lock when its mtime cannot be read" {
  stub_failing stat
  spawn_live
  make_lock "$LIVE_PID"
  touch -d '1 hour ago' "$LOCK"
  run_hook_stubbed
  [ "$status" -eq 0 ]
  [ -e "$LOCK" ]
  [ ! -e "$TMPHOME/.claude/logs/dream-sweeper.log" ]
}

@test "keeps a live lock when the holder's start time cannot be read" {
  stub_failing ps
  spawn_live
  make_lock "$LIVE_PID"
  touch -d '2 days ago' "$LOCK"
  run_hook_stubbed
  [ "$status" -eq 0 ]
  [ -e "$LOCK" ]
  [ ! -e "$TMPHOME/.claude/logs/dream-sweeper.log" ]
}
