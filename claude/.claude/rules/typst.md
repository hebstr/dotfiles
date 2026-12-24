---
paths:
  - "**/*.typ"
---

# Typst toolchain

## Scope: standalone `.typ` vs Quarto `.qmd`

This file governs standalone `.typ` files: Typst templates (`typst-template.typ`, `typst-show.typ`), show-rules, and local Typst packages.
It does **not** govern the body of a `.qmd`: Quarto generates a transient `.typ` from the `.qmd`, compiles it with its own bundled Typst, then deletes it.
A `.qmd` edit follows `rules/quarto.md` (the `quarto render` gate); the Typst editor tooling and the gate below never apply to the `.qmd` source itself.
To inspect the generated Typst from a Quarto doc, set `keep-typ: true` in the front matter, then open the preserved `.typ` under the editor tooling.

## CLI tools

```
| Tool | Role |
|---|---|
| `typstyle` | Formatter (`cargo install typstyle --locked`, at `~/.cargo/bin/typstyle`). `--check` to validate, `-i`/`--inplace` to rewrite |
| `typst` | Compiler (`/snap/bin/typst`). `typst compile <file>.typ` (smoke test), `typst watch` (live recompile). No `lint`/`check` subcommand exists. Snap-confined, see below |
| `tinymist` | Language server, bundled inside the Positron extension `myriad-dreamin.tinymist` (LSP, preview, completion, the linter, formatting via typstyle). `tinymist lint <file>.typ` runs that linter from the shell, at a path carrying the extension version; no gate step |
```

