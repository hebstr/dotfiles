---
name: processx-deferred
description: processx (R) assessed 2026-12-04: nothing changed now; bring it up at a background process, live output from a long job, or a rework of hebstr's diagram renderer
metadata:
  type: project
---

On 2026-12-04 the user asked to keep processx for later; no code was changed for it.

Revisit triggers: R needing to drive a background process (a `llama-server`, started, polled and killed via `processx::process$new()`), live output from a long external job, or a rework of `.diagram_render()` in `~/Documents/packages/R-hebstr/R/easy_diagram.R` (it would drop the `shQuote()` calls and the stderr tempfile).

Second candidate, same copy in two projects: `.inspect()` in `eds-prise/lib/out-helpers.R` and in `md-nesrine/lib/out_helpers.R`. It discards Quarto's stderr and passes the `.qmd` path unquoted, so a path with a space would fail. Neither had been reported as a problem.

Bounds: not for reading tool versions (rejected the same day, `getRversion()` and file reads serve in `eds-prise/_setup.R`); a need for a timeout does not justify it, `system2()` has a `timeout` argument; R code in another process goes to `callr`.

**Why:** no current need justified the change.

**How to apply:** bring it up when a trigger is met, and declare processx as a direct dependency then (it was only an indirect one in `eds-prise`).
