# DESIGN-UNSLOP-COMMENTS.md

Design note on automating the "no comments in code" discipline of `claude/.claude/rules/code.md`, section "Comments and code text", decided 2026-12-05.
The three steps are implemented, the third on 2026-12-06.
The docstring of `bin/.local/bin/comment-lint.py` and `_meta/tests/comment-lint.bats` are the authority on what the detector reports, and the skill's `SKILL.md` on the procedure of a pass; this note holds what they cannot.

## A detector, then a skill, then a hook on new writes

Approved by the user on 2026-12-05.

1. The detector, `bin/.local/bin/comment-lint.py`.
   Its list of allowed forms is closed: a form it does not know is a candidate, a wrong candidate costing one triage decision where a wrong allowance is silent.
2. The skill, `claude/.claude/skills/unslop-comments/SKILL.md`, user-invocable only, on the model of `prune`.
   - A WHY is checked to be true before it moves: the `site-alisp` pass of 2026-12-05 met a comment justifying an `!important` by the wrong cause, repeated in a tracking note.
   - `identical` does not settle a cleanup on its own (accepted by the user on 2026-12-05, the review of `--verify` that day having found several false `identical`).
   - The copy `--verify` compares against is a `cp` of the working tree. `git show` would miss uncommitted changes and write through a redirect.
3. A `PreToolUse` hook on added lines, on the model of `prose-lint-pretool.sh`: `claude/.claude/hooks/unslop-comments-pretool.sh`, with its suite `_meta/tests/unslop-comments-pretool.bats`, registered beside the prose hook under the `Edit|Write` matcher of `settings.json` and run after it by the opencode plugin `claude-hooks.ts`.
   It waited for two real triage passes in which the detector missed no comment and reported no non-comment: the passes of 2026-12-05 on `R-hebstr` and of 2026-12-06 on `services` met it, once the `usethis` marker defect was repaired.

## Allowed forms the user ruled on 2026-12-05

- A section header is a titled trailing rule, a three-line banner or a bare rule.
- LuaLS `---` and JSDoc `/**` blocks are API documentation only when code follows at once.
- A comment above a shell function is not API documentation, those of `dotfiles` being mostly whys.
- The block touching the shebang of a shell script is API documentation, the counterpart of a module docstring.
  The accepted cost: a WHY placed in it, as in a docstring, is never reported.

## Choices the code cannot explain

- In CSS `//` opens no comment, though the grammar returns it as `js_comment`.
- `# jarl-ignore` counts only on its own line, Jarl reporting a trailing one as misplaced.
- The `usethis` block markers, `## usethis namespace: start` and `## usethis namespace: end`, count only on their own line, with two hashes and no trailing text: `usethis` 3.2.2 finds them by whole-line equality (`block_find`), so any other spelling is not read and stays a candidate.
- In a `.qmd` chunk, option lines (`#|`, `--|`, `//|`, `%%|`) count only as its leading run: on 2026-12-05, knitr 1.52 ran a chunk whose `#| eval: false` followed code or a blank line. An R or Python script keeps `#|` anywhere, cells starting mid-file.
- On its own line, `# type:` counts only as `# type: ignore` or a signature `# type: (...)`, prose starting the same way; a trailing one counts as written.
- The directive spellings were checked on 2026-12-05 against each tool's documentation, or against the installed Quarto, SQLFluff and TypeScript sources.
  `# fmt: table` (Air) and `yaml-language-server-disable` joined the ruled list as further forms of tools already in it.
- Comments of a `.qmd` front matter count, an omission being silent.
- `--verify` also requires every shebang, directive, API documentation and shell file header comment to stay in place: removing, moving or adding `#| echo: false` or `#' @export` leaves the tree identical and changes the behaviour. A place is the unit, the number of code tokens before the comment, and whether it stands on its own line. Removing comments changes none of these, except that a comment preceded on its line only by removed ones becomes own-line and reads `moved`, the safe side.
A comment that becomes one of these forms because another was removed reads `added`: a `#|` line brought to the top of its chunk, which knitr then obeys, or a coding cookie brought into the first two lines. A JSDoc or LuaLS block that reaches its code that way reads `added` too, the safe side. When another difference is already reported, only the texts are compared.
- `--verify` keeps whitespace verbatim in nodes whose type names a string-like thing, because grammars leave part of a string or of a YAML block scalar outside any child node.
- The blank lines after a YAML keep scalar (`|+`, `>+`) belong to its value and sit outside its node, so they are compared separately; a comment ends that run.
- In Typst, `--verify` also records that two neighbouring nodes are separated by whitespace, spaces deciding block against inline math and word joins. Space and newline count as one, and a gap beside a `parbreak` is ignored: telling them apart took the corpus from 11 `identical` of 26 stripped files to 2 (2026-12-05).
- A Python f-string `format_specifier` keeps its whitespace, and an interpolation with `=` is compared byte for byte, its source text being printed.
- `comment_statement`, `keyword_comment` and `er_attribute_comment` are code despite their node names: SQL `COMMENT ON`, the SQL keyword and a mermaid attribute label.
- `--verify` compares the text around `.qmd` chunks byte for byte, so removing a whole chunk reads as a difference.
- knitr runs a chunk the markdown grammar does not see as one (in an HTML `<div>` or `<details>`, a definition list, a footnote), so a chunk opening outside every fenced code block makes the file unreliable.
  A mid-document YAML block and a front matter closed with `...` are not read either and raise nothing: noted, none in the corpus on 2026-12-05.
