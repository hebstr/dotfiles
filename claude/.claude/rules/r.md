---
paths:
  - "**/*.R"
  - "**/*.r"
---

# R toolchain

## CLI tools

```
| Tool | Role |
|---|---|
| `air` | Formatter (config: `air.toml`) |
| `jarl` | Linter (static analysis) |
```

## Mandatory pipeline after every create/edit

```sh
air format script.R && jarl check script.R
```

Both are required: `air` formats only, `jarl` lints only. If the project has tests, run them after the format+lint gate: `testthat::test_file('tests/testthat/test-foo.R')`.

Run the `air` on the PATH, which is `/usr/local/bin/air`, kept current by `sys-update devtools`. The Positron extension ships its own copy under `~/.positron/extensions/posit.air-vscode-*/bundled/bin/air` and, left at its default `air.executableStrategy: "bundled"`, prepends it to the integrated terminal's PATH: the gate would then format with a binary the editor updates and `devtools-update` never sees. The setting is at `"environment"` so both resolve to the same file, with the bundle as fallback. Two formatters drifting apart show up as reformatting churn in diffs, never as an error, so check `command -v air` rather than trusting a clean run.

**The CLI and the language server resolve `air.toml` by different rules, and the server's rule is the one that bites.**
The CLI walks up from the file's own path and is independent of the cwd: `air format /path/to/pkg/R/f.R` picks up `/path/to/pkg/air.toml` whether it is called from the project, from `~` or from `/`.
The server resolves only from the `workspaceFolders` sent at `initialize`, never from the document's own ancestors, and `rootUri` alone does not count.
So a file edited from another project's editor window is formatted with *that* project's `air.toml`, and a file outside every workspace folder gets no project config at all.
Measured 2026-09-11 by driving `air language-server` over JSON-RPC on one document in a project declaring `line-width = 100`: workspace on that project keeps 100, workspace on a sibling project declaring 80 wraps at 80, both folders open keeps 100, no `workspaceFolders` wraps at 80.
The symptom is a whole file silently rewrapped on save with no other change, which `git diff` shows as pure reformatting; confirm the width by re-running `air format` on the committed version under a config of the suspected width and diffing against the working copy.
Aligning the width across the projects edited together is what removes the class of bug, since a multi-root window only helps while both folders stay open.

Since air 0.11.0 a user-level `~/.config/air/air.toml` (stowed as the `air` package) is read **as a fallback when no project config is found**, never merged into one.
It therefore covers files outside any project, the chunk bodies `panache` hands to air (see `rules/quarto.md`), and workspaces with no `air.toml` of their own; it does nothing about the case above, where a project config is found and is the wrong one.

## Code style conventions

