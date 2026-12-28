#!/usr/bin/env bash
set -Eeuo pipefail
export LC_ALL=C

readonly ZERO=0000000000000000000000000000000000000000
readonly SYNCTHING_CONFIG="$HOME/.config/syncthing/config.xml"
readonly SENTINEL=history-rehearsal-sentinel

die() {
  printf 'rewrite: %s\n' "$*" >&2
  exit 1
}

step() {
  printf '\n== %s\n' "$*"
}

usage() {
  die 'usage: rewrite.sh rehearse <repository> | rewrite.sh run <repository> <HEAD announced by rehearse> <new backup directory>'
}

on_exit() {
  [[ -z ${tmp:-} ]] || rm -rf -- "$tmp"
  if [[ -n ${restore_backup:-} ]]; then
    printf '\nrewrite: stopped after the backup. Restore with:\n  mv %q %q && cp -a %q %q\n' \
      "$restore_repo/.git" "$restore_backup/replaced.git" "$restore_backup/.git" "$restore_repo/.git" >&2
  fi
}

g() {
  git -C "$repo" -c core.quotePath=false "$@"
}

attempt() {
  set +e
  out=$(
    set -e
    "$@" 2>&1
  )
  status=$?
  set -e
}

# --- plan ---

read_plan() {
  local file=$1 text key rest number=0
  plan_tip=''
  squash_first=()
  squash_last=()
  squash_message=()
  reword_rev=()
  reword_message=()
  purge_paths=()
  identity_name=''
  identity_email=''
  [[ -f $file ]] || die "no plan file at $file"
  while IFS= read -r text || [[ -n $text ]]; do
    number=$((number + 1))
    [[ $text != *$'\r'* ]] || die "plan line $number: carriage return"
    [[ -n ${text//[[:space:]]/} && $text != '#'* ]] || continue
    key=${text%% *}
    rest=${text#"$key"}
    rest=${rest# }
    case $key in
    tip)
      [[ -z $plan_tip && $rest =~ ^[0-9a-f]{7,40}$ ]] || die "plan line $number: expected one 'tip <hash>'"
      plan_tip=$rest
      ;;
    squash)
      [[ $rest =~ ^([0-9a-f]{7,40})\ +([0-9a-f]{7,40})\ +([^\ ].*)$ ]] ||
        die "plan line $number: expected 'squash <first> <last> <message>'"
      squash_first+=("${BASH_REMATCH[1]}")
      squash_last+=("${BASH_REMATCH[2]}")
      squash_message+=("${BASH_REMATCH[3]}")
      ;;
    reword)
      [[ $rest =~ ^([0-9a-f]{7,40})\ +([^\ ].*)$ ]] || die "plan line $number: expected 'reword <commit> <message>'"
      reword_rev+=("${BASH_REMATCH[1]}")
      reword_message+=("${BASH_REMATCH[2]}")
      ;;
    purge)
      [[ -n $rest && $rest != /* ]] || die "plan line $number: expected 'purge <path from the top of the repository>'"
      purge_paths+=("$rest")
      ;;
    identity)
      [[ -z $identity_name && $rest =~ ^([^\<\>]*[^\<\>\ ])\ +\<([^\<\>]+)\>$ ]] ||
        die "plan line $number: expected one 'identity <name> <email in angle brackets>'"
      identity_name=${BASH_REMATCH[1]}
      identity_email=${BASH_REMATCH[2]}
      ;;
    *) die "plan line $number: unknown instruction '$key'" ;;
    esac
  done <"$file"
  [[ -n $plan_tip ]] || die 'the plan has no tip'
  ((${#squash_first[@]} + ${#reword_rev[@]} + ${#purge_paths[@]} > 0)) || die 'the plan changes nothing'
  [[ -z $identity_name ]] || ((${#squash_first[@]} > 0)) || die 'an identity applies to squashed commits, and the plan has none'
}

# --- preconditions ---

check_repository() {
  local top dirty remote ref kind worktrees header commit file merges link
  top=$(g rev-parse --show-toplevel) || die "$repo is not a work tree"
  [[ $top == "$repo" ]] || die "$repo is not the top of a work tree"
  [[ -d $repo/.git && ! -L $repo/.git ]] || die "$repo/.git is not a plain directory"
  link=$(find "$repo/.git" -path "$repo/.git/hooks" -prune -o -type l -print -quit)
  [[ -z $link ]] || die "$link is a link inside .git: a copy would share what it points to"
  [[ -z $(g config --local --get core.worktree || true) ]] || die 'core.worktree is set'
  branch=$(g symbolic-ref -q HEAD) || die 'HEAD is detached'
  [[ $(g rev-parse --is-shallow-repository) == false ]] || die 'the clone is shallow'
  [[ ! -e $repo/.git/objects/info/alternates ]] || die 'objects are borrowed from another repository (alternates)'
  worktrees=$(g worktree list)
  [[ $worktrees != *$'\n'* ]] || die 'a linked worktree exists'
  [[ ! -e $repo/.git/filter-repo ]] || die '.git/filter-repo already exists'
  [[ ! -e $repo/.filter-repo-rs.toml ]] || die 'a .filter-repo-rs.toml would change the purge'
  for file in .claude/history-plan .claude/history-map.tsv; do
    g check-ignore -q "$file" || die "$file is not ignored by git"
  done
  [[ ! -e $repo/.claude/history-map.tsv ]] || die '.claude/history-map.tsv exists from an earlier rewrite: move it aside'
  dirty=$(g --no-optional-locks status --porcelain)
  [[ -z $dirty ]] || die 'the work tree is not clean'
  old_head=$(g rev-parse HEAD)
  [[ $(g rev-parse --verify -q "$plan_tip^{commit}") == "$old_head" ]] || die "HEAD is not at the tip of the plan ($plan_tip)"

  mapfile -t remotes < <(g remote)
  while IFS= read -r ref; do
    [[ $ref != "$branch" ]] || continue
    kind=''
    for remote in "${remotes[@]}"; do
      [[ $ref != "refs/remotes/$remote/HEAD" ]] || kind='symbolic'
      [[ $ref != "refs/remotes/$remote/${branch#refs/heads/}" ]] || kind='tracking'
    done
    [[ -n $kind ]] || die "unsupported ref: $ref"
    [[ $kind != tracking ]] || g merge-base --is-ancestor "$ref" HEAD ||
      die "$ref holds commits HEAD does not: integrate them first"
  done < <(g for-each-ref --format='%(refname)')

  merges=$(g rev-list --merges HEAD)
  [[ -z $merges ]] || die 'the history holds a merge'
  mapfile -t commits < <(g rev-list --reverse --topo-order HEAD)
  signed=()
  headed=()
  for commit in "${commits[@]}"; do
    header=$(g cat-file commit "$commit" | sed -n '1,/^$/p')
    [[ $header != *$'\nencoding '* ]] || die "$commit declares a message encoding"
    [[ $header != *$'\ngpgsig'* ]] || signed+=("$commit")
    [[ -z $(awk '/^$/ { exit } /^ / { next } $1 !~ /^(tree|parent|author|committer|gpgsig|gpgsig-sha256)$/ { print $1 }' <<<"$header") ]] ||
      headed+=("$commit")
  done
}

check_remotes() {
  local remote held
  for remote in "${remotes[@]}"; do
    held=$(g ls-remote "$remote" "$branch") || die "cannot ask $remote what it holds"
    [[ -n $held ]] || continue
    g merge-base --is-ancestor "${held%%$'\t'*}" HEAD 2>/dev/null ||
      die "$remote holds commits HEAD does not: integrate them first"
  done
}

index_of() {
  local full i
  full=$(g rev-parse --verify -q "$1^{commit}") || die "unknown commit: $1"
  for i in "${!commits[@]}"; do
    if [[ ${commits[i]} == "$full" ]]; then
      printf '%s' "$i"
      return
    fi
  done
  die "$1 is not in the history of HEAD"
}

resolve_plan() {
  local i j first last
  local grouped=()
  group_end=()
  group_message=()
  new_message=()
  for i in "${!squash_first[@]}"; do
    first=$(index_of "${squash_first[i]}")
    last=$(index_of "${squash_last[i]}")
    ((first <= last)) || die "squash ${squash_first[i]}: the last commit is older than the first"
    for ((j = first; j <= last; j++)); do
      [[ -z ${grouped[j]:-} ]] || die "squash ${squash_first[i]}: overlaps another squash"
      grouped[j]=1
    done
    group_end[first]=$last
    group_message[first]=${squash_message[i]}
  done
  for i in "${!reword_rev[@]}"; do
    j=$(index_of "${reword_rev[i]}")
    [[ -z ${grouped[j]:-} ]] || die "reword ${reword_rev[i]}: the commit is inside a squash"
    [[ -z ${new_message[j]:-} ]] || die "reword ${reword_rev[i]}: given twice"
    new_message[j]=${reword_message[i]}
  done
}

# --- purge selection ---

listing() {
  git --git-dir="$1" ls-tree -r -z --full-tree "$2" | tr '\0' '\n'
}

split_by_purge() {
  awk -v want="$1" -v list="$2" '
    BEGIN { while ((getline p < list) > 0) purged[++n] = p }
    {
      path = substr($0, index($0, "\t") + 1)
      hit = 0
      for (i = 1; i <= n; i++) {
        p = purged[i]
        if (path == p || (p ~ /\/$/ && index(path, p) == 1)) hit = 1
      }
      if (hit == want) print
    }'
}

regex_of() {
  local escaped
  escaped=$(printf '%s' "$1" | sed 's/[][\\.+*?(){}|^$]/\\&/g')
  if [[ $1 == */ ]]; then
    printf '^%s' "$escaped"
  else
    printf '^%s$' "$escaped"
  fi
}

record_history() {
  local commit path hits
  for commit in "${commits[@]}"; do
    listing "$repo/.git" "$commit"
  done | sort -u >"$work/all"
  : >"$work/purge"
  ((${#purge_paths[@]} == 0)) || printf '%s\n' "${purge_paths[@]}" >"$work/purge"
  listing "$repo/.git" HEAD >"$work/tip"
  for path in "${purge_paths[@]}"; do
    printf '%s\n' "$path" >"$work/one"
    hits=$(split_by_purge 1 "$work/one" <"$work/all")
    [[ -n $hits ]] || die "purge $path: no commit holds it (a directory is written with a trailing slash)"
    hits=$(split_by_purge 1 "$work/one" <"$work/tip")
    [[ -z $hits ]] || die "purge $path: still in the tip, remove it with a commit first"
  done
  split_by_purge 1 "$work/purge" <"$work/all" | awk '$2 == "blob" { print $3 }' | sort -u >"$work/in-purged"
  split_by_purge 0 "$work/purge" <"$work/all" | awk '$2 == "blob" { print $3 }' | sort -u >"$work/elsewhere"
  comm -23 "$work/in-purged" "$work/elsewhere" >"$work/must-vanish"
}

# --- rewrite ---

new_commit() {
  local tree=$1 parent=$2 an=$3 ae=$4 ad=$5 cn=$6 ce=$7 cdate=$8
  local parents=()
  [[ -z $parent ]] || parents=(-p "$parent")
  env GIT_AUTHOR_NAME="$an" GIT_AUTHOR_EMAIL="$ae" GIT_AUTHOR_DATE="@$ad" \
    GIT_COMMITTER_NAME="$cn" GIT_COMMITTER_EMAIL="$ce" GIT_COMMITTER_DATE="@$cdate" \
    git -C "$repo" -c i18n.commitEncoding=utf-8 commit-tree "$tree" "${parents[@]}"
}

message_of() {
  g cat-file commit "$1" | sed '1,/^$/d'
}

regroup() {
  local i=0 j last source tree parent='' original_parent='' new
  local f=()
  middle=()
  while ((i < ${#commits[@]})); do
    last=${group_end[i]:-$i}
    source=${commits[last]}
    mapfile -t f < <(g log -1 --date=raw --format='%an%n%ae%n%ad%n%cn%n%ce%n%cd' "$source")
    tree=$(g rev-parse "$source^{tree}")
    if [[ -n ${group_end[i]:-} ]]; then
      if [[ -n $identity_name ]]; then
        f[0]=$identity_name
        f[1]=$identity_email
        f[3]=$identity_name
        f[4]=$identity_email
      fi
      new=$(printf '%s\n' "${group_message[i]}" | new_commit "$tree" "$parent" "${f[@]}")
    elif [[ -n ${new_message[i]:-} ]]; then
      new=$(printf '%s\n' "${new_message[i]}" | new_commit "$tree" "$parent" "${f[@]}")
    elif [[ $parent == "$original_parent" ]]; then
      new=$source
    else
      new=$(message_of "$source" | new_commit "$tree" "$parent" "${f[@]}")
    fi
    for ((j = i; j <= last; j++)); do
      middle[j]=$new
    done
    parent=$new
    original_parent=$source
    i=$((last + 1))
  done
  new_tip=$parent
}

move_refs() {
  local remote
  g update-ref -m 'history rewrite' "$branch" "$new_tip" "$old_head" || {
    restore_backup=''
    die "$branch could not be moved from $old_head: nothing was rewritten"
  }
  for remote in "${remotes[@]}"; do
    if g symbolic-ref -q "refs/remotes/$remote/HEAD" >/dev/null; then
      g symbolic-ref -d "refs/remotes/$remote/HEAD"
    fi
    if g rev-parse --verify -q "refs/remotes/$remote/${branch#refs/heads/}" >/dev/null; then
      g update-ref -d "refs/remotes/$remote/${branch#refs/heads/}"
    fi
  done
}

purge() {
  local path old new i tip
  local copy=$work/filtered
  local args=()
  local -A filtered=()
  final=("${middle[@]}")
  ((${#purge_paths[@]} > 0)) || return 0
  for path in "${purge_paths[@]}"; do
    args+=(--path-regex "$(regex_of "$path")")
  done
  mkdir -- "$copy"
  cp -a -- "$repo/.git" "$copy/.git"
  (cd -- "$copy" && filter-repo-rs --partial --force --invert-paths "${args[@]}" >/dev/null)
  g -c gc.auto=0 -c maintenance.auto=false fetch -q --no-tags --no-write-fetch-head \
    "$copy/.git" "$branch:refs/history-purge"
  tip=$(g rev-parse --verify "refs/history-purge^{commit}")
  g update-ref -m 'history purge' "$branch" "$tip" "$new_tip"
  g update-ref -d refs/history-purge
  while read -r old new; do
    filtered[$old]=$new
  done <"$copy/.git/filter-repo/commit-map"
  for i in "${!middle[@]}"; do
    new=${filtered[${middle[i]}]:-}
    [[ -n $new ]] || die "the commit-map of filter-repo-rs lacks ${middle[i]}"
    [[ $new != "$ZERO" ]] || new=pruned
    final[i]=$new
  done
}

clean_clone() {
  local ref
  while IFS= read -r ref; do
    g update-ref -d "$ref"
  done < <(g for-each-ref --format='%(refname)' refs/replace)
  rm -rf -- "$repo/.git/filter-repo"
  if ((${#purge_paths[@]} > 0)); then
    rm -rf -- "$repo/.git/rr-cache" "$repo/.git/lost-found"
    g update-index --clear-resolve-undo
  fi
  rm -f -- "$repo/.git/ORIG_HEAD" "$repo/.git/FETCH_HEAD" "$repo/.git/COMMIT_EDITMSG"
  g reflog expire --expire=now --expire-unreachable=now --all
  g gc --prune=now --quiet
}

# --- verification ---

record() {
  git --git-dir="$1" cat-file commit "$2" | sed -E '1,/^$/{/^(author|committer) |^$/!d}'
}

mask_citations() {
  sed -E '/^$/,$ s/\b[0-9a-f]{7,40}\b/H/g'
}

expected_record() {
  local first=$1 last=$2 old=$backup/.git header
  if [[ -z ${group_end[first]:-} && -z ${new_message[first]:-} ]]; then
    record "$old" "${commits[first]}"
    return
  fi
  header=$(git --git-dir="$old" cat-file commit "${commits[last]}" | sed -n '1,/^$/p' | grep -E '^(author|committer) ')
  if [[ -n ${group_end[first]:-} ]]; then
    if [[ -n $identity_name ]]; then
      header=$(who="$identity_name <$identity_email>" awk \
        '{ print $1 " " ENVIRON["who"] " " $(NF - 1) " " $NF }' <<<"$header")
    fi
    printf '%s\n\n%s\n' "$header" "${group_message[first]}"
  else
    printf '%s\n\n%s\n' "$header" "${new_message[first]}"
  fi
}

verify() {
  local refs i=0 last new commit held expected previous='' listed dirty missing gone unreachable
  local survivors=()
  [[ $(g rev-parse 'HEAD^{tree}') == "$old_tree" ]] || die 'the tree of HEAD changed'
  [[ $(g symbolic-ref HEAD) == "$branch" ]] || die "HEAD left $branch"
  refs=$(g for-each-ref --format='%(refname)')
  [[ $refs == "$branch" ]] || die "refs other than $branch exist: $refs"
  dirty=$(g status --porcelain)
  [[ -z $dirty ]] || die 'the work tree is no longer clean'
  mapfile -t new_commits < <(g rev-list --reverse --topo-order HEAD)

  for commit in "${new_commits[@]}"; do
    listed=$(listing "$repo/.git" "$commit")
    held=$(split_by_purge 1 "$work/purge" <<<"$listed")
    [[ -z $held ]] || die "$commit still holds a purged path"
  done

  while ((i < ${#commits[@]})); do
    last=${group_end[i]:-$i}
    new=${final[i]}
    listed=$(listing "$backup/.git" "${commits[last]}")
    expected=$(split_by_purge 0 "$work/purge" <<<"$listed")
    if [[ $new == pruned ]]; then
      [[ $expected == "$previous" ]] || die "${commits[last]} was pruned although it changed a kept file"
    else
      survivors+=("$new")
      listed=$(listing "$repo/.git" "$new")
      [[ $(split_by_purge 0 "$work/purge" <<<"$listed") == "$expected" ]] || die "${commits[last]} lost or gained a path"
      cmp -s <(record "$repo/.git" "$new" | mask_citations) <(expected_record "$i" "$last" | mask_citations) ||
        die "${commits[last]} has not the expected identity, dates or message"
    fi
    previous=$expected
    i=$((last + 1))
  done
  [[ ${survivors[*]} == "${new_commits[*]}" ]] || die 'the new history does not match the plan commit for commit'

  gone=$(
    printf '%s\n' "${commits[@]}" | grep -vxF -f <(printf '%s\n' "${new_commits[@]}") || true
    cat -- "$work/must-vanish"
  )
  if [[ -n $gone ]]; then
    missing=$(g cat-file --batch-check <<<"$gone" | grep -c ' missing$' || true)
    [[ $missing -eq $(wc -l <<<"$gone") ]] || die 'old commits or purged blobs are still readable'
  fi
  unreachable=$(g fsck --unreachable --no-reflogs --no-progress)
  [[ -z $unreachable ]] || die 'unreachable objects remain'
  [[ ! -e $repo/.git/filter-repo ]] || die '.git/filter-repo came back'
  ((${#purge_paths[@]} == 0)) || [[ ! -e $repo/.git/lost-found ]] || die '.git/lost-found still holds content'
}

# --- report ---

write_map() {
  local i
  mkdir -p -- "$repo/.claude"
  {
    printf 'old\tnew\n'
    for i in "${!commits[@]}"; do
      printf '%s\t%s\n' "${commits[i]}" "${final[i]}"
    done
  } >"$repo/.claude/history-map.tsv"
}

report() {
  local i=0 last commit dropped=0 shared old=$backup/.git
  printf 'commits: %s -> %s\n' "${#commits[@]}" "${#new_commits[@]}"
  printf 'HEAD: %s -> %s (same tree)\n' "$old_head" "$(g rev-parse HEAD)"
  while ((i < ${#commits[@]})); do
    last=${group_end[i]:-$i}
    if [[ ${final[i]} == pruned ]]; then
      printf 'pruned: %s\n' "$(git --git-dir="$old" log -1 --format='%h %s' "${commits[last]}")"
    fi
    i=$((last + 1))
  done
  for commit in "${signed[@]}"; do
    g cat-file -e "$commit" 2>/dev/null || dropped=$((dropped + 1))
  done
  printf 'signatures dropped: %s\n' "$dropped"
  dropped=0
  for commit in "${headed[@]}"; do
    g cat-file -e "$commit" 2>/dev/null || dropped=$((dropped + 1))
  done
  printf 'recreated commits holding other headers (not kept): %s\n' "$dropped"
  if ((${#purge_paths[@]} > 0)); then
    printf 'purged blobs gone: %s\n' "$(wc -l <"$work/must-vanish")"
    printf 'purged content that SURVIVES because it also lives under a kept path:\n'
    shared=$(comm -12 "$work/in-purged" "$work/elsewhere")
    if [[ -z $shared ]]; then
      printf '  none\n'
    else
      split_by_purge 0 "$work/purge" <"$work/all" |
        awk 'NR == FNR { kept[$1] = 1; next } ($3 in kept) { print "  " substr($0, index($0, "\t") + 1) }' \
          <(printf '%s\n' "$shared") - | sort -u
    fi
  fi
}

# --- backup ---

synced_folders() {
  grep -o '<folder [^>]*path="[^"]*"' "$SYNCTHING_CONFIG" |
    grep -v '^<folder id="" ' |
    sed "s/.* path=\"//; s/\"\$//; s/&quot;/\"/g; s/&#34;/\"/g; s/&apos;/'/g; s/&#39;/'/g; s/&lt;/</g; s/&gt;/>/g; s/&amp;/\\&/g"
}

outside_synced() {
  local target=$1 folders synced
  [[ -r $SYNCTHING_CONFIG ]] || die "cannot read $SYNCTHING_CONFIG to rule out a synced folder"
  folders=$(synced_folders) || die 'no synced folder found, the Syncthing check cannot be trusted'
  while IFS= read -r synced; do
    synced=$(realpath -m -- "${synced/#\~/$HOME}")
    [[ $target/ != "$synced"/* ]] || die "$target is inside the synced folder $synced"
  done <<<"$folders"
}

check_backup() {
  local target
  target=$(realpath -m -- "$1")
  [[ ! -e $target ]] || die "$target already exists"
  [[ $target/ != "$repo"/* ]] || die 'the backup cannot sit inside the repository'
  outside_synced "$target"
}

# --- apply ---

apply() {
  backup=$(realpath -m -- "$1")
  check_repository
  resolve_plan
  check_backup "$backup"
  if ((${#purge_paths[@]} > 0)); then
    command -v filter-repo-rs >/dev/null || die 'filter-repo-rs is not installed'
    [[ ! -e $repo/.git/lfs ]] || die 'a purge would leave the content held by Git LFS'
  fi
  work=$(mktemp -d -p "$tmp")
  record_history
  old_tree=$(g rev-parse 'HEAD^{tree}')

  step "Backup of .git to $backup"
  mkdir -p -- "$(dirname -- "$backup")"
  mkdir -m 700 -- "$backup"
  cp -a -- "$repo/.git" "$backup/.git"
  [[ $(git --git-dir="$backup/.git" rev-parse HEAD) == "$old_head" ]] || die 'the backup does not resolve HEAD'
  restore_repo=$repo
  restore_backup=$backup

  step 'Rewriting'
  regroup
  move_refs
  purge
  clean_clone

  step 'Verifying'
  verify
  write_map
  report
}

apply_on() {
  repo=$1
  apply "$2"
}

# --- rehearsal ---

prepare_copy() {
  local copy=$1 path target pattern root
  mkdir -p -- "$copy"
  cp -a -- "$repo/.git" "$copy/.git"
  git -C "$copy" reset -q --hard
  mkdir -p -- "$copy/.claude" "$copy/.git/info"
  cp -- "$repo/.claude/history-plan" "$copy/.claude/history-plan"
  printf '\n/.claude/history-plan\n/.claude/history-map.tsv\n%s\n' "$SENTINEL" >>"$copy/.git/info/exclude"
  sentinels=("$SENTINEL")
  root=$(realpath -e -- "$copy")
  for path in "${purge_paths[@]}"; do
    if [[ $path == */ ]]; then
      target=$path$SENTINEL
    else
      target=$path
      pattern=$(printf '%s' "$path" | sed 's/[][\\*?]/\\&/g')
      printf '/%s\n' "$pattern" >>"$copy/.git/info/exclude"
    fi
    [[ ! -e $copy/$target ]] || continue
    [[ $(realpath -m -- "$copy/$target") == "$root/$target" ]] || continue
    mkdir -p -- "$(dirname -- "$copy/$target")" 2>/dev/null || continue
    sentinels+=("$target")
  done
  for target in "${sentinels[@]}"; do
    printf 'untracked\n' >"$copy/$target"
  done
}

refused() {
  local label=$1
  shift
  attempt "$@"
  ((status != 0)) || die "rehearsal: $label was accepted"
  printf 'ok: refused (%s)\n' "$label"
}

real_state() {
  g rev-parse HEAD
  g for-each-ref
  g --no-optional-locks status --porcelain
}

rehearse() {
  local real=$repo name first second synced head_one head_two before after target
  name=$(basename -- "$repo")
  check_repository
  check_remotes
  resolve_plan
  tmp=$(mktemp -d)
  outside_synced "$(realpath -e -- "$tmp")"
  before=$(real_state)
  first=$tmp/one/$name
  second=$tmp/two/$name
  prepare_copy "$first"
  prepare_copy "$second"

  step 'Refusals'
  repo=$first
  : >"$first/history-rehearsal-dirty"
  refused 'dirty work tree' check_repository
  rm -- "$first/history-rehearsal-dirty"
  synced=$(synced_folders)
  synced=${synced%%$'\n'*}
  refused 'backup in a synced folder' check_backup "${synced/#\~/$HOME}/history-rehearsal-refusal"
  refused 'existing backup directory' check_backup "$tmp"

  step 'First run, on a copy'
  attempt apply_on "$first" "$tmp/backup-one"
  printf '%s\n' "$out"
  ((status == 0)) || die 'rehearsal: the rewrite failed'
  for target in "${sentinels[@]}"; do
    [[ -f $first/$target ]] || die "rehearsal: untracked file lost: $target"
  done
  printf 'ok: untracked files survived\n'
  refused 'second run on a rewritten repository' apply_on "$first" "$tmp/backup-again"

  step 'Second run, on another copy'
  attempt apply_on "$second" "$tmp/backup-two"
  ((status == 0)) || die "rehearsal: the second rewrite failed: $out"
  head_one=$(git -C "$first" rev-parse HEAD)
  head_two=$(git -C "$second" rev-parse HEAD)
  [[ $head_one == "$head_two" ]] || die 'rehearsal: two runs give two histories'
  printf 'ok: both runs end on %s\n' "$head_one"

  step 'New history'
  git -C "$first" log --reverse --date=short --format='%h %ad %an %s'

  step 'Restore'
  repo=$real
  rm -rf -- "$first/.git"
  cp -a -- "$tmp/backup-one/.git" "$first/.git"
  rm -f -- "$first/.claude/history-map.tsv"
  [[ $(git -C "$first" rev-parse HEAD) == "$(g rev-parse HEAD)" ]] || die 'rehearsal: the backup does not restore HEAD'
  [[ -z $(git -C "$first" status --porcelain) ]] || die 'rehearsal: the restored copy is not clean'
  printf 'ok: the backup restores the old history\n'

  after=$(real_state)
  [[ $after == "$before" ]] || die 'rehearsal: the real repository changed'
  printf 'ok: the real repository is untouched\n'

  printf '\nREHEARSAL PASSED\nTo rewrite, in a terminal of your own:\n  bash %q run %q %s <new backup directory>\n' \
    "${BASH_SOURCE[0]}" "$repo" "$head_one"
}

# --- real run ---

run_rewrite() {
  local expected=$1 target=$2 real=$repo name answer head
  [[ -t 0 ]] || die 'run needs a terminal for its confirmation: it is typed by the user'
  [[ $expected =~ ^[0-9a-f]{7,40}$ ]] || usage
  name=$(basename -- "$repo")
  check_repository
  check_remotes
  resolve_plan
  check_backup "$target"
  tmp=$(mktemp -d)
  outside_synced "$(realpath -e -- "$tmp")"

  step 'Checking the plan against the announced HEAD, on a copy'
  prepare_copy "$tmp/check/$name"
  attempt apply_on "$tmp/check/$name" "$tmp/check-backup"
  ((status == 0)) || die "the rewrite of a copy failed: $out"
  head=$(git -C "$tmp/check/$name" rev-parse HEAD)
  [[ $head == "$expected"* ]] || die "this plan gives $head, not $expected: rehearse again"

  repo=$real
  printf '\n%s will be rewritten, HEAD becoming %s.\nType %s to confirm: ' "$repo" "$head" "$name"
  read -r answer || answer=''
  [[ $answer == "$name" ]] || die 'not confirmed, nothing was written'

  apply "$target"
  [[ $(g rev-parse HEAD) == "$head" ]] || die 'the result differs from the rehearsed one'
  restore_backup=''

  printf '\n'
  bash "$(dirname -- "${BASH_SOURCE[0]}")/citations.sh" "$repo" "$repo/.claude/history-map.tsv" ||
    printf 'rewrite: the search for citations failed, the rewrite itself is done\n' >&2

  step 'Done'
  printf 'map: %s\n' "$repo/.claude/history-map.tsv"
  printf 'backup, holding everything that was removed, to destroy last: %s\n' "$backup"
}

# --- main ---

[[ $# -ge 2 ]] || usage
mode=$1
repo=$(realpath -e -- "$2")
mapfile -t local_env < <(git rev-parse --local-env-vars)
unset "${local_env[@]}"
tmp=''
restore_repo=''
restore_backup=''
trap on_exit EXIT
case $mode in
rehearse)
  [[ $# -eq 2 ]] || usage
  read_plan "$repo/.claude/history-plan"
  rehearse
  ;;
run)
  [[ $# -eq 4 ]] || usage
  read_plan "$repo/.claude/history-plan"
  run_rewrite "$3" "$4"
  ;;
*) usage ;;
esac
