# DESIGN-UNSLOP-COMMENTS.md

Design note on automating the "no comments in code" discipline of `claude/.claude/rules/code.md`, section "Comments and code text", decided 2026-12-05.
The three steps are implemented, the third on 2026-12-06.
The docstring of `bin-gate/.local/bin/comment-lint.py` and `_meta/tests/bin-gate/comment-lint.bats` are the authority on what the detector reports, and the skill's `SKILL.md` on the procedure of a pass; this note holds what they cannot.

## A detector, then a skill, then a hook on new writes

Approved by the user on 2026-12-05.

1. The detector, `bin-gate/.local/bin/comment-lint.py`.
   Its list of allowed forms is closed: a form it does not know is a candidate, a wrong candidate costing one triage decision where a wrong allowance is silent.
2. The skill, `claude/.claude/skills/unslop-comments/SKILL.md`, user-invocable only, on the model of `prune`.
   - A WHY is checked to be true before it moves: the `site-alisp` pass of 2026-12-05 met a comment justifying an `!important` by the wrong cause, repeated in a tracking note.
   - `identical` does not settle a cleanup on its own (accepted by the user on 2026-12-05, the review of `--verify` that day having found several false `identical`).
   - The copy `--verify` compares against is a `cp` of the working tree. `git show` would miss uncommitted changes and write through a redirect.
3. A `PreToolUse` hook on added lines, on the model of `prose-lint-pretool.sh`: `claude/.claude/hooks/unslop-comments-pretool.sh`, with its suite `_meta/tests/claude/unslop-comments-pretool.bats`, registered beside the prose hook under the `Edit|Write` matcher of `settings.json` and run after it by the opencode plugin `claude-hooks.ts`.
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
- `--verify` also requires every shebang, directive, API documentation and shell file header comment to stay in place: removing, moving or adding `#| echo: false` or `#' @export` leaves the tree identical and changes the behaviour. A place is the unit, the number of code tokens before the comment (of non-blank bytes outside comments in a unit read by `shfmt`), and whether it stands on its own line. Removing comments changes none of these, except that a comment preceded on its line only by removed ones becomes own-line and reads `moved`, the safe side.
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
- The `libs/` of a rendered `*_files/` folder is vendored though tracked (ruled by the user on 2026-12-05). Any other `libs/` folder is the project's own code.
- A source repository carries its product in `_extensions/<name>/`, which is therefore scanned, while `_extensions/<owner>/<name>/` is an installed copy.
  A copy installed without its owner level, as `site-alisp/_extensions/hebstr-template`, is scanned too.
- A named directory in which git lists nothing is walked, so that an ignored tree is scanned when named.
- A gitlink folder with no `.git` of its own is listed by git as `./` alone, which counts as nothing: it is walked, so that files left in it are not skipped.

## What the grammars cannot parse

Observed on 2026-12-05 over `dotfiles` and the repositories under `~/Documents/{packages,services}`:

- the SCSS grammar fails on the `hebstr` themes, which `postcss-scss` reads (section "`postcss-scss` reads the SCSS the scss grammar cannot");
- the Typst grammar fails on files of `hebstr-template`;
- the CSS grammar fails on the Obsidian `Minimal` theme and on the minified Bootstrap of `collab-comments`.

For such a file, and for an SCSS file `postcss-scss` cannot read either, the inventory exits 2 and `--verify` answers unproven.
The hook of step 3 lets such a file through (section "The hook lets through what it cannot judge").

The bash grammar fails too, on scripts that `bash -n` accepts, and `shfmt` reads those (next section).

`--verify` also answers `differs` on some files where only comments went, the safe direction: in a string-like node the whitespace around a removed comment is kept (Typst `content`, a bash heredoc line).
Removing every candidate of each file of `dotfiles` and of the repositories under `~/Documents/{des,packages,services,m2}` (`.qmd` apart) on 2026-12-05 gave `differs` for 15 of 26 Typst files and 13 of 43 `.bats` suites, `identical` for every other file that parsed.
The cause for the `.bats` suites was not isolated.

## `shfmt` reads the shell the bash grammar cannot

Route approved by the user on 2026-12-09.

The grammar rejects constructs bash accepts, one minimal input each in the `@test "shfmt reads …"` cases of the suite.
Those on a base prefix before an expansion, a regex match inside parentheses and a parenthesis before an expansion also fail under `tree-sitter-language-pack` 2.1.0 and under `tree-sitter-bash` 0.25.1, as do the scripts that held all of them, so an upgrade of the pin does not help.
2.1.0 also drops `get_parser`, which the script imports.

