#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031
bats_require_minimum_version 1.5.0

# Pins format-on-edit.sh's routing: which command each path class invokes and with
# which flags, never what that command does to the file. Two traps drive the harness:
#   1. $PWD is load-bearing. The hook's `[[ "$REAL" == "$PWD"/* ]] || exit 0` guard
#      gates everything, so run_hook sets the working directory per test.
#   2. realpath resolves the path before matching, so fixtures must be real files at
#      real paths; the stowed-config discriminant needs a dir shaped .../dotfiles/claude/.claude/... .
# The .py arm is grouped `{ ruff check --fix; ruff format; ruff check; }`, not chained with
# `&&`, so the formatter and the validating pass both run even when the fixer exits non-zero
# on unfixable violations; one test pins that. Same three-step shape as the .scss arm.
# grep is symlinked into the stub PATH rather than stubbed: the .sql arm probes pyproject.toml
# with it, so a stub would make the config-discovery tests assert on the stub, not the arm.

SCRIPT="${FORMAT_ON_EDIT_HOOK:-$BATS_TEST_DIRNAME/../../../claude/.claude/hooks/format-on-edit.sh}"

setup() {
  WORK=$(realpath "$(mktemp -d)")
  STUB_DIR="$WORK/.stubs"
  CAPTURE_DIR="$WORK/.capture"
  export WORK STUB_DIR CAPTURE_DIR

  mkdir -p "$STUB_DIR" "$CAPTURE_DIR"
  for cmd in jq realpath tail grep; do
    ln -sf "$(command -v "$cmd")" "$STUB_DIR/$cmd"
  done
  make_stub panache
  make_stub prose-lint
  make_stub air
  make_stub jarl
  make_stub ruff
  make_stub shellharden
  make_stub shfmt
  make_stub shellcheck
  make_stub stylelint
  make_stub prettier
  make_stub sqlfluff
  make_stub typstyle
}

teardown() {
  rm -rf "$WORK"
}

make_stub() {
  local name=$1
  cat >"$STUB_DIR/$name" <<STUB
#!/bin/bash
printf '%s\n' "\$*" >>"$CAPTURE_DIR/$name"
exit 0
STUB
  chmod +x "$STUB_DIR/$name"
}

remove_stub() {
  rm -f "$STUB_DIR/$1"
}

fixture() {
  local rel=$1
  mkdir -p "$WORK/$(dirname "$rel")"
  printf '# t\n' >"$WORK/$rel"
  printf '%s' "$WORK/$rel"
}

run_hook() {
  local path=$1 cwd=${2:-$WORK} payload
  payload=$(jq -nc --arg p "$path" '{tool_input: {file_path: $p}}')
  # shellcheck disable=SC2016 # intentional: $1/$2/$3 expand inside the inner shell
  run env PATH="$STUB_DIR" \
    /bin/bash -c 'cd "$3" || exit 99; printf "%s" "$1" | /bin/bash "$2"' _ "$payload" "$SCRIPT" "$cwd"
}

run_hook_split() {
  local path=$1 payload
  payload=$(jq -nc --arg p "$path" '{tool_input: {file_path: $p}}')
  # shellcheck disable=SC2016 # intentional: $1/$2/$3 expand inside the inner shell
  run --separate-stderr env PATH="$STUB_DIR" \
    /bin/bash -c 'cd "$3" || exit 99; printf "%s" "$1" | /bin/bash "$2"' _ "$payload" "$SCRIPT" "$WORK"
}

# A stylelint whose --fix pass exits 0 and whose final pass prints a marker on
# stderr and exits with the given status: only that final status is the verdict.
stylelint_final_exits() {
  cat >"$STUB_DIR/stylelint" <<STUB
#!/bin/bash
printf '%s\n' "\$*" >>"$CAPTURE_DIR/stylelint"
[[ "\$*" == *--fix* ]] && exit 0
printf 'final-pass-output\n' >&2
exit $1
STUB
  chmod +x "$STUB_DIR/stylelint"
}

run_hook_raw() {
  local payload=$1 cwd=${2:-$WORK}
  # shellcheck disable=SC2016 # intentional: $1/$2/$3 expand inside the inner shell
  run env PATH="$STUB_DIR" \
    /bin/bash -c 'cd "$3" || exit 99; printf "%s" "$1" | /bin/bash "$2"' _ "$payload" "$SCRIPT" "$cwd"
}

