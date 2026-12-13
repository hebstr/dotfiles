#!/usr/bin/env bash
set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 0

close="\\b(lance[rsz]?|run|tape[rsz]?) +/commit\\b"

hits=$(jq -r --arg close "$close" '
  select((.stop_hook_active // false | tostring) == "false")
  | .last_assistant_message
  | strings
  | gsub("```[\\s\\S]*?```"; "")
  | gsub("(?<t>`+)(?<c>[^\\n]*?)\\k<t>"; if (.c | test("^/[A-Za-z0-9:_-]+$")) then .c else "" end)
  | gsub("\"[^\"\\n]*\"|«[^»\\n]*»|“[^”\\n]*”"; "")
  | [match($close; "gi").string | ascii_downcase]
  | unique
  | .[]
' 2>/dev/null) || exit 0

[[ -n $hits ]] || exit 0

closes=()
while IFS= read -r phrase; do
  closes+=("\"$phrase\"")
done <<<"$hits"

{
  printf 'Ending gate: the response hands the session closure to the user (%s). ' "${closes[*]}"
  printf 'If every task of the session is done, invoke the commit skill yourself now; otherwise name the next task and recommend it.\n'
} >&2
exit 2