- Use the native pipe `|>`
- Use the lambda shorthand `\()` instead of `function()`; inside purrr map/walk, prefer tilde formula `~ .x` for simple expressions
- Use `here::here()` for paths, never absolute paths
- `here`, `fs` and `cli` are never attached with `library()`, even in a script that attaches its other dependencies: every call carries the prefix (`here::here()`, `fs::dir_ls()`, `cli::cli_alert_info()`). File-system operations go through `fs` rather than base R or `tools` (`fs::dir_ls()` over `list.files()`, `fs::dir_create()` over `dir.create()`, `fs::path_file()` and `fs::path_ext_remove()` over `basename()` and `tools::file_path_sans_ext()`); reading a file's content (`readLines()`) is not covered
- Outside an `rv`-managed project, install packages with `pak::pak()`, never `install.packages()`. Inside an `rv` project (presence of `rv.lock` or `rproject.toml`), use `rv add <pkg>` to keep the lockfile authoritative; never call `pak::pak()` against the project library
- Before writing a helper, ask the installed packages whether one already exists (`rules/code.md`, Before writing a helper). Two commands, both against the installed artifact rather than recall: `Rscript -e 'grep("<keyword>", getNamespaceExports("<pkg>"), value = TRUE)'` for the current export surface, and `grep -n "<keyword>" $(Rscript -e 'cat(system.file("NEWS.md", package = "<pkg>"))')` for what shipped after training, a package's own `NEWS.md` being installed alongside it. `apropos("<pattern>")` after `library()` searches the whole search path when the owning package is unknown. Measured miss: a kebab-case helper hand-rolled in `hebstr` while stringr 1.6.0 (packaged 2025-11-03) exports `str_to_kebab()`, next to `str_to_snake()` and `str_to_camel()`; the NEWS grep names both the function and its release.
- Nothing on disk means "absent from the installed packages", not "absent from R" (`rules/code.md`, Before writing a helper). Escalate to a function-level index, never to a bare web search: `https://search.r-project.org/?P=<query>` is the official R engine and indexes both the help pages and the `NEWS` of CRAN packages, and `https://rdrr.io/` covers CRAN, Bioconductor, R-Forge and GitHub. Verified on the incident above: querying `str_to_kebab` on `search.r-project.org` returns the stringr NEWS entry outright, so that one request would have caught it even with stringr absent from the library. A hit in a package that is not already a dependency is proposed to the user with its cost, never installed to save a few lines.
- Never use `renv`; `rv` replaces it for all project types; `DESCRIPTION` is canonical for packages
- `repos` points at Posit Package Manager's Linux binaries (`https://packagemanager.posit.co/cran/__linux__/noble/latest`), set by `~/dotfiles/_meta/profiles/Rprofile.site`, which `stow-rprofile` symlinks into each `/opt/R/<version>/lib/R/etc/` and `rig-update` re-links when an install lacks it. A package building from source where a binary exists is the symptom of a missing link: `repos` stays `@CRAN@` and pak falls back to `cran.rstudio.com`. The `__linux__/<distro>` segment is what serves binaries, so Positron's `positron.r.defaultRepositories: "posit-ppm"`, which sets the source URL, is no substitute
- The machine has exactly one pandoc since 2026-09-29, quarto's, reached through `/usr/local/bin/pandoc`, a link `quarto-update` maintains beside the one for `quarto` itself. The apt package was purged that day: R does not pick a pandoc by preference but by version, `rmarkdown:::find_pandoc` collecting `RSTUDIO_PANDOC`, the first `pandoc` on PATH and `~/opt/pandoc` then keeping the **highest**, so a system pandoc newer than quarto's silently wins over the `RSTUDIO_PANDOC` Positron already sets, and pandoc 3.12 truncated every self-contained widget's CSS without erroring. Detail in `reference_pandoc_312_data_uri`. Two consequences: anything rendered by R uses the same binary as a Quarto render, so `quarto pandoc --version` answers for both; and with no pandoc on PATH at all, `rmarkdown::pandoc_available()` is `FALSE` and `htmlwidgets::saveWidget(selfcontained = TRUE)` degrades rather than failing. The `--mathml` deprecation that 3.11 introduced is moot here, quarto's 3.10 accepting the flag silently (measured)
- For list-building from repeated calls, lead with purrr (`set_names()` + `map()`); base R only if asked or for a concrete performance reason
- Before recommending `@importFrom pkg fn` or `pkg::fn`, verify the function is exported: `Rscript -e "'fn_name' %in% getNamespaceExports('pkg')"` (returns `TRUE`/`FALSE` where `pkg::fn` errors on a name the package does not export; both load the namespace, so neither avoids that). This presupposes `pkg` is installed: an error like `there is no package called 'pkg'` means not installed, not "not exported". For a package under local development (not yet installed), use `devtools::load_all()` then `'fn_name' %in% getNamespaceExports('pkg')` instead
- When a wrapper forwards `...` to an **exported** function that carries roxygen, document them with `@inheritDotParams pkg::fun -<arg_already_named>` rather than duplicating the target's `@param` entries by hand: the docs then follow the target instead of drifting from it. The same export check as the bullet above decides it, since roxygen can only inherit from a documented target: forwarding to an internal helper falls back to one manual `@param` per argument

