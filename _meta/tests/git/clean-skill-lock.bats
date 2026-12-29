#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

SCRIPT="${CLEAN_SKILL_LOCK:-$BATS_TEST_DIRNAME/../../../git/.config/git/clean-skill-lock}"

SHA_A=d2721226ef21b15ecbccb440a344302205027366
SHA_B=9323c4495b369acfdb7540debffd59b9339b4035
HASH_A=a46ab6b04c2432dfbb3774adbe6061ef9afebc3b
HASH_B=f12ba5f8ad0fef639fb04c18f463541fcc1d5dcb
ZEROS=0000000000000000000000000000000000000000
EPOCH=1970-01-01T00:00:00.000Z

_entry() {
  printf '    "%s": {\n' "$1"
  printf '      "commit": "%s",\n' "$2"
  printf '      "installedAt": "2026-10-17T08:47:06.936Z",\n'
  printf '      "skillFolderHash": "%s",\n' "$3"
  printf '      "skillPath": "skills/%s/SKILL.md",\n' "$1"
  printf '      "source": "owner/%s",\n' "$1"
  printf '      "sourceType": "github",\n'
  printf '      "sourceUrl": "https://github.com/owner/%s.git",\n' "$1"
  printf '      "updatedAt": "%s"\n' "$4"
  printf '    }'
}

_lock() {
  printf '{\n  "dismissed": {},\n  "skills": {\n'
  _entry typst "$1" "$2" "$3"
  printf '\n  },\n  "version": 3\n}\n'
}

@test "the gitconfig driver points at this script inside the git package" {
  run -0 git config -f "$BATS_TEST_DIRNAME/../../../git/.gitconfig" --get filter.skill-lock.clean
  # shellcheck disable=SC2088
  [ "$output" = '~/.config/git/clean-skill-lock' ]
  [ -x "$BATS_TEST_DIRNAME/../../../git/.config/git/clean-skill-lock" ]
}

@test "the root gitattributes attaches the filter to the lock" {
  run -0 git -C "$BATS_TEST_DIRNAME/../../.." check-attr filter agents/.agents/.skill-lock.json
  [ "$output" = 'agents/.agents/.skill-lock.json: filter: skill-lock' ]
}

@test "both hashes and the update date are pinned" {
  _lock "$SHA_A" "$HASH_A" 2026-12-21T20:29:29.622Z >"$BATS_TEST_TMPDIR/in.json"
  run -0 --separate-stderr "$SCRIPT" <"$BATS_TEST_TMPDIR/in.json"
  [ -z "$stderr" ]
  [ "$output" = "$(_lock "$ZEROS" "$ZEROS" "$EPOCH")" ]
}

@test "two locks that differ only by upstream state collapse to the same bytes" {
  _lock "$SHA_A" "$HASH_A" 2026-12-21T20:29:29.622Z >"$BATS_TEST_TMPDIR/a.json"
  _lock "$SHA_B" "$HASH_B" 2026-12-29T10:44:55.821Z >"$BATS_TEST_TMPDIR/b.json"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/a.json" >"$BATS_TEST_TMPDIR/a.out"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/b.json" >"$BATS_TEST_TMPDIR/b.out"
  cmp "$BATS_TEST_TMPDIR/a.out" "$BATS_TEST_TMPDIR/b.out"
}

@test "the size never changes, so git status stays clean" {
  _lock "$SHA_B" "$HASH_B" 2026-12-29T10:44:55.821Z >"$BATS_TEST_TMPDIR/in.json"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/in.json" >"$BATS_TEST_TMPDIR/out.json"
  [ "$(wc -c <"$BATS_TEST_TMPDIR/in.json")" = "$(wc -c <"$BATS_TEST_TMPDIR/out.json")" ]
}

@test "every entry is pinned" {
  {
    printf '{\n  "skills": {\n'
    _entry one "$SHA_A" "$HASH_A" 2026-12-21T20:29:29.622Z
    printf ',\n'
    _entry two "$SHA_B" "$HASH_B" 2026-12-29T10:44:55.821Z
    printf '\n  },\n  "version": 3\n}\n'
  } >"$BATS_TEST_TMPDIR/in.json"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/in.json" >"$BATS_TEST_TMPDIR/out.json"
  run -0 jq -e '[.skills[] | .commit, .skillFolderHash] | all(. == "0000000000000000000000000000000000000000")' "$BATS_TEST_TMPDIR/out.json"
  run -0 jq -e '[.skills[].updatedAt] | all(. == "1970-01-01T00:00:00.000Z")' "$BATS_TEST_TMPDIR/out.json"
}