assert_ran() {
  [ -s "$CAPTURE_DIR/$1" ] || {
    echo "expected $1 to run; capture dir: $(ls -A "$CAPTURE_DIR" 2>/dev/null)" >&2
    return 1
  }
}

assert_not_ran() {
  [ ! -e "$CAPTURE_DIR/$1" ] || {
    echo "expected $1 not to run; it was called with: $(cat "$CAPTURE_DIR/$1")" >&2
    return 1
  }
}

@test "skips everything when the file resolves outside PWD" {
  mkdir -p "$WORK/inside"
  f=$(fixture "outside/notes.md")

  run_hook "$f" "$WORK/inside"

  [ "$status" -eq 0 ]
  assert_not_ran panache
  assert_not_ran prose-lint
}

@test "formats and lints a plain .md" {
  f=$(fixture "notes.md")

  run_hook "$f"

  assert_ran panache
  assert_ran prose-lint
  [[ $(cat "$CAPTURE_DIR/panache") == "format --force-exclude $f" ]]
}

@test "formats and lints a plain .qmd" {
  f=$(fixture "report.qmd")

  run_hook "$f"

  assert_ran panache
  assert_ran prose-lint
  [[ $(cat "$CAPTURE_DIR/panache") == *--force-exclude* ]]
}

@test "skips both tools inside _snaps" {
  f=$(fixture "tests/testthat/_snaps/render.md")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_not_ran panache
  assert_not_ran prose-lint
}

@test "skips panache and prose-lint on a project .claude/memory file" {
  f=$(fixture "projet/.claude/memory/note.md")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_not_ran panache
  assert_not_ran prose-lint
}

@test "skips panache but lints a dotfiles .claude/memory file" {
  f=$(fixture "dotfiles/claude/.claude/memory/note.md")

  run_hook "$f"

  assert_not_ran panache
  assert_ran prose-lint
}

@test "skips panache but still calls prose-lint on PLAN.md" {
  f=$(fixture "PLAN.md")

  run_hook "$f"

  assert_not_ran panache
  assert_ran prose-lint
}

@test "skips panache but still calls prose-lint on DEFERRED.md" {
  f=$(fixture "DEFERRED.md")

  run_hook "$f"

  assert_not_ran panache
  assert_ran prose-lint
}

@test "skips panache but still calls prose-lint on any CLAUDE.md" {
  f=$(fixture "sub/CLAUDE.md")

  run_hook "$f"

  assert_not_ran panache
  assert_ran prose-lint
}

@test "skips panache but still calls prose-lint on any rules file" {
  f=$(fixture "sub/rules/quarto.md")

  run_hook "$f"

  assert_not_ran panache
  assert_ran prose-lint
}

@test "skips both tools on a -context.md note" {
  f=$(fixture "sweep-context.md")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_not_ran panache
  assert_not_ran prose-lint
}

@test "skips panache on a showboat trace under _meta/notes" {
  f=$(fixture "_meta/notes/apps/gsconnect-install.md")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_not_ran panache
  assert_ran prose-lint
}

@test "formats a .md under _meta outside the notes directory" {
  f=$(fixture "_meta/profiles/readme.md")

  run_hook "$f"

  assert_ran panache
  assert_ran prose-lint
}

@test "skips panache on a .md generated beside a .qmd" {
  fixture "vignette.qmd" >/dev/null
  f=$(fixture "vignette.md")

  run_hook "$f"

  assert_not_ran panache
  assert_ran prose-lint
}

@test "skips panache on a .md generated beside a .Rmd" {
  fixture "readme.Rmd" >/dev/null
  f=$(fixture "readme.md")

  run_hook "$f"

  assert_not_ran panache
  assert_ran prose-lint
}

@test "lints the stowed dotfiles config but leaves its layout alone" {
  f=$(fixture "dotfiles/claude/.claude/rules/shell.md")

  run_hook "$f"

  assert_not_ran panache
  assert_ran prose-lint
}

@test "exempts a project .claude tree from prose-lint" {
  f=$(fixture "projet/.claude/PLAN.md")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_not_ran panache
  assert_not_ran prose-lint
}

@test "exempts a project .claude note from panache whatever its basename" {
  f=$(fixture "projet/.claude/PLAN-LUA.md")

  run_hook "$f"

  assert_not_ran panache
  assert_not_ran prose-lint
}