So a bash unit the grammar fails on goes to `shfmt`, a bash parser, for its comments and for its `--verify` tree.
The grammar keeps every unit it reads.
Measured on 2026-12-09 over the 145 tracked shell files of `dotfiles` outside `agents/`, with `shfmt` 3.8.0: both parsers give the same comment lines and texts on the 135 files the grammar reads, the 10 others stop being unreliable, and removing every comment of the 145 leaves what `--verify` compares of a unit read by `shfmt` equal.

The file stays unreliable when:

- `shfmt` is absent or refuses it;
- it holds a carriage return, `shfmt` dropping one that ends a word, which bash keeps;
- it holds a NUL byte, which bash drops, joining a `\<NUL><newline>` where `shfmt` does not;
- one of its comments ends in a backslash, `shfmt` joining the next line to it where bash does not;
- `shfmt` returns a comment text that differs from the source bytes (inside backquotes it drops an escaping backslash and ends the comment short);
- the byte before a `#` it calls a comment, line continuations skipped, is not a blank, a newline, `;`, `&`, `|` or `(`: bash keeps the `#` of `$(a)#1` or `x=(a)#b` in the word.
  A real comment after `)` or an opening backquote is refused with them, the safe side.

`--verify` reads both versions with `shfmt` as soon as one needs it, the two kinds of tree not being comparable.
The tree is `shfmt --to-json` without positions or comments, both recognised by their shape.
A position is a node with an integer `Offset`, a slice node having an `Offset` field too, and comments sit under several keys (`Comments`, `Last`, `CondLast`, `ThenLast`, `DoLast`).

That tree does not hold what only a position tells (`for a in; do` against `for a; do`) nor the blanks that decide a subscript or an array element (`x=([3]=4)` against `x=([3]= 4)`), and `shfmt -w` itself writes `m[a-b]` as `m[a - b]`, another key of an associative array.
So `--verify` also compares the source outside comments, trailing blanks and empty lines apart (ruled by the user on 2026-12-09, against keeping the raw bytes of subscripts and arrays only, which guards against no loss not yet found).
The accepted cost is `differs` on any reformatting beyond trailing blanks and empty lines, line breaks and a formatter's included, which the skill settles by reading the diff.

## `postcss-scss` reads the SCSS the scss grammar cannot

Route approved by the user on 2026-12-09, after that day's premise test.
The hook let through any comment written into an SCSS theme, and the self-check of `rules/code.md` let WHY comments into the theme of `quarto-hebstr-doc` in `65884ac`, `ef7a6bd` and `c975982` (November 2026).

The grammar fails on `$y: red !default;`, `a { --x: #{$y}; }` and `a { width: calc(100vh / #{$z}); }`, which every Quarto theme carries.
Its `grammar.js` has not changed since the initial commit of `tree-sitter-grammars/tree-sitter-scss` (2024-04-09), the tag v1.0.0 only regenerating the parser, and `tree-sitter-language-pack` 2.1.0 and `tree-sitter-scss` 1.0.0 fail on the same three inputs: no upgrade helps.

So an SCSS unit the grammar fails on goes to `postcss-scss`, the parser stylelint reads SCSS with, run by `node -e` from `~/.local/share/css-gate/node_modules`, for its comments and its `--verify` tree.
The grammar keeps every unit it reads.
The script does not pin it: it comes with `stylelint-config-standard-scss` in the lockfile of the `css` stow package (4.0.9 on postcss 8.5.34 under Node 24.24.0, 2026-12-09), so a `css-toolchain-update` can move it.

Measured on 2026-12-09 over the 46 tracked SCSS files of the repositories under `~/Documents/{des,packages,services,m2}` (none in `dotfiles`), 43 of them unreliable under the grammar:

- none stays unreliable, and the 526 comments sit on the lines the grammar gives on 45 files;
- on the slide theme of `quarto-hebstr-slide` the grammar missed the first line of a two-line comment, inside an error;
- removing every comment but the directives leaves all 46 `identical`;
- a run costs about 0.09 s of Node per file.

The tree is the authority, not the tokenizer.
Dart Sass 1.101.0 (Quarto 1.11.9) keeps `// b` and `/* d */` in a custom property value as text; the tree keeps them in the value, where the tokenizer calls them comments.
A comment inside a selector, a value, parameters or the space between two parts of a node never becomes a node of its own.
It lands in the node's `raws` when a blank borders it (tested on 2026-12-09 in a map, `@include` arguments, an `@if` condition, a custom property block and after an interpolation), and stays in the selector, value or parameters themselves when code touches it on both sides, inside an interpolation, or inside an unquoted `url(` postcss reads as one token.
postcss loses no byte, so the source outside comment nodes is all in `raws` and in those fields.

