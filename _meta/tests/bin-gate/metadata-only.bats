#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031,SC2154
# Tests for bin-gate/.local/bin/metadata-only

bats_require_minimum_version 1.5.0

SCRIPT="${BATS_TEST_DIRNAME}/../../../bin-gate/.local/bin/metadata-only"
DRIVER="${BATS_TEST_DIRNAME}/../../../git/.config/git/out-textconv.py"
LAUNCHER="${BATS_TEST_DIRNAME}/../../hooks/launch"

# Each test runs in a fresh repository under a git config of its own, which
# declares no diff driver: the script must bring its own.
setup() {
  mapfile -t git_env < <(git rev-parse --local-env-vars)
  unset "${git_env[@]}"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_CONFIG_GLOBAL="${BATS_TEST_TMPDIR}/gitconfig"
  cat >"$GIT_CONFIG_GLOBAL" <<EOF
[user]
  name = test
  email = test@example.com
[init]
  defaultBranch = main
EOF

  REPO="${BATS_TEST_TMPDIR}/repo"
  mkdir -p "$REPO"
  cd "$REPO" || return 1
  git init -q .
  printf '%s\n' '*.docx diff=out-textconv' '*.png diff=out-textconv' >.gitattributes
}

# ─── fixture factories ──────────────────────────────────────────────────────
# Every option defaults, so a test names only what it varies.

_png() {
  local path=$1 second=1 pixel=10
  shift

  while (($#)); do
    case $1 in
    --second) second=$2 ;;
    --pixel) pixel=$2 ;;
    *) return 1 ;;
    esac
    shift 2
  done

  mkdir -p "$(dirname "$path")"
  SECOND="$second" PIXEL="$pixel" python3 - "$path" <<'EOF'
import os
import struct
import sys
import zlib


def chunk(name, data):
    return (
        struct.pack(">I", len(data))
        + name
        + data
        + struct.pack(">I", zlib.crc32(name + data))
    )


second, pixel = int(os.environ["SECOND"]), int(os.environ["PIXEL"])

blob = b"\x89PNG\r\n\x1a\n"
blob += chunk(b"IHDR", struct.pack(">IIBBBBB", 1, 1, 8, 2, 0, 0, 0))
blob += chunk(b"tIME", struct.pack(">HBBBBB", 2026, 9, 12, 10, 0, second))
blob += chunk(b"IDAT", zlib.compress(b"\x00" + bytes([pixel]) * 3))
blob += chunk(b"IEND", b"")

with open(sys.argv[1], "wb") as out:
    out.write(blob)
EOF
}

_docx() {
  local path=$1 stamp=2026-09-12T16:00:00Z body="Age median"
  shift

  while (($#)); do
    case $1 in
    --stamp) stamp=$2 ;;
    --body) body=$2 ;;
    *) return 1 ;;
    esac
    shift 2
  done

  mkdir -p "$(dirname "$path")"
  STAMP="$stamp" BODY="$body" python3 - "$path" <<'EOF'
import os
import sys
import zipfile

stamp, body = os.environ["STAMP"], os.environ["BODY"]

with zipfile.ZipFile(sys.argv[1], "w") as package:
    package.writestr(
        "docProps/core.xml",
        "<cp:coreProperties>"
        f'<dcterms:modified xsi:type="dcterms:W3CDTF">{stamp}</dcterms:modified>'
        "</cp:coreProperties>",
    )
    package.writestr(
        "word/document.xml", f"<w:document><w:t>{body}</w:t></w:document>"
    )
EOF
}

_commit() {
  git add -A
  git commit -qm fixture
}