@test "exempts a nested project .claude note from panache" {
  f=$(fixture "projet/pkg/.claude/notes/design.md")

  run_hook "$f"

  assert_not_ran panache
  assert_not_ran prose-lint
}

@test "exempts a .agents note of each of the four types from both tools" {
  for rel in projet/.agents/plan/PLAN-LUA.md projet/.agents/design/DESIGN-X.md \
    projet/.agents/handoff/HANDOFF.md projet/.agents/reco/RECO-X.md; do
    rm -f "$CAPTURE_DIR/panache" "$CAPTURE_DIR/prose-lint"
    f=$(fixture "$rel")

    run_hook "$f"

    assert_not_ran panache || {
      printf 'panache ran on: %s\n' "$rel" >&2
      return 1
    }
    assert_not_ran prose-lint || {
      printf 'prose-lint ran on: %s\n' "$rel" >&2
      return 1
    }
  done
}

@test "formats and lints a .agents path outside the four note folders" {
  f=$(fixture "home/.agents/skills/some-skill/SKILL.md")

  run_hook "$f"

  assert_ran panache
  assert_ran prose-lint
}

@test "formats a project note outside any .claude tree" {
  f=$(fixture "projet/docs/design.md")

  run_hook "$f"

  assert_ran panache
  assert_ran prose-lint
}

@test "still runs prose-lint when panache is not installed" {
  remove_stub panache
  f=$(fixture "notes.md")

  run_hook "$f"

  assert_not_ran panache
  assert_ran prose-lint
}

@test "formats and lints an uppercase .R with the air/jarl arm" {
  f=$(fixture "script.R")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran air
  assert_ran jarl
  assert_not_ran panache
  assert_not_ran prose-lint
}

@test "formats and lints a lowercase .r with the air/jarl arm" {
  f=$(fixture "script.r")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran air
  assert_ran jarl
}

@test "formats and lints a .py with the ruff arm in order" {
  f=$(fixture "mod.py")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran ruff
  [[ $(sed -n 1p "$CAPTURE_DIR/ruff") == "check --fix $f" ]]
  [[ $(sed -n 2p "$CAPTURE_DIR/ruff") == "format $f" ]]
  [[ $(sed -n 3p "$CAPTURE_DIR/ruff") == "check $f" ]]
  assert_not_ran air
}

@test "formats and lints a .ipynb with the ruff arm" {
  f=$(fixture "nb.ipynb")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran ruff
}

# rules/python.md's paths: front matter matches **/*.pyi, so editing a stub loads the
# Python rules; the hook has to cover the same extension or the gate they describe never
# runs on it. All three ruff steps accept a .pyi.
@test "formats and lints a .pyi stub with the ruff arm" {
  f=$(fixture "types.pyi")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran ruff
  [[ $(sed -n 1p "$CAPTURE_DIR/ruff") == "check --fix $f" ]]
  [[ $(sed -n 3p "$CAPTURE_DIR/ruff") == "check $f" ]]
}

@test "still formats and validates a .py when ruff check exits non-zero on unfixable violations" {
  cat >"$STUB_DIR/ruff" <<STUB
#!/bin/bash
printf '%s\n' "\$*" >>"$CAPTURE_DIR/ruff"
[ "\$1" = check ] && exit 1
exit 0
STUB
  chmod +x "$STUB_DIR/ruff"
  f=$(fixture "mod.py")

  run_hook "$f"

  assert_ran ruff
  [[ $(cat "$CAPTURE_DIR/ruff") == *"format $f"* ]]
  [ "$(wc -l <"$CAPTURE_DIR/ruff")" -eq 3 ]
}

@test "skips vendored and generated Python under .venv/, site-packages/, rv/library/ and _book/" {
  for rel in .venv/lib/python3.13/site-packages/polars/__init__.py \
    env/lib/site-packages/rich/console.pyi \
    rv/library/4.6/x86_64/noble/openxlsx2/extdata/panose/Panose.py \
    _book/notebook.ipynb; do
    f=$(fixture "$rel")
    run_hook "$f"
    [ "$status" -eq 0 ] || {
      printf 'non-zero exit on: %s\n' "$rel" >&2
      return 1
    }
    assert_not_ran ruff || {
      printf 'leaked on vendored path: %s\n' "$rel" >&2
      return 1
    }
  done
}

