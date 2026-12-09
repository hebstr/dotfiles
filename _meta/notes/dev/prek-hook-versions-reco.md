# prek hook versions against installed binaries

Status: deferred by the user on 2026-12-03. No config was changed for it.

## Problem

Each hook `rev` is a copy of a tool version that nothing syncs, across `dotfiles`, 13 other project configs and the scaffold.
Measured 2026-12-03 across them: `air` pinned from 0.9.0 to 0.13.0, `ruff` from 0.14.14 to 0.17.6, and `eds-avc` on a `pyrefly` pre-release.
A `jarl-pre-commit` tag is the hook repository's own version since 1.0.0, not the version of `jarl` it installs.

## Requirement

The config stays portable: the installed binary when the machine has it, something equivalent otherwise.

## Proposed form

prek 0.6.0 documents no such fallback: a remote hook in a managed language builds its environment from `rev`.
A local hook can do it:

```toml
{ id = "ruff-check", name = "ruff check", language = "system", types_or = ["python", "pyi", "jupyter"], require_serial = true, entry = '''bash -c 'if command -v ruff >/dev/null; then t=ruff; else t="uvx ruff@latest"; fi; exec $t check --force-exclude --fix "$@"' --''' }
```

Tested 2026-12-03 inside a hook: the branch logic, with `ruff` 0.17.6 installed, and a `uvx ruff@0.16.0` fallback reached by probing a name that does not exist.
The snippet above, with `@latest` and `--fix`, has not been run as written.

```
| Tool | Fallback | State |
|---|---|---|
| ruff | uvx ruff@latest | command run standalone |
| air | uvx --from air-formatter@latest air | command run standalone |
| jarl | uvx --from jarl-linter@latest jarl | command run standalone |
| pyrefly, sqlfluff | package on PyPI | fallback untested |
| typstyle, stylua | nothing found on PyPI | keep the remote hook |
| shellcheck, shfmt | apt binaries too old | keep the remote hook |
| gitleaks, conventional-pre-commit, pre-commit-hooks | no local binary to align with | keep the remote hook |
```

The fallback takes `@latest` rather than a number because `prek update` does not reach a version written inside `entry`.
`sys-update` keeps the installed binaries current, so `@latest` stays close to them, at the price of a machine without the binary changing result at each release.

## Costs

- Every machine needs `bash`, and `uv` where the binary is absent.
- `R-edstr`, `skills` and `quarto-hebstr-doc` run prek in CI: their workflows likely need `uv` before the prek step (unverified). The `ci.yml` of `skills` already runs `setup-uv`, but after it.
- `entry`, file types and options are copied from the upstream manifest and no longer follow it.
- Alignment holds per machine: two machines updated unevenly give different results.

## Rejected

- Plain `language = "system"` hooks: they fail on a machine without the binary.
- A script rewriting every `rev` after `sys-update`: one more mechanism, a commit per repository, and a special case for `jarl`.
- `prek update`: it targets the latest eligible upstream tag, not the installed version.

## Remaining

Recommended scope: `ruff`, `air` and `jarl` in the scaffold and `ruff` in `dotfiles`, then `pyrefly` and `sqlfluff` once their fallback is tested.
Done when those hooks carry no `rev`, each fails on a faulty file, and the rules asking to align a `rev` say what replaces it.
The `pyrefly` part is bounded by `.agents/design/DESIGN-PREK-HOOK-REPO.md` (approved 2026-12-03), which moves the local `pyrefly` hooks of the projects to the upstream `rev` hook.
