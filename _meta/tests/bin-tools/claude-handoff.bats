#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031,SC2016
# Tests for bin-tools/.local/bin/claude-handoff

bats_require_minimum_version 1.5.0

SCRIPT="${CLAUDE_HANDOFF:-$BATS_TEST_DIRNAME/../../../bin-tools/.local/bin/claude-handoff}"

# ─── stub factory ───────────────────────────────────────────────────────────
# The script runs with PATH=${STUBS}: a command that is not symlinked or
# stubbed there is genuinely "not found" from its point of view.

# The claude stub records every argument but the last into ${CLAUDE_ARGV}, one
# per line, and the last one (the brief) verbatim into ${CLAUDE_PROMPT}.
# STUB_EXIT sets its exit status, STUB_REWRITE names a file it overwrites the
# way a session writing a new brief does, STUB_REMOVE names a file it deletes.
_stub_claude() {
  rm -f "${STUBS}/claude"
  cat >"${STUBS}/claude" <<'EOF'
#!/usr/bin/env bash
for a in "${@:1:$#-1}"; do printf '%s\n' "$a"; done >"$CLAUDE_ARGV"
printf '%s' "${@: -1}" >"$CLAUDE_PROMPT"
[ "${STUB_REWRITE:-}" = "" ] || printf 'a new brief\n' >"$STUB_REWRITE"
[ "${STUB_REMOVE:-}" = "" ] || rm -f "$STUB_REMOVE"
exit "${STUB_EXIT:-0}"
EOF
  chmod +x "${STUBS}/claude"
}

_brief() {
  local path="$1"
  mkdir -p "$(dirname "$PROJ/$path")"
  cat >"$PROJ/$path"
}

setup() {
  STUBS="$(mktemp -d)"
  PROJ="$(mktemp -d)"
  CLAUDE_ARGV="${STUBS}/argv"
  CLAUDE_PROMPT="${STUBS}/prompt"
  export STUBS PROJ CLAUDE_ARGV CLAUDE_PROMPT
  local tool
  for tool in cat git rm sha256sum wc; do
    ln -s "$(command -v "$tool")" "${STUBS}/${tool}"
  done
  ln -s "$BASH" "${STUBS}/bash"
  _stub_claude
  cd "$PROJ" || return
}

_run() {
  run env PATH="$STUBS" CLAUDE_ARGV="$CLAUDE_ARGV" CLAUDE_PROMPT="$CLAUDE_PROMPT" \
    STUB_EXIT="${STUB_EXIT:-}" STUB_REWRITE="${STUB_REWRITE:-}" STUB_REMOVE="${STUB_REMOVE:-}" \
    "$BASH" "$SCRIPT" "$@"
}

teardown() {
  cd /
  rm -rf "$STUBS" "$PROJ"
}

# ─── the brief reaches claude ───────────────────────────────────────────────

@test "default brief: its content is the last argument, leading slash command intact" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
/audit:walkthrough ~/.claude/skills/typst --reviewer audit:skill-adversary

## State
body
EOF
  _run
  [ "$status" -eq 0 ]
  [ "$(head -n 1 "$CLAUDE_PROMPT")" = "/audit:walkthrough ~/.claude/skills/typst --reviewer audit:skill-adversary" ]
  [[ "$(<"$CLAUDE_PROMPT")" == *$'\n## State\nbody' ]]
}

@test "a brief starting with a dash reaches claude as the prompt, after --" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
- not an option
EOF
  _run
  [ "$status" -eq 0 ]
  [ "$(<"$CLAUDE_PROMPT")" = "- not an option" ]
  [ "$(tail -n 1 "$CLAUDE_ARGV")" = "--" ]
}

@test "topic: resolves HANDOFF-<TOPIC>.md, whatever the case typed" {
  _brief .agents/handoff/HANDOFF-TYPST-AUDIT.md <<'EOF'
typst brief
EOF
  _brief .agents/handoff/HANDOFF.md <<'EOF'
default brief
EOF
  _run Typst-Audit
  [ "$status" -eq 0 ]
  [ "$(<"$CLAUDE_PROMPT")" = "typst brief" ]
  [ -f "$PROJ/.agents/handoff/HANDOFF.md" ]
}

@test "legacy layout: reads .claude/HANDOFF.md when .agents has none" {
  _brief .claude/HANDOFF.md <<'EOF'
legacy brief
EOF
  _run
  [ "$status" -eq 0 ]
  [ "$(<"$CLAUDE_PROMPT")" = "legacy brief" ]
}

@test "both layouts: .agents wins and the legacy file is left alone" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
new layout
EOF
  _brief .claude/HANDOFF.md <<'EOF'
old layout
EOF
  _run
  [ "$(<"$CLAUDE_PROMPT")" = "new layout" ]
  [ -f "$PROJ/.claude/HANDOFF.md" ]
}

@test "both layouts: an empty .agents brief does not hide the legacy one" {
  mkdir -p "$PROJ/.agents/handoff"
  : >"$PROJ/.agents/handoff/HANDOFF.md"
  _brief .claude/HANDOFF.md <<'EOF'
old layout
EOF
  _run
  [ "$status" -eq 0 ]
  [ "$(<"$CLAUDE_PROMPT")" = "old layout" ]
}

@test "options after -- are passed to claude before the brief" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
brief
EOF
  _run -- --model sonnet
  [ "$status" -eq 0 ]
  [ "$(<"$CLAUDE_ARGV")" = $'--model\nsonnet\n--' ]
}

