#!/usr/bin/env bash
set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 0

payload=$(cat)
fields=$(printf '%s' "$payload" | jq -r '[.session_id // "", .agent_id // "", .tool_name // "", .tool_input.file_path // "", .cwd // "", .tool_input.command // ""] | map(gsub("\u001f"; " ")) | join("\u001f")' 2>/dev/null) || exit 0
IFS=$'\x1f' read -r -d '' session agent tool file cwd cmd <<<"$fields"
cmd=${cmd%$'\n'}

[[ $session =~ ^[A-Za-z0-9_-]+$ ]] || exit 0

runtime="${XDG_RUNTIME_DIR:-/tmp}"
marker="$runtime/claude-code-peers-$session"
unread=$'\x1e'

declare -A top_of=()
git_top() {
  local dir=$1
  while [[ $dir == */* && ! -d $dir ]]; do
    dir=${dir%/*}
  done
  dir=${dir:-/}
  [[ -n ${top_of[$dir]+set} ]] || top_of[$dir]=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)
  REPLY=${top_of[$dir]}
}

repo_of() {
  local top parent
  git_top "$1"
  top=$REPLY
  [[ $top == */.claude ]] || return 0
  parent=${top%/.claude}
  git_top "$parent"
  [[ $REPLY == "$parent" ]] || REPLY=$top
}

declare -A modified=()
read_status() {
  local entries entry
  mapfile -d '' -t entries < <(git --no-optional-locks -C "$1" status --porcelain=v1 -z --no-renames --untracked-files=all 2>/dev/null)
  for entry in "${entries[@]}"; do
    modified["$1/${entry:3}"]=1
  done
}

