# DESIGN-PREK-HOOK-REPO.md

Design note on making the project prek configs run on a machine without these dotfiles, decided 2026-12-03.

## `dotfiles` is the hook repository for the own scripts

Approved by the user on 2026-12-03.
Measured on `eds-avc` 2026-12-04, prek 0.6.0: `cli:shellharden:4.3.2` built 4.3.2, and the `prose-lint` hook cloned from GitHub passed a clean file and refused a faulty one, both with and without the script on the PATH.
Measured the same day over the other consumers, `prek run --all-files` rewrote nothing and the two moved hooks passed wherever they are declared.
In `eds-prise` and `umb-rmi` the fixer matching an uncommitted file (`panache-format`, `air-format`) ran on the other files only.

1. `.pre-commit-hooks.yaml` and the launcher `_meta/hooks/launch` in `dotfiles` serve `prose-lint` and `metadata-only`.
   The launcher runs the script found on the PATH, else the repository copy at `rev`.
2. The project configs and the scaffold `_meta/profiles/prek.toml` consume both by `rev`.
   `dotfiles` tags are semver from `v0.1.0` (user, 2026-12-04).
3. `panache-format` and `pyrefly-check` come from the upstream hooks `jolars/panache-pre-commit` and `facebook/pyrefly-pre-commit`, each project carrying the tool config it needs.
4. `shellharden` stays a local hook with `language = "rust"` and `additional_dependencies = ["cli:shellharden:4.3.2"]`, bumped by hand (user, 2026-12-04).
   `stylelint`, `prettier` and the hooks of the `dotfiles` config stay as they are.
5. The CI workflows skip no hook that prek can build.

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

## `metadata-only` brings its own textconv driver

The script resolves its own real path and passes `git/.config/git/out-textconv.py` of that same clone to `git -c diff.out-textconv.textconv=...`, so no git config is read and a third party has nothing to set up.
The path is quoted with `%q` because git hands the textconv value to a shell.
Its refusal names `metadata-only --restore` when the `metadata-only` of the PATH is the script that ran, which keeps the short command of `_meta/notes/git-out-textconv.md`, and the absolute path of that script otherwise.
The consuming project keeps its `.gitattributes`, and a third party needs `uv`.

## Tool configs the upstream hooks read

- A project `panache.toml` starts from a full copy of `panache/.config/panache/config.toml` and may then differ, because a project file replaces it (`rules/quarto.md`).
- `eds-prise` passes `--ignore-missing-imports pyodbc` through the hook's `args`.
- `quarto-hebstr-doc` imports the standard library only, so its `pyrefly.toml` holds `preset = "default"` and pins no interpreter.

## Rollout order

1. Done 2026-12-04: `prose-lint` and `shellharden` in their portable form in every consumer.
   The `dotfiles` block sits above the others, so that `prose-lint` still runs before `panache-format`.
2. `metadata-only`, `panache` and `pyrefly`.
   Done when no project config or scaffold names one of them in a `repo = "local"` hook, each moved project carries its tool config and passes `prek run --all-files`, and the `render.yml` of `quarto-hebstr-doc` skips no hook.
   Open on one count: `prek run --all-files` fails in `md-nesrine` on `jarl-check` (`undesirable_operator` in `lib/out_helpers.R`) and in `py-edscrib` on `pyrefly-check` (its `.venv/bin/python3` dangles), both failures predating the move.

## Rejected routes

### Publish nothing

Approved earlier on 2026-12-03 against a narrower goal, CI coverage alone, and superseded: the local hooks fail on a machine without the scripts.

### A commit SHA as `rev` instead of a tag

Rejected by the user on 2026-12-04, no consumer outside their own projects included.
Measured the same day, prek 0.6.0: `prek update --dry-run --cooldown-days 0` on a `rev` set to a commit newer than `v0.1.0` proposes `v0.1.0`, a step back to a manifest without the later hooks.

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

- Not tested: the upstream `panache-format` on a machine without `air`, `ruff` or `jarl`.
- `metadata-only` fetched by prek from GitHub ran with nothing staged; its refusal from a clone is covered by `_meta/tests/metadata-only.bats` alone.
- `prose-lint` uses `mapfile`, so it needs bash 4 or later, and it was tried on Linux only.
  Its messages and exemptions name conventions of these dotfiles.
- `metadata-only` uses `mapfile -d`, which needs bash 4.4 or later.
- The fixes of the 2026-12-05 review of `metadata-only` (`--restore` from a subdirectory, the `git add` line under `git commit -a` or with paths, a failing `git diff` no longer read as clean, the "not routed" advice) are not in `v0.2.0`.
  `v0.2.1` carries them; a machine without the script misses them in a project whose `prek.toml` declares `metadata-only` and still pins `v0.2.0` for `hebstr/dotfiles`, and the point stays open while one of `md-nesrine`, `crpv-ciclo`, `crpv-aod`, `eds-avc` or `eds-prise` pins that tag.
- The same review noted without fixing: under `LC_ALL=C`, a clone path holding a non-ASCII character is quoted by `%q` in a form `dash` misreads, so the hook fails closed (exit 128, reproduced; no known occurrence).
  The remedy, if one occurs, is to pass the path through an environment variable named in the textconv value instead of quoting it.
- Noted without fixing at the 2026-12-05 review of `_meta/tests/metadata-only.bats`: `metadata-only` reads the `diff` attribute from the index while `git diff` honours the worktree `.gitattributes`, so with the mapping staged but removed from the worktree file, a direct call passes a metadata-only rewrite with exit 0 and no output (fails open, reproduced; no known occurrence).
  prek sets unstaged changes aside, so the hook path should not reach this case; that was not measured.
- Decisions 3 and 4 take tool versions from a `rev` or from the hook config, where `_meta/notes/prek-hook-versions-reco.md` requires the installed binary when the machine has it.
  That note stays deferred.
