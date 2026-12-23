#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031
# Parity of the color block carried by the bash scripts of bin-*/.local/bin.
# The canonical block is the one of sys-cleanup; every holder listed in
# HOLDERS carries it unchanged (design: .agents/design/DESIGN-CLI-COLOR.md).

bats_require_minimum_version 1.5.0

ROOT="${BATS_TEST_DIRNAME}/../.."
CANONICAL="${ROOT}/bin-system/.local/bin/sys-cleanup"
HOLDERS=(
  "${ROOT}/bin-update/.local/bin/sys-update"
)

# The block runs from the shellcheck directive above the C_* initialisation
# through the fi that closes the NO_COLOR chain.
_block() {
  awk '/^  C_BOLD=.. C_OK=/ {p=1; print prev} {prev=$0} p {print} p && /^  fi$/ {exit}' "$1"
}

@test "the canonical block is found and complete" {
  block="$(_block "$CANONICAL")"
  [ -n "$block" ]
  [[ "$block" == "  # shellcheck disable=SC2034"$'\n'"  C_BOLD='' C_OK='' C_FAIL='' C_WARN='' C_HINT='' C_DIM='' C_RESET=''"* ]]
  [[ "$block" == *$'\n  fi' ]]
  [[ "$block" == *"C_RESET=\$'\\033[0m'"* ]]
}

@test "every holder carries the canonical block unchanged" {
  canonical="$(_block "$CANONICAL")"
  for holder in "${HOLDERS[@]}"; do
    block="$(_block "$holder")"
    [ -n "$block" ] || {
      printf 'no color block in %s\n' "$holder" >&2
      return 1
    }
    [ "$block" = "$canonical" ] || {
      printf 'color block of %s differs from sys-cleanup\n' "$holder" >&2
      return 1
    }
  done
}