## Preserving analysis code

This code exists for a data science/biostatistics purpose. When editing it for infrastructure, code-quality, or refactoring reasons, do not alter its analysis semantics:

- Joins: always use explicit keys; check for NA on join keys after every join
- Domain-specific regex or business rules: do not "fix" or tighten without explicit domain validation
- LLM inference parameters (temperature, top_p, seed): do not change without documented justification (breaks reproducibility of existing results)
- Calculated approximations (e.g. age from date diff / 365.25): flag but do not auto-correct, often intentional for consistency with institutional conventions

## Analysis project conventions (hebstr stack)

Scope: R analysis projects on the `hebstr` stack, recognised by `hebstr` in `rproject.toml` together with a `setup.R` at the project root sourced by the report `.qmd` and one `tbl_*` / `fig_*` script per output.
`~/Documents/services/md-N/` is the reference implementation.
Read it before writing a kind of output the current project has no precedent for; these conventions are established elsewhere and are not to be reinvented locally.

**Placement**

- One script per output under `scripts/`, named `tbl_<name>.R` or `fig_<name>.R`, ending in `easy_out()`. `auto_exec()` sweeps them, and a leading underscore excludes a script from that sweep. Both filters are regular expressions matched on the filename: `exclude` carries that underscore convention as its `"^_"` default, and `include` restricts a sweep to one family, `auto_exec(include = "^tbl")` reaching the tables alone. `exclude` applies after `include`, so a script matching both is still skipped
- `setup.R` at the project root holds the recoding and every object shared by more than one output script, and the report `.qmd` sources it before calling `auto_exec()`. A frame consumed by a single output belongs in that output's script. A project large enough to split it keeps the session setup in `setup.R` and moves the shared preparation to an underscore-prefixed script under `scripts/`, which the sweep skips
- Shared helpers live in the directory swept by `auto_exec()` from `.Rprofile` (`config/`, or `lib/`). A helper used by one script is defined in that script
- An output script selects and renders. When its frame is shared it does not read files, join, recode, or derive variables

**Data management**

- Categorical variables are coded as integers, their modalities declared in `easy_label(value = list(...))`, which converts them through `labelled::to_factor()`. Hand-written `factor(levels =, labels =)` duplicates the modality order between declaration and use
- `easy_label(variable = list(...))` carries every variable label, then `discard(~ is.null(var_label(.x)))` drops the unlabelled columns. Labelling is the selection mechanism, so intermediates disappear without an explicit `select(-...)`
- `easy_cut()` derives `{var}_cat` and leaves the continuous variable beside it
- `nanoparquet::read_parquet()` returns a `data.frame`, so `as_tibble()` at the read
- Dot-prefix what is internal to a setup or a script (`.surv`, `.model`); leave the deliverables bare (`df`, `tbl_*`, `fig_*`)

**gtsummary pipeline**

```
data |>
  select(...) |>
  use_vars() |>
  tbl_summary(by =, statistic = opts$vars$stat, digits = opts$digits, missing = "ifany", missing_text = opts$labs$row_missing) |>
  add_stat_label(label = opts$vars$label) |>
  gtsum_format() |>
  tbl_format(width =)
```

`select()` chooses the variables, which makes `include =` redundant.
`use_vars()` scans every column it is handed and stores the parametric/non-parametric split that `opts$vars$stat` resolves against, so a column left in the frame but absent from the table aborts `tbl_summary()` on a name it cannot select: restrict the frame first.
`gtsum_format()` calls `add_overall()` itself, so calling it beforehand collides on `stat_0`.

**Table notes are placed by scope, never all in `note_global`.** `tbl_format(note_global = )` carries only what holds of the whole table: the population, what the columns are, a caveat on reading them. A statement that holds of one row belongs on that row, attached with `hebstr::add_note(vars = )`, which renders it as a symbol-keyed footnote instead of a sentence the reader has to re-attach. The shape that scales, one entry per note carrying the variables it targets:

