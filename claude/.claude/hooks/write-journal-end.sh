#!/usr/bin/env bash
set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 0

session=$(jq -r '.session_id // ""' 2>/dev/null) || exit 0
[[ $session =~ ^[A-Za-z0-9_-]+$ ]] || exit 0

prefix="${XDG_RUNTIME_DIR:-/tmp}/claude-code-writes-${session}"
rm -f -- "$prefix.log" "$prefix.stamp" "$prefix".*.seen 2>/dev/null
exit 0
