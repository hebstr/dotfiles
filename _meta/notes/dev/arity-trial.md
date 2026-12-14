# Arity: trial as a replacement for air + jarl

Trial of 2026-09-10, condensed on 2026-12-06 from a 227-line replayed trace to the findings that bind.
The verdict and its reopening trigger are in `~/.claude/memory/project_closed_tool_evaluations.md`, section "arity".

Arity (jolars) is an R formatter, linter and language server written in Rust, modelled on air (formatting, tests, style) and jarl (rules, architecture).
The trial measured its behavioural gap with the air 0.11.0 / jarl 0.6.0 pair in place, without touching the existing tooling.
Installed user-local with `curl --proto "=https" --tlsv1.2 -sSf https://arity.cc/install | sh` (arity 0.23.0, checksum verified, `~/.local/bin/arity`).

## Formatting gap

The R projects of this machine were clean under `air format --check`.
On `R-hebstr`, arity would reformat 22 of 23 files at the same line width.
Over the 14 projects carrying an `air.toml`, each measured at the line width it declares, air flagged one file (`R-edstr/R/edstr_import.R`) and arity would reformat about nine files in ten (`md-N` 24 of 24, `m2-dm1` 11 of 11, `eds-prise` 39 of 41).

The cause is that arity has no equivalent of air's `persistent-line-breaks`: it recompacts any call that fits the line width, where air respects a hand-written line break.
Its configuration table keeps only `line-width`, `indent-width`, `line-ending` and `description`: no `persistent-line-breaks`, no `indent-style` (tabs), no `skip`, no `table`.

## The fix that breaks tidy evaluation

The `comparison-negation` rule reads `!!var < inf` as the double negation R actually parses, not as the rlang injection operator, and its fix is classed *safe*.
A plain `arity lint --fix`, without `--unsafe-fixes`, therefore rewrites `rlang::exprs(!!var < inf ~ "a")` to `rlang::exprs(var < inf ~ "a")` and changes the semantics (it also rewrites `if (!(x < y))` to `if (x >= y)`).
On 2026-09-10 the corpus held 341 lines of `!!` across 110 files.
Contrast: `jarl check --fix` refuses to apply any fix outside a version-controlled tree (`--allow-no-vcs` overrides).

## Linter noise

On `R-hebstr` (DESCRIPTION and NAMESPACE present, index built by `arity index`), arity reported 51 findings where jarl reported none: 35 `undefined-symbol`, 11 `comparison-negation`, 4 `unused-binding`, 1 `unnecessary-nesting`.
All 35 `undefined-symbol` were false: data masking passed to a verb the tool does not know (`modify_table_styling(columns = label)`), sequential reference inside `lst()`, quoted `importFrom` entries the NAMESPACE does declare (`"%>%"`, `"str_sub<-"`), and the `_` segment of the native pipe.

On an analysis project the disproportion changes order: `eds-prise` has no DESCRIPTION and no `library()` in its scripts (the session is built by `.Rprofile` and `setup.R`), so arity resolves nothing and reported 1229 `undefined-symbol` (`select`, `mutate`, `left_join`) plus 36 `unused-binding` on the `lib/` functions, read as local bindings never reused while they populate the global environment. jarl reported nothing.

Two defects reproduced on v0.23.0, absent from the documentation and from the upstream issue tracker:

- `x <- 1:3 |> sum(x = _)` evaluates in R (`x` is 6) while arity reports `undefined-symbol` on `_`; jarl is silent.
- Verb names are unresolved when the file has no `library()`: `df |> dplyr::mutate(z = speed * 2)` and `library(dplyr); df |> mutate(...)` give 0 findings, `df |> mutate(...)` alone gives 1. Arity's data-masking model is not at fault (it flags neither the column `speed` nor the derived `z`); what it cannot do is resolve verbs without an attach in the file read. No configuration key declares that a package is attached elsewhere, so on the hebstr convention (`.Rprofile` plus `setup.R`) the rule is either turned off or endured.

## What arity brings

- A DESCRIPTION formatter, which air does not touch, in a style that is not usethis's (`person()` exploded to one argument per line, empty comma included). `[format] description` defaults to `true`, so `arity format .` rewrites the DESCRIPTION unasked.
- Speed: 0.04 s against 0.10 s for air on 39 files, 0.13 s against 0.09 s for jarl at lint; at that scale the gap decides nothing.
- One language server where air and jarl need two, and 66 rules in seven families, six of which cover packaging and roxygen documentation, ground jarl does not cover.

