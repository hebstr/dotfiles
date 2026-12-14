#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

bats_require_minimum_version 1.5.0

# Pins unslop-comments-pretool.sh: which path classes reach comment-lint.py, which
# lines of the write count as added, and the exit code and message of a block. Four
# traps drive the harness, as in prose-lint-pretool.bats:
#   1. realpath -m resolves the payload path before the skip matching, so fixtures
#      must sit at real paths.
#   2. comment-lint.py is reached through PATH, so every test runs on a PATH holding
#      the stub dir alone: removing a symlink from it is how "not installed" is
#      exercised. The stub replays $CAPTURE_DIR/spec behind the path it was handed and
#      exits with $CAPTURE_DIR/status, which is the detector's own output shape.
#   3. The hook inventories a mirror of the file under a temp root, so the stub records
#      its argument and the text it was handed. What the detector reports belongs to
#      comment-lint.bats; the tests that run the real tool only pin the hand-off.
#   4. The blocking message goes to stderr, hence --separate-stderr throughout.

SCRIPT="${UNSLOP_COMMENTS_PRETOOL_HOOK:-$BATS_TEST_DIRNAME/../../../claude/.claude/hooks/unslop-comments-pretool.sh}"
REAL_LINT="$BATS_TEST_DIRNAME/../../../bin-gate/.local/bin/comment-lint.py"

setup() {
  WORK=$(realpath "$(mktemp -d)")
  STUB_DIR="$WORK/.stubs"
  CAPTURE_DIR="$WORK/.capture"
  export WORK STUB_DIR CAPTURE_DIR

  mkdir -p "$STUB_DIR" "$CAPTURE_DIR"
  for cmd in awk bash cat dirname env jq mkdir mktemp python3 realpath rm; do
    ln -sf "$(command -v "$cmd")" "$STUB_DIR/$cmd"
  done
  stub_lint 1 '1: candidate: # why'
}

teardown() {
  rm -rf "$WORK"
}

# The spec lines are what the detector prints after the path: "<line>: candidate: <text>".
stub_lint() {
  printf '%s\n' "$1" >"$CAPTURE_DIR/status"
  shift
  printf '%s\n' "$@" >"$CAPTURE_DIR/spec"
  cat >"$STUB_DIR/comment-lint.py" <<STUB
#!/bin/bash
printf '%s\n' "\$*" >>"$CAPTURE_DIR/args"
cat "\$1" >"$CAPTURE_DIR/content"
while IFS= read -r line; do printf '%s:%s\n' "\$1" "\$line"; done <"$CAPTURE_DIR/spec"
exit "\$(cat "$CAPTURE_DIR/status")"
STUB
  chmod +x "$STUB_DIR/comment-lint.py"
}

use_real_lint() {
  command -v uv >/dev/null 2>&1 || skip "uv is not installed"
  ln -sf "$(command -v uv)" "$STUB_DIR/uv"
  ln -sf "$(realpath "$REAL_LINT")" "$STUB_DIR/comment-lint.py"
}

fixture() {
  local rel=$1 content=${2-x = 1}
  mkdir -p "$WORK/$(dirname "$rel")"
  printf '%s\n' "$content" >"$WORK/$rel"
  printf '%s' "$WORK/$rel"
}

unwritten() {
  local rel=$1
  mkdir -p "$WORK/$(dirname "$rel")"
  printf '%s' "$WORK/$rel"
}

write_payload() {
  jq -nc --arg p "$1" --arg c "$2" '{tool_input: {file_path: $p, content: $c}}'
}

edit_payload() {
  jq -nc --arg p "$1" --arg o "$2" --arg n "$3" \
    '{tool_input: {file_path: $p, old_string: $o, new_string: $n}}'
}

run_hook() {
  local payload=$1
  # shellcheck disable=SC2016 # intentional: $1/$2 expand inside the inner shell
  run --separate-stderr env PATH="$STUB_DIR" \
    /bin/bash -c 'printf "%s" "$1" | /bin/bash "$2"' _ "$payload" "$SCRIPT"
}

