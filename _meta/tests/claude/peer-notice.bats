#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

# The suite runs under prek: pgrep, readlink and sleep are always stubbed, so
# that no case sees, or waits on, the run executing it. The sleep stub ends the
# fake prek runs after $PREK_ENDS_AFTER calls, which also bounds a runaway loop.

HOOKS="$BATS_TEST_DIRNAME/../../../claude/.claude/hooks"
SCRIPT="$HOOKS/peer-notice.sh"

setup() {
  WORK=$(realpath "$(mktemp -d)")
  STUB_DIR="$WORK/.stubs"
  RUNTIME="$WORK/runtime"
  LISTING="$WORK/listing.json"
  CALLS="$WORK/claude-calls"
  REPO="$WORK/repo"
  OTHER="$WORK/other"
  PREKS="$WORK/preks"
  SLEEPS="$WORK/sleeps"
  LOOKUPS="$WORK/lookups"
  PREK_ENDS_AFTER=3
  export WORK STUB_DIR RUNTIME LISTING CALLS PREKS SLEEPS LOOKUPS PREK_ENDS_AFTER
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX GIT_COMMON_DIR

  mkdir -p "$STUB_DIR" "$RUNTIME"
  for cmd in cat jq git realpath timeout shfmt mkdir; do
    ln -sf "$(command -v "$cmd")" "$STUB_DIR/$cmd"
  done
  cat >"$STUB_DIR/claude" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >>"$CALLS"
cat "$LISTING"
EOF
  cat >"$STUB_DIR/pgrep" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >>"$LOOKUPS"
[[ -s $PREKS ]] || exit 1
while read -r pid _; do printf '%s\n' "$pid"; done <"$PREKS"
EOF
  cat >"$STUB_DIR/readlink" <<'EOF'
#!/bin/bash
wanted=${!#}
while read -r pid cwd; do
  [[ $wanted == "/proc/$pid/cwd" && -n $cwd ]] && { printf '%s\n' "$cwd"; exit 0; }
done <"$PREKS"
exit 1
EOF
  cat >"$STUB_DIR/sleep" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >>"$SLEEPS"
mapfile -t calls <"$SLEEPS"
((${#calls[@]} < PREK_ENDS_AFTER)) || : >"$PREKS"
EOF
  chmod +x "$STUB_DIR"/{claude,pgrep,readlink,sleep}
  : >"$PREKS"
  : >"$SLEEPS"
  mk_repo "$REPO"
  mk_repo "$OTHER"
  listing "self self-name $REPO"
}

teardown() {
  rm -rf "$WORK"
}

mk_repo() {
  git init -q "$1"
  git -C "$1" -c user.name=t -c user.email=t@example.invalid commit -q --allow-empty -m init
}

listing() {
  local row sid name cwd
  for row in "$@"; do
    read -r sid name cwd <<<"$row"
    jq -nc --arg s "$sid" --arg n "$name" --arg c "$cwd" '{sessionId: $s, name: $n, cwd: $c, pid: 1, kind: "interactive", status: "idle"}'
  done | jq -sc . >"$LISTING"
}

journal() {
  local sid=$1 path
  shift
  for path in "$@"; do
    printf '1\t%s\n' "$path" >>"$RUNTIME/claude-code-writes-$sid.log"
  done
}

run_hook() {
  # shellcheck disable=SC2016
  run env PATH="$STUB_DIR" HOME="$WORK" XDG_RUNTIME_DIR="$RUNTIME" \
    /bin/bash -c 'printf "%s" "$1" | /bin/bash "$2"' _ "$1" "$SCRIPT"
}

file_call() {
  jq -nc --arg t "$1" --arg f "$2" --arg d "${3:-$WORK}" \
    '{session_id: "self", cwd: $d, tool_name: $t, tool_input: {file_path: $f}}'
}

bash_call() {
  jq -nc --arg c "$1" --arg d "${2:-$WORK}" \
    '{session_id: "self", cwd: $d, tool_name: "Bash", tool_input: {command: $c}}'
}

decision() {
  printf '%s' "$output" | jq -r '.hookSpecificOutput.permissionDecision // ""'
}

reason() {
  printf '%s' "$output" | jq -r '.hookSpecificOutput.permissionDecisionReason // ""'
}

denied() {
  [ "$status" -eq 0 ] && [ "$(decision)" = deny ]
}

passed() {
  [ "$status" -eq 0 ] && [ -z "$output" ]
}

forget() {
  rm -f "$RUNTIME"/claude-code-peers-*
}

prek_in() {
  local pid=100 dir
  for dir in "$@"; do
    printf '%s %s\n' "$((pid++))" "$dir"
  done >"$PREKS"
  : >"$SLEEPS"
}

slept() {
  local calls
  mapfile -t calls <"$SLEEPS"
  [ "${#calls[@]}" -eq "$1" ]
}

@test "lets a write through when the only session listed is this one" {
  journal self "$REPO/a.txt"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
}

@test "denies the first write beside a peer and says what to send" {
  listing "self self-name $REPO" "p1 peer-one $REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  r=$(reason)
  [[ $r == *"$REPO"* ]]
  [[ $r == *peer-one* ]]
  [[ $r != *self-name* ]]
  [[ $r == *ToolSearch* ]]
  [[ $r == *SendMessage* ]]
  [[ $r == *DEFERRED.md* ]]
  [[ $r == *memory* ]]
  [[ $r == *"only if"*overlap* ]]
  [[ $r == *start*end*commit* ]]
  [[ $r == *"retry"* ]]
}

@test "repeats the notice as context, which survives another hook's refusal" {
  listing "p1 peer-one $REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  [ "$(printf '%s' "$output" | jq -r '.hookSpecificOutput.additionalContext')" = "$(reason)" ]
}

@test "lets the retry and the later writes of the repository through" {
  listing "p1 peer-one $REPO"
  run_hook "$(file_call Edit "$REPO/a.txt")"
  denied
  run_hook "$(file_call Edit "$REPO/a.txt")"
  passed
  run_hook "$(file_call Write "$REPO/b.txt")"
  passed
}

@test "takes a peer whose cwd is below the repository root, not one elsewhere" {
  mkdir -p "$REPO/sub"
  listing "p1 peer-one $OTHER" "p2 peer-two $WORK"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
  listing "p3 peer-three $REPO/sub"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  [[ $(reason) == *peer-three* ]]
}

@test "takes a peer from elsewhere whose journal has an entry in the repository" {
  listing "p1 peer-one $OTHER"
  journal p1 "$OTHER/x" "$REPO/gone/deleted.txt"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  [[ $(reason) == *peer-one* ]]
}

@test "ignores the journal of a session that is no longer listed" {
  journal dead "$REPO/a.txt"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
}

@test "does not count an entry of a repository nested in the target's" {
  mk_repo "$REPO/nested"
  listing "p1 peer-one $REPO/nested"
  journal p1 "$REPO/nested/x"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
}

@test "counts a nested .claude repository with its parent, in both directions" {
  mk_repo "$REPO/.claude"
  printf 'y\n' >"$REPO/.claude/DEFERRED.md"
  listing "p1 peer-one $REPO"
  run_hook "$(file_call Edit "$REPO/.claude/PLAN.md")"
  denied
  [[ $(reason) == *peer-one* ]]
  run_hook "$(file_call Edit "$REPO/a.txt")"
  passed
  forget
  listing "p2 peer-two $OTHER"
  journal p2 "$REPO/.claude/DEFERRED.md"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  [[ $(reason) == *"in $REPO (written by it and still modified: .claude/DEFERRED.md)"* ]]
  forget
  listing "p3 peer-three $REPO/.claude"
  run_hook "$(bash_call "cd $REPO/.claude && git commit -m x")"
  denied
}

@test "keeps a .claude repository apart when its parent is no repository" {
  mk_repo "$WORK/plain/.claude"
  listing "p1 peer-one $WORK/plain"
  run_hook "$(file_call Write "$WORK/plain/.claude/PLAN.md")"
  passed
  listing "p2 peer-two $WORK/plain/.claude"
  run_hook "$(file_call Write "$WORK/plain/.claude/PLAN.md")"
  denied
}

@test "lists the peer's journaled files of the repository that are still modified" {
  printf 'x\n' >"$REPO/done.txt"
  git -C "$REPO" add done.txt
  git -C "$REPO" -c user.name=t -c user.email=t@example.invalid commit -q -m "done"
  printf 'y\n' >"$REPO/open file.txt"
  mkdir -p "$REPO/dir"
  printf 'y\n' >"$REPO/dir/new.txt"
  printf 'y\n' >"$REPO/unjournaled.txt"
  listing "p1 peer-one $REPO"
  journal p1 "$REPO/done.txt" "$REPO/open file.txt" "$REPO/open file.txt" "$REPO/dir/new.txt" "$OTHER/elsewhere.txt"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  r=$(reason)
  [[ $r == *"open file.txt"* ]]
  [[ $r == *"dir/new.txt"* ]]
  [[ $r != *done.txt* ]]
  [[ $r != *unjournaled.txt* ]]
  [[ $r != *elsewhere.txt* ]]
  [ "$(jq -rn --arg r "$r" '$r | split("open file.txt") | length')" -eq 2 ]
}

@test "denies the first commit apart from the first write" {
  listing "p1 peer-one $REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  run_hook "$(bash_call 'git commit -m x' "$REPO")"
  denied
  [[ $(reason) == *"commit starts"* ]]
  run_hook "$(bash_call 'git commit -m x' "$REPO")"
  passed
}

@test "reads the repository of a commit from cd, pushd and git -C" {
  listing "p1 peer-one $REPO"
  for c in "cd $REPO && git add a && git commit -m x" "pushd $REPO && git commit -m x" "git -C $REPO commit -m x" "cd $WORK && git -C repo -c core.editor=true commit" 'cd ~/repo && SKIP=h git commit -m x' $'git -C ~/repo commit -m "$(cat <<\'EOF\'\nfix: it\'s done\nEOF\n)"'; do
    forget
    run_hook "$(bash_call "$c" "$OTHER")"
    denied || {
      echo "missed: $c"
      return 1
    }
  done
}

@test "takes no other command for a commit, and asks for no listing" {
  listing "p1 peer-one $REPO"
  for c in 'git log --grep commit' 'git commit-graph write' 'rg -n "x; git commit" notes' 'echo git commit' 'git add commit.txt' 'git status'; do
    run_hook "$(bash_call "$c" "$REPO")"
    passed || {
      echo "matched: $c"
      return 1
    }
  done
  [ ! -e "$CALLS" ]
}

@test "does not judge a commit whose directory it cannot read" {
  listing "p1 peer-one $REPO"
  # shellcheck disable=SC2016
  for c in 'cd "$SOMEWHERE" && git commit -m x' 'git -C "$SOMEWHERE" commit -m x'; do
    run_hook "$(bash_call "$c" "$REPO")"
    passed || {
      echo "judged: $c"
      return 1
    }
  done
}

@test "lets a commit through when shfmt is absent" {
  listing "p1 peer-one $REPO"
  rm "$STUB_DIR/shfmt"
  run_hook "$(bash_call 'git commit -m x' "$REPO")"
  passed
}

@test "denies again for a new peer, naming it alone" {
  listing "p1 peer-one $REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  listing "p1 peer-one $REPO" "p2 peer-two $REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  [[ $(reason) == *peer-two* ]]
  [[ $(reason) != *peer-one* ]]
}

@test "does not notify a peer again under a new name" {
  listing "p1 peer-one $REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  listing "p1 renamed $REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
}

@test "counts each repository apart, taken from the target and not from the cwd" {
  listing "p1 peer-one $REPO" "p2 peer-two $OTHER"
  run_hook "$(file_call Write "$REPO/a.txt" "$OTHER")"
  denied
  [[ $(reason) == *peer-one* ]]
  [[ $(reason) != *peer-two* ]]
  run_hook "$(file_call Write "$OTHER/a.txt" "$OTHER")"
  denied
  [[ $(reason) == *peer-two* ]]
}

@test "denies again for the same peer in a second repository" {
  listing "p1 peer-one $REPO"
  journal p1 "$OTHER/x"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  run_hook "$(file_call Write "$OTHER/a.txt")"
  denied
  [[ $(reason) == *peer-one* ]]
}

@test "resolves a link and a directory that does not exist yet" {
  mkdir -p "$REPO/memory"
  ln -s "$REPO/memory" "$WORK/linked"
  listing "p1 peer-one $REPO"
  run_hook "$(file_call Write "$WORK/linked/m.md")"
  denied
  forget
  run_hook "$(file_call Write "$REPO/not/yet/there.txt")"
  denied
}

@test "leaves a subagent call alone without spending the notice" {
  listing "p1 peer-one $REPO"
  run_hook "$(file_call Write "$REPO/a.txt" | jq -c '. + {agent_id: "a1"}')"
  passed
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
}

@test "leaves a file outside a git tree alone, and asks for no listing" {
  listing "p1 peer-one $WORK"
  run_hook "$(file_call Write "$WORK/loose.txt")"
  passed
  run_hook "$(bash_call 'git commit -m x' "$WORK")"
  passed
  [ ! -e "$CALLS" ]
}

@test "leaves other tools alone" {
  listing "p1 peer-one $REPO"
  run_hook "$(file_call Read "$REPO/a.txt")"
  passed
}

@test "lets the call through when the listing fails, is no JSON, or claude is absent" {
  listing "p1 peer-one $REPO"
  printf 'not json\n' >"$LISTING"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
  rm "$LISTING"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
  rm "$STUB_DIR/claude"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
  [ ! -e "$RUNTIME/claude-code-peers-self" ]
}

@test "lets the call through when the marker cannot be written" {
  listing "p1 peer-one $REPO"
  mkdir "$RUNTIME/claude-code-peers-self"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
}

@test "keeps its markers across the compaction sweep" {
  listing "p1 peer-one $REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  (cd "$WORK" && printf '{"source":"compact","session_id":"self"}' |
    HOME="$WORK" XDG_RUNTIME_DIR="$RUNTIME" bash "$HOOKS/inject-project-context.sh" >/dev/null)
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
}

@test "waits for a prek run in the target's repository, then lets the write through" {
  for t in Edit Write; do
    prek_in "$REPO"
    run_hook "$(file_call "$t" "$REPO/a.txt")"
    passed
    slept 3
  done
}

@test "waits on any prek among several, wherever it sits in the repository" {
  mkdir -p "$REPO/sub"
  prek_in "$OTHER" "$REPO/sub"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
  slept 3
}

@test "joins a nested .claude repository and its parent for the wait too" {
  mk_repo "$REPO/.claude"
  prek_in "$REPO"
  run_hook "$(file_call Write "$REPO/.claude/PLAN.md")"
  slept 3
  prek_in "$REPO/.claude"
  run_hook "$(file_call Write "$REPO/a.txt")"
  slept 3
}

@test "does not wait on a prek of another repository, of none, or of an unreadable cwd" {
  prek_in "$OTHER" "$WORK" ""
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
  slept 0
}

@test "looks for no prek on a write outside a git tree" {
  prek_in "$REPO"
  run_hook "$(file_call Write "$WORK/loose.txt")"
  passed
  [ ! -e "$LOOKUPS" ]
}

@test "does not make a commit wait" {
  prek_in "$REPO"
  run_hook "$(bash_call 'git commit -m x' "$REPO")"
  passed
  slept 0
}

@test "makes a subagent wait as well" {
  prek_in "$REPO"
  run_hook "$(file_call Write "$REPO/a.txt" | jq -c '. + {agent_id: "a1"}')"
  passed
  slept 3
}

@test "waits without any session listing" {
  rm "$STUB_DIR/claude"
  prek_in "$REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
  slept 3
}

@test "gives a notice that is due without waiting, and makes the retry wait" {
  listing "p1 peer-one $REPO"
  prek_in "$REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  slept 0
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
  slept 3
}

@test "lets the write through when pgrep is absent" {
  rm "$STUB_DIR/pgrep"
  prek_in "$REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
  slept 0
}

@test "asks for the listing as JSON and for the user's prek by exact name" {
  listing "p1 peer-one $REPO"
  prek_in "$REPO"
  run_hook "$(file_call Write "$REPO/a.txt")"
  denied
  [ "$(<"$CALLS")" = "agents --json" ]
  run_hook "$(file_call Write "$REPO/a.txt")"
  passed
  [ "$(sort -u "$LOOKUPS")" = "-x -u $EUID prek" ]
}

@test "exits 0 on malformed input or an unsafe session id" {
  listing "p1 peer-one $REPO"
  run_hook "not json"
  passed
  run_hook "$(file_call Write "$REPO/a.txt" | jq -c '.session_id = "a/b"')"
  passed
}