@test "formats and lints a .sh with the shellharden/shfmt/shellcheck arm" {
  f=$(fixture "tool.sh")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran shellharden
  assert_ran shfmt
  assert_ran shellcheck
  [[ $(cat "$CAPTURE_DIR/shfmt") == "-w -i 2 $f" ]]
}

@test "formats and lints a .bash with the shellharden/shfmt/shellcheck arm" {
  f=$(fixture "tool.bash")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran shellharden
  assert_ran shfmt
  assert_ran shellcheck
}

@test "formats and lints a .scss with the stylelint/prettier arm in order" {
  f=$(fixture "theme.scss")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran stylelint
  assert_ran prettier
  [[ $(sed -n 1p "$CAPTURE_DIR/stylelint") == *"--fix $f" ]]
  [[ $(sed -n 2p "$CAPTURE_DIR/stylelint") == *" $f" ]]
  [[ $(sed -n 2p "$CAPTURE_DIR/stylelint") != *--fix* ]]
  [[ $(sed -n 2p "$CAPTURE_DIR/stylelint") == *--allow-empty-input* ]]
  [[ $(cat "$CAPTURE_DIR/prettier") == "--write --log-level warn $f" ]]
  assert_not_ran panache
  assert_not_ran prose-lint
}

@test "passes the shared stylelint config on both passes" {
  f=$(fixture "extra.css")

  run_hook "$f"

  [ "$(grep -c -- '--config .*css-gate/stylelint.config.mjs' "$CAPTURE_DIR/stylelint")" -eq 2 ]
}

@test "formats and lints a .css with the stylelint/prettier arm" {
  f=$(fixture "site.css")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran stylelint
  assert_ran prettier
}

@test "skips generated CSS under _site/, _freeze/ and *_files/libs/" {
  for rel in _site/styles.css _freeze/theme.scss report_files/libs/bootstrap/bootstrap.min.css; do
    f=$(fixture "$rel")
    run_hook "$f"
    [ "$status" -eq 0 ] || {
      printf 'non-zero exit on: %s\n' "$rel" >&2
      return 1
    }
    for tool in stylelint prettier; do
      assert_not_ran "$tool" || {
        printf 'leaked on generated path: %s\n' "$rel" >&2
        return 1
      }
    done
  done
}

@test "still formats a .scss when stylelint --fix exits non-zero on unfixable violations" {
  cat >"$STUB_DIR/stylelint" <<STUB
#!/bin/bash
printf '%s\n' "\$*" >>"$CAPTURE_DIR/stylelint"
[[ "\$*" == *--fix* ]] && exit 2
exit 0
STUB
  chmod +x "$STUB_DIR/stylelint"
  f=$(fixture "theme.scss")

  run_hook "$f"

  assert_ran prettier
  [ "$(wc -l <"$CAPTURE_DIR/stylelint")" -eq 2 ]
}

@test "keeps stylelint findings advisory: exit 0 and a silent stderr when the final pass exits 2" {
  stylelint_final_exits 2
  f=$(fixture "theme.scss")

  run_hook_split "$f"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [[ $output == *final-pass-output* ]]
}

@test "ignores the status of the --fix pass: exit 0 and a silent stderr when only that pass fails" {
  cat >"$STUB_DIR/stylelint" <<STUB
#!/bin/bash
printf '%s\n' "\$*" >>"$CAPTURE_DIR/stylelint"
[[ "\$*" == *--fix* ]] && exit 1
exit 0
STUB
  chmod +x "$STUB_DIR/stylelint"
  f=$(fixture "theme.scss")

  run_hook_split "$f"

  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  assert_ran prettier
}

