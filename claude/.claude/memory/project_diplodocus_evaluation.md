---
name: diplodocus rejected for eds-avc technical docs
description: jolars/diplodocus (multi-language package documentation site) rejected 2026-12-04 for eds-avc technical docs, its R extraction needing a package; a shared site for the user's packages was not evaluated
metadata:
  type: project
---

`jolars/diplodocus` was rejected on 2026-12-04 for the technical documentation of eds-avc, before any install or trial.

Revisit trigger: diplodocus accepting an R target without `DESCRIPTION`, or the eds-avc R helpers becoming a package. A site shared by the user's own packages was not evaluated and is a separate question.

**Why:** eds-avc is an analysis pipeline rather than a set of packages, so its R code gets no API reference, and hand-written pages are already covered by Quarto.

**How to apply:** the technical documentation of eds-avc, written for a successor, is the section « Reprendre le projet » of its `README.md`, in plain Markdown: extend it there. Reading and trial warning (roxygen regeneration writes into the checkout): `~/dotfiles/_meta/notes/docs/diplodocus-reco.md`.