# A copy of what a consumer clones, away from this repository. The driver is the
# real one unless the test passes "none" or "broken".
_clone() {
  local root=$1 driver=${2-real}

  mkdir -p "${root}/_meta/hooks" "${root}/bin-gate/.local/bin" "${root}/git/.config/git"
  cp "$LAUNCHER" "${root}/_meta/hooks/launch"
  cp "$SCRIPT" "${root}/bin-gate/.local/bin/metadata-only"

  case $driver in
  real) cp "$DRIVER" "${root}/git/.config/git/out-textconv.py" ;;
  broken)
    printf '%s\n' '#!/bin/sh' 'exit 1' >"${root}/git/.config/git/out-textconv.py"
    chmod +x "${root}/git/.config/git/out-textconv.py"
    ;;
  none) ;;
  *) return 1 ;;
  esac
}

_staged_noise() {
  _docx out/a.docx
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z
  git add out/a.docx
}

# ─── exit 1: metadata-only rewrites are refused ─────────────────────────────

@test "docx with a new timestamp only: exit 1, file listed" {
  _docx out/a.docx
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z
  git add out/a.docx

  run -1 "$SCRIPT" out/a.docx
  [[ "$output" == *"write metadata"* ]]
  [[ "$output" == *$'\n  out/a.docx\n'* ]]
}

@test "png with a new tIME chunk only: exit 1" {
  _png out/fig.png
  _commit
  _png out/fig.png --second 59
  git add out/fig.png

  run -1 "$SCRIPT" out/fig.png
  [[ "$output" == *$'\n  out/fig.png\n'* ]]
}

@test "mixed commit: only the metadata-only file is listed" {
  _docx out/noise.docx
  _docx out/real.docx
  _commit
  _docx out/noise.docx --stamp 2027-01-01T00:00:00Z
  _docx out/real.docx --body "Age median 65"
  git add -A

  run -1 "$SCRIPT" out/noise.docx out/real.docx
  [[ "$output" == *"out/noise.docx"* ]]
  [[ "$output" != *"out/real.docx"* ]]
}

@test "glob characters in a name: only the metadata-only file is listed" {
  _docx "out/fig[1].docx"
  _docx out/fig1.docx
  _commit
  _docx "out/fig[1].docx" --stamp 2027-01-01T00:00:00Z
  _docx out/fig1.docx --body "Age median 65"
  git add -A

  run -1 "$SCRIPT" "out/fig[1].docx" out/fig1.docx
  [[ "$output" == *$'\n  out/fig[1].docx\n'* ]]
  [[ "$output" != *$'\n  out/fig1.docx\n'* ]]
}

@test "type with no out-textconv attribute: exit 1, only that file listed" {
  _docx out/a.docx
  _docx out/table.xlsx
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z
  _docx out/table.xlsx --stamp 2027-01-01T00:00:00Z
  git add -A

  run -1 "$SCRIPT" out/a.docx out/table.xlsx
  [[ "$output" == *"not routed through the out-textconv diff driver"* ]]
  [[ "$output" == *$'\n  out/table.xlsx\n'* ]]
  [[ "$output" != *"out/a.docx"* ]]
  [[ "$output" == *"and git add it"* ]]
}

@test "an out-textconv mapping counts only once staged" {
  _docx out/table.xlsx
  _commit
  _docx out/table.xlsx --stamp 2027-01-01T00:00:00Z
  git add out/table.xlsx
  echo '*.xlsx diff=out-textconv' >>.gitattributes

  run -1 "$SCRIPT" out/table.xlsx
  [[ "$output" == *"not routed through"* ]]
  git add .gitattributes
  run -1 "$SCRIPT" out/table.xlsx
  [[ "$output" == *"write metadata"* ]]
}

# ─── exit 0: real changes and untouched cases pass ──────────────────────────

@test "docx with a body change: exit 0, no output" {
  _docx out/a.docx
  _commit
  _docx out/a.docx --body "Age median 65"
  git add out/a.docx

  run -0 "$SCRIPT" out/a.docx
  [ "$output" = "" ]
}

