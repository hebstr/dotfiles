#!/usr/bin/env bash
# opencode's plugins/claude-hooks.ts builds this payload too: keep the keys read here in step with it.
FILE=$(jq -r '.tool_input.file_path')
REAL=$(realpath "$FILE" 2>/dev/null || printf '%s' "$FILE")

[[ "$REAL" == "$PWD"/* ]] || exit 0

case "$FILE" in
*.R | *.r) air format "$FILE" && jarl check "$FILE" 2>&1 | tail -30 ;;
*.py | *.pyi | *.ipynb)
  case "$REAL" in
  */.venv/* | */site-packages/* | */rv/library/* | */_book/*) ;;
  *) {
    ruff check --fix "$FILE"
    ruff format "$FILE"
    ruff check "$FILE"
  } 2>&1 | tail -30 ;;
  esac
  ;;
*.sh | *.bash) shellharden --replace "$FILE" && shfmt -w -i 2 "$FILE" && shellcheck "$FILE" 2>&1 | tail -30 ;;
*.css | *.scss)
  case "$REAL" in
  */_site/* | */_freeze/* | *_files/libs/*) ;;
  *)
    CSS_CONFIG="$HOME/.local/share/css-gate/stylelint.config.mjs"
    CSS_OUT=$({
      stylelint --config "$CSS_CONFIG" --fix "$FILE"
      prettier --write --log-level warn "$FILE"
      stylelint --config "$CSS_CONFIG" --allow-empty-input "$FILE"
    } 2>&1)
    CSS_RC=$?
    case "$CSS_RC" in
    0 | 2) [[ -z "$CSS_OUT" ]] || printf '%s\n' "$CSS_OUT" | tail -30 ;;
    *)
      {
        printf 'css-gate cannot run: stylelint exit %s\n' "$CSS_RC"
        [[ -z "$CSS_OUT" ]] || printf '%s\n' "$CSS_OUT" | tail -30
      } >&2
      exit 2
      ;;
    esac
    ;;
  esac
  ;;
*.typ)
  if ! [[ "$REAL" =~ ^(.*/_extensions/[^/]+)/ ]] || [[ -f "${BASH_REMATCH[1]}/_extension.yml" || -f "${BASH_REMATCH[1]}/_extension.yaml" ]]; then
    typstyle -l 100 -i "$FILE" 2>&1 | tail -30
  fi
  ;;
*.sql)
  if [[ -f "$PWD/.sqlfluff" ]] || grep -q '^\[tool\.sqlfluff' "$PWD/pyproject.toml" 2>/dev/null; then
    {
      sqlfluff fix "$FILE"
      sqlfluff lint "$FILE"
    } 2>&1 | tail -30
  fi
  ;;
*.md | *.qmd)
  case "$REAL" in
  */_snaps/* | */_meta/notes/*) ;;
  */.claude/* | */memory/* | */PLAN.md | */DEFERRED.md | *-context.md | */CLAUDE.md | */rules/*.md) ;;
  */.agents/plan/*.md | */.agents/design/*.md | */.agents/handoff/*.md | */.agents/reco/*.md) ;;
  *.md) [[ -f "${REAL%.md}.Rmd" || -f "${REAL%.md}.qmd" ]] ||
    { command -v panache >/dev/null 2>&1 && panache format --force-exclude "$FILE"; } ;;
  *) command -v panache >/dev/null 2>&1 && panache format --force-exclude "$FILE" ;;
  esac
  case "$REAL" in
  */_snaps/*) ;;
  */dotfiles/claude/.claude/*) prose-lint "$FILE" 2>&1 | tail -30 ;;
  */.claude/* | *-context.md) ;;
  */.agents/plan/*.md | */.agents/design/*.md | */.agents/handoff/*.md | */.agents/reco/*.md) ;;
  *) prose-lint "$FILE" 2>&1 | tail -30 ;;
  esac
  ;;
esac