@test "every other key keeps its value, installedAt included" {
  _lock "$SHA_A" "$HASH_A" 2026-12-21T20:29:29.622Z >"$BATS_TEST_TMPDIR/in.json"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/in.json" >"$BATS_TEST_TMPDIR/out.json"
  jq -S 'del(.skills[].commit, .skills[].skillFolderHash, .skills[].updatedAt)' "$BATS_TEST_TMPDIR/in.json" >"$BATS_TEST_TMPDIR/in.stripped"
  jq -S 'del(.skills[].commit, .skills[].skillFolderHash, .skills[].updatedAt)' "$BATS_TEST_TMPDIR/out.json" >"$BATS_TEST_TMPDIR/out.stripped"
  cmp "$BATS_TEST_TMPDIR/in.stripped" "$BATS_TEST_TMPDIR/out.stripped"
  run -0 jq -e '.skills.typst.installedAt == "2026-10-17T08:47:06.936Z"' "$BATS_TEST_TMPDIR/out.json"
}

@test "the pinned lock is still valid JSON" {
  _lock "$SHA_A" "$HASH_A" 2026-12-21T20:29:29.622Z >"$BATS_TEST_TMPDIR/in.json"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/in.json" >"$BATS_TEST_TMPDIR/out.json"
  run -0 jq -e . "$BATS_TEST_TMPDIR/out.json"
}

@test "a second pass changes nothing" {
  _lock "$SHA_A" "$HASH_A" 2026-12-21T20:29:29.622Z >"$BATS_TEST_TMPDIR/in.json"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/in.json" >"$BATS_TEST_TMPDIR/once.json"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/once.json" >"$BATS_TEST_TMPDIR/twice.json"
  cmp "$BATS_TEST_TMPDIR/once.json" "$BATS_TEST_TMPDIR/twice.json"
}

@test "a value that is not forty lowercase hex or an ISO date is left alone" {
  _lock \
    D2721226EF21B15ECCB440A344302205027366AA \
    "sha1:$HASH_A" \
    "2026-12-21 20:29:29" >"$BATS_TEST_TMPDIR/in.json"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/in.json" >"$BATS_TEST_TMPDIR/out.json" 2>"$BATS_TEST_TMPDIR/err"
  cmp "$BATS_TEST_TMPDIR/in.json" "$BATS_TEST_TMPDIR/out.json"
  [ ! -s "$BATS_TEST_TMPDIR/err" ]
}

@test "a changed source still reaches the diff" {
  _lock "$SHA_A" "$HASH_A" 2026-12-21T20:29:29.622Z >"$BATS_TEST_TMPDIR/a.json"
  sed 's#owner/typst#other/typst#' "$BATS_TEST_TMPDIR/a.json" >"$BATS_TEST_TMPDIR/b.json"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/a.json" >"$BATS_TEST_TMPDIR/a.out"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/b.json" >"$BATS_TEST_TMPDIR/b.out"
  run ! cmp -s "$BATS_TEST_TMPDIR/a.out" "$BATS_TEST_TMPDIR/b.out"
}

@test "a json without the keys passes through byte for byte" {
  printf '{"version":3,"skills":{},"note":"accentu\303\251"}\r\n' >"$BATS_TEST_TMPDIR/in.json"
  "$SCRIPT" <"$BATS_TEST_TMPDIR/in.json" >"$BATS_TEST_TMPDIR/out.json" 2>"$BATS_TEST_TMPDIR/err"
  cmp "$BATS_TEST_TMPDIR/in.json" "$BATS_TEST_TMPDIR/out.json"
  [ ! -s "$BATS_TEST_TMPDIR/err" ]
}

@test "empty input yields empty output and no warning" {
  run -0 --separate-stderr "$SCRIPT" </dev/null
  [ -z "$output" ]
  [ -z "$stderr" ]
}
