#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031,SC2016
# Tests for _meta/hooks/launch

bats_require_minimum_version 1.5.0

REPO="${BATS_TEST_DIRNAME}/../../.."

setup() {
  CLONE="${BATS_TEST_TMPDIR}/clone"
  STUBS="${BATS_TEST_TMPDIR}/stubs"
  mkdir -p "${CLONE}/_meta/hooks" "${CLONE}/bin-gate/.local/bin" "$STUBS"
  cp "${REPO}/_meta/hooks/launch" "${CLONE}/_meta/hooks/launch"
  _probe "${CLONE}/bin-gate/.local/bin/probe-tool" repo
}

_probe() {
  printf '%s\n' '#!/usr/bin/env bash' "echo copy=$2" 'printf "arg=%s\n" "$@"' 'exit "${PROBE_STATUS:-0}"' >"$1"
  chmod +x "$1"
}

@test "no PATH copy: runs the repository copy" {
  run "${CLONE}/_meta/hooks/launch" probe-tool a.md
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "copy=repo" ]
}

@test "PATH copy present: it alone runs, with the arguments unsplit" {
  _probe "${STUBS}/probe-tool" path
  PATH="${STUBS}:${PATH}" run "${CLONE}/_meta/hooks/launch" probe-tool "a b.md" c.md
  [ "$status" -eq 0 ]
  [ "$output" = $'copy=path\narg=a b.md\narg=c.md' ]
}

@test "PATH copy present: its exit status is propagated" {
  _probe "${STUBS}/probe-tool" path
  PATH="${STUBS}:${PATH}" PROBE_STATUS=3 run "${CLONE}/_meta/hooks/launch" probe-tool a.md
  [ "$status" -eq 3 ]
}

@test "arguments reach the script unsplit" {
  run "${CLONE}/_meta/hooks/launch" probe-tool "a b.md" c.md
  [ "${lines[1]}" = "arg=a b.md" ]
  [ "${lines[2]}" = "arg=c.md" ]
}

@test "exit status of the script is propagated" {
  PROBE_STATUS=3 run "${CLONE}/_meta/hooks/launch" probe-tool a.md
  [ "$status" -eq 3 ]
}

@test "name found nowhere: fails" {
  run -127 "${CLONE}/_meta/hooks/launch" absent-tool a.md
}

@test "no name given: fails" {
  run "${CLONE}/_meta/hooks/launch"
  [ "$status" -ne 0 ]
}

@test "every manifest entry names a launcher and an executable script of the repository" {
  local entries launcher name
  entries=$(sed -n 's/^ *entry: //p' "${REPO}/.pre-commit-hooks.yaml")
  [ "$entries" != "" ]
  [ "$(grep -c . <<<"$entries")" -eq "$(grep -c '^- ' "${REPO}/.pre-commit-hooks.yaml")" ]
  while read -r launcher name; do
    [ "$launcher" = _meta/hooks/launch ]
    [ -x "${REPO}/${launcher}" ]
    [ -f "${REPO}/bin-gate/.local/bin/${name}" ]
    [ -x "${REPO}/bin-gate/.local/bin/${name}" ]
  done <<<"$entries"
}