resolve() {
  [[ -n $2 && $2 != *"$unread"* ]] || return 1
  case $2 in
  \~) REPLY=$HOME ;;
  \~/*) REPLY=$HOME/${2#??} ;;
  /*) REPLY=$2 ;;
  *)
    [[ -n $1 ]] || return 1
    REPLY=$1/$2
    ;;
  esac
}

commit_dirs() {
  command -v shfmt >/dev/null 2>&1 || return 0
  local calls call words dir=$cwd gdir i
  mapfile -d '' -t calls < <(printf '%s' "$cmd" | shfmt -ln bash --to-json 2>/dev/null | jq -j '
    def lit:
      if .Type == "Lit" or .Type == "SglQuoted" then .Value // ""
      elif .Type == "DblQuoted" then
        [.Parts[]? | if .Type == "Lit" then .Value else null end]
        | if any(. == null) then null else add // "" end
      else null end;
    .. | objects | select(.Type? == "CallExpr")
    | [.Args[]? | [.Parts[]? | lit] | if any(. == null) then "\u001e" else add // "" end]
    | join("\u001f") + "\u0000"' 2>/dev/null)
  for call in "${calls[@]}"; do
    words=()
    IFS=$'\x1f' read -r -d '' -a words < <(printf '%s' "$call")
    case ${words[0]-} in
    cd | pushd)
      if ((${#words[@]} == 1)); then
        dir=$HOME
      elif [[ ${words[1]} != -* ]] && resolve "$dir" "${words[1]}"; then
        dir=$REPLY
      else
        dir=""
      fi
      ;;
    git)
      gdir=$dir
      for ((i = 1; i < ${#words[@]}; i++)); do
        case ${words[i]} in
        -C)
          ((i++))
          if resolve "$gdir" "${words[i]-}"; then gdir=$REPLY; else gdir=""; fi
          ;;
        -c | --git-dir | --work-tree | --namespace) ((i++)) ;;
        -*) ;;
        *) break ;;
        esac
      done
      [[ ${words[i]-} == commit && -n $gdir ]] && dirs+=("$gdir")
      ;;
    esac
  done
}

dirs=()
case $tool in
Edit | Write)
  moment="write"
  [[ -n $file ]] || exit 0
  real=$(realpath -m -- "$file" 2>/dev/null) || exit 0
  dirs=("${real%/*}")
  ;;
Bash)
  moment=commit
  [[ $cmd == *commit* ]] || exit 0
  commit_dirs
  ;;
*) exit 0 ;;
esac

tops=()
declare -A listed_top=()
for dir in "${dirs[@]}"; do
  repo_of "$dir"
  [[ -n $REPLY && $REPLY != *[$'\t\n']* && -z ${listed_top[$REPLY]-} ]] || continue
  listed_top[$REPLY]=1
  tops+=("$REPLY")
done
((${#tops[@]} > 0)) || exit 0

notice() {
  local listing peers peer sid name peer_cwd line seal here journal path files top status_read report="" ask
  local journaled seals=()
  local -A notified=() shown

  listing=$(timeout 10 claude agents --json 2>/dev/null) || return 0
  mapfile -t peers < <(printf '%s' "$listing" | jq -r --arg self "$session" '
    .[] | select(.sessionId != null and .sessionId != $self)
    | [.sessionId, .name // .sessionId, .cwd // ""]
    | map(gsub("[\u001f\n]"; " ")) | join("\u001f")' 2>/dev/null)
  ((${#peers[@]} > 0)) || return 0

  if [[ -f $marker && -r $marker ]]; then
    while IFS= read -r line; do
      [[ -n $line ]] && notified[$line]=1
    done <"$marker"
  fi

  for top in "${tops[@]}"; do
    status_read=0
    for peer in "${peers[@]}"; do
      IFS=$'\x1f' read -r sid name peer_cwd <<<"$peer"
      [[ $sid =~ ^[A-Za-z0-9_-]+$ ]] || continue
      seal="$sid"$'\t'"$top"$'\t'"$moment"
      [[ -z ${notified[$seal]-} ]] || continue

      here=0
      if [[ -n $peer_cwd ]]; then
        repo_of "$peer_cwd"
        [[ $REPLY != "$top" ]] || here=1
      fi
      journaled=()
      journal="$runtime/claude-code-writes-$sid.log"
      if [[ -r $journal ]]; then
        while IFS=$'\t' read -r _ path; do
          [[ $path == /* ]] || continue
          repo_of "${path%/*}"
          [[ $REPLY == "$top" ]] || continue
          here=1
          journaled+=("$path")
        done <"$journal"
      fi
      ((here)) || continue

      if ((status_read == 0 && ${#journaled[@]} > 0)); then
        status_read=1
        read_status "$top"
        git_top "$top/.claude"
        [[ $REPLY != "$top/.claude" ]] || read_status "$REPLY"
      fi
      files=""
      shown=()
      for path in "${journaled[@]}"; do
        [[ -n ${modified[$path]-} && -z ${shown[$path]-} ]] || continue
        shown[$path]=1
        files+="${files:+, }${path#"$top"/}"
      done

      report+=$'\n'"- $name, in $top${files:+ (written by it and still modified: $files)}"
      seals+=("$seal")
    done
  done
  ((${#seals[@]} > 0)) || return 0

  (
    umask 077
    printf '%s\n' "${seals[@]}" >>"$marker"
  ) 2>/dev/null || return 0

  if [[ $moment == write ]]; then
    ask="send each session named above one message giving the files you expect to touch in this repository, the shared ones included (.agents/plan/PLAN-DEFERRED.md or a legacy .claude/DEFERRED.md, memory), asking for a reply only if that overlaps with its work, and saying that you will announce the start and the end of each commit."
  else
    ask="send each session named above a message saying that your commit starts and which files it takes, asking for a reply only if that overlaps with its work; send another one when the commit has ended."
  fi

  jq -n --arg r "peer notice: other Claude sessions are working in a repository this call writes to.$report
Before retrying, load SendMessage (ToolSearch, query select:SendMessage) and $ask Send nothing again to a session that already has this information, a reply you gave to its own message included. Then retry this same call: this refusal is given once, and no reply is awaited." '{
    hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $r, additionalContext: $r}
  }'
  exit 0
}

prek_running() {
  local pids pid dir
  mapfile -t pids < <(pgrep -x -u "$EUID" prek 2>/dev/null)
  for pid in "${pids[@]}"; do
    dir=$(readlink "/proc/$pid/cwd" 2>/dev/null) || continue
    repo_of "$dir"
    [[ -z $REPLY || -z ${listed_top[$REPLY]-} ]] || return 0
  done
  return 1
}

[[ -n $agent ]] || notice

if [[ $moment == write ]]; then
  while prek_running; do
    sleep 0.5
  done
fi
exit 0
