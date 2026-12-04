# diplodocus: rejected for the technical documentation of eds-avc

2026-12-04.
Decision asked: should diplodocus produce the technical documentation of eds-avc?

## Restating the question

The user's words: "diplodocus documentation technique pour eds-avc", after the intuition that the tool would suit "une doc monorepo".

- Can its API extraction reach the code of eds-avc?
- Failing that, does it bring anything for hand-written technical pages that Quarto, already installed, does not?

Read as documentation for whoever maintains the code, distinct from the project's Quarto book.
That reading is an assumption.
Done means a verdict grounded in the machine and the upstream source.
Out of scope: one site shared by the user's own packages, which was not evaluated.

## The tool

`jolars/diplodocus`, read on 2026-12-04: a Rust CLI building one documentation site for Python, R, Julia, Rust and C++ packages, from extracted API references plus Markdown or Quarto Markdown guides.

- Created 2026-08-30, pushed 2026-12-03, not archived, one human contributor, no milestone, one open issue.
- 21 releases, the first on 2026-10-15; latest v0.20.0 (2026-12-03), also the PyPI version (`requires_python >=3.11`, `MIT OR Apache-2.0`).
- Install routes: `uv tool install diplodocus`, npm, or a cargo-dist installer script.
  None was run.

## Decision

Rejected.
The pass stopped at the mapping onto this machine: the capability that sets the tool apart reaches none of the R code and little of the Python.

**API extraction does not reach the R code.**
An R target must be a package root: the configuration reference states that "Normal R commands require every R target to select the package root (`.`), and the native checkout must contain DESCRIPTION", `src/assembly/r_native.R` opens it with `read.dcf`, and `src/assembly/r_runtime.R` loads the checkout with `pkgload::load_all`.
eds-avc has no `DESCRIPTION`, no `NAMESPACE` and no roxygen line.
Its R side, about 2,200 non-test lines and 82 function definitions, would get nothing.

**The Python reach is narrow.**
Only `annot/core/` (27 public definitions, 25 with a docstring) and `pred/lib/` (15, 4 with a docstring) are importable modules.
Extraction imports the checkout and requires Sphinx `>=9.0.4,<10`, absent from the project environment.
Whether the two directories can be declared as targets as they stand was not tested.

**Hand-written pages need no new tool.**
Quarto 1.11.9 is installed and the project already renders a book with it.

No trial was proposed: the reading settled the question.
The harness is not touched: nothing was installed, and the installer script only downloads `diplodocus-installer.sh` from the latest GitHub release, whose own writes were not read.

### Usage warning

For a later trial on a roxygen package: R commands regenerate `man/`, `NAMESPACE` and some `DESCRIPTION` fields in the supplied checkout, with no rollback on a later failure (`docs/guide/extraction/r.md`, section "Roxygen2 or maintained Rd").
Run it on a copy.

### Revisit trigger

Either of these:

- diplodocus accepts an R target that is a directory of scripts, without `DESCRIPTION`;
- the R helpers of eds-avc become a package with a `DESCRIPTION`.

The question of a site shared by the user's packages is a separate invocation, not a revisit of this one.

### Revert path

Nothing installed and no file fetched to disk.

## What stays uncovered

- The shared site across separate package checkouts (`repositories` in `diplodocus.yaml`): documented, not evaluated.
- Rendering of the existing book under diplodocus, custom formats and extensions included: not checked.
- The technical documentation of eds-avc itself: this verdict only removes one candidate.