## What upstream says

The recompaction is a decision locked by a test of the arity repository, not a gap awaiting a fix: the fixture `crates/arity-formatter/tests/fixtures/formatter/call_user_line_breaks/input.R` opens on `# Unlike air, Arity doesn't cater to user line breaks`, and its `expected.R` reduces `list(\n a = 1,\n b = 2\n)` to `list(a = 1, b = 2)`. It follows from the project's first tenet, "the formatter is the sole authority on layout". `persistent-line-breaks` appears neither in the configuration reference nor in its list of keys reserved for later.

Air documents the opposite and gives its reason: "The goal of this feature is to strike a balance between being opinionated and recognizing that users often know when taking up more vertical space results in more readable output" (https://posit-dev.github.io/air/formatter.html). The two escape points are the first argument of a call and the first expression of a pipeline.

The linter asymmetry has one cause: jarl does not look for unresolved symbols. Its seven rule families (comments, correctness, dplyr, performance, readability, suspicious, testthat) hold no equivalent of `undefined-symbol` (https://jarl.etiennebacher.com/rules), so it cannot be wrong where arity is wrong and finds nothing where arity is right. The two tools measure different things.

Position of the two tools in place. Jarl leaves formatting to air: "Jarl is not a code formatter, so automatic fixes may not match your expected code style. To automatically format code, use Air or styler" (https://jarl.etiennebacher.com/getting-started). Air has not closed the door on linting: asked on issue 304 of its repository for a `ruff check --fix` equivalent, Davis Vaughan answered on 2025-04-15, "It is something we have been thinking about, but also no timeline on that". The pair is therefore not a final pairing.

Maturity on 2026-09-10: first release v0.2.0 on 2026-06-12, v0.23.0 on 2026-09-07, three months. No milestone, no open issue, planning kept in an unpublished 80 KB `TODO.md`. `versionary.jsonc` carries `bump-minor-pre-major`, so breaking changes land in minor versions. 1073 commits by jolars, the rest dependabot, github-actions and one `claude` commit. Community signal near zero: no R Weekly mention since the repository was created (jarl appears in five issues), two issues filed by third parties, 33 stars against 157 for jarl and 442 for air.

If the decision flips, the install route is traced: `arity-installer.sh` honours `ARITY_INSTALL_DIR`, the form `devtools-update` already consumes for prek, so adding it takes one entry in the `INSTALLERS` table and one in `REPOS`, with `/usr/local/bin` as prefix like air and jarl. The Positron package bundles its own binary, which replays the "one tool, one binary" split already settled for air, panache and pyrefly.

## Conclusion

Arity does not replace air and jarl transparently on this machine.
The formatter would rewrite nine files in ten of the corpus, and the recompaction behind it is an upstream decision locked by a test.
The linter is unusable as is on this stack: `undefined-symbol` is turned off or endured, and `comparison-negation` carries a fix classed safe that strips the `!!` unless `[lint] ignore` lists the rule (measured 2026-12-14).

What looked usable without touching the formatter, `arity lint --select` restricted to the packaging and documentation rules for the roxygen and the DESCRIPTION of `R-hebstr` and `R-edstr`, returned nothing on 2026-12-13: see the re-measure below.

The trial is reverted: the 0.23.0 binary and `~/.cache/arity` were removed on 2026-12-13 at the user's request, and the project is watched through `gh api` reads.
Reopening trigger: an upstream equivalent of `persistent-line-breaks`, not announced. The `comparison-negation` hazard is neutralised by `[lint] ignore` (see "Trigger check of 2026-12-14").

## Re-measure of 2026-12-13: arity 0.32.0, verdict unchanged

Requested by the user to refresh the trial. Compared against air 0.13.0 and jarl 0.7.1. Arity 0.32.0 (2026-11-25) ran from the session scratchpad, release tarball checksum verified, cache redirected through `XDG_CACHE_HOME`, `--no-config`: nothing installed, `~/.local/bin/arity` still reads 0.23.0.

Neither trigger fired. The changelog from 0.24.0 to 0.32.0 carries no formatter line-break entry and no `comparison-negation` entry. On `main` the same day, the `call_user_line_breaks` fixture still opens on `# Unlike air, Arity doesn't cater to user line breaks`, the `[format]` table still lists only `line-width`, `indent-width`, `line-ending`, `roxygen` and `description`, and `src/linter/rules/readability/comparison_negation.rs` was last touched on 2026-07-08 and still emits `Fix::safe` with no injection guard. The open release PR #201 (v1.0.0) changes neither.

### Formatter: the gap holds, 85 percent of files

Sixteen projects carrying an `air.toml`, each at its declared line width: `air format --check` exits 0 on all sixteen, arity would reformat 287 of 338 R files (84.9 percent; `R-hebstr` 46 of 50, `eds-prise` 57 of 62, `md-N` 27 of 28). On a test file, `list(\n  a = 1,\n  b = 2\n)` collapses to `list(a = 1, b = 2)`; air leaves it.

### `comparison-negation`: still strips `!!`, in a wider idiom than recorded

A plain `arity lint --fix` on a file outside any git tree rewrote `rlang::exprs(!!var < inf ~ "a")` to `rlang::exprs(var < inf ~ "a")`, and `dplyr::filter(df, !!rlang::sym(col) == 1)` to `dplyr::filter(df, rlang::sym(col) == 1)`. The second is the ordinary dplyr injection pattern, so the risk is not limited to `exprs()`.

### Linter noise: worse than in September

`undefined-symbol` on `R-hebstr`: 80 findings (35 in September), 31 under `R/` and 49 under `tests/`; on `eds-prise`: 1332 (1229). Building the index with `arity index` changes neither count. The 31 under `R/` read one by one are all false: data masking in gt and gtsummary verbs (`modify_table_styling(columns = label, rows = variable %in% ...)`), sequential reference inside nested `lst()`, a column-name default argument (`column = p.value`), and the native pipe placeholder `_`, still unrecognised. Names declared in `R/hebstr-globals.R` through `utils::globalVariables()` (`adj_acro`, `label`, `variable` among them) are flagged anyway, and GitHub code search on `jolars/arity` finds `globalVariables` only in a list of base `utils` exports, so arity does not read the declaration.

### The partial option kept in September: nothing to find

`--select` takes rule IDs, not families: `--select packaging` fails with `unknown lint rule`. The 27 rule IDs of the packaging, documentation and roxygen source directories, passed explicitly, return zero findings on both `R-hebstr` and `R-edstr`. The option costs nothing to keep but brings nothing today beyond `R CMD check`.

Gained since September, none of it on the decisive axes: `[lint.per-file-ignores]` (0.31.0), `extend` and `extend-select` (0.25.0, 0.26.0), a `roxygen = false` format key, OOP-aware language-server features (0.32.0), DESCRIPTION lint rules (0.30.0).

## Trigger check of 2026-12-14: arity 1.0.0, verdict unchanged

v1.0.0 published 2026-12-14 (release PR #201 merged as `9a61274`). Read on the tag through `gh api`, no binary run: the `call_user_line_breaks` fixture still opens on `# Unlike air, Arity doesn't cater to user line breaks`; `FormatConfig` in `src/config.rs` still declares only `line_width`, `indent_width`, `line_ending`, `roxygen` and `description` (the formatter diff from 0.32.0 makes `FormatStyle` fields private behind accessors, no new option); `src/linter/rules/readability/comparison_negation.rs` was last changed 2026-07-08 and still emits `Fix::safe`.
The 1.0.0 changelog: config discovery from `--stdin-filename`, `deprecated-suppression` removed, a stable `lint --output json`, LSP fixes and latency work, Rust minimum raised to 1.95, a binary-only `arity` Cargo package. Nothing on the two decisive axes.

Then run, same day, from the scratchpad (checksum verified, `XDG_CACHE_HOME` redirected) against air 0.13.0, on a sample of analysis idioms:

- Formatter: pipelines and ggplot `+` chains keep one step per line; `mutate()` with two arguments, a nested `case_when()`, a `c()` label vector and `tbl_summary(by =, include =)` each collapse to one line, all four left as written by air. Both tools align the `tribble()` identically.
- `comparison-negation`: `arity lint --fix` still rewrites `filter(df, !!rlang::sym(col) == 1)` without the `!!`; with `[lint] ignore = ["comparison-negation"]` in `arity.toml` the line is kept. The `!!` hazard is therefore a configuration default rather than a blocker.
- `unused-binding` flags a top-level `f <- function(...)` in a script, the `eds-prise` `lib/` shape.

Verdict, accepted by the user 2026-12-14: the formatter's collapse of multi-argument calls is the only deciding blocker; linting alone beside air would need `comparison-negation`, `undefined-symbol` and `unused-binding` off and adds nothing over jarl on this corpus.
