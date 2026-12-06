#!/usr/bin/env bash
set -eu

command -v comment-lint.py >/dev/null 2>&1 || exit 0
command -v python3 >/dev/null 2>&1 || exit 0

INPUT=$(cat)
FILE=$(jq -r '.tool_input.file_path // empty' <<<"$INPUT")
[ "$FILE" = "" ] && exit 0

REAL=$(realpath -m "$FILE")

case "$REAL" in
*.md | *.json | *.bats | *.yaml | *.yml | *.toml | *.json5) exit 0 ;;
*/node_modules/* | */rv/* | */.venv/* | */.luals/* | */dotfiles/agents/*) exit 0 ;;
*_files/libs/*) exit 0 ;;
esac

if [[ "$REAL" == */_extensions/*/* ]]; then
  rest=${REAL#*/_extensions/}
  owner=${rest%%/*}
  if [[ "$rest" == */_extensions/* ]]; then
    exit 0
  fi
  if [[ "$rest" == */* && ! -f "${REAL%%/_extensions/*}/_extensions/$owner/_extension.yml" ]]; then
    exit 0
  fi
fi

TMPROOT=$(mktemp -d)
trap 'rm -rf "$TMPROOT"' EXIT
TMP="$TMPROOT/${REAL#/}"
mkdir -p "$(dirname "$TMP")"

ADDED=$(
  HOOK_INPUT="$INPUT" python3 - "$FILE" "$TMP" <<'PY'
import difflib, json, os, sys

ti = json.loads(os.environ["HOOK_INPUT"]).get("tool_input", {})
try:
    before = open(sys.argv[1], encoding="utf-8", errors="surrogateescape").read()
except OSError:
    before = None
if ti.get("content") is not None:
    after = ti["content"]
else:
    old, new = ti.get("old_string"), ti.get("new_string")
    if old is None or new is None or before is None:
        raise SystemExit(3)
    after = before.replace(old, new) if ti.get("replace_all") else before.replace(old, new, 1)
with open(sys.argv[2], "w", encoding="utf-8", errors="surrogateescape") as fh:
    fh.write(after)
added = []
for tag, _, _, j1, j2 in difflib.SequenceMatcher(
    None, (before or "").splitlines(), after.splitlines(), autojunk=False
).get_opcodes():
    if tag in ("insert", "replace"):
        added.extend(range(j1 + 1, j2 + 1))
print(" ".join(str(n) for n in added))
PY
) || exit 0

[ -s "$TMP" ] || exit 0

set +e
OUTPUT=$(comment-lint.py "$TMP" 2>/dev/null)
STATUS=$?
set -e
[ "$STATUS" -eq 1 ] || exit 0

HITS=$(printf '%s\n' "$OUTPUT" | awk -v tmp="$TMP" -v added="$ADDED" '
  BEGIN { n = split(added, a, " "); for (i = 1; i <= n; i++) add[a[i]] = 1 }
  index($0, tmp ":") == 1 && $0 ~ /: candidate: / {
    split(substr($0, length(tmp) + 2), p, ": ")
    lo = p[1] + 0
    hi = lo
    if (p[1] ~ /-/) {
      split(p[1], q, "-")
      lo = q[1] + 0
      hi = q[2] + 0
    }
    for (l = lo; l <= hi; l++) {
      if (l in add) {
        print
        break
      }
    }
  }
')

[ "$HITS" = "" ] && exit 0

printf 'unslop-comments blocked write to %s:\n%s\nMove the WHY of each comment to the tracking note that covers the code. Only a section header, API documentation or a line a tool reads stays (rules/code.md, "Comments and code text").\n' \
  "$FILE" "${HITS//$TMP/$FILE}" >&2
exit 2