@test "reports a broken css-gate on stderr and exits 2 when the final stylelint cannot run" {
  f=$(fixture "theme.scss")
  for rc in 1 78 127; do
    rm -f "$CAPTURE_DIR"/*
    stylelint_final_exits "$rc"

    run_hook_split "$f"

    if [ "$status" -ne 2 ] || [ -n "$output" ] ||
      [[ $stderr != "css-gate cannot run: stylelint exit $rc"$'\n'*final-pass-output* ]]; then
      printf 'rc %s: status %s\nstdout:\n%s\nstderr:\n%s\n' "$rc" "$status" "$output" "$stderr" >&2
      return 1
    fi
    assert_ran prettier
  done
}

@test "fixes then lints a .sql when the project root carries a .sqlfluff" {
  printf '[sqlfluff]\ndialect = duckdb\n' >"$WORK/.sqlfluff"
  f=$(fixture "query.sql")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran sqlfluff
  [[ $(sed -n 1p "$CAPTURE_DIR/sqlfluff") == "fix $f" ]]
  [[ $(sed -n 2p "$CAPTURE_DIR/sqlfluff") == "lint $f" ]]
  assert_not_ran panache
  assert_not_ran prose-lint
}

@test "fixes then lints a .sql when pyproject.toml carries the config" {
  printf '[tool.sqlfluff]\ndialect = "postgres"\n' >"$WORK/pyproject.toml"
  f=$(fixture "query.sql")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran sqlfluff
  [ "$(wc -l <"$CAPTURE_DIR/sqlfluff")" -eq 2 ]
}

# The exit-2 skip is the point of the arm's guard: without a dialect SQLFluff refuses to
# run at all, so an unconfigured project would report a config error on every .sql edit.
@test "skips a .sql when no sqlfluff config sits at the project root" {
  f=$(fixture "query.sql")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_not_ran sqlfluff
}

@test "skips a .sql when pyproject.toml holds no sqlfluff section" {
  printf '[tool.ruff]\nline-length = 88\n' >"$WORK/pyproject.toml"
  f=$(fixture "query.sql")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_not_ran sqlfluff
}

@test "still validates a .sql when sqlfluff fix exits non-zero on unfixable violations" {
  cat >"$STUB_DIR/sqlfluff" <<STUB
#!/bin/bash
printf '%s\n' "\$*" >>"$CAPTURE_DIR/sqlfluff"
[ "\$1" = fix ] && exit 1
exit 0
STUB
  chmod +x "$STUB_DIR/sqlfluff"
  printf '[sqlfluff]\ndialect = duckdb\n' >"$WORK/.sqlfluff"
  f=$(fixture "query.sql")

  run_hook "$f"

  assert_ran sqlfluff
  [[ $(sed -n 2p "$CAPTURE_DIR/sqlfluff") == "lint $f" ]]
  [ "$(wc -l <"$CAPTURE_DIR/sqlfluff")" -eq 2 ]
}

@test "formats a .typ in place at width 100" {
  f=$(fixture "template.typ")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_ran typstyle
  [[ $(cat "$CAPTURE_DIR/typstyle") == "-l 100 -i $f" ]]
  assert_not_ran panache
  assert_not_ran prose-lint
}

@test "skips a .typ installed under _extensions/<owner>/<name>/" {
  fixture "_extensions/hebstr/hebstr-doc/_extension.yml" >/dev/null
  f=$(fixture "_extensions/hebstr/hebstr-doc/template.typ")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_not_ran typstyle
}

@test "formats a .typ in an extension source under _extensions/<name>/" {
  for manifest in _extension.yml _extension.yaml; do
    rm -f "$CAPTURE_DIR/typstyle"
    fixture "$manifest.d/_extensions/hebstr-doc/$manifest" >/dev/null
    f=$(fixture "$manifest.d/_extensions/hebstr-doc/resources/typst/page.typ")

    run_hook "$f"

    assert_ran typstyle || {
      printf 'source skipped with manifest: %s\n' "$manifest" >&2
      return 1
    }
  done
}

@test "skips a .typ installed inside an extension source's own _extensions/" {
  fixture "_extensions/hebstr-book/_extension.yml" >/dev/null
  f=$(fixture "_extensions/hebstr-book/_extensions/mcanouil/code-window/window.typ")

  run_hook "$f"

  [ "$status" -eq 0 ]
  assert_not_ran typstyle
}

@test "surfaces the warning typstyle writes to stderr on an unparsable .typ" {
  cat >"$STUB_DIR/typstyle" <<STUB
#!/bin/bash
echo "warn: Failed to parse" >&2
exit 0
STUB
  chmod +x "$STUB_DIR/typstyle"
  f=$(fixture "broken.typ")

  run_hook "$f"

  [ "$status" -eq 0 ]
  [[ "$output" == *"warn: Failed to parse"* ]]
}

@test "no-ops on a payload carrying no file_path" {
  # realpath resolves the literal "null" against PWD, so the containment guard passes:
  # what rejects the payload is the extension dispatch, not the containment check.
  run_hook_raw '{"tool_input": {}}'

  [ "$status" -eq 0 ]
  assert_not_ran panache
  assert_not_ran prose-lint
}
