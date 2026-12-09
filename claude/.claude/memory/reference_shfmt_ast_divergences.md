---
name: shfmt syntax tree traps for a bash command parser
description: shfmt 3.8.0 `--to-json` misreads two comment shapes (a comment ending in a backslash, a `#` glued to a substitution or array literal), which bash reads otherwise; what its tree leaves raw
metadata:
  type: reference
---

`shfmt -ln bash --to-json` (3.8.0, the apt build on Ubuntu 24.04) is the command parser of `git-write-guard.sh` since option B of `~/dotfiles/.claude/DESIGN-COMMIT-GUARD.md` (2026-09-27). Traps measured that day:

- A comment ending in a backslash (`git status # see \` then `git push` on the next line) is read as a line continuation: shfmt returns one command `git status git push`, while bash ends the comment at the newline and runs two. The comment's `Text` keeps the trailing `\` and newline, so a consumer can detect it (`any(.. | objects | select(has("Hash")) | (.Text // ""); test("\\\\\n$"))`) and treat it as a parse failure.
- An empty comment (a bare `#`, as in `stow x #`) has `Text: null`, not a string: the recipe above needs `(.Text // "")`, or jq raises and a `-j` pipe prints nothing, which a consumer reads as no calls. Measured 2026-12-09: the bare form let `stow x #` pass unseen in `inject-rules.jq` (fixed that day), and `git-write-guard.jq` still had it: a command holding `git` and an empty comment was denied with the backslash-comment reason, any other passed unjudged.
- `Lit` values stay raw: an unquoted `pu\sh` comes out as `pu\\sh` and a double-quoted `\$` keeps its backslash, so the consumer unescapes (unquoted: drop every backslash; double-quoted: only before `$`, backtick, `"`, `\` and newline). A backslash-newline outside a comment is removed by the parser.
- `$'…'` is `SglQuoted` with `Dollar: true` and the escapes undecoded in `Value`.
- A quoted heredoc delimiter gives one `Lit` body; an unquoted one gives `CmdSubst` parts for `$(…)` and backticks, which run.
- Brace expansion is never a node: `{git,}` is a plain `Lit`.
- Operator codes are numeric and undocumented; `hooks/git-write-guard.jq` is where the ones that matter are enumerated, in its redirection and heredoc tests.
- On a syntax error it exits 1 with `line:col: message` on stderr; piped into jq without `pipefail`, the failure is lost.

Measured 2026-12-09: a `#` glued to `$(…)`, `$((…))`, `$[…]`, backticks, `<(…)`, `>(…)`, `$'…'`, `@(…)` or `a=(x)` is read as a comment, while bash keeps it in the word and runs what follows a `;` on that line (`$x#`, `${x}#` and `"$(a)"#` are read correctly).
The other traps of that date, command parsing included, are in `~/dotfiles/.claude/DESIGN-UNSLOP-COMMENTS.md`, section "`shfmt` reads the shell the bash grammar cannot".

Related: [[reference_bash_tool_pitfalls]], [[feedback_shell_grep_pipefail]].
