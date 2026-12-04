# DESIGN-PREK-HOOK-REPO.md

Design note on making the project prek configs run on a machine without these dotfiles, decided 2026-12-03.

## `dotfiles` is the hook repository for the own scripts

Approved by the user on 2026-12-03.
Measured on `eds-avc` 2026-12-04, prek 0.6.0: `cli:shellharden:4.3.2` built 4.3.2, and the `prose-lint` hook cloned from GitHub passed a clean file and refused a faulty one, both with and without the script on the PATH.
Measured the same day over the other consumers, `prek run --all-files` rewrote nothing and the two moved hooks passed wherever they are declared.
Two repositories fail on an unrelated hook: `md-nesrine` on `jarl-check` (`undesirable_operator` in `lib/out_helpers.R`) and `py-edscrib` on `pyrefly-check` (its `.venv/bin/python3` dangles, the uv 3.13 interpreter it targets being gone).
In `eds-prise` and `umb-rmi` the fixer matching an uncommitted file (`panache-format`, `air-format`) ran on the other files only.

1. `.pre-commit-hooks.yaml` and the launcher `_meta/hooks/launch` in `dotfiles` serve `prose-lint`, then `metadata-only`.
   The launcher runs the script found on the PATH, else the repository copy at `rev`.
2. The project configs and the scaffold `_meta/profiles/prek.toml` consume both by `rev`.
   `dotfiles` tags are semver from `v0.1.0` (user, 2026-12-04).
3. The local `panache-format` and `pyrefly` hooks of the projects and the scaffold move to the upstream hooks `jolars/panache-pre-commit` and `facebook/pyrefly-pre-commit`, each project carrying the tool config it needs.
4. `shellharden` stays a local hook and becomes `language = "rust"` with `additional_dependencies = ["cli:shellharden:4.3.2"]`, bumped by hand (user, 2026-12-04).
   `stylelint`, `prettier` and the hooks of the `dotfiles` config stay as they are.
5. The CI workflows drop the `--skip` entries that become useless.

The goal (user, 2026-12-03): the hooks work where `dotfiles` is absent, typically on another user's machine, for every repository using them, private ones included.
No project needs to freeze its version of the rules.

## The scripts keep one source and the PATH copy keeps precedence

`hebstr/dotfiles` is public, so a consumer fetches it by `rev` and no second repository is needed.
On a machine that has the script on the PATH, the commit gate and the Claude Code hooks (`prose-lint-pretool.sh`, `format-on-edit.sh`) run the same file.

Accepted costs:

- A machine without the script gets a rule change only after a push, a tag and a `rev` update.
- An unrelated program named like the script on a third party's PATH would be picked.
- A consumer clones the whole of `dotfiles`.

## A local hook is portable when prek installs its tool

A `language = "system"` hook assumes the tool is installed, while a managed language lets prek build it from `additional_dependencies`.

- The local hooks of the `dotfiles` config check that repository alone, those running its own scripts using the copy of the commit being checked.
- `stylelint` and `prettier` serve `quarto-hebstr-doc` alone, which pins them through its `npm` install.
- `shellharden` has no upstream hook repository, is published on crates.io, and is used by the scaffold, `eds-avc`, `crpv-ciclo` and `crpv-aod`.

## Scope left to change

Measured 2026-12-03.

```
| Hook | To change |
|---|---|
| metadata-only | eds-avc, eds-prise, crpv-ciclo, crpv-aod, md-nesrine, the scaffold |
| panache-format | eds-avc, eds-prise, crpv-ciclo, crpv-aod, md-nesrine, py-edscrib, the scaffold |
| pyrefly | eds-prise, quarto-hebstr-doc |
```

`pyrefly-check` already comes from upstream in the scaffold, `eds-avc`, `crpv-ciclo`, `crpv-aod` and `py-edscrib`.

What the moved hooks need:

- `panache.toml` is absent from `eds-avc`, `crpv-ciclo`, `md-nesrine` and `py-edscrib`, which format today under the global `panache/.config/panache/config.toml`.
  Each new file copies that config in full, because a project file replaces it (`rules/quarto.md`).