```
.note_var <- lst(
  index = lst(vars = c("pat_age", "pat_dept"), note = "Lus au premier séjour qualifiant."),
  nature = lst(vars = "pat_cas", note = "...")
)

<chain> |>
  reduce(.note_var, \(tbl, x) add_note(tbl, vars = x$vars, note = x$note), .init = _) |>
  tbl_format(note_global = .note_global, width = )
```

Guard all three failure modes, none of which raises on its own: the count of global notes, the length of each variable note, and the targets against the described variables. `str_glue()` returns a zero-length string when an interpolated object is missing and `c()` then drops it, so a note vanishes from a published table without an error; and a note aimed at a variable the table does not carry is equally silent.

Verified behaviours, measured rather than assumed. `add_note()` works on `tbl_summary`, on `tbl_merge` and on `tbl_stack`; on a stack the note lands on the matching row of every block. One call naming several variables renders as a single symbol repeated on each row. Its position relative to `gtsum_format()` is indifferent, that function's closing `modify_footnote()` resetting the header footnote and leaving body notes intact; only being upstream of `tbl_format()` is required. Declaration order is indifferent too, gtsummary numbering symbols in table reading order.

Two limits. `add_note()` targets rows, so it cannot reach the `by` variable, which has no body row: a note on it goes on the spanning header with `gtsummary::modify_footnote_spanning_header(footnote =, columns = c("stat_1", "stat_2"))`, called after `gtsum_format()` and upstream of `tbl_format()`, with named columns because `starts_with("stat_")` also matches the hidden `stat_label` and the footnote then lands on no visible column (measured 2026-11-19 on a two-level `by` table: one symbol on the spanner in both gt and flextable). Any other note that qualifies a column stays in `note_global`. And a `gt::gt()` table takes its notes through `gt::tab_source_note()` (`gt_notes()` in the hebstr helpers), which appends unanchored text: the same scoping principle applies but the anchored form is `gt::tab_footnote(locations = )`.

**gtsummary is the default for every table; `gt::gt()` is the fallback, taken only when gtsummary cannot express the table.**
A table of pre-computed counts is not automatically a `gt` case: reshape the aggregate back into observations first, one row per unit with the indicator columns, and let `tbl_summary()` do the counting. That is what earns the percentages and puts the denominator in the header.
Reach for `gt::gt()` plus `theme_gt()` only once that reshaping fails or distorts the table.

**Two nested levels counted on the same units are `tbl_hierarchical()`, not indicator columns.** When each row of a long frame carries a parent and a child (a concept and its code, a system organ class and its preferred term) and the count wanted at both levels is a distinct-unit count, the reshaping above is the wrong first move: it builds one indicator column per level of both variables and leaves the ordering and the indentation to be derived by hand. `tbl_hierarchical(data, variables = c(parent, child), id = <unit>, denominator = <one row per unit>)` gives the two levels, the distinct-unit counts and the indentation from the mechanism, and `sort_hierarchical()` sorts both levels by descending count in one call. It is `[Experimental]` in gtsummary 2.5.1, so pin the version and re-check the output shape after any upgrade. Four properties decided by the mechanism rather than by an argument: declared factor levels are ignored for row order, so any other ordering needs `modify_table_body()`; a level absent from the data loses its row; an empty `by` level keeps its column with an `N = 0` header and `0 (NA)` cells, so drop it with `droplevels()`; and `add_stat_label()` has no method for the class, so the stat label is pasted onto the parent rows with `modify_table_body()`, using the `", "` that `add_stat_label()` itself applies.

