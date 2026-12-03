# salsa: of interest if Rust development grows

2026-12-03. Decision asked: what is salsa for, and is it worth keeping in mind?

## Restating the question

- What does salsa do, and what could it be useful for here?
- Is there anything to adopt now?

Done means an explanation grounded in the upstream source, and a verdict.
Out of scope: learning the API, writing code with it.

## The tool

`salsa-rs/salsa`, read on 2026-12-03: a Rust library for on-demand incremental computation, with nothing to install or run on its own.
Created 2018-09-28, pushed on the day of this reading, not archived, 91 non-bot contributors, 2 milestones, 99 open issues and pull requests.
Release and crates.io version 0.28.7 (2026-11-28), Apache-2.0 OR MIT, `rust-version` 1.95, pre-1.0, described on crates.io as "experimental".

A program declares inputs and pure functions over them.
Salsa memoizes each result and records what each function read while running.
After an input changes, it re-executes what depended on it, and stops propagating when a recomputed result equals the previous one ("backdating", `book/src/reference/algorithm.md`).

## Nearest equivalents in R

- `targets` has the early cutoff, since its `depend` cue compares hashes of upstream values (`R/tar_cue.R`), but it orchestrates pipeline steps on disk, between runs, from dependencies found by code analysis.
- Shiny reactivity has the in-process, run-time dependency tracking, without the early cutoff: with shiny 1.14.0, a `reactive()` downstream of `x() > 0` ran again when `x` went from 1 to 2.

## Decision

Nothing to adopt now: no Rust project here would consume it.
The user's position on 2026-12-03: salsa may become of interest the day they start developing more in Rust.

It already runs here inside other tools:

- `panache` 3.20.0 declares `salsa = "0.28.5"`, and uses it in `src/salsa.rs` for both its LSP and its CLI lint path;
- `rust-analyzer` declares it on its default branch.

Revisit trigger: Rust development of the user's growing, and in particular a program that stays running and recomputes derived results from changing inputs (language server, watch mode).

Revert path: nothing was installed.
`cargo info salsa` downloaded the crate into the cargo registry cache.

## What stays uncovered

No salsa code was compiled or run, so nothing here speaks to its ergonomics, memory use or speed.