- The upstream `panache-format` passes `--force-exclude`, which `eds-prise` and `md-nesrine` do not pass today.
- `eds-prise` must keep `--ignore-missing-imports pyodbc`.
- `quarto-hebstr-doc` has no pyrefly config, without which the upstream hook checks nothing, and its `-p default` must move into that config.
- A pyrefly config under the upstream hook needs `python-interpreter-path` and `project-excludes` (`rules/python.md`, section "Pre-commit hook (prek)").
  `quarto-hebstr-doc` had no `.venv` on 2026-12-03, so its interpreter path is to be settled first.

The CI skip left to drop is `--skip pyrefly` in `quarto-hebstr-doc`.

## `metadata-only` brings its own textconv driver

The script resolves its own real path and passes `git/.config/git/out-textconv.py` of that same clone to `git -c diff.out-textconv.textconv=...`, so no git config is read and a third party has nothing to set up.
The path is quoted with `%q` because git hands the textconv value to a shell.
Its refusal names `metadata-only --restore` when the `metadata-only` of the PATH is the script that ran, which keeps the short command of `_meta/notes/git-out-textconv.md`, and the absolute path of that script otherwise.
The consuming project keeps its `.gitattributes`, and a third party needs `uv`.
The consumers reach it only through a tag newer than `v0.1.0`.

## Rollout order

1. Done 2026-12-04: `prose-lint` and `shellharden` moved to their portable form in every consumer.
   The remote block sits above the local one, so that `prose-lint` still runs before `panache-format`.
2. Handle `metadata-only`, `panache` and `pyrefly`.
   Done when no project config or scaffold names `metadata-only`, `panache` or `pyrefly` in a `repo = "local"` hook.
   It also requires each moved project to carry its tool config and pass `prek run --all-files`, and the `render.yml` of `quarto-hebstr-doc` to skip no hook, its comment above the skip going with it.

## Rejected routes

### Publish nothing

Approved earlier the same day against a narrower goal, CI coverage alone, and superseded: the local hooks fail on a machine without the scripts.

### A dedicated hook repository (`hebstr/pre-commit`)

It moves the scripts and their tests out of `dotfiles`, and needs an install step or a copy to keep them on the PATH for the Claude Code hooks.

### A manifest whose `entry` is the script itself

On the owner's machine a rule change would reach the projects only after a tag and a `rev` update, while the Claude Code hooks apply it at once.

### A local hook downloading the script from `main`

PATH first, `curl` otherwise: it runs unpinned code on a third party's machine.

### Managed `node` hooks for `stylelint` and `prettier`

They add a second version list beside the `npm` one.

### Republishing third-party tools

Excluded by the user.

### Agent hooks calling the pinned hook through `prek run`

Tested 2026-12-03 against the local hook of `dotfiles`, `prek run prose-lint --files <file>`:

```
| Case | Result |
|---|---|
| file in the repository | works |
| temporary mirror outside the repository, run from the repository | works |
| directory outside any git repository | exit 2 |
| time per call | about 17 ms, against 4 ms for the direct call |
```

- The agent hooks lint prose where no `prek.toml` declares the hook, so they would need a fallback.
- `prose-lint-pretool.sh` blocks on any failing output its filter does not recognise, so the "not in a git repository" failure would block a write.
- The report path comes out relative, which the hook's substitution of the mirror path by the real one would miss.

## Open points

- Not tested: the upstream `pyrefly` and `panache` hooks in the projects to move, CI included.
- `metadata-only` run from a clone is covered by `_meta/tests/metadata-only.bats` through the launcher, not yet by prek fetching it from GitHub.
- `prose-lint` uses `mapfile`, so it needs bash 4 or later, and it was tried on Linux only.
  Its messages and exemptions name conventions of these dotfiles.
- `metadata-only` uses `mapfile -d`, which needs bash 4.4 or later.
- `eds-prise` `.claude/DESIGN-CI.md` records the local `system` hooks and the skip list they impose, which step 2 makes stale.
- Decisions 3 and 4 take tool versions from a `rev` or from the hook config, where `_meta/notes/prek-hook-versions-reco.md` requires the installed binary when the machine has it.
  That note stays deferred.
