#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031,SC2016
# Tests for bin-system/.local/bin/win-config

SCRIPT="${BATS_TEST_DIRNAME}/../../../bin-system/.local/bin/win-config"

_stub_command() {
  local name="$1" body="${2:-exit 0}"
  cat >"${STUBS}/${name}" <<EOF
#!/usr/bin/env bash
${body}
EOF
  chmod +x "${STUBS}/${name}"
}

# wslpath -w is the identity here, so the reg.exe stub receives a path it can
# open directly; the test exercises the script's logic, not path conversion.
_install_interop_stubs() {
  _stub_command powershell.exe '
printf "C:\\\\FakeLocal\r\n"'

  _stub_command wslpath '
case "$1" in
-u)
  value="${2//\\//}"
  case "${value,,}" in
  c:/fakelocal*) printf "%s\n" "${LOCAL_DIR}${value:12}" ;;
  *) exit 1 ;;
  esac
  ;;
-w) printf "%s\n" "$2" ;;
esac'

  _stub_command reg.exe '
case "$1" in
export)
  body="${REG_BODY:-\"Enabled\"=dword:00000000}"
  [ -n "${EXPORT_FAILS:-}" ] && {
    printf "ERROR: The system was unable to find the specified registry key or value.\r\n" >&2
    exit 1
  }
  {
    printf "\xff\xfe"
    printf "Windows Registry Editor Version 5.00\r\n\r\n[%s]\r\n%s\r\n" "$2" "$body" |
      iconv -f UTF-8 -t UTF-16LE
  } >"$3"
  ;;
import)
  [ -n "${IMPORT_FAILS:-}" ] && {
    printf "ERROR: Error accessing the registry.\r\n" >&2
    exit 1
  }
  cp "$2" "${IMPORT_LOG}"
  ;;
esac
exit 0'
}

setup() {
  STUBS="$(mktemp -d)"
  LOCAL_DIR="$(mktemp -d)"
  FAKE_HOME="$(mktemp -d)"
  FAKE_TMP="$(mktemp -d)"
  IMPORT_LOG="$(mktemp -u)"
  mkdir -p "${LOCAL_DIR}/Temp"
  export STUBS LOCAL_DIR FAKE_HOME FAKE_TMP IMPORT_LOG
  for cmd in cat awk sed tr diff iconv mktemp date rm mkdir cp mv ls; do
    [ -e "/usr/bin/${cmd}" ] && ln -s "/usr/bin/${cmd}" "${STUBS}/${cmd}"
  done
  ln -s "$BASH" "${STUBS}/bash"
  _install_interop_stubs
}

teardown() {
  rm -rf "$STUBS" "$LOCAL_DIR" "$FAKE_HOME" "$FAKE_TMP" "$IMPORT_LOG"
}

_run() {
  run env PATH="$STUBS" HOME="$FAKE_HOME" TMPDIR="$FAKE_TMP" WSL_DISTRO_NAME=Ubuntu-test WIN_C_MOUNT="$STUBS" \
    LOCAL_DIR="$LOCAL_DIR" IMPORT_LOG="$IMPORT_LOG" \
    REG_BODY="${REG_BODY:-}" EXPORT_FAILS="${EXPORT_FAILS:-}" IMPORT_FAILS="${IMPORT_FAILS:-}" \
    "$BASH" "$SCRIPT" "$@"
}

_profile_dir() {
  printf '%s' "${FAKE_HOME}/dotfiles/_meta/profiles/windows"
}

# ─── argument handling ──────────────────────────────────────────────────────

@test "no argument prints usage and exits 0" {
  _run
  [ "$status" -eq 0 ]
  [[ "$output" == *"dump"* ]]
  [[ "$output" == *"explorer-advanced"* ]]
}

@test "an unknown command exits 1" {
  _run frobnicate
  [ "$status" -eq 1 ]
  [[ "$output" == *"Unknown command"* ]]
}

@test "an unknown domain exits 1 and lists the known ones" {
  _run dump not-a-domain
  [ "$status" -eq 1 ]
  [[ "$output" == *"Unknown domain"* ]]
  [[ "$output" == *"mouse"* ]]
}

@test "outside WSL the script refuses to run" {
  run env -u WSL_DISTRO_NAME PATH="$STUBS" HOME="$FAKE_HOME" \
    WSL_INTEROP_FLAG=/nonexistent "$BASH" "$SCRIPT" dump
  [ "$status" -eq 1 ]
  [[ "$output" == *"not running under WSL"* ]]
}

@test "an unreadable C: mount is named with its remedy" {
  run env PATH="$STUBS" HOME="$FAKE_HOME" WSL_DISTRO_NAME=Ubuntu-test \
    WIN_C_MOUNT=/nonexistent "$BASH" "$SCRIPT" dump
  [ "$status" -eq 1 ]
  [[ "$output" == *"/nonexistent unreadable"* ]]
  [[ "$output" == *"wsl --shutdown"* ]]
}