The snap sees non-hidden paths under `$HOME` and nothing else, which is narrower than "under `$HOME`" and reports two different errors.
Measured 2026-10-17 on 0.15.1: a file in a hidden directory (`~/.cache/x/a.typ`, and so a scratch dir under a project's `.claude/`) fails with `error: failed to load file (access denied)`, while a hidden file in a visible directory (`visible/.b.typ`) compiles.
A path under `/tmp` fails with `error: input file not found`, because the snap gets its own private `/tmp`, so the message names the wrong cause.
Compile a smoke test in the project directory, and never in an agent scratchpad.

No Typst linter sits on `PATH`, though one exists: the bundled tinymist binary carries a `lint` subcommand, which takes the same `--root` and `--font-path` as its compiler and exits non-zero on a diagnostic.
Its path carries the extension version (`~/.positron/extensions/myriad-dreamin.tinymist-<version>-linux-x64/out/tinymist`), so it moves at every update.
The gate below has no lint step, where `rules/r.md` and `rules/rust.md` have one: the linter already runs in `/typst-reviewer`, which resolves the binary itself, and the `--root` and `--font-path` it needs are proper to each project.
A project that wants the step in its own gate resolves the binary the same way; `~/admin/pro-cv` does, in its `.claude/DESIGN-TYPST-LAYOUT.md`.

## Mandatory pipeline after every create/edit of a `.typ`

Run the gate when the edit meets the non-trivial threshold in `rules/code.md` (new file, new top-level `#let` function, logic change beyond ~10 lines or adding a branch); skip for one-line typo fixes.

The `format-on-edit` hook already does the formatting step (`typstyle -l 100 -i`) on every `.typ` edit under the working directory; `--check` and the compile smoke test stay manual.
It skips a copy installed by `quarto add owner/repo`, recognised by a first level under `_extensions/` that holds no `_extension.yml` or `_extension.yaml` (`_extensions/<owner>/<name>/`).
An extension's own source (`_extensions/<name>/`) is formatted, and so is a copy installed from a local path, which has the same shape.
A Pandoc template saved as `.typ` (`$if(...)$`, as in `claude-code-litrev`) is formatted too: typstyle leaves the ones it cannot parse, but rewrites the others, reading `$...$` as math, and indents a `$notes$` interpolation (simulated 2026-11-30, render not checked), so read the diff after editing one.

Fixer-first ordering, matching the shared principle in `rules/code.md`:

```sh
typstyle -l 100 -i <file>.typ        # format in place
typstyle -l 100 --check <file>.typ   # confirm formatted (non-zero if not)
typst compile <file>.typ             # smoke test: does it compile?
```

The `-l 100` line width is not typstyle's default (80): it is set to match the editor and the commit gate (see Line width below).
For a no-mutation CI gate, run `typstyle -l 100 --check` alone (it exits non-zero when a reformat is required, mutating nothing).
On a file it cannot parse, typstyle only prints `warn: Failed to parse` and exits 0, under `-i` (file left as is) as under `--check` (measured on 0.15.3): a syntax error is caught by `typst compile`, never by the formatting steps.
A *hard failure* is `typst compile` exiting non-zero, or `typstyle --check` still reporting after `-i` ran.
On a hard failure, fix and re-run from the top at most once; if the second pass still fails, surface the residual error to the user.

`typst compile` writes a `<file>.pdf` next to the source; for a template or fragment not meant to render on its own, the compile step may legitimately fail on missing context.
In that case the format steps still apply, and the compile check is satisfied by rendering the consuming document instead (the `.qmd` via `quarto render`, or the entry-point `.typ`).

## Line width

typstyle's line width must agree across the five places it runs, or one reverts or contradicts another (the failure mode `rules/shell.md` calls out for shfmt).
The chosen value is **100**, set in all five:

- editor: `tinymist.formatterPrintWidth` in the active Positron profile (typstyle's default is 80, so this must be set explicitly)
- edit hook: the `*.typ` arm of `claude/.claude/hooks/format-on-edit.sh`
- manual gate: `typstyle -l 100` (see the pipeline above)
- commit hook: `args = ["-i", "-l", "100"]` in `_meta/profiles/prek.toml`
- review: `typstyle -l 100 --check` in `claude/.claude/skills/typst-reviewer/SKILL.md`

Changing the width means changing all five together.

The vendored `typst` skill writes its `typstyle` commands without `-l`, so at width 80: add `-l 100` when running one of them here, and leave its files as they are, an update replacing them.

## Pre-commit hook (prek)

The `_meta/profiles/prek.toml` scaffold carries a `typstyle` hook (`typstyle-rs/pre-commit-typstyle`, scoped to `\.typ$`).
It runs `-i -l 100` (format in place at width 100; see Line width above), matching the formatter convention of the other hooks (`ruff-format`, `air-format`, `shfmt -w`), not a non-mutating `--check`.
Do not copy its `rev` here (it drifts; the template is the source of truth).
The dotfiles repo's own root `prek.toml` has no typstyle hook by design: its only `.typ` files are the examples of the vendored `typst` skill, under `agents/.agents/skills/typst/examples/`.

## Editor tooling

Positron uses Open VSX; the `myriad-dreamin.tinymist` extension is published there and bundles its own server binary (no separate install, no `serverPath` config).
The legacy `nvarner.typst-lsp` and `typst-preview` are deprecated and folded into tinymist; never install them alongside it (two LSPs for one language conflict).
No Typst language server is wired into Claude Code, by choice (2026-11-30): `tinymist lsp` publishes syntax and unknown-variable diagnostics, which the gate's `typst compile` already catches, and wiring it takes a local plugin.
That plugin can ship the script resolving the versioned path, `${CLAUDE_PLUGIN_ROOT}` being substituted in an LSP `command`, so no `PATH` entry is needed.
Reopen if errors in `.typ` files surface late.
Settings live in the active Positron profile (`tinymist.lint.enabled: true`, `tinymist.formatterPrintWidth: 100`, plus a `[typst]` block holding `formatOnSave` and `editor.wordWrap: "off"`). No `tinymist.formatterMode` key is set: typstyle is the extension's own declared default.
The wordWrap key overrides the extension rather than restating a default: tinymist ships `"[typst][typst-code]": { "editor.wordWrap": "on" }` in the `configurationDefaults` of its `package.json`, so a `.typ` soft-wraps like prose until a user-level setting turns it off, unlike every other code language here.

## References

- Typst docs: https://typst.app/docs/
- typstyle: https://github.com/typstyle-rs/typstyle
- tinymist: https://github.com/Myriad-Dreamin/tinymist
- Quarto Typst backend: https://quarto.org/docs/output-formats/typst.html