The file stays unreliable when:

- Node, the css-gate install or `postcss-scss` is absent, or refuses the file;
- it is not UTF-8, or starts with a byte order mark, which postcss drops before counting offsets;
- a `//` or `/*` remains in a `raws` string of a node other than a comment, Sass keeping that text as code or not, the safe side;
- a `//` or `/*` remains in its property, value, selector, at-rule name or parameters once the quoted strings and the special URLs of Sass are set aside, both kept when they hold `#{`, Sass reading an interpolation as code.
  A special URL is an unquoted `url(` that no name character precedes, holding only the characters Sass allows there: Dart Sass keeps `url(a/*b*/c)` and `url(//x.png)` as text, and reads `myurl(1/*c*/2)` and `url("x"/*c*/)` as a call holding a comment.
  Strings and URLs are matched in one left-to-right pass, since removing the strings first turns `url("x"/*c*/)` into the special URL `url(/*c*/)`;
- a span it returns does not start with `//` or `/*`, or a `/*` span does not end with `*/` or holds `#{`: Sass reads an interpolation inside a loud comment, so a `*/` within it does not end the comment where postcss ends it.

`--verify` reads both versions with `postcss-scss` as soon as one needs it.
It compares the tree (type, property, value, `!important`, selector, at-rule name and parameters, children) and, as for `shfmt`, the source outside comments, trailing blanks and empty lines apart.

A broken css-gate makes every theme unreliable again, and this hook falls silent on them: `format-on-edit.sh`, which fires on the same SCSS write, reports a final `stylelint` exiting with anything but 0 or 2 on stderr with exit 2, which Claude sees (`_meta/notes/dev/css-scss-gate.md`, section "The edit-time verdict: findings advisory, a gate that cannot run reported").

## The hook lets through what it cannot judge

Decided on 2026-12-06 on the recommendation given that day, the user agreeing.

- The hook blocks only when the detector exits 1 and names a candidate on a line the write adds.
  Exit 2 (a file the detector cannot analyse reliably), any other code and an exit 1 with no candidate line all let the write through, without a word.
  A block on such a file has no remedy for the model, which cannot repair a parser, while the skill catches the miss at its next pass.
- An added line is a line `difflib` marks `insert` or `replace` between the file and the text the tool will write, as in `prose-lint-pretool.sh`.
  A multi-line comment blocks when one of its lines is added; an existing comment an edit leaves alone never blocks.
- The hook inventories a mirror of the file under a temp root, so the detector sees the text as it will be written, under the same extension.
- Scope: whatever the detector reads, minus what its directory walk skips, plus TOML and YAML.
  The hook mirrors that walk by path, because the detector scans any file it is named: the list is the path tests of `unslop-comments-pretool.sh`, its `case` block and the `_extensions` test after it.
  `.qmd` is not skipped.
  TOML and YAML left the hook's skips on 2026-12-14, after a WHY comment written into the stowed panache `config.toml` reached a commit (`e32d166` of `~/dotfiles`, removed by `e79f522`): the walk still skips them as configuration, where their existing comments would be a stock, while the hook judges added lines only, and the detector classes `#:schema` and `# yaml-language-server:` as directives (measured that day).
  The mirror drifts from `vendored_tree` of `comment-lint.py` if one changes without the other, and the suite pins each class on the hook's side only.
- The hook carries the rule alone since 2026-12-13, ruling O5 of `.agents/plan/PLAN-OVERKILL.md`: the "No comments in code" bullet of `CLAUDE.md`, the comment-grep self-check of `rules/code.md` and their copy in opencode's `AGENTS.md` are gone, by routing step 1 of `rules/claude-files.md`.
  The self-check had been kept on 2026-12-06 for the files the hook is silent on, and that gap is now accepted, the skill's pass being what catches a miss: the files it cannot judge (sections "What the grammars cannot parse", "`shfmt` reads the shell the bash grammar cannot" and "`postcss-scss` reads the SCSS the scss grammar cannot"), the JSON extensions it skips, and every write on a machine without `comment-lint.py` or `python3`, where it exits 0.
  A hook notice on exit 2, telling the model a parser failed, would narrow that gap and is not built.
- Running the real detector costs one `uv` start per write: measured on 2026-12-06 over five runs of the hook on a two-line Python file, 0.17 to 0.19 s each, with the grammar libraries cached.

## The name is `unslop-comments`