# An ssh session into WSL carries neither WSL_DISTRO_NAME nor the interop
# directories on PATH, only the binfmt handler.
@test "an ssh session finds the interop binaries under System32" {
  local sys32="${STUBS}/System32"
  mkdir -p "${sys32}/WindowsPowerShell/v1.0"
  mv "${STUBS}/reg.exe" "${sys32}/reg.exe"
  mv "${STUBS}/powershell.exe" "${sys32}/WindowsPowerShell/v1.0/powershell.exe"
  touch "${FAKE_HOME}/WSLInterop"
  run env -u WSL_DISTRO_NAME PATH="$STUBS" HOME="$FAKE_HOME" LOCAL_DIR="$LOCAL_DIR" WIN_C_MOUNT="$STUBS" \
    WSL_INTEROP_FLAG="${FAKE_HOME}/WSLInterop" WIN_SYSTEM32="$sys32" \
    "$BASH" "$SCRIPT" dump --stdout advertising
  [ "$status" -eq 0 ]
  [[ "$output" == *"AdvertisingInfo"* ]]
}

# ─── dump ───────────────────────────────────────────────────────────────────

@test "dump with no domain writes one file per domain" {
  _run dump
  [ "$status" -eq 0 ]
  [ "$(find "$(_profile_dir)" -maxdepth 1 -name '*.reg' | wc -l)" -eq 9 ]
  [ -f "$(_profile_dir)/mouse.reg" ]
}

@test "dump writes UTF-8 without CR and keeps the registry header" {
  _run dump advertising
  [ "$status" -eq 0 ]
  run file "$(_profile_dir)/advertising.reg"
  [[ "$output" != *"UTF-16"* ]]
  run grep -c $'\r' "$(_profile_dir)/advertising.reg"
  [ "$output" = "0" ]
  run head -1 "$(_profile_dir)/advertising.reg"
  [[ "$output" == "Windows Registry Editor Version 5.00" ]]
}

@test "dump --stdout prints the curated export and writes no profile" {
  _run dump --stdout advertising
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "Windows Registry Editor Version 5.00" ]
  [[ "$output" == *'"Enabled"=dword:00000000'* ]]
  [[ "$output" != *"dumped"* ]]
  [ ! -e "$(_profile_dir)" ]
  [ "$(find "${LOCAL_DIR}/Temp" -mindepth 1 | wc -l)" -eq 0 ]
}

@test "dump --stdout applies the domain filter" {
  REG_BODY='"A"=dword:00000001

[HKCU\Subscriptions\314559]
"Payload"="junk"' _run dump --stdout content-delivery
  [ "$status" -eq 0 ]
  [[ "$output" != *"Subscriptions"* ]]
  [[ "$output" == *'"A"=dword:00000001'* ]]
}

@test "dump --stdout requires exactly one domain" {
  _run dump --stdout
  [ "$status" -eq 1 ]
  [[ "$output" == *"exactly one domain"* ]]
  _run dump --stdout advertising mouse
  [ "$status" -eq 1 ]
  [[ "$output" == *"exactly one domain"* ]]
}

@test "dump --stdout exits 1 on a failing export" {
  EXPORT_FAILS=1 _run dump --stdout advertising
  [ "$status" -eq 1 ]
  [[ "$output" == *"export failed"* ]]
}

@test "dump leaves no transfer directory behind on the Windows side" {
  _run dump
  [ "$status" -eq 0 ]
  [ "$(find "${LOCAL_DIR}/Temp" -mindepth 1 | wc -l)" -eq 0 ]
}

@test "diff and restore leave no transfer directory behind" {
  _run dump advertising
  _run diff advertising
  _run restore advertising
  [ "$status" -eq 0 ]
  [ "$(find "${LOCAL_DIR}/Temp" -mindepth 1 | wc -l)" -eq 0 ]
}

@test "a failing export leaves no half-written profile behind" {
  EXPORT_FAILS=1 _run dump advertising
  [ "$status" -eq 1 ]
  [[ "$output" == *"export failed"* ]]
  [ ! -e "$(_profile_dir)/advertising.reg" ]
}

@test "a failing export relays reg.exe's reason without CR" {
  EXPORT_FAILS=1 _run dump advertising
  [ "$status" -eq 1 ]
  [[ "$output" == *"unable to find the specified registry key"* ]]
  [[ "$output" != *$'\r'* ]]
}

