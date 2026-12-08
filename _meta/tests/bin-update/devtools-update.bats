#!/usr/bin/env bats

# Tests for devtools-update
# Mocks: gh, curl, sudo — no real network calls, no real installs

SCRIPT="$BATS_TEST_DIRNAME/../../../bin-update/.local/bin/devtools-update"

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

setup() {
  export TMPDIR_TEST
  TMPDIR_TEST=$(mktemp -d)
  export PATH="$TMPDIR_TEST/bin:$PATH"
  mkdir -p "$TMPDIR_TEST/bin" "$TMPDIR_TEST/prefix"
  PREFIX="$TMPDIR_TEST/prefix"

  # Mock sudo: no-op
  cat >"$TMPDIR_TEST/bin/sudo" <<'EOF'
#!/usr/bin/env bash
if [[ "$1" == "-v" ]]; then exit 0; fi
if [[ "$1" == "-n" && "$2" == "-v" ]]; then exit 0; fi
if [[ "$1" == "env" ]]; then
  shift
  while [[ "$1" == *=* ]]; do
    export "$1"
    shift
  done
fi
exec "$@"
EOF
  chmod +x "$TMPDIR_TEST/bin/sudo"

  # Default mock gh: `gh api ... --jq ...` returns version 1.2.3 (post-jq output)
  cat >"$TMPDIR_TEST/bin/gh" <<'EOF'
#!/usr/bin/env bash
if [[ "$1" == "api" ]]; then
  echo "1.2.3"
fi
EOF
  chmod +x "$TMPDIR_TEST/bin/gh"

  # Default mock curl: no-op (installer downloads are overridden per test)
  cat >"$TMPDIR_TEST/bin/curl" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
  chmod +x "$TMPDIR_TEST/bin/curl"
}

teardown() {
  rm -rf "$TMPDIR_TEST"
}

# Create a fake installed binary that reports a given version
make_fake_binary() {
  local name="$1" version="$2" prefix="$3"
  cat >"${prefix}/${name}" <<EOF
#!/usr/bin/env bash
echo "${name} ${version}"
EOF
  chmod +x "${prefix}/${name}"
}

# Make gh api return a specific version and curl serve a fake installer
mock_latest_version() {
  local version="$1"
  cat >"$TMPDIR_TEST/bin/gh" <<EOF
#!/usr/bin/env bash
if [[ "\$1" == "api" ]]; then
  echo "${version}"
fi
EOF
  chmod +x "$TMPDIR_TEST/bin/gh"

  cat >"$TMPDIR_TEST/bin/curl" <<'EOF'
#!/usr/bin/env bash
# For installer curl calls: write a fake installer to stdout
echo '#!/usr/bin/env sh'
echo "mkdir -p \"\${FAKE_INSTALL_PREFIX:-/tmp}\""
echo "echo 'fake installer ran'"
EOF
  chmod +x "$TMPDIR_TEST/bin/curl"
}

# Create a curl stub that copies a pre-baked fake installer to the -o FILE,
# plus a gh stub that returns the version. The fake installer creates an
# executable $tool binary in the install dir by reading the tool-specific
# env var set by the sudo stub.
# shellcheck disable=SC2016  # single quotes are intentional: generating literal shell code
make_curl_stub() {
  local tool="$1" version="$2"
  local installer="$TMPDIR_TEST/fake-installer-${tool}.sh"

  printf '%s\n' \
    '#!/usr/bin/env sh' \
    'set -e' \
    'd="${AIR_UNMANAGED_INSTALL:-${JARL_UNMANAGED_INSTALL:-${UV_UNMANAGED_INSTALL:-${RUFF_UNMANAGED_INSTALL:-${PREK_INSTALL_DIR:-}}}}}"' \
    'mkdir -p "$d"' \
    >"$installer"
  printf 'printf '"'"'#!/bin/sh\\necho %s %s\\n'"'"' > "$d/%s"\n' \
    "$tool" "$version" "$tool" >>"$installer"
  printf 'chmod +x "$d/%s"\n' "$tool" >>"$installer"
  chmod +x "$installer"

  cat >"$TMPDIR_TEST/bin/gh" <<EOF
#!/usr/bin/env bash
if [[ "\$1" == "api" ]]; then
  echo "${version}"
fi
EOF
  chmod +x "$TMPDIR_TEST/bin/gh"

  {
    printf '%s\n' \
      '#!/usr/bin/env bash' \
      'outfile="" prev=""' \
      'for arg in "$@"; do' \
      '    [[ "$prev" == "-o" ]] && outfile="$arg"' \
      '    prev="$arg"' \
      'done'
    printf 'if [[ -n "$outfile" ]]; then\n'
    printf '    cp "%s" "$outfile"\n' "$installer"
    printf 'fi\n'
  } >"$TMPDIR_TEST/bin/curl"
  chmod +x "$TMPDIR_TEST/bin/curl"
}

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------

