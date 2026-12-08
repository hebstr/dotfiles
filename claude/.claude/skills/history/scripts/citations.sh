#!/usr/bin/env bash
set -Eeuo pipefail
export LC_ALL=C

die() {
  printf 'citations: %s\n' "$*" >&2
  exit 1
}

search() {
  local status=0
  rg -uu --no-heading --with-filename --line-number \
    --glob '!**/.git/**' --glob '!history-plan' --glob '!history-map.tsv' \
    "$@" "${roots[@]}" || status=$?
  ((status < 2)) || printf 'citations: INCOMPLETE, some files could not be searched\n' >&2
}

[[ $# -eq 1 || $# -eq 2 ]] || die 'usage: citations.sh <repository> [<history map>]'
command -v rg >/dev/null || die 'rg is not installed'
repo=$(realpath -e -- "$1")
map=${2:-}
[[ -z $map || -r $map ]] || die "cannot read $map"

roots=()
inside=''
for root in "$HOME/Documents" "$HOME/dotfiles"; do
  [[ -d $root ]] || continue
  roots+=("$root")
  [[ $repo/ != "$(realpath -e -- "$root")"/* ]] || inside=1
done
[[ -n $inside ]] || roots+=("$repo")

hashes=$(mktemp)
trap 'rm -f -- "$hashes"' EXIT

printf '== Searched\n'
printf '%s\n' "${roots[@]}"

if [[ -z $map ]]; then
  url=$(git -C "$repo" remote get-url origin 2>/dev/null || true)
  slug=''
  if [[ $url =~ ^[a-z+]+://[^/]+/(.+)$ || $url =~ ^[^/]+@[^:/]+:(.+)$ ]]; then
    slug=${BASH_REMATCH[1]%/}
    slug=${slug%.git}
  fi
  printf '\n== Mentions of the repository (pins by name or tag)\n'
  if [[ -n $slug ]]; then
    search --max-columns 200 --max-columns-preview --fixed-strings --regexp "$slug"
  else
    printf 'NOT CHECKED: no origin URL that names an owner and a repository\n'
  fi
  printf '\n== Strings that resolve to a commit (file:line, string, commit)\n'
  git -C "$repo" rev-list --all | awk '{ print $1 "\t" substr($1, 1, 12) }' >"$hashes"
else
  printf '\n== Citations of a changed commit (file:line, old, new)\n'
  awk -F'\t' 'NR > 1 && $1 != $2 { print $1 "\t" ($2 == "pruned" ? $2 : substr($2, 1, 12)) }' "$map" >"$hashes"
fi

search --only-matching --field-match-separator '\t' --regexp '\b[0-9a-f]{7,40}\b' |
  awk -F'\t' -v list="$hashes" '
    BEGIN {
      while ((getline line < list) > 0) {
        split(line, f, "\t")
        for (l = 7; l <= length(f[1]); l++) {
          p = substr(f[1], 1, l)
          if (p in full && full[p] != f[1]) to[p] = "ambiguous"
          else { full[p] = f[1]; to[p] = f[2] }
        }
      }
    }
    ($3 in to) { print $1 ":" $2 "\t" $3 "\t" to[$3] }'