@test "run from a subdirectory of a git repository: the repository root is searched" {
  git init -q "$PROJ"
  _brief .agents/handoff/HANDOFF.md <<'EOF'
root brief
EOF
  mkdir -p "$PROJ/sub/dir"
  cd "$PROJ/sub/dir"
  _run
  [ "$status" -eq 0 ]
  [ "$(<"$CLAUDE_PROMPT")" = "root brief" ]
  [ ! -e "$PROJ/.agents/handoff/HANDOFF.md" ]
}

# ─── what happens to the consumed brief ─────────────────────────────────────

@test "clean exit, brief untouched: the brief is deleted and the deletion is announced" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
brief
EOF
  _run
  [ "$status" -eq 0 ]
  [ ! -e "$PROJ/.agents/handoff/HANDOFF.md" ]
  [[ "$output" == *"consumed brief removed"* ]]
}

@test "a topic brief is the one deleted, the default one stays" {
  _brief .agents/handoff/HANDOFF-X.md <<'EOF'
x
EOF
  _brief .agents/handoff/HANDOFF.md <<'EOF'
default
EOF
  _run x
  [ ! -e "$PROJ/.agents/handoff/HANDOFF-X.md" ]
  [ -f "$PROJ/.agents/handoff/HANDOFF.md" ]
}

@test "brief rewritten during the session: kept, with the new content" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
brief
EOF
  STUB_REWRITE="$PROJ/.agents/handoff/HANDOFF.md" _run
  [ "$status" -eq 0 ]
  [ "$(<"$PROJ/.agents/handoff/HANDOFF.md")" = "a new brief" ]
  [[ "$output" == *"rewritten during the session"* ]]
}

@test "new brief written to another file: the consumed one is still deleted" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
brief
EOF
  STUB_REWRITE="$PROJ/.agents/handoff/HANDOFF-NEXT.md" _run
  [ ! -e "$PROJ/.agents/handoff/HANDOFF.md" ]
  [ -f "$PROJ/.agents/handoff/HANDOFF-NEXT.md" ]
}

@test "claude exits non-zero: the brief is kept and the status is propagated" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
brief
EOF
  STUB_EXIT=3 _run
  [ "$status" -eq 3 ]
  [ -f "$PROJ/.agents/handoff/HANDOFF.md" ]
  [[ "$output" == *"claude exited 3"* ]]
}

@test "--keep: the brief is kept after a clean exit" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
brief
EOF
  _run --keep
  [ "$status" -eq 0 ]
  [ -f "$PROJ/.agents/handoff/HANDOFF.md" ]
}

@test "the session deleting the brief itself is not an error" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
brief
EOF
  STUB_REMOVE="$PROJ/.agents/handoff/HANDOFF.md" _run
  [ "$status" -eq 0 ]
}

# ─── failures before launch ─────────────────────────────────────────────────

@test "no brief: exits 1 and names the file looked for" {
  _run
  [ "$status" -eq 1 ]
  [[ "$output" == *"no brief for HANDOFF.md"* ]]
  [ ! -e "$CLAUDE_PROMPT" ]
}

@test "empty brief: treated as absent, the non-empty ones are listed" {
  mkdir -p "$PROJ/.agents/handoff"
  : >"$PROJ/.agents/handoff/HANDOFF.md"
  _brief .agents/handoff/HANDOFF-OTHER.md <<'EOF'
other
EOF
  _run
  [ "$status" -eq 1 ]
  [[ "$output" == *"non-empty briefs: .agents/handoff/HANDOFF-OTHER.md"* ]]
  [ ! -e "$CLAUDE_PROMPT" ]
}

@test "missing claude: exits 1 and leaves the brief in place" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
brief
EOF
  rm "${STUBS}/claude"
  _run
  [ "$status" -eq 1 ]
  [[ "$output" == *"claude CLI not found"* ]]
  [ -f "$PROJ/.agents/handoff/HANDOFF.md" ]
}

@test "oversized brief: exits 1 without launching claude" {
  mkdir -p "$PROJ/.agents/handoff"
  head -c 130000 /dev/zero | tr '\0' 'a' >"$PROJ/.agents/handoff/HANDOFF.md"
  _run
  [ "$status" -eq 1 ]
  [[ "$output" == *"above the 120000"* ]]
  [ ! -e "$CLAUDE_PROMPT" ]
  [ -f "$PROJ/.agents/handoff/HANDOFF.md" ]
}

# ─── arguments ──────────────────────────────────────────────────────────────

@test "unknown option: exit 2, nothing launched, the brief kept" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
brief
EOF
  _run --nope
  [ "$status" -eq 2 ]
  [[ "$output" == *"unknown option: --nope"* ]]
  [ ! -e "$CLAUDE_PROMPT" ]
  [ -f "$PROJ/.agents/handoff/HANDOFF.md" ]
}

@test "a second topic: exit 2" {
  _run one two
  [ "$status" -eq 2 ]
  [[ "$output" == *"one topic at most"* ]]
}

@test "a topic with a slash: exit 2, no path traversal" {
  _run ../../etc/passwd
  [ "$status" -eq 2 ]
  [[ "$output" == *"invalid topic"* ]]
}

@test "-h wins over an invalid argument and exits 0" {
  _run --nope -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage:"* ]]
}

@test "help: says the file name carries the topic in upper case" {
  _run --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"upper case"* ]]
}

@test "--list: prints the non-empty briefs relative to the root, one per line" {
  _brief .agents/handoff/HANDOFF.md <<'EOF'
a
EOF
  _brief .agents/handoff/HANDOFF-B.md <<'EOF'
b
EOF
  : >"$PROJ/.agents/handoff/HANDOFF-EMPTY.md"
  _run --list
  [ "$status" -eq 0 ]
  [ "$output" = $'.agents/handoff/HANDOFF.md\n.agents/handoff/HANDOFF-B.md' ]
  [ ! -e "$CLAUDE_PROMPT" ]
}