@test "--help prints usage and exits 0" {
  run "$SCRIPT" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"devtools-update"* ]]
  [[ "$output" == *"USAGE"* ]]
}

@test "-h is equivalent to --help" {
  run "$SCRIPT" -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"USAGE"* ]]
}

@test "--list prints tool table and exits 0" {
  run "$SCRIPT" --list
  [ "$status" -eq 0 ]
  [[ "$output" == *"TOOL"* ]]
  [[ "$output" == *"uv"* ]]
  [[ "$output" == *"ruff"* ]]
  [[ "$output" == *"air"* ]]
}

@test "no arguments prints usage to stderr and exits 2" {
  run "$SCRIPT"
  [ "$status" -eq 2 ]
  [[ "$output" == *"USAGE"* ]]
}

@test "unknown tool exits 2 with error message" {
  run "$SCRIPT" --prefix "$PREFIX" nonexistent
  [ "$status" -eq 2 ]
  [[ "$output" == *"unknown tool 'nonexistent'"* ]]
}

@test "unknown option exits 2 with error message" {
  run "$SCRIPT" --bogus
  [ "$status" -eq 2 ]
  [[ "$output" == *"unknown option '--bogus'"* ]]
}

@test "--prefix requires an argument" {
  run "$SCRIPT" --prefix
  [ "$status" -eq 2 ]
  [[ "$output" == *"--prefix requires an argument"* ]]
}

# ---------------------------------------------------------------------------
# Version check: already up to date
# ---------------------------------------------------------------------------

@test "skips install when installed version matches latest" {
  mock_latest_version "1.2.3"
  make_fake_binary "uv" "uv 1.2.3 (abc 2024)" "$PREFIX"

  run "$SCRIPT" --prefix "$PREFIX" uv
  [ "$status" -eq 0 ]
  [[ "$output" == *"already up to date"* ]]
}

@test "skips install for multiple tools all up to date" {
  mock_latest_version "1.2.3"
  make_fake_binary "uv" "uv 1.2.3" "$PREFIX"
  make_fake_binary "ruff" "ruff 1.2.3" "$PREFIX"

  run "$SCRIPT" --prefix "$PREFIX" uv ruff
  [ "$status" -eq 0 ]
  [[ "$output" == *"already up to date"* ]]
}

# ---------------------------------------------------------------------------
# Version check: needs update
# ---------------------------------------------------------------------------

@test "installs when installed version is lower than latest" {
  make_curl_stub "uv" "2.0.0"
  make_fake_binary "uv" "uv 1.0.0" "$PREFIX"

  run "$SCRIPT" --prefix "$PREFIX" uv
  [ "$status" -eq 0 ]
  [[ "$output" == *"updating uv"* ]]
}

# ---------------------------------------------------------------------------
# Not installed
# ---------------------------------------------------------------------------

@test "installs when tool is not present in prefix" {
  make_curl_stub "uv" "1.5.0"

  run "$SCRIPT" --prefix "$PREFIX" uv
  [ "$status" -eq 0 ]
  [[ "$output" == *"installing uv"* ]]
}

# ---------------------------------------------------------------------------
# --force
# ---------------------------------------------------------------------------

@test "--force reinstalls even when version matches" {
  make_curl_stub "uv" "1.2.3"
  make_fake_binary "uv" "uv 1.2.3" "$PREFIX"

  run "$SCRIPT" --prefix "$PREFIX" --force uv
  [ "$status" -eq 0 ]
  [[ "$output" != *"already up to date"* ]]
}

# ---------------------------------------------------------------------------
# GitHub API failures
# ---------------------------------------------------------------------------

@test "exits 1 when GitHub API returns empty version" {
  cat >"$TMPDIR_TEST/bin/gh" <<'EOF'
#!/usr/bin/env bash
echo ""
EOF
  chmod +x "$TMPDIR_TEST/bin/gh"

  run "$SCRIPT" --prefix "$PREFIX" uv
  [ "$status" -eq 1 ]
  [[ "$output" == *"failed to resolve latest version"* ]]
}

@test "exits 1 when GitHub API returns null version" {
  cat >"$TMPDIR_TEST/bin/gh" <<'EOF'
#!/usr/bin/env bash
echo "null"
EOF
  chmod +x "$TMPDIR_TEST/bin/gh"

  run "$SCRIPT" --prefix "$PREFIX" uv
  [ "$status" -eq 1 ]
  [[ "$output" == *"failed to resolve latest version"* ]]
}

