---
name: R environment and tooling preferences
description: Confirmed R environment idioms (rv not renv, system2 over system, how an rv project activates at startup, library() over pkg:: in scripts, except here: always here::here(), never library(here))
metadata:
  type: feedback
---

Package management uses `rv` (not renv). Lockfile is `rv.lock`. Do not suggest `install.packages()` or renv commands.

An rv project's `.Rprofile` activates the library with `source("rv/scripts/activate.R")`; a sync at startup is the optional `.rv$sync()` line after it, active in umb-coco alone and commented out in eds-epimad and eds-prise (checked 2026-10-19 over the 17 `.Rprofile` under `~/Documents`; the others carry no sync line at all, crpv-ciclo and eds-avc having dropped theirs when their session setup moved out of `.Rprofile` into a `setup.R`). No `.Rprofile` under `~/Documents` calls `system2("rv", "sync")`.

`system2("cmd", "args")` is preferred over `system("cmd args")` for CLI calls from R: cleaner argument separation, better cross-platform behavior, return value is the exit code.

**Why:** User asked to add `rv sync` to `.Rprofile` and asked a follow-up about `system2` vs `system`; confirmed the distinction matters to them.
**How to apply:** When suggesting CLI execution from R, default to `system2`. When discussing package management, always use rv idioms. See [[user_profile]].

In an R script or a Quarto chunk, a package already declared in the project (`rproject.toml`, `DESCRIPTION`) is attached with `library()` at the top and its functions are called bare: no systematic `pkg::` prefix. A prefix stays where it does work: a name two attached packages both export, or a single call to a package not worth attaching.

**Why:** the user corrected a script written with `dplyr::`, `DBI::`, `purrr::` on every call (`~/Documents/packages/snds_test/activite_ps.R`, then under eds-prise, 2026-12-16): once the dependency is declared, the prefix is noise.
**How to apply:** scripts and chunks. Package source under `R/` is my own reading of the limit, not the user's ruling: `library()` is not allowed there, so `pkg::` or `@importFrom` stays.

Exception: `here` is never attached with `library(here)`. Every call is written `here::here()` (`here::i_am()` likewise), even in a script that attaches everything else; `rules/r.md` already writes it `here::here()`.

**Why:** user ruling 2026-12-16, after `library(here)` was written into `snds_test/activite_ps.R` and `ggsql/render.R` under the rule above. here's own vignette (section "Conflicts with other packages") gives `here::here()` as the way around `plyr` also exporting a `here()`.
**How to apply:** any R script, Quarto chunk or `.Rprofile`: leave `here` out of the attached packages and prefix every call.
