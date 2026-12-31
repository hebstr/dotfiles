---
name: processx-and-salsa-deferred
description: "Two libraries kept for later, to bring up when their trigger is met: processx (R, assessed 2026-12-04) at a background process, live output from a long job, or a rework of hebstr's diagram renderer; salsa (Rust incremental computation, explained 2026-12-03) at a long-running Rust program such as a language server or a watch mode"
metadata:
  type: project
---

## processx (R)

On 2026-12-04 the user asked to keep processx for later; no code was changed for it.

Revisit triggers: R needing to drive a background process (a `llama-server`, started, polled and killed via `processx::process$new()`), live output from a long external job, or a rework of `.diagram_render()` in `~/Documents/packages/R-hebstr/R/easy_diagram.R` (it would drop the `shQuote()` calls and the stderr tempfile).

Second candidate, same copy in two projects: `.inspect()` in `eds-prise/lib/out-helpers.R` and in `md-N/lib/out_helpers.R`. It discarded Quarto's stderr and passed the `.qmd` path unquoted. Rewritten 2026-12-31 on `processx::run()` (a base-R fix came first and the user found it verbose), and `processx` is now a direct dependency of both projects.

Two traps in the `rv` projects, both measured the same day. `md-N` tracked `hebstr` through a git URL that no longer resolves (`hebstr/hebstr`, no `DESCRIPTION` at the root), so no `rv add` or `rv sync` could run there until it moved to `R-hebstr.git`; it is pinned to `commit = 8ef775b…`, the sha of its lock, because tracking `main` would have replaced the installed `hebstr` 0.0.0.9000 by 0.1.0 in the reference project, so bumping it is a decision of its own. In `eds-prise`, `rv sync` advances `edstr` and `hebstr` from the shas of the lock to `main`: the sync was undone, library and lock restored, and the `rv.lock` there still pins the old shas.

Bounds: not for reading tool versions (rejected the same day, `getRversion()` and file reads serve in `eds-prise/_setup.R`); a need for a timeout does not justify it, `system2()` has a `timeout` argument; R code in another process goes to `callr`.

Reference for when a trigger is met: Dr. Mowinckel's advent calendar #RCLIAdvent2026 (Bluesky `@drmowinckels.io`, code announced at `drmowinckels.io/advent`, day 25 post `3n5i54po2vn22`), 25 days on wrapping a CLI tool in an R package with `processx`. Days 7, 8, 11, 12, 17 and 18 (one runner, arguments as vectors, errors, showing the command, long and parallel jobs) cover the `shQuote()` and stderr problems above. Reviewed 2026-12-31: the user built nothing from the series itself, `.inspect()` above being the one change. Days 14 (versions), the timeout material, and 22–23 (CI, CRAN) stay outside the bounds unless a package heads to CRAN.

**Why:** no current need justified the change.

**How to apply:** bring it up when a trigger is met, and declare processx as a direct dependency then (it was only an indirect one in `eds-prise`); point to the days above, never propose the series unprompted.

## salsa (Rust)

`salsa-rs/salsa` is a Rust library for incremental recomputation. On 2026-12-03 the user said it may interest them the day they start developing more in Rust.

Revisit trigger: a long-running Rust program of the user's (language server, watch mode) recomputing derived results from changing inputs.

**Why:** no local Rust project would consume it yet.

**How to apply:** when the user designs such a program, bring salsa up; do not propose it for R or Python work. Reading and R equivalents: `~/dotfiles/_meta/notes/dev/salsa-reco.md`.