# ---------------------------------------------------------------------------
# Installer failure
# ---------------------------------------------------------------------------

@test "exits 1 when installer curl fails" {
  cat >"$TMPDIR_TEST/bin/curl" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
  chmod +x "$TMPDIR_TEST/bin/curl"

  run "$SCRIPT" --prefix "$PREFIX" uv
  [ "$status" -eq 1 ]
  [[ "$output" == *"failed to download 'uv'"* ]]
}

@test "exits 1 when installer runs but binary is missing" {
  cat >"$TMPDIR_TEST/bin/curl" <<'EOF'
#!/usr/bin/env bash
outfile="" prev=""
for arg in "$@"; do
  [[ "$prev" == "-o" ]] && outfile="$arg"
  prev="$arg"
done
if [[ -n "$outfile" ]]; then
  {
    echo '#!/usr/bin/env sh'
    echo 'echo installer ran but dropped nothing'
  } >"$outfile"
fi
EOF
  chmod +x "$TMPDIR_TEST/bin/curl"

  run "$SCRIPT" --prefix "$PREFIX" uv
  [ "$status" -eq 1 ]
  [[ "$output" == *"installer ran but"*"is not executable"* ]]
}

# ---------------------------------------------------------------------------
# Multiple tools — partial failure
# ---------------------------------------------------------------------------

@test "reports all failed tools and exits 1" {
  cat >"$TMPDIR_TEST/bin/curl" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
  chmod +x "$TMPDIR_TEST/bin/curl"

  run "$SCRIPT" --prefix "$PREFIX" uv ruff
  [ "$status" -eq 1 ]
  [[ "$output" == *"failed for:"* ]]
  [[ "$output" == *"uv"* ]]
  [[ "$output" == *"ruff"* ]]
}

# ---------------------------------------------------------------------------
# Missing dependencies
# ---------------------------------------------------------------------------

@test "exits 1 when gh is missing" {
  rm "$TMPDIR_TEST/bin/gh"
  ln -sf "$(command -v bash)" "$TMPDIR_TEST/bin/bash"
  ln -sf "$(command -v env)" "$TMPDIR_TEST/bin/env"

  run env PATH="$TMPDIR_TEST/bin" "$SCRIPT" --prefix "$PREFIX" uv
  [ "$status" -eq 1 ]
  [[ "$output" == *"missing required command 'gh'"* ]]
}

@test "runs with no jq on PATH: gh api --jq uses gh's embedded engine" {
  for b in bash env grep head; do
    ln -sf "$(command -v "$b")" "$TMPDIR_TEST/bin/$b"
  done
  make_fake_binary uv 1.2.3 "$PREFIX"

  run env PATH="$TMPDIR_TEST/bin" "$SCRIPT" --prefix "$PREFIX" uv
  [ "$status" -eq 0 ]
  [[ "$output" != *"missing required command 'jq'"* ]]
}

@test "exits 1 when curl is missing" {
  rm "$TMPDIR_TEST/bin/curl"
  ln -sf "$(command -v bash)" "$TMPDIR_TEST/bin/bash"
  ln -sf "$(command -v env)" "$TMPDIR_TEST/bin/env"

  run env PATH="$TMPDIR_TEST/bin" "$SCRIPT" --prefix "$PREFIX" uv
  [ "$status" -eq 1 ]
  [[ "$output" == *"missing required command 'curl'"* ]]
}

# ---------------------------------------------------------------------------
# --all
# ---------------------------------------------------------------------------

@test "--all skips all tools when all are up to date" {
  mock_latest_version "1.2.3"
  for tool in air jarl uv ruff prek; do
    make_fake_binary "$tool" "$tool 1.2.3" "$PREFIX"
  done

  run "$SCRIPT" --prefix "$PREFIX" --all
  [ "$status" -eq 0 ]
  [[ "$output" == *"already up to date"* ]]
}

# ---------------------------------------------------------------------------
# Prefix validation
# ---------------------------------------------------------------------------

@test "exits 2 when prefix directory does not exist" {
  run "$SCRIPT" --prefix "/nonexistent/prefix/$$" uv
  [ "$status" -eq 2 ]
  [[ "$output" == *"prefix directory does not exist"* ]]
}

@test "--prefix=DIR form accepted" {
  mock_latest_version "1.2.3"
  make_fake_binary "uv" "uv 1.2.3" "$PREFIX"

  run "$SCRIPT" "--prefix=$PREFIX" uv
  [ "$status" -eq 0 ]
  [[ "$output" == *"already up to date"* ]]
}
