#!/usr/bin/env bash
set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 0

payload=$(cat)
fields=$(printf '%s' "$payload" | jq -r '[.session_id // "", .agent_id // "", .tool_name // "", .tool_input.file_path // "", .cwd // "", .tool_input.command // ""] | map(gsub("\u001f"; " ")) | join("\u001f")' 2>/dev/null) || exit 0
IFS=$'\x1f' read -r -d '' session agent tool file cwd cmd <<<"$fields"
cmd=${cmd%$'\n'}

[[ $session =~ ^[A-Za-z0-9_-]+$ ]] || exit 0
[[ -z $agent || $agent =~ ^[A-Za-z0-9_-]+$ ]] || exit 0

rules_dir=${CLAUDE_RULES_DIR:-$HOME/.claude/rules}
marker="${XDG_RUNTIME_DIR:-/tmp}/claude-code-rules-${session}${agent:+-$agent}"
log_dir="${XDG_STATE_HOME:-$HOME/.local/state}/claude-code"
cap=9500
index_line_cap=170
plan_cap=20000

decision=""
reason=""
context=""
wanted=()

injected() {
  [[ -f $marker ]] && grep -qxF -- "$1" "$marker"
}

seal() {
  (
    umask 077
    printf '%s\n' "$1" >>"$marker"
  ) 2>/dev/null || true
}

want() {
  local name
  for name in "$@"; do
    injected "$name" || wanted+=("$name")
  done
}

decide() {
  local new=$1
  case $decision:$new in
  deny:*) return ;;
  ask:ask | :ask) decision=ask ;;
  *:deny)
    decision=deny
    reason=""
    ;;
  esac
  reason=${reason:+$reason }$2
}

is_secret_path() {
  local p=$1 dir=${2:-${cwd:-.}} base lower seg abs
  base=${p##*/}
  [[ -n $base ]] || return 1
  case $base in
  *.example | *.template | *.sample) return 1 ;;
  esac
  case $base in
  .env | .env.* | .envrc | .secrets | .pgpass | .netrc | credentials* | [[:alnum:]_*?]*.pem | [[:alnum:]_*?]*.key | [[:alnum:]_*?]*.pfx | id_rsa* | id_ed25519*) return 0 ;;
  esac
  # shellcheck disable=SC2016
  case $p in
  /* | '~'/* | '$HOME'/* | '${HOME}'/*) abs=$p ;;
  *) abs=$dir/$p ;;
  esac
  case $abs in
  */../*) ;;
  "$rules_dir"/* | *.claude/rules/*) return 1 ;;
  esac
  [[ $p == */* || $base == *.* || -e $abs ]] || return 1
  lower=${p,,}
  IFS=/ read -r -a segs <<<"$lower"
  for seg in "${segs[@]}"; do
    case $seg in
    *secret* | *password* | *passwd* | *apikey* | *api_key*) return 0 ;;
    esac
  done
  lower=${base,,}
  if [[ $lower == *token* ]]; then
    case $lower in
    *.py | *.r | *.sh | *.bash | *.js | *.ts | *.jsx | *.tsx | *.rs | *.lua | *.go | *.c | *.h | *.cpp | *.java | *.rb | *.pl | *.md | *.qmd | *.rmd | *.bats) return 1 ;;
    esac
    return 0
  fi
  return 1
}

post_edit_bytes() {
  HOOK_INPUT=$payload python3 - "$1" 2>/dev/null <<'PY'
import json, os, sys

ti = json.loads(os.environ["HOOK_INPUT"]).get("tool_input", {})
if ti.get("content") is not None:
    print(len(ti["content"].encode()))
    raise SystemExit(0)
old, new = ti.get("old_string"), ti.get("new_string")
if old is None or new is None:
    raise SystemExit(3)
try:
    text = open(sys.argv[1]).read()
except OSError:
    raise SystemExit(3)
text = text.replace(old, new) if ti.get("replace_all") else text.replace(old, new, 1)
print(len(text.encode()))
PY
}

secret_hit=""
case $tool in
Read | Edit | Write | MultiEdit | NotebookEdit)
  is_secret_path "$file" && secret_hit=$file
  ;;
Bash)
  flat=${cmd//[\"\'\`]/ }
  flat=${flat//[;&|<>\(\)=\{\},]/ }
  read -r -d '' -a words <<<"$flat"
  wdir=${cwd:-.}
  prev=""
  for word in "${words[@]}"; do
    if [[ $prev == cd ]]; then
      # shellcheck disable=SC2016
      case $word in
      /*) wdir=$word ;;
      '~') wdir=$HOME ;;
      '~'/* | '$HOME'/* | '${HOME}'/*) wdir=$HOME/${word#*/} ;;
      -*) ;;
      *) wdir=$wdir/$word ;;
      esac
    fi
    prev=$word
    [[ $word != -* ]] || continue
    while [[ $word == ?*[*?] ]]; do word=${word%?}; done
    if is_secret_path "$word" "$wdir"; then
      secret_hit=$word
      break
    fi
  done
  ;;
