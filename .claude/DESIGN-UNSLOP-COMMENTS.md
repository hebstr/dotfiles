# DESIGN-UNSLOP-COMMENTS.md

Design note on automating the "no comments in code" discipline of `claude/.claude/rules/code.md`, section "Comments and code text", decided 2026-12-05.
Nothing is implemented.

## A detector, then a skill, then a hook on new writes

Approved by the user on 2026-12-05.

1. `bin/.local/bin/comment-lint.py`, a `uv run --script` file pinning `tree-sitter-language-pack==1.29.0`, with bats tests in `_meta/tests/` that include the trap cases listed below.
   - It reports each comment as allowed or candidate.
   - The allowed list is closed and mirrors `rules/code.md`: section headers, API documentation, lines a tool reads.
     A form it does not know is a candidate, a wrong candidate costing one triage decision where a wrong allowance is silent.
   - It names the files it could not analyse reliably (parse error, unknown language).
   - The language comes from the extension, then from the shebang.
   - A verify mode compares the syntax tree without its comments, before and after.
2. A skill, `unslop-comments`, user-invocable only, on the model of `prune`.
   - It takes the inventory from the detector and reads each flagged file whole.
   - Each candidate gets a fate: deletion, tracking note, rule, or a fix of the code.
   - A WHY is checked to be true before it moves: the `site-alisp` pass of 2026-12-05 met a comment justifying an `!important` by the wrong cause, repeated in a tracking note.
   - Before a deletion it checks that nothing reads the comment.
   - The user validates the table of fates, then the skill applies it.
   - Where the tree comparison does not hold, it compares compiled output or runs the suite, else it reports the change as unproven.
3. A `PreToolUse` hook on added lines, on the model of `prose-lint-pretool.sh`.
   It waits for two real triage passes in which the detector missed no comment and reported no non-comment.

## The default scope

- Configuration files (YAML, TOML, JSONC) are out, and inventoried when named.
- In a `.qmd`, executable chunks and raw blocks such as `{=typst}` count, display-only code blocks do not.
- Vendored trees (`_extensions/` in a consuming project, `node_modules`, `rv`, `.venv`, `dotfiles/agents/`) are out, and scanned when named.
- `.bats` suites are out, the debt staying closed (`feedback_bats_comment_carve_out`).

## The name is `unslop-comments`

Ruled by the user on 2026-12-05, against the proposed `triage-comments`.
The third-party `unslop` UI-design skill is not in use and will probably be renamed `unslop-ui`.
That third-party skill is `heydamir/unslop`, and no installed skill carried the name `unslop` on 2026-12-05.

## Why a detector shared by two consumers

The user asked for the pass by hand on 2026-08-23, 2026-09-22, 2026-12-03 and 2026-12-05, a comment rule being in place each time.
That rule admitted narrow exceptions until `ae51913` (2026-09-22), which also added the self-check, so only the last two requests came after both.
The shape follows `prose-lint` (one script, a `PreToolUse` hook judging added lines), `refs-lint.py` (a `uv` script serving a skill) and `prune` (an inventory validated before any cut).
A deterministic check is the first route of `rules/claude-files.md`, section "Where a new instruction goes".

## Measurements of 2026-12-05 chose tree-sitter

The tracked files measured are those of `dotfiles` and of the repositories under `~/Documents/{des,packages,services,m2}`, the tree comparison leaving out their vendored `_extensions/`.
The trap cases ran on Pygments 2.17.2 (system) and 2.21.0, the tracked files on 2.21.0.
The corpus and the probe scripts are not in the repository: the corpus is to be rebuilt from the cases below.

The trap cases, each real comment and each lookalike carrying its own marker: shell expansions (`${v#x}`, `${#a[@]}`, `$#`), heredocs, comments inside `$(…)` and backticks, strings and raw strings holding the marker, URLs, template and regex literals in JS, nested block comments in Rust and Typst, long brackets in Lua, dollar quoting in SQL, `url(...)` in CSS, POD and `s#a#b#` in Perl, YAML block scalars.

```
| Case | tree-sitter-language-pack 1.29.0 | Pygments |
|---|---|---|
| trap cases, real comments | all found | missed in SCSS; Rust `///` returned as a docstring token; no Typst lexer in 2.17.2, a nested comment missed in 2.21.0 |
| trap cases, lookalikes reported | `//` in a plain CSS file | `s#a#b#` and a heredoc line in Perl, dollar quoting in SQL |
| tracked R, Python, TOML, YAML | same comment lines | same comment lines |
| tracked Lua, 387 files | no parse error | 2853 comment lines fewer |
| tracked SCSS, 61 files | parse errors in 58, 2 comment lines missed | 48 comment lines fewer |
```

The tracked files include vendored copies of the `hebstr` extensions.
In tracked bash, Pygments also reports the arithmetic base prefix of `((10#$x > y))` as a comment, a trap case to add to the corpus.

Comment node types are not uniform: SQL block comments are `marginalia`, Perl documentation is `pod`, the others hold `comment` in their name.
A filter on `comment` alone misses every SQL `/* */` block.

Removing every comment node left the tree identical in the R, bash, Python and YAML files tried.
It did not on 31 of 66 `.bats` suites, and each SCSS file tried parsed with errors.

The `markdown` grammar returns each fenced block of a `.qmd` with its info string, including one nested in a callout, which separates `{r}` and `{=typst}` from a display `r` block.

The dependency costs a download of compiled grammar libraries into `~/.cache/tree-sitter-language-pack` on first use, and about 0.1 s per call offline against 0.03 s for the system Pygments.

## Rejected routes

### A skill alone, the model reading each file

The inventory's completeness cannot be checked, and it allows neither the hook nor a mechanical proof.

### `uncomment` (`polylint/uncomment`) as the detector

Its `scan` subcommand is a read-only inventory in JSONL.
Judged from its source at 3.12.2, never run, the auto mode classifier having refused a sandboxed execution:

- SQL declares the node `comment` alone, so `marginalia` blocks would be missed (inferred);
- no parse error test was found;
- the language comes from the file name, never from a shebang;
- neither Typst nor `.qmd` chunks were found.

A wrapper would have to parse the files again.

### `silence-cli`

Its documentation shows no inventory mode.

### Pygments, which adds no dependency

It misses more in Lua and SCSS, has no Typst lexer in the system version, and gives no tree for the proof or the chunks.

### Doing nothing

The rule exists and the pass was still asked for by hand.

## Open points

- Not tested: that every comment tree-sitter misses comes with a parse error.
  The skill can recover by reading, the hook cannot, hence its condition.
- Not tested: JSONC, comments in a `.qmd` YAML front matter, and the hook's behaviour when the first use finds no network.
- The exact shape of a section header is not decided.
  Shapes seen in `dotfiles`: `### X ----`, `// X ----`, `# ---- X ----`.
- Whether LuaLS `---` blocks, JSDoc `/**` blocks and shell function headers count as API documentation is not decided.
- The list of tool-read directives is to be written with the detector.
- Whether the "No comments in code" line of `CLAUDE.md` goes once the hook exists is not decided.
- A `prek` hook over whole repositories is out of scope: the existing stock would block commits.