- `.bats` suites are out of a directory walk, the debt staying closed (`feedback_bats_comment_carve_out`).
- `.luals/` stubs and the `libs/` of a rendered `*_files/` folder are vendored though tracked (ruled by the user on 2026-12-05). Any other `libs/` folder is the project's own code.
- A source repository carries its product in `_extensions/<name>/`, which is therefore scanned, while `_extensions/<owner>/<name>/` is an installed copy.
  A copy installed without its owner level, as `site-alisp/_extensions/hebstr-template`, is scanned too.
- A named directory in which git lists nothing is walked, so that an ignored tree is scanned when named.
- A gitlink folder with no `.git` of its own is listed by git as `./` alone, which counts as nothing: it is walked, so that files left in it are not skipped.

## What the grammars cannot parse

Observed on 2026-12-05 over `dotfiles` and the repositories under `~/Documents/{packages,services}`:

- the bash grammar fails on scripts that `bash -n` accepts, among them `llama-session`, `word-render`, `commit-stale.sh`, `git-write-guard.sh`, `inject-project-context.sh` and the `handoff` skill's `tail.sh`, `((10#$x > y))` being one trigger;
- the SCSS grammar fails on the `hebstr` themes;
- the Typst grammar fails on files of `hebstr-template`;
- the CSS grammar fails on the Obsidian `Minimal` theme and on the minified Bootstrap of `collab-comments`.

For such a file the inventory exits 2 and `--verify` answers unproven.
The hook of step 3 lets such a file through (section "The hook lets through what it cannot judge").

`--verify` also answers `differs` on some files where only comments went, the safe direction: in a string-like node the whitespace around a removed comment is kept (Typst `content`, a bash heredoc line).
Removing every candidate of each file of `dotfiles` and of the repositories under `~/Documents/{des,packages,services,m2}` (`.qmd` apart) on 2026-12-05 gave `differs` for 15 of 26 Typst files and 13 of 43 `.bats` suites, `identical` for every other file that parsed.
The cause for the `.bats` suites was not isolated.

## The hook lets through what it cannot judge

Decided on 2026-12-06 on the recommendation given that day, the user agreeing.

- The hook blocks only when the detector exits 1 and names a candidate on a line the write adds.
  Exit 2 (a grammar that fails on the file), any other code and an exit 1 with no candidate line all let the write through, without a word.
  A block on a file the grammar cannot read has no remedy for the model, which cannot repair a grammar, while the skill catches the miss at its next pass.
- An added line is a line `difflib` marks `insert` or `replace` between the file and the text the tool will write, as in `prose-lint-pretool.sh`.
  A multi-line comment blocks when one of its lines is added; an existing comment an edit leaves alone never blocks.
- The hook inventories a mirror of the file under a temp root, so the detector sees the text as it will be written, under the same extension.
- Scope: whatever the detector reads, minus what its directory walk skips.
  The hook mirrors that walk by path, because the detector scans any file it is named: the list is the path tests of `unslop-comments-pretool.sh`, its `case` block and the `_extensions` test after it.
  `.qmd` is not skipped.
  The mirror drifts from `vendored_tree` of `comment-lint.py` if one changes without the other, and the suite pins each class on the hook's side only.
- The self-check of `rules/code.md` ("grep the lines just written for the language's comment marker") stays, ruled by the user on 2026-12-06 on the recommendation given that day.
  The hook is silent on the files it cannot judge: measured that day with the detector over the 72 tracked files of `bin/.local/bin`, `claude/.claude/hooks`, the skills' scripts and `git/.config/git` (73 tracked, `git-write-guard.jq` left out, `jq` being no language of the detector), 10 exit 2, and 8 of those are code, among them four hook scripts (`commit-stale.sh`, `git-write-guard.sh`, `inject-project-context.sh`, `peer-notice.sh`) and the `handoff` skill's `tail.sh`.
  It also skips the configuration extensions.
  Narrowing the check to those files would need the model to know in advance that a grammar fails; a hook notice on exit 2 would do that and is not built, for a saving of one grep.
