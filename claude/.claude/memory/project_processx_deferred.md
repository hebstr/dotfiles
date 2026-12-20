---
name: processx-and-salsa-deferred
description: "Two libraries kept for later, to bring up when their trigger is met: processx (R, assessed 2026-12-04) at a background process, live output from a long job, or a rework of hebstr's diagram renderer; salsa (Rust incremental computation, explained 2026-12-03) at a long-running Rust program such as a language server or a watch mode"
metadata:
  type: project
---

## processx (R)

On 2026-12-04 the user asked to keep processx for later; no code was changed for it.

Revisit triggers: R needing to drive a background process (a `llama-server`, started, polled and killed via `processx::process$new()`), live output from a long external job, or a rework of `.diagram_render()` in `~/Documents/packages/R-hebstr/R/easy_diagram.R` (it would drop the `shQuote()` calls and the stderr tempfile).

Second candidate, same copy in two projects: `.inspect()` in `eds-prise/lib/out-helpers.R` and in `md-N/lib/out_helpers.R`. It discards Quarto's stderr and passes the `.qmd` path unquoted, so a path with a space would fail. Neither had been reported as a problem.

Bounds: not for reading tool versions (rejected the same day, `getRversion()` and file reads serve in `eds-prise/_setup.R`); a need for a timeout does not justify it, `system2()` has a `timeout` argument; R code in another process goes to `callr`.

**Why:** no current need justified the change.

**How to apply:** bring it up when a trigger is met, and declare processx as a direct dependency then (it was only an indirect one in `eds-prise`).

## salsa (Rust)

`salsa-rs/salsa` is a Rust library for incremental recomputation. On 2026-12-03 the user said it may interest them the day they start developing more in Rust.

Revisit trigger: a long-running Rust program of the user's (language server, watch mode) recomputing derived results from changing inputs.

**Why:** no local Rust project would consume it yet.

**How to apply:** when the user designs such a program, bring salsa up; do not propose it for R or Python work. Reading and R equivalents: `~/dotfiles/_meta/notes/dev/salsa-reco.md`.