@test "non-ASCII name with a body change: exit 0, no output" {
  _docx out/résumé.docx
  _commit
  _docx out/résumé.docx --body "Age median 65"
  git add -A

  run -0 "$SCRIPT" out/résumé.docx
  [ "$output" = "" ]
}

@test "png with a pixel change: exit 0" {
  _png out/fig.png
  _commit
  _png out/fig.png --second 59 --pixel 200
  git add out/fig.png

  run -0 "$SCRIPT" out/fig.png
}

@test "added file: exit 0, even when identical to a tracked one" {
  _docx out/a.docx
  _commit
  cp out/a.docx out/2027-01-01_report.docx
  git add out/2027-01-01_report.docx

  run -0 "$SCRIPT" out/2027-01-01_report.docx
}

@test "added file of a type with no out-textconv attribute: exit 0, no output" {
  _docx out/a.docx
  _commit
  _docx out/new.xlsx
  git add out/new.xlsx

  run -0 "$SCRIPT" out/new.xlsx
  [ "$output" = "" ]
}

@test "metadata-only rewrite left unstaged: exit 0" {
  _docx out/a.docx
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z

  run -0 "$SCRIPT" out/a.docx
}

@test "staged metadata-only file not passed as argument: exit 0" {
  _docx out/a.docx
  _docx out/b.docx
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z
  _docx out/b.docx --body "Age median 65"
  git add -A

  run -0 "$SCRIPT" out/b.docx
}

# ─── failure message ────────────────────────────────────────────────────────