@test "a failing import relays reg.exe's reason" {
  _run dump advertising
  IMPORT_FAILS=1 _run restore advertising
  [ "$status" -eq 1 ]
  [[ "$output" == *"import failed for advertising"* ]]
  [[ "$output" == *"Error accessing the registry"* ]]
}

@test "a failing export keeps the previously saved profile intact" {
  _run dump advertising
  cp "$(_profile_dir)/advertising.reg" "${FAKE_TMP}/seed.reg"
  EXPORT_FAILS=1 _run dump advertising
  [ "$status" -eq 1 ]
  cmp "$(_profile_dir)/advertising.reg" "${FAKE_TMP}/seed.reg"
  [ "$(find "$(_profile_dir)" -mindepth 1 -not -name '*.reg' | wc -l)" -eq 0 ]
}

@test "the content-delivery filter drops the rotating subscription keys" {
  REG_BODY='"A"=dword:00000001

[HKCU\Subscriptions\314559]
"Payload"="junk"

[HKCU\Keep]
"B"=dword:00000002' _run dump content-delivery
  [ "$status" -eq 0 ]
  run grep -c Subscriptions "$(_profile_dir)/content-delivery.reg"
  [ "$output" = "0" ]
  run grep -c '"A"=dword' "$(_profile_dir)/content-delivery.reg"
  [ "$output" = "1" ]
  run grep -c '"B"=dword' "$(_profile_dir)/content-delivery.reg"
  [ "$output" = "1" ]
}

# ─── diff ───────────────────────────────────────────────────────────────────

@test "diff exits 0 when the live state matches the profile" {
  _run dump advertising
  _run diff advertising
  [ "$status" -eq 0 ]
  [ "$output" = "" ]
}

@test "diff exits 1 and shows the drift" {
  _run dump advertising
  REG_BODY='"Enabled"=dword:00000001' _run diff advertising
  [ "$status" -eq 1 ]
  [[ "$output" == *"live:advertising"* ]]
  [[ "$output" == *"dword:00000001"* ]]
}

@test "diff names a failing export instead of hiding it in the drift" {
  _run dump advertising
  EXPORT_FAILS=1 _run diff advertising
  [ "$status" -eq 1 ]
  [[ "$output" == *"export failed for advertising"* ]]
  [[ "$output" == *"live:advertising"* ]]
}

@test "diff without a profile exits 1 and names the missing file" {
  _run diff advertising
  [ "$status" -eq 1 ]
  [[ "$output" == *"No dump file"* ]]
}

# ─── restore ────────────────────────────────────────────────────────────────

@test "restore backs the live state up before importing" {
  _run dump advertising
  REG_BODY='"Enabled"=dword:00000001' _run restore advertising
  [ "$status" -eq 0 ]
  [[ "$output" == *"backed up advertising to ${FAKE_TMP}/win-config-backup-advertising-"* ]]
  [[ "$output" == *"restored advertising"* ]]
  [ "$(find "$FAKE_TMP" -name 'win-config-backup-advertising-*' | wc -l)" -eq 1 ]
  grep -q '"Enabled"=dword:00000001' "$FAKE_TMP"/win-config-backup-advertising-*
}

# A key absent from the live registry (a fresh install) fails the export, and
# restore must still create it.
@test "restore without a backup says so and still imports" {
  _run dump advertising
  EXPORT_FAILS=1 _run restore advertising
  [ "$status" -eq 0 ]
  [[ "$output" != *"backed up"* ]]
  [[ "$output" == *"no backup for advertising"* ]]
  [ "$(find "$FAKE_TMP" -name 'win-config-backup-*' | wc -l)" -eq 0 ]
  [ -f "$IMPORT_LOG" ]
}

@test "restore stages UTF-16LE with a BOM and CRLF endings" {
  _run dump advertising
  _run restore advertising
  [ "$status" -eq 0 ]
  run file -b "$IMPORT_LOG"
  [[ "$output" == *"Windows Registry"* ]]
  run bash -c "head -c 2 '$IMPORT_LOG' | od -An -tx1 | tr -d ' \n'"
  [ "$output" = "fffe" ]
  local decoded="${FAKE_TMP}/staged.txt"
  iconv -f UTF-16LE -t UTF-8 <"$IMPORT_LOG" | sed '1s/^\xef\xbb\xbf//' >"$decoded"
  [ "$(grep -c $'\r$' "$decoded")" -eq "$(wc -l <"$decoded")" ]
  [ "$(grep -c $'\r\r' "$decoded")" -eq 0 ]
  tr -d '\r' <"$decoded" | cmp - "$(_profile_dir)/advertising.reg"
}

@test "restore without a profile exits 1 and imports nothing" {
  _run restore advertising
  [ "$status" -eq 1 ]
  [[ "$output" == *"No dump file"* ]]
  [ ! -e "$IMPORT_LOG" ]
}