`gtsum_format()` does work on a `tbl_hierarchical`, which is what keeps the project's header (spanner, `Total` with its `N`, each level with its `n` and share). It assumes one row per observed unit, so it needs four adaptations: rewrite the `stat_0` header, whose `N` is taken as the row count of the long frame; pass `indent = 0` and re-indent the child rows, since its `.fmt_indent()` indents every `"level"` row and a hierarchical table has only those; set a variable label on the `by` column, which the spanner reads; and paste the stat label back, its closing `modify_footnote(everything() ~ NA)` having removed the footnote that carried it. It calls `add_overall()` itself, so it must precede `sort_hierarchical()`, and that overall column is only correct when the `by` variable partitions the units.

Two consequences of the gtsummary route, both worth knowing before choosing it:

- Columns counting different units (documents, patients, a filtered subset) need one `tbl_summary()` per unit, merged by `tbl_merge(tab_spanner = )`. The chain then stops at `tbl_format()`: `gtsum_format()` selects `stat_0`, which a merged table does not have, carrying `stat_0_1`, `stat_0_2` and so on.
- Number formatting follows the gtsummary locale rather than the explicit `sep_mark` / `dec_mark` a hand-built `gt` table sets, so a French document needs `lang_fr()` active for thousands separators and decimal marks to come out right.

## Useful flags

**air format**

```
| Flag | Effect |
|---|---|
| `--check` | Dry-run, exits non-zero if file would change |
```

**jarl check**

```
| Flag | Effect |
|---|---|
| `--fix` | Auto-fix safe issues |
| `--unsafe-fixes` | Include fixes that may alter intent |
| `--allow-dirty` | Apply fixes even with uncommitted changes |
| `--select RULE,GROUP` | Run specific rules or groups only |
```

## Syntax check without executing

R has no `--noexec` mode. Use `parse()` via Rscript to check syntax only:

```sh
Rscript -e "parse('script.R')"
```

## Pre-commit hook (prek)

The `_meta/profiles/prek.toml` scaffold carries one live family of R hooks, scoped to `\.(R|r)$`: `air-format` (`posit-dev/air-pre-commit`) and `jarl-check` (`etiennebacher/jarl-pre-commit`), the mutating-plus-reporting pair matching the local pipeline.

A second family, `lorenzwalthert/precommit` (`no-browser-statement`, `no-debug-statement`, `deps-in-desc`), stays out of the scaffold.
Those hooks run in an renv-sandboxed environment whose lockfile does not build under R 4.6: `v0.4.3` pins digest 0.6.36, which uses the removed `Calloc`/`Free` macros, and the main branch pulls V8 and so needs `libnode.so.109`, absent on nodesource setups.
The value forgone is small: the first two are greps for stray debug calls, and `deps-in-desc` duplicates `R CMD check`.
`roxygenize` stays excluded on its own merits even if that family is adopted: it runs `pkgload::load_all()` on the package, so the hook's isolated environment must provide every `Import`, which is slow and fails on packages with system dependencies (`magick`, `rsvg`, `svglite`, `systemfonts`, ...).
Regenerate `man/` via `devtools::document()` locally or in CI instead.

The live pair needs no R at all: `air-format` and `jarl-check` are both `language: python` upstream, shipping their binary from PyPI, so a machine that only runs them commits without an R install.
That changes if the `lorenzwalthert/precommit` family is ever adopted: those are `language: r`, and prek runs them through the system `Rscript` (it does not manage R toolchains) and rejects any `language_version`, so R then has to be present on every machine and CI runner that commits.
Do not copy the hook `rev` values into a project config: they drift, and the scaffold is the source of truth.
The dotfiles repo's own root `prek.toml` carries no R hooks: that repo has no `.R` package, only an empty `.Rprofile`, following the precedent set for typstyle and StyLua.

## References

- air: https://github.com/posit-dev/air
- jarl: https://github.com/etiennebacher/jarl
- precommit hooks: https://lorenzwalthert.github.io/precommit/articles/available-hooks.html
- prek R language support: https://prek.j178.dev/languages/