esac
if [[ -n $secret_hit ]]; then
  want secrets
  decide ask "$secret_hit matches a secret-file pattern: the user confirms this access."
fi

lower_file=${file,,}
case $tool in
Read)
  case $lower_file in
  *.pdf)
    if ! injected pdf && [[ -r $rules_dir/pdf.md ]]; then
      want pdf
      decide deny "Classify this PDF before reading it natively: run detect-pdf \"$file\" --analyze --json, then follow the routing of ~/.claude/rules/pdf.md."
    fi
    ;;
  *.docx) want docx ;;
  esac
  ;;
Edit | Write | MultiEdit)
  case $file in
  "$HOME"/.claude/memory/*)
    want memory
    decide deny "Memory is written at its resolved path, never through the ~/.claude/memory link, where the harness rewrites the frontmatter and asks to compact the index: write $HOME/dotfiles/claude/.claude/memory/${file#"$HOME"/.claude/memory/} instead, reading it at that path first when it exists."
    ;;
  "$HOME"/dotfiles/claude/.claude/memory/*)
    want memory
    index=$HOME/dotfiles/claude/.claude/memory/MEMORY.md
    if [[ ! -e $file && $file != "$index" && -r $index ]] && lines=$(wc -l <"$index") && ((lines > index_line_cap)); then
      decide deny "The memory index is at $lines lines, over the $index_line_cap-line ceiling that keeps a margin below the 200 lines past which the harness cuts the loaded index: add no entry until it is pruned. Apply the admission test of $rules_dir/memory.md first, since a mechanism whose firing already produces the behaviour needs no note, then prune MEMORY.md and the files it indexes, or edit an existing memory instead of adding one."
    fi
    if [[ $tool == Write && ! -e $file && $file != "$index" ]]; then
      decide ask "New memory file: apply the admission test of $rules_dir/memory.md before it is written. Does the firing of a mechanism (hook, permission, setting, rules file, skill) already produce the behaviour? Does git history or blame already carry the fact? What consumes this note, and when? If a mechanism or git answers, or nothing consumes it, write nothing and name the candidate in the reply."
    fi
    ;;
  esac
  case $file in
  */.claude/PLAN.md | */PLAN.md)
    if [[ -f $file ]] && plan_bytes=$(wc -c <"$file" 2>/dev/null) && ((plan_bytes > plan_cap)) &&
      new_bytes=$(post_edit_bytes "$file") && ((new_bytes > plan_bytes)); then
      decide deny "$file is at $plan_bytes bytes, over the $plan_cap-byte ceiling: a write that takes it further over is refused, and one that cuts it back passes. Past about 5,000 tokens a file comes back from a compaction as a path reference with no content, so the compact instruction of inject-project-context.sh then pays a full re-read of the plan for the rest of the session. The plan holds the current intent alone, and the record of what happened belongs to the design note beside it, to the commit message and to git blame; bringing it under the ceiling is a prune pass the user runs."
    fi
    ;;
  esac
  case $file in
  */.claude/*.md | */CLAUDE.md | */AGENTS.md | */_meta/notes/*.md) want claude-files ;;
  esac
  case $file in
  *.bats)
    if ! injected bats-skill; then
      seal bats-skill
      context="Call the Skill tool on bats-testing-patterns before writing this suite, then retry this edit: it carries the forms the suites here follow, among them run ! for a negative assertion with bats_require_minimum_version 1.5.0 at the top of the file, the stub and fixture patterns, and the rule that a failure path is covered and not only the happy one. For a file under claude/, the name is claude:bats-testing-patterns."
      decide deny "$context"
    fi
    ;;
  esac
  ;;
Agent | Task)
  want agents
  ;;
Bash)
  joined=""
  comment_start='(^|[[:space:];&|(])#'
  while [[ $cmd == *$'\\\n'* ]]; do
    before=${cmd%%$'\\\n'*}
    cmd=${cmd#*$'\\\n'}
    joined+=$before
    if [[ ${before##*$'\n'} =~ $comment_start || $before == *\\ ]]; then
      joined+=$'\\\n'
    fi
  done
  cmd=$joined$cmd
  cmd_prefix='(if|then|elif|else|while|until|do|time|!|\{)[[:space:]]+'
  cmd_prefix+='|[A-Za-z_][A-Za-z0-9_]*=("[^"]*"|'\''[^'\'']*'\''|[^[:space:];&|()"'\'']*)[[:space:]]+'
  cmd_prefix+='|sudo[[:space:]]+(-A[[:space:]]+(bash[[:space:]]+-c[[:space:]]+["'\''][[:space:]]*)?)?'
  cmd_prefix+='|timeout[[:space:]]+[^[:space:]]+[[:space:]]+'
  cmd_prefix+='|showboat[[:space:]]+(--workdir[[:space:]]+[^[:space:]]+[[:space:]]+)?exec[[:space:]]+[^[:space:]]+[[:space:]]+[^[:space:]]+[[:space:]]+["'\''][[:space:]]*'
  seg_start='(^|[;&|('$'\n'']|&&|\|\||\$\()[[:space:]]*('$cmd_prefix')*'
  word_end='([[:space:];&|<>)"'\'']|$)'
  install_cmd='(apt|apt-get|systemctl)[[:space:]]'
  install_cmd+="|stow$word_end"
  install_cmd+='|claude[[:space:]]+plugin[[:space:]]+install'
  install_cmd+='|(uv[[:space:]]+)?pip3?[[:space:]]+install'
  install_cmd+='|uv[[:space:]]+(tool|python)[[:space:]]+(install|upgrade)'
  install_cmd+='|cargo[[:space:]]+install'
  install_cmd+='|npm[[:space:]]+(install|i)[[:space:]]+(-g|--global)'
  install_cmd+='|snap[[:space:]]+(install|refresh)'
  install_cmd+='|ln([[:space:]]+-[^[:space:]]+)*[[:space:]]+(-[a-zA-Z]*s[a-zA-Z]*|--symbolic)'"$word_end"
  install_cmd+="|([^[:space:];&|=()\"']*/)?sys-update$word_end"
  askpass_run='((bash|sh)([[:space:]]+-[a-mo-zA-Z]+)*[[:space:]]+)?["'\'']?([^[:space:];&|=]*/)?(sudo-askpass|\$\{?SUDO_ASKPASS\}?)["'\'']?([[:space:];&|<>)]|$)'
  [[ $cmd =~ ${seg_start}${askpass_run} ]] &&
    decide deny "Running sudo-askpass prints the password into the conversation and the transcript: test the dialog with sudo -A -v instead."
  [[ $cmd =~ (^|[^[:alnum:]_-])(detect-pdf|pdf2md|pdftotext|pdfinfo|pdftoppm)([^[:alnum:]_-]|$) || ${cmd,,} =~ \.pdf([^[:alnum:]]|$) ]] && want pdf
  [[ $cmd =~ ${seg_start}(libreoffice|soffice)([[:space:]]|$) || ${cmd,,} =~ \.docx([^[:alnum:]]|$) ]] && want docx
  if [[ $cmd =~ ${seg_start}(${install_cmd}) ]]; then
    want install
    if ! injected install && [[ -r $rules_dir/install.md ]]; then
      decide deny "This call is refused so that rules/install.md is read before the command runs: apply it, then retry. A retry is refused again only while the file has not been delivered whole."
    fi
  fi
  [[ $cmd =~ ${seg_start}(/snap/bin/)?(chromium|chromium-browser|firefox)([[:space:]]|$) ]] && want chromium
  [[ $cmd =~ ${seg_start}showboat${word_end} ]] && want showboat
  ;;
esac

((${#wanted[@]} > 0)) || [[ -n $decision ]] || exit 0

declare -A seen=()
delivered=()
names=()
for name in "${wanted[@]}"; do
  [[ -z ${seen[$name]:-} ]] || continue
  seen[$name]=1
  [[ -r $rules_dir/$name.md ]] && names+=("$name")
done
pointers=""
for i in "${!names[@]}"; do
  name=${names[i]}
  src=$rules_dir/$name.md
  body=$(awk 'NR == 1 && /^---$/ {fm = 1; next} fm && /^---$/ {fm = 0; next} !fm' "$src")
  block="=== rules/$name.md, injected by inject-rules.sh ==="$'\n'"$body"
  pointer="=== rules/$name.md not injected (size cap): read $src before acting on this call ==="
  left=$((${#names[@]} - i - 1))
  if [[ -n $context ]] && ((${#context} + ${#pointers} + ${#block} + 2 + left * (${#pointer} + 16) > cap)); then
    pointers+=$'\n\n'$pointer
    continue
  fi
  context=${context:+$context$'\n\n'}$block
  delivered+=("$name")
done
context+=$pointers

[[ -n $context || -n $decision ]] || exit 0

umask 077
if ((${#delivered[@]} > 0)); then
  { printf '%s\n' "${delivered[@]}" >>"$marker"; } 2>/dev/null || true
  {
    mkdir -p "$log_dir" &&
      for name in "${delivered[@]}"; do
        printf '%s\t%s\t%s\t%s\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$session" "inject${decision:+-$decision}" "$rules_dir/$name.md" "${file:-$tool}"
      done >>"$log_dir/instructions.log"
  } 2>/dev/null || true
fi

jq -n --arg d "$decision" --arg r "$reason" --arg c "$context" '{
  hookSpecificOutput: (
    {hookEventName: "PreToolUse"}
    + (if $d == "" then {} else {permissionDecision: $d, permissionDecisionReason: $r} end)
    + (if $c == "" then {} else {additionalContext: $c} end)
  )
}'