run_write() {
  run_hook "$(write_payload "$1" "${2-x = 1  # why}")"
}

assert_inventoried() {
  [ -s "$CAPTURE_DIR/args" ] || {
    echo "expected comment-lint.py to run; capture dir: $(ls -A "$CAPTURE_DIR" 2>/dev/null)" >&2
    return 1
  }
}

assert_not_inventoried() {
  [ ! -e "$CAPTURE_DIR/args" ] || {
    echo "expected comment-lint.py not to run; it was called with: $(cat "$CAPTURE_DIR/args")" >&2
    return 1
  }
}

assert_passed() {
  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
}

assert_blocked() {
  [ "$status" -eq 2 ]
  [[ $stderr == *"unslop-comments blocked write to $1:"* ]]
  [ "$output" = "" ]
}

# ─── payload guards ─────────────────────────────────────────────────────────

@test "no-ops on a payload carrying no file_path" {
  run_hook '{"tool_input": {}}'

  assert_passed
  assert_not_inventoried
}

@test "no-ops on a Bash payload, which carries no file_path" {
  run_hook '{"tool_name": "Bash", "tool_input": {"command": "ls"}}'

  assert_passed
  assert_not_inventoried
}

@test "no-ops when comment-lint.py is not installed" {
  rm -f "$STUB_DIR/comment-lint.py"
  f=$(unwritten "mod.py")

  run_write "$f"

  assert_passed
}

@test "no-ops when python3 is not installed" {
  rm -f "$STUB_DIR/python3"
  f=$(unwritten "mod.py")

  run_write "$f"

  assert_passed
  assert_not_inventoried
}

# ─── path classes ───────────────────────────────────────────────────────────

@test "leaves prose, data and bats files alone" {
  for rel in notes.md data.json suite.bats tsconfig.json5; do
    f=$(unwritten "$rel")

    run_write "$f"

    assert_passed || {
      printf 'non-zero exit on: %s\n' "$rel" >&2
      return 1
    }
    assert_not_inventoried || {
      printf 'leaked on: %s\n' "$rel" >&2
      return 1
    }
  done
}

@test "leaves vendored trees alone" {
  for rel in \
    app/node_modules/pkg/index.js \
    proj/rv/library/pkg/R/a.R \
    proj/.venv/lib/site.py \
    dotfiles/agents/skills/s/scripts/a.py \
    report_files/libs/bootstrap/a.js; do
    f=$(unwritten "$rel")

    run_write "$f"

    assert_passed || {
      printf 'non-zero exit on: %s\n' "$rel" >&2
      return 1
    }
    assert_not_inventoried || {
      printf 'leaked on: %s\n' "$rel" >&2
      return 1
    }
  done
}

@test "leaves an installed extension copy alone and scans a source extension" {
  mkdir -p "$WORK/site/_extensions/owner/name" "$WORK/src/_extensions/name"
  : >"$WORK/src/_extensions/name/_extension.yml"

  run_write "$WORK/site/_extensions/owner/name/a.scss"
  assert_passed
  assert_not_inventoried

  run_write "$WORK/src/_extensions/name/a.scss"
  assert_inventoried
}

@test "leaves a nested extension alone" {
  mkdir -p "$WORK/src/_extensions/name/_extensions/inner"
  : >"$WORK/src/_extensions/name/_extension.yml"

  run_write "$WORK/src/_extensions/name/_extensions/inner/a.scss"

  assert_passed
  assert_not_inventoried
}

@test "inventories code, configuration files and extensionless scripts" {
  for rel in mod.py run.sh theme.scss plot.R bin/tool ci.yaml ci.yml pyproject.toml; do
    rm -f "$CAPTURE_DIR/args"
    f=$(unwritten "$rel")

    run_write "$f"

    assert_inventoried || {
      printf 'not inventoried: %s\n' "$rel" >&2
      return 1
    }
  done
}

# ─── what blocks ────────────────────────────────────────────────────────────

@test "blocks a write whose added line carries a candidate" {
  f=$(unwritten "mod.py")

  run_write "$f"

  assert_blocked "$f"
  [[ $stderr == *"$f:1: candidate: # why"* ]]
  [[ $stderr == *"rules/code.md"* ]]
  [[ $stderr != *"$WORK/.stubs"* ]]
}

@test "reports the real path, never the mirror" {
  f=$(unwritten "mod.py")

  run_write "$f"

  [ "$status" -eq 2 ]
  mapfile -t lines <<<"$stderr"
  [ "${lines[1]}" = "$f:1: candidate: # why" ]
}

@test "hands the detector the text as it will be written, under the same extension" {
  f=$(unwritten "mod.py")

  run_write "$f" $'a = 1\nb = 2  # why'

  [ "$(cat "$CAPTURE_DIR/content")" = $'a = 1\nb = 2  # why' ]
  [[ $(cat "$CAPTURE_DIR/args") == *"$f" ]]
}

@test "lets an existing comment stand when an edit adds none" {
  f=$(fixture "mod.py" $'a = 1  # old\nb = 2')
  stub_lint 1 '1: candidate: # old'

  run_hook "$(edit_payload "$f" "b = 2" "b = 3")"

  assert_passed
  assert_inventoried
}

@test "blocks the comment an edit adds beside an existing one" {
  f=$(fixture "mod.py" $'a = 1  # old\nb = 2')
  stub_lint 1 '1: candidate: # old' '2: candidate: # new'

  run_hook "$(edit_payload "$f" "b = 2" $'b = 2  # new')"

  assert_blocked "$f"
  [[ $stderr == *"$f:2: candidate: # new"* ]]
  [[ $stderr != *"# old"* ]]
}

@test "counts a replace_all edit's added lines" {
  f=$(fixture "mod.py" $'a = 1\na = 1')
  stub_lint 1 '1: candidate: # why' '2: candidate: # why'
  payload=$(jq -nc --arg p "$f" \
    '{tool_input: {file_path: $p, old_string: "a = 1", new_string: "a = 1  # why", replace_all: true}}')

  run_hook "$payload"

  assert_blocked "$f"
  [[ $stderr == *"$f:1:"* && $stderr == *"$f:2:"* ]]
}

@test "blocks a multi-line comment when one of its lines was added" {
  f=$(fixture "mod.js" $'a();\n/* one\n   two */\nb();')
  stub_lint 1 '2-3: candidate: /* one'

  run_hook "$(edit_payload "$f" "b();" $'b();\nc();')"
  assert_passed

  stub_lint 1 '2-3: candidate: /* one'
  run_hook "$(edit_payload "$f" "   two */" "   two, edited */")"
  assert_blocked "$f"
  [[ $stderr == *"$f:2-3: candidate: /* one"* ]]
}

@test "reports only the candidates on added lines" {
  f=$(unwritten "mod.py")
  stub_lint 1 '1: candidate: # first' '3: allowed (directive): # noqa' '4: candidate: # second'

  run_write "$f" $'a = 1\nb = 2\nc = 3\nd = 4'

  assert_blocked "$f"
  [[ $stderr == *"# first"* && $stderr == *"# second"* ]]
  [[ $stderr != *"allowed"* ]]
}

# ─── what lets a write through ──────────────────────────────────────────────

@test "passes when the detector finds no candidate" {
  f=$(unwritten "mod.py")
  stub_lint 0

  run_write "$f" "x = 1"

  assert_passed
  assert_inventoried
}

@test "passes when the detector cannot analyse the file reliably" {
  f=$(unwritten "mod.sh")
  stub_lint 2 '1: candidate: # looks like one but the parse failed'

  run_write "$f"

  assert_passed
  assert_inventoried
}

@test "passes when the detector fails with a code it does not document" {
  f=$(unwritten "mod.py")
  stub_lint 127 '1: candidate: # why'

  run_write "$f"

  assert_passed
}

@test "passes when the detector exits 1 without naming a candidate" {
  f=$(unwritten "mod.py")
  stub_lint 1 'error: the grammar library could not be downloaded'

  run_write "$f"

  assert_passed
}

@test "passes an Edit on a file that does not exist" {
  f=$(unwritten "missing.py")

  run_hook "$(edit_payload "$f" "a" "b  # why")"

  assert_passed
  assert_not_inventoried
}

@test "passes an Edit whose old_string is absent, adding no line" {
  f=$(fixture "mod.py" "a = 1")

  run_hook "$(edit_payload "$f" "nowhere" "x  # why")"

  assert_passed
}

@test "leaves no mirror behind" {
  f=$(unwritten "mod.py")
  export TMPDIR="$WORK/.tmp"
  mkdir "$TMPDIR"

  run_write "$f"

  [[ "$(cat "$CAPTURE_DIR/args")" == "$TMPDIR"/* ]]
  [ -z "$(ls -A "$TMPDIR")" ]
}

# ─── the real detector ──────────────────────────────────────────────────────

@test "real detector: blocks a trailing comment in a new Python file" {
  use_real_lint
  f=$(unwritten "mod.py")

  run_write "$f" $'x = 1  # why\nprint(x)'

  assert_blocked "$f"
  [[ $stderr == *"$f:1: candidate: # why"* ]]
}

@test "real detector: lets directives, shebangs and a clean file through" {
  use_real_lint
  f=$(unwritten "tool.sh")

  run_write "$f" $'#!/usr/bin/env bash\n# shellcheck disable=SC2034\nX=1'
  assert_passed

  f=$(unwritten "mod.py")
  run_write "$f" $'import os  # noqa: F401\nx = 1'
  assert_passed
}

@test "real detector: reads an extensionless script from its shebang" {
  use_real_lint
  f=$(unwritten "bin/tool")

  run_write "$f" $'#!/usr/bin/env bash\nX=1  # why'

  assert_blocked "$f"
}

@test "real detector: blocks only the comment an edit adds" {
  use_real_lint
  f=$(fixture "mod.py" $'a = 1  # old\nb = 2')

  run_hook "$(edit_payload "$f" "b = 2" "b = 3")"
  assert_passed

  run_hook "$(edit_payload "$f" "b = 2" $'b = 2  # new')"
  assert_blocked "$f"
  [[ $stderr == *"# new"* && $stderr != *"# old"* ]]
}

@test "real detector: blocks a comment added to TOML or YAML, lets a schema directive through" {
  use_real_lint
  f=$(fixture "config.toml" $'#:schema https://example.org/s.json\n\nflavor = "quarto"')

  run_hook "$(edit_payload "$f" 'flavor = "quarto"' $'flavor = "quarto"\nkey = 1')"
  assert_passed

  run_hook "$(edit_payload "$f" 'flavor = "quarto"' $'flavor = "quarto"\n\n# why\nkey = 1')"
  assert_blocked "$f"
  [[ $stderr == *"# why"* && $stderr != *"#:schema"* ]]

  f=$(unwritten "ci.yml")
  run_write "$f" $'# yaml-language-server: $schema=https://example.org/s.json\nkey: 1'
  assert_passed

  run_write "$f" $'# yaml-language-server: $schema=https://example.org/s.json\n# why\nkey: 1'
  assert_blocked "$f"
  [[ $stderr == *"# why"* && $stderr != *"yaml-language-server"* ]]
}

@test "real detector: blocks a comment added to scss the grammar cannot read" {
  use_real_lint
  command -v node >/dev/null 2>&1 || skip "node is not installed"
  ln -sf "$(command -v node)" "$STUB_DIR/node"
  f=$(fixture "theme.scss" $'$y: red !default;\na { b: c; }')

  run_hook "$(edit_payload "$f" "a { b: c; }" "a { b: d; }")"
  assert_passed

  run_hook "$(edit_payload "$f" "a { b: c; }" $'a { b: c; } // new')"
  assert_blocked "$f"
  [[ $stderr == *"// new"* ]]
}