- Running the real detector costs one `uv` start per write: measured on 2026-12-06 over five runs of the hook on a two-line Python file, 0.17 to 0.19 s each, with the grammar libraries cached.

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

The tracked files measured are those of `dotfiles` and of the repositories under `~/Documents/{des,packages,services,m2}`.
The trap cases ran on Pygments 2.17.2 (system) and 2.21.0, the tracked files on 2.21.0.
The trap corpus section of `_meta/tests/comment-lint.bats` was rebuilt from the measured cases and holds others the table does not cover: JSONC, TypeScript and the arithmetic base prefix, which Pygments reports as a comment.

```
| Case | tree-sitter-language-pack 1.29.0 | Pygments |
|---|---|---|
| trap cases, real comments | all found | missed in SCSS; Rust `///` returned as a docstring token; no Typst lexer in 2.17.2, a nested comment missed in 2.21.0 |
| trap cases, lookalikes reported | `//` in a plain CSS file | `s#a#b#` and a heredoc line in Perl, dollar quoting in SQL |
| tracked R, Python, TOML, YAML | same comment lines | same comment lines |
| tracked Lua, 387 files | no parse error | 2853 comment lines fewer |
| tracked SCSS, 61 files | parse errors in 58, 2 comment lines missed | 48 comment lines fewer |
```

The dependency costs a download of compiled grammar libraries into `~/.cache/tree-sitter-language-pack` on first use, and about 0.1 s per call offline against 0.03 s for the system Pygments.

## Rejected routes

### A skill alone, the model reading each file

The inventory's completeness cannot be checked, and it allows neither the hook nor a mechanical proof.

### `uncomment` (`polylint/uncomment`) as the detector

Its `scan` subcommand is a read-only inventory in JSONL.
Judged from its source at 3.12.2, never run, the auto mode classifier having refused a sandboxed execution:

- SQL declares the node `comment` alone, so SQL block comments (`marginalia` nodes) would be missed (inferred);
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

## Triage passes

The record step 3 waited on, one entry per pass.
It closed on 2026-12-06 with the hook built, and the skill no longer writes here.

- 2026-12-05, `dotfiles`, `claude/.claude/hooks`: 6 files read, 3 of them flagged for candidates and 3 reported unreliable.
  No comment missed, in the unreliable files or elsewhere, and no non-comment reported.
  `git-write-guard.jq` was not analysed, jq being no language the detector knows.
- 2026-12-05, `R-hebstr`, `R/`: 8 files read, all of them flagged for candidates and none reported unreliable.
  No comment missed and no non-comment reported.
  One detector defect, repaired on 2026-12-06 (ruling in "Choices the code cannot explain"): the two `usethis namespace` block markers of the package documentation file, R comments that `usethis` reads, were listed as candidates.
- 2026-12-06, `services` (a directory of eight nested repositories, not a repository itself): 7,795 candidates, 7,640 of them in generated or git-ignored trees and 69 in a tracked backup copy of an extension, none edited.
  15 files read: 12 flagged source files in R, Quarto, shell and Lua, and 3 reported unreliable (SCSS, read whole).
  Five projects were skipped at the user's ruling as dormant, leaving 3 files edited and 26 comments removed, each file `identical without comments` under `--verify`; one note extended in each of two projects.
  No comment missed and no non-comment reported.
  Three detector observations, reported and not repaired: the nested repositories' `.gitignore` files are not consulted when the argument is not itself a repository, so ignored generated trees are analysed; a backup copy of a vendored extension (`.bak` suffix) is not skipped as vendored; the summary line counts 78 problems where the output lists 69 `unreliable` files and no other kind, the 9 left unexplained.

## Open points

- Not tested: that every comment tree-sitter misses comes with a parse error.
  The skill can recover by reading, but only in the files it reads, those with a candidate or reported unreliable, which bounded the "missed no comment" condition of step 3 too. The hook cannot recover at all, hence the condition.
- Not measured: the hook's behaviour when the first use of the detector finds no network.
  Its suite pins the outcome with a stub, a detector failure naming no candidate letting the write through, and never ran `uv` offline with an empty grammar cache.
- Perl POD is reported as a candidate, no ruling covering it.
- Whether `rules/code.md`, which the allowed list mirrors, states the rulings on API documentation and section headers is not decided.
- Whether the "No comments in code" line of `CLAUDE.md` goes once the hook exists is not decided.
- A `prek` hook over whole repositories is out of scope: the existing stock would block commits.
