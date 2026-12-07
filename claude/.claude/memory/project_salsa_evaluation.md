---
name: salsa-kept-in-mind-for-rust
description: salsa-rs/salsa (Rust incremental computation library), explained 2026-12-03; nothing to adopt now, may interest the user once they develop more in Rust
metadata:
  type: project
---

`salsa-rs/salsa` is a Rust library for incremental recomputation. On 2026-12-03 there was nothing to adopt, and the user said it may interest them the day they start developing more in Rust.

Revisit trigger: the user's Rust development growing, in particular a long-running program (language server, watch mode) recomputing derived results from changing inputs.

**Why:** no local Rust project would consume it yet.

**How to apply:** when the user designs such a Rust program, bring salsa up; do not propose it for R or Python work. Reading and R equivalents: `~/dotfiles/_meta/notes/dev/salsa-reco.md`.