@test "failure message: one counted header, the list, the restore command last" {
  _docx out/a.docx
  _docx "out dir/b c.docx"
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z
  _docx "out dir/b c.docx" --stamp 2027-01-01T00:00:00Z
  git add -A
  mkdir "${BATS_TEST_TMPDIR}/onpath"
  ln -s "$(readlink -f "$SCRIPT")" "${BATS_TEST_TMPDIR}/onpath/metadata-only"

  PATH="${BATS_TEST_TMPDIR}/onpath:${PATH}" run -1 "$SCRIPT" out/a.docx "out dir/b c.docx"
  [ "$output" = "2 staged outputs changed only in write metadata (timestamps, IDs), not in content:

  out dir/b c.docx
  out/a.docx

To drop these rewrites (a file re-rendered since staging is only unstaged):

  metadata-only --restore" ]
}

@test "failure message: another copy on the PATH, the restore command runs the script that refused" {
  _clone "${BATS_TEST_TMPDIR}/hook clone"
  _staged_noise
  mkdir "${BATS_TEST_TMPDIR}/other"
  printf '%s\n' '#!/bin/sh' 'echo other copy' >"${BATS_TEST_TMPDIR}/other/metadata-only"
  chmod +x "${BATS_TEST_TMPDIR}/other/metadata-only"

  PATH="${BATS_TEST_TMPDIR}/other:${PATH}" run -1 "${BATS_TEST_TMPDIR}/hook clone/bin-gate/.local/bin/metadata-only" out/a.docx
  PATH="${BATS_TEST_TMPDIR}/other:${PATH}" run -0 bash -c "${lines[-1]}"
  [ "$output" = "restored  out/a.docx" ]
}

@test "failure message: singular header for one file" {
  _docx out/a.docx
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z
  git add out/a.docx

  run -1 "$SCRIPT" out/a.docx
  [[ "$output" == "1 staged output changed only in write metadata"* ]]
}

@test "failure message: the manifest runs the hook in one batch, so it prints once" {
  run -0 sed -n '/^- id: metadata-only$/,/^- id: /p' "${BATS_TEST_DIRNAME}/../../../.pre-commit-hooks.yaml"
  [[ "$output" == *$'\n  require_serial: true'* ]]
}

_install_hook() {
  printf '#!/usr/bin/env bash\nexec %q out/a.docx\n' "$SCRIPT" >.git/hooks/pre-commit
  chmod +x .git/hooks/pre-commit
}

@test "commit -a or with paths: the refusal asks for git add, then --restore works" {
  _docx out/a.docx
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z
  _install_hook

  run -1 git commit -m rewrite -- out/a.docx
  [[ "$output" == *"temporary index"*"git add the files above first"* ]]
  run -1 git commit -am rewrite
  [[ "$output" == *"temporary index"*"git add the files above first"* ]]
  [[ "$output" == *"--restore" ]]

  git add out/a.docx
  run -0 "$SCRIPT" --restore
  [ "$output" = "restored  out/a.docx" ]
  run -0 git status --porcelain -- out
  [ "$output" = "" ]
}

@test "plain git commit: the refusal does not ask for git add" {
  _staged_noise
  _install_hook

  run -1 git commit -m rewrite
  [[ "$output" == *"write metadata"* ]]
  [[ "$output" != *"git add"* ]]
}

# ─── --restore ──────────────────────────────────────────────────────────────

@test "--restore restores a path with spaces and accents from HEAD and reports it" {
  _docx "out dir/é b.docx"
  _commit
  _docx "out dir/é b.docx" --stamp 2027-01-01T00:00:00Z
  git add -A

  run -0 "$SCRIPT" --restore
  [ "$output" = "restored  out dir/é b.docx" ]
  run -0 git status --porcelain -- "out dir"
  [ "$output" = "" ]
}

@test "--restore takes glob characters literally" {
  _docx "out/fig[1].docx"
  _docx out/fig1.docx
  _commit
  _docx "out/fig[1].docx" --stamp 2027-01-01T00:00:00Z
  _docx out/fig1.docx --body "Age median 65"
  git add -A

  run -0 "$SCRIPT" --restore
  [ "$output" = "restored  out/fig[1].docx" ]
  run -0 git diff --cached --name-only
  [ "$output" = "out/fig1.docx" ]
}

@test "--restore keeps a working copy re-rendered after staging and only unstages it" {
  _docx out/a.docx
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z
  git add out/a.docx

  run -1 "$SCRIPT" out/a.docx
  _docx out/a.docx --body "Age median 65"

  run -0 "$SCRIPT" --restore
  [ "$output" = "unstaged  out/a.docx (working copy re-rendered, kept)" ]
  run -0 python3 -c "import sys, zipfile; print(zipfile.ZipFile(sys.argv[1]).read('word/document.xml').decode())" out/a.docx
  [[ "$output" == *"Age median 65"* ]]
  run -0 git diff --cached --name-only
  [ "$output" = "" ]
}

@test "--restore includes a metadata-only file staged after the message" {
  _docx out/a.docx
  _docx out/b.docx
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z
  git add out/a.docx

  run -1 "$SCRIPT" out/a.docx
  _docx out/b.docx --stamp 2027-01-01T00:00:00Z
  git add out/b.docx

  run -0 "$SCRIPT" --restore
  [ "$output" = $'restored  out/a.docx\nrestored  out/b.docx' ]
  run -0 git status --porcelain
  [ "$output" = "" ]
}

@test "--restore leaves a content change staged after the message untouched" {
  _docx out/a.docx
  _docx out/b.docx
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z
  git add out/a.docx

  run -1 "$SCRIPT" out/a.docx
  _docx out/b.docx --body "Age median 65"
  git add out/b.docx

  run -0 "$SCRIPT" --restore
  [ "$output" = "restored  out/a.docx" ]
  run -0 git diff --cached --name-only
  [ "$output" = "out/b.docx" ]
  run -0 git diff --name-only
  [ "$output" = "" ]
}

@test "--restore leaves a file not routed through out-textconv alone" {
  git config diff.blind.textconv true
  echo '*.xlsx diff=blind' >>.gitattributes
  _docx out/table.xlsx
  _commit
  _docx out/table.xlsx --body "Age median 65"
  git add out/table.xlsx

  run -0 "$SCRIPT" --restore
  [ "$output" = "no staged output changed only in write metadata" ]
  run -0 git diff --cached --name-only
  [ "$output" = "out/table.xlsx" ]
}

@test "--restore from a subdirectory restores what is staged across the repository" {
  _docx out/a.docx
  _docx root.docx
  _commit
  _docx out/a.docx --stamp 2027-01-01T00:00:00Z
  _docx root.docx --stamp 2027-01-01T00:00:00Z
  git add -A
  cd out

  run -0 "$SCRIPT" --restore
  [ "$output" = $'restored  out/a.docx\nrestored  root.docx' ]
  run -0 git status --porcelain
  [ "$output" = "" ]
}

@test "--restore with nothing staged: exit 0, says so" {
  _docx out/a.docx
  _commit

  run -0 "$SCRIPT" --restore
  [ "$output" = "no staged output changed only in write metadata" ]
}

@test "--restore with an extra argument: exit 2 with usage" {
  run -2 "$SCRIPT" --restore out/a.docx
  [ "${lines[0]}" = "metadata-only: --restore takes no file" ]
  [[ "$output" == *"Usage:"* ]]
}

# ─── help and unknown options ───────────────────────────────────────────────

@test "--help: usage with an example on stdout, nothing on stderr, exit 0" {
  run -0 --separate-stderr "$SCRIPT" --help
  [[ "$output" == *"Usage:"* ]]
  [[ "$output" == *"Example:"* ]]
  [ "$stderr" = "" ]
}

@test "-h: same as --help" {
  run -0 --separate-stderr "$SCRIPT" -h
  [[ "$output" == *"Usage:"* ]]
}

@test "--help beside --restore: help wins and nothing is restored" {
  _staged_noise

  run -0 "$SCRIPT" --restore --help
  [[ "$output" == *"Usage:"* ]]
  run -1 git diff --cached --quiet
}

@test "--help beside a file: help wins, exit 0" {
  run -0 "$SCRIPT" out/a.docx --help
  [[ "$output" == *"Usage:"* ]]
}

@test "unknown option: exit 2, named on stderr, not read as a file" {
  _staged_noise

  run -2 --separate-stderr "$SCRIPT" --restor
  [ "$output" = "" ]
  [[ "$stderr" == *"metadata-only: unknown option: --restor"* ]]
}

@test "unknown option after a file: exit 2" {
  run -2 --separate-stderr "$SCRIPT" out/a.docx --nope
  [[ "$stderr" == *"metadata-only: unknown option: --nope"* ]]
}

@test "-- ends the options: the files after it are checked" {
  _staged_noise

  run -1 "$SCRIPT" -- out/a.docx
  [[ "$output" == *$'\n  out/a.docx\n'* ]]
}

@test "-- before --help: the argument is a pathspec, not a request for help" {
  run -2 "$SCRIPT" -- --help
  [ "$output" = "metadata-only: no such file: --help" ]
}

# ─── the driver comes with the script ───────────────────────────────────────

@test "a configured out-textconv driver is not the one used" {
  git config --file "$GIT_CONFIG_GLOBAL" diff.out-textconv.textconv "${BATS_TEST_TMPDIR}/missing.py"
  _staged_noise

  run -1 "$SCRIPT" out/a.docx
  [[ "$output" == *$'\n  out/a.docx\n'* ]]
}

@test "a configured external diff does not replace the patch" {
  git config --file "$GIT_CONFIG_GLOBAL" diff.external echo
  _staged_noise

  run -1 "$SCRIPT" out/a.docx
  [[ "$output" == *"write metadata"* ]]
}

@test "called through a symlink: the driver is found beside the real script" {
  ln -s "$(readlink -f "$SCRIPT")" "${BATS_TEST_TMPDIR}/metadata-only"
  _staged_noise

  run -1 "${BATS_TEST_TMPDIR}/metadata-only" out/a.docx
  [[ "$output" == *$'\n  out/a.docx\n'* ]]
}

@test "launched from a clone, no copy on the PATH: refuses the metadata-only rewrite" {
  _clone "${BATS_TEST_TMPDIR}/hook clone"
  _staged_noise
  mkdir "${BATS_TEST_TMPDIR}/tools"
  ln -s "$(command -v uv)" "${BATS_TEST_TMPDIR}/tools/uv"

  PATH="${BATS_TEST_TMPDIR}/tools:/usr/bin:/bin" \
    run -1 "${BATS_TEST_TMPDIR}/hook clone/_meta/hooks/launch" metadata-only out/a.docx
  [[ "$output" == *$'\n  out/a.docx\n'* ]]
  [[ "$output" == *"hook\\ clone/bin-gate/.local/bin/metadata-only --restore" ]]
}

# ─── fails closed on a missing driver ───────────────────────────────────────

@test "driver missing from the clone: exit 1 with a message" {
  _clone "${BATS_TEST_TMPDIR}/clone" none
  _docx out/a.docx
  _commit
  _docx out/a.docx --body "Age median 65"
  git add out/a.docx

  run -1 "${BATS_TEST_TMPDIR}/clone/bin-gate/.local/bin/metadata-only" out/a.docx
  [[ "$output" == *"textconv driver"* ]]
}

@test "--restore with the driver missing: exit 1, nothing restored" {
  _clone "${BATS_TEST_TMPDIR}/clone" none
  _staged_noise

  run -1 "${BATS_TEST_TMPDIR}/clone/bin-gate/.local/bin/metadata-only" --restore
  [[ "$output" == *"textconv driver"* ]]
  run -0 git diff --cached --name-only
  [ "$output" = "out/a.docx" ]
}

@test "a path found neither on disk nor in the index: exit 2, named on stderr" {
  run -2 "$SCRIPT" out/missing.docx
  [ "$output" = "metadata-only: no such file: out/missing.docx" ]
  run -2 "$SCRIPT" -- /nonexistent-xyz
  [ "$output" = "metadata-only: no such file: /nonexistent-xyz" ]
}

@test "a tracked file deleted from the working tree is still a valid argument" {
  _docx out/a.docx
  _commit
  rm out/a.docx

  run -0 "$SCRIPT" out/a.docx
  [ "$output" = "" ]
}

@test "outside a git repository: exit 1 with one line, in check and restore modes" {
  cd "$BATS_TEST_TMPDIR"

  run -1 "$SCRIPT" out/a.docx
  [ "$output" = "metadata-only: not inside a git repository" ]
  run -1 "$SCRIPT"
  [ "$output" = "metadata-only: not inside a git repository" ]
  run -1 "$SCRIPT" --restore
  [ "$output" = "metadata-only: not inside a git repository" ]
}

@test "failing git diff: non-zero exit, in check and restore modes" {
  _staged_noise
  printf 'garbage' >.git/index

  run "$SCRIPT" out/a.docx
  [ "$status" -ne 0 ]
  run "$SCRIPT" --restore
  [ "$status" -ne 0 ]
  [[ "$output" != *"no staged output"* ]]
}

@test "failing driver: non-zero exit" {
  _clone "${BATS_TEST_TMPDIR}/clone" broken
  _staged_noise

  run "${BATS_TEST_TMPDIR}/clone/bin-gate/.local/bin/metadata-only" out/a.docx
  [ "$status" -ne 0 ]
  [[ "$output" != *"write metadata"* ]]
}

@test "--restore with a failing driver: non-zero exit, nothing restored" {
  _clone "${BATS_TEST_TMPDIR}/clone" broken
  _staged_noise

  run "${BATS_TEST_TMPDIR}/clone/bin-gate/.local/bin/metadata-only" --restore
  [ "$status" -ne 0 ]
  [[ "$output" != *"restored"* ]]
  run -0 git diff --cached --name-only
  [ "$output" = "out/a.docx" ]
}
