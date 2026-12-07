---
name: fast-anything rejected for slow R code
description: fast-anything (agent-written Rust ports of hot functions) rejected 2026-11-29 for slow R or Python code; R takes only plain vectors and lists, no local CPU-bound Python workload found
metadata:
  type: project
---

`EL4CTEO/fast-anything` rejected on 2026-11-29 for the question "a slow R code", and the other uses closed the same day. Nothing installed. Its R backend accepts only atomic vectors and lists (no data frame, factor, date, matrix) from top-level functions run by `Rscript app.R`. The one fitting function found locally is edstr's `.re2_fold`, where the port could not ship in the package. Python reaches further (NumPy, dataclasses, no pandas or polars) but no local CPU-bound workload was found. A fork to close the gaps was declined the same day.

Revisit trigger: a profile of an R or Python script of the user's, outside a package and on shareable data, showing most of its runtime in a hand-written deterministic function on plain data, or upstream `.fa_json` accepting data frames, factors or matrices, or `enable` building into an R package.

**Why:** the tool cannot deliver into a package, and it hands recorded real arguments to the coding agent, which rules it out as is on clinical data.

**How to apply:** for slow R, profile first, then vectorise or use a compiled package, then port by hand with `Rcpp` or `cpp11` and a differential test. Full reading, usage warnings and revert path: `~/dotfiles/_meta/notes/dev/fast-anything-reco.md`. See [[feedback_benchmark_power_state]].