Ruled by the user on 2026-12-05, against the proposed `triage-comments`.
The third-party `unslop` UI-design skill was not in use on 2026-12-05; it was forked as `unslop-ui` on 2026-12-24 (`DESIGN-AGENT-SKILLS.md`).
That third-party skill is `heydamir/unslop`, and no installed skill carried the name `unslop` on 2026-12-05.

## Why a detector shared by two consumers

The user asked for the pass by hand on 2026-08-23, 2026-09-22, 2026-12-03 and 2026-12-05, a comment rule being in place each time.
That rule admitted narrow exceptions until `ae51913` (2026-09-22), which also added the self-check, so only the last two requests came after both.
The shape follows `prose-lint` (one script, a `PreToolUse` hook judging added lines), `refs-lint.py` (a `uv` script serving a skill) and `prune` (an inventory validated before any cut).
A deterministic check is the first route of `rules/claude-files.md`, section "Where a new instruction goes".

## Measurements of 2026-12-05 chose tree-sitter

The tracked files measured are those of `dotfiles` and of the repositories under `~/Documents/{des,packages,services,m2}`.
The trap cases ran on Pygments 2.17.2 (system) and 2.21.0, the tracked files on 2.21.0.
The trap corpus section of `_meta/tests/bin-gate/comment-lint.bats` was rebuilt from the measured cases and holds others the table does not cover: JSONC, TypeScript and the arithmetic base prefix, which Pygments reports as a comment.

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

### Rewriting the source before the grammar reads it

One mask per failing construct, for at least five of them.
It covers only the constructs already met, and a wrong mask can hide a comment without a word.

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

## Review of the hook, 2026-12-06

`posit-dev:critical-code-reviewer` reviewed `unslop-comments-pretool.sh`, and each finding was reproduced by hand before a verdict.
Eleven findings, none above Minor, all noted and none fixed: each is real on a synthetic input and has no producer in the tracked corpus, which is the stop rule of `feedback_review_severity_heuristic_code.md`.
The self-check of `rules/code.md` backed every silent pass below until 2026-12-13, when it went (section "The hook lets through what it cannot judge"); the skill's pass backs them since.
A finding reopens on one real file that triggers it.

What the hook does on each shape, from worst to harmless:

- Silent pass, the comment is not seen:
  - a payload past about 128 KiB of JSON (a Write of 18 KB blocks, one of 120 KB passes): the payload travels in the environment of `python3`, whose per-string cap of 131072 bytes makes the call fail with `E2BIG`, and `|| exit 0` swallows it;
  - a form feed, a vertical tab, `\x1c` to `\x1e`, `\x85`, U+2028, U+2029 or a lone `\r` in the file: `splitlines()` numbers lines differently from the detector, so the added lines shift;
  - a CRLF file edited with an `old_string` that spans lines with `\r\n`: `open().read()` folds the newlines, the replacement never matches and no line counts as added (a single-line edit and a Write still block);
  - a path holding a backslash followed by `n` or `t`: `awk -v` unescapes it and the detector's path stops matching.
- Block kept, wrong message: an `&` in the path expands to the matched text in `${HITS//$TMP/$FILE}`, a `[` or `]` makes the unquoted `$TMP` a glob that never matches, so the message names the mirror path.
- False block, visible: an allowed comment whose text holds `: candidate: ` on an added line, when the file has a real candidate elsewhere, because the awk test reads the whole line; a `.jsonc` write, which the detector maps to `json5` and skips as configuration in a directory walk but scans when the file is named, as the hook names its mirror.
- Cost: `SequenceMatcher(autojunk=False)` took 81.8 s on a synthetic 28,500-line file of identical lines, against a default hook timeout of 60 s. No tracked code file approaches that.
- Harmless, measured: non-UTF-8 and non-BMP content, a path with spaces, a relative path, a symlink to a real or vendored file, a dangling symlink under Write. `MultiEdit` and `NotebookEdit` never reach the hook, the matcher being `Edit|Write`.
- Path skips: parity with the detector holds on a 26-file tree except TOML and YAML (on purpose, above), `.jsonc`, `*/dotfiles/agents/*` (the detector skips `~/dotfiles/agents` only) and `.git/` and `__pycache__/` (pruned by the detector's walk, absent from the hook's skips), none with a producer.

The detector unable to start, measured:

- With no network and an empty grammar cache, the hook exits 0 in about 0.1 s with no output, its `2>/dev/null` discarding the detector's stderr.
  uv's resolution error exits 1, the code the detector uses for candidates found, so only the awk filter on a candidate line keeps it from a false block.
- With network and an empty cache, one run took 8.2 s before it blocked correctly (0.08 s offline, same fixture). `settings.json` sets no hook timeout.
- The four `real detector:` tests of the suite, run with `UV_OFFLINE=1` and an empty `UV_CACHE_DIR`: three fail at `assert_blocked`, the clean-file test passes because a dead detector lets a write through.
  The failure stays: a skip on a failed probe would also skip a detector that is broken, the reasoning that kept the live test of `zotero-skill.bats` failing on an API that answers and refuses.

Fixes ready if a finding gains a producer: `.split("\n")` on both sides of the opcodes; `open(..., newline="")`; `*.jsonc` in the extension case; the payload written to a file under `$TMPROOT` instead of the environment; `TMP` and `ADDED` passed through `ENVIRON`; the candidate test anchored on `substr($0, length(tmp) + 2) ~ /^[0-9]+(-[0-9]+)?: candidate: /`; `"${HITS//"$TMP"/"$FILE"}"` under `shopt -u patsub_replacement`.

## Review of the `shfmt` fallback, 2026-12-09

`posit-dev:critical-code-reviewer` reviewed the fallback of `2fcfa5d`; its defects are fixed.
The stop rule of `feedback_review_severity_heuristic_code.md` was set aside, a false `identical` and a missed comment being correctness failures.
The corpus measurement of section "`shfmt` reads the shell the bash grammar cannot" passed with those defects in place, removing comments also keeping equal a tree that drops code.
Since `--verify` also compares the source, a pair that must read `differs` no longer exercises `strip_shell` when the two sources differ: a change to it is checked on the inventory or on the tree `shell_tree` returns.

Left as they are:

- the grammar path also misses the comment after a `\<NUL><newline>`, with no parse error (measured on one fixture; no tracked shell file holds a NUL).
  So not every comment tree-sitter misses comes with one: the skill can recover by reading, but only in the files it reads, those with a candidate or reported unreliable, which bounded the "missed no comment" condition of step 3 too, and the hook cannot recover at all, hence that condition;
- the `bats` dialect, tried on any bash unit the `bash` dialect refuses, also reads an `@test` block in a `.sh` file bash rejects, and no case pins what else it lets through;
- no `shfmt` other than 3.8.0 was run.

## Review of the `postcss-scss` fallback, 2026-12-09

`posit-dev:critical-code-reviewer` reviewed the fallback of `fd17b52`, under the same setting aside of the stop rule as the `shfmt` review; its two correctness defects are fixed, each checked against Dart Sass 1.101.0:

- a `*/` inside an interpolation inside a loud comment, which Sass does not take as the end of the comment, gave a false `identical`;
- a comment that code touches on both sides, sits inside an interpolation or inside an unquoted `url(` was missed by the inventory, at exit 0, the hook letting it through.

The remedy the reviewer measured for the second, counting the tokenizer's comments against the comment nodes, still missed every comment inside an interpolation, which the tokenizer never splits.
The fix tests the node's fields instead, as section "`postcss-scss` reads the SCSS the scss grammar cannot" states; the cross-model checks moved it twice, to anchor `url(` against `myurl(` and to match strings and URLs in one pass.
The inventory of the 46 corpus files came out byte-identical after the fixes, so they refuse nothing the corpus holds.
Removing the 463 comments that are not directives still leaves all 46 `identical` under `--verify`, 43 of them read by `postcss-scss`, and a stripped copy with a blank added inside its code reads `differs` (2026-12-10).

Left as they are:

- `--verify` reads every bash unit of a document with `shfmt` once one SCSS unit needs `postcss-scss`, and the reverse, the flag being shared by both readers; that only refuses more, and no tracked document of the repositories holds an SCSS chunk;
- the byte order mark refusal is redundant with the span check, every span shifting onto a character that fails it, so the suite's BOM fixture does not tell the two apart; the refusal stays, stating what postcss does.

## Open points

- Measured on 2026-12-06 and closed in "Review of the hook, 2026-12-06": the hook with no network and an empty grammar cache.
- Perl POD is reported as a candidate, no ruling covering it.
- A comment inside a JS template literal holding code a browser runs is read as string content and reported nowhere: `skills/unslop-ui/scripts/story.mjs` carried two in its `runtime` template (found by reading, 2026-12-24).
  Telling code from text in a template is a heuristic left to the user, so the detector is unchanged.
- Whether `rules/code.md`, which the allowed list mirrors, states the rulings on API documentation and section headers is not decided.
- A `prek` hook over whole repositories is out of scope: the existing stock would block commits.
