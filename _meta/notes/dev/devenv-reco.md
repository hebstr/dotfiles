# devenv: does it enter this setup?

2026-12-14. Decision asked: is devenv, seen in `jolars/versionary`, useful to the user's way of working across projects, with `quarto-hebstr-doc` as the worked example?

## Restating the question

The user's words: « certains devs utilisent devenv dans leurs repos, comme par exemple ici : https://github.com/jolars/versionary/ ; je ne comprends pas ce que c'est mais j'ai l'intuition que ça pourrait m'être utile. »

devenv is a per-project development environment declared in Nix: `devenv.nix` lists packages, languages and hooks, `devenv.lock` pins the nixpkgs revision they come from, and `devenv shell -- <cmd>` runs a command with exactly those binaries, locally and in CI.
versionary uses it for that last property: its CI installs Nix, then devenv, and runs `devenv shell -- biome ci .` so Biome runs at the version `devenv.lock` pins for local development.

Split into questions whose answers can diverge:

1. Does devenv close the one toolchain gap measured on `quarto-hebstr-doc`, no shared Quarto version between local and CI, better than what exists without Nix?
2. Does it fit the R stack (rv) and the Python stack (uv) of the user's other projects?
3. Does it add anything to the hooks already run by prek?
4. What does it cost on the machine and in the Claude Code harness?

Done means one answer per question, a revisit trigger and a revert path.
Out of scope: the versionary release work of `quarto-hebstr-doc` (its `DESIGN-RELEASE.md`), owed to another session.

## The tool

Read 2026-12-14 with `gh api`: `cachix/devenv`, created 2022-10-22, pushed 2026-12-14, not archived, Apache-2.0, 416 open issues and pull requests, 25 watchers, 2 milestones, 319 human contributors across all pages (two maintainers carry most commits: `domenkozar` 3191, `sandydoo` 2032).
Latest release `v2.4.0`, 2026-09-24.
Install route documented for Linux (`docs/src/content/docs/getting-started.mdx`): the Nix multi-user installer (`sh <(curl -L https://nixos.org/nix/install) --daemon`), then `nix-env --install --attr devenv` or `nix profile install nixpkgs#devenv`.

Machine state, same day: `nix` and `devenv` absent; `direnv` 2.32.1 (`/usr/bin/direnv`); `quarto` 1.11.9 (`/usr/local/bin/quarto` resolving to `/opt/quarto/bin/quarto`); `prek` 0.6.1; `rv` 0.23.3 (`~/.local/bin/rv`).

## Protocol

No trial: every verdict-carrying claim was read at its source.
Corpus: `quarto-hebstr-doc`'s own pins (`quarto-required: ">=1.10.19"` in `_extension.yml`, the action SHAs of `render.yml` and `pages.yml`, `prek.toml`, `package-lock.json`).
Comparator: the local upstream Quarto 1.11.9 bundle, and upstream Quarto's `configuration` file at tag `v1.10.18`.
nixpkgs was read at the revision `cachix/devenv-nixpkgs` `rolling` pins in its `flake.lock` (`nixpkgs-src`, `nixpkgs-unstable`, rev `5d2b81a7`, 2026-11-14), since `rolling` is the input versionary's `devenv.yaml` takes and the default a new devenv project gets.

## Results

### Quarto from devenv: below the extension's minimum, and not upstream Quarto

At the `rolling` revision, `pkgs/by-name/qu/quarto/package.nix` packages Quarto 1.10.18, below the `>=1.10.19` that `_extension.yml` declares (nixpkgs master carried 1.11.9 the same day).
More decisive than the version: the derivation's `installPhase` deletes Quarto's vendored `deno`, `pandoc`, `typst`, `esbuild` and `dart-sass` and symlinks nixpkgs' builds in their place, and `preFixup` sets `QUARTO_R` and `QUARTO_PYTHON` by default to a Nix R carrying `rmarkdown` and a Nix Python carrying `jupyter`.
Tool by tool, against upstream Quarto 1.10.18's `configuration`: pandoc 3.7.0.2 (default `pandoc-cli` of `hackage-packages.nix`) for upstream's 3.10; deno 2.9.8 for 2.7.14; dart-sass 1.107.1 for 1.101.0; typst 0.15.1 for 0.15.1.
A Quarto extension whose Lua filters and SCSS are validated under that Quarto is validated against a toolchain no consumer running the official Quarto installer has.
The devenv tracker holds no issue or pull request mentioning Quarto (search, 2026-12-14).

### Pinning Quarto in CI: available without Nix

`quarto-dev/quarto-actions/setup` at the SHA `render.yml` pins (`8a96df13`, v2.2.0) takes a `version` input: "a release tag without "v" prefix", `pre-release`, or `release` (the default, the latest stable).
Neither workflow passed it at the time of the reading, so CI rendered on whatever stable Quarto existed on the day of the run.

### R: a second package source with no version pin

`src/modules/languages/r.nix` has `enable`, `package` (default `pkgs.R`), `radian.*` and `lsp.*` (default on, `rPackages.languageserver` through `rWrapper`): no R version option, no lockfile integration, no rv or renv.
R packages come from nixpkgs' `rPackages`, a second source beside rv.
Issue #1612 (install packages from a `DESCRIPTION`) is open since 2024-11-24.

### Python: uv kept, its environment moved

`src/modules/languages/python/default.nix` has `uv.enable` and `uv.sync.enable`, and when uv is on it sets `UV_PROJECT_ENVIRONMENT` to `$DEVENV_STATE/venv`, `UV_PYTHON_DOWNLOADS=never` and `UV_PYTHON_PREFERENCE=only-system`: the project venv leaves `.venv`, and uv stops managing interpreters in favour of the Nix Python.

### Hooks: prek again, declared elsewhere

`src/modules/integrations/git-hooks.nix` now defaults `git-hooks.package` to `pkgs.prek`, so devenv's hooks run on the runner already in use; the hook list moves from `prek.toml` into `devenv.nix`.

### Harness: nothing unless asked, a remote MCP server when asked

`src/modules/integrations/claude.nix` is gated by `claude.code.enable` (`mkEnableOption`, off by default).
When on, it writes the project's `.claude/settings.json`, `.claude/commands/`, `.claude/agents/`, `.claude/skills/`, and a `.mcp.json` whose default `mcpServers` is the remote `https://mcp.devenv.sh`; with `git-hooks` enabled it adds a `PostToolUse` hook on `^(Edit|MultiEdit|Write)$` running the hook runner.
The machine-level cost is the Nix daemon install; what that installer writes was not read in this pass.

## Decision

Rejected, by question:

1. The Quarto gap: no. devenv's Quarto comes from nixpkgs, which on the `rolling` input is below the extension's minimum and in every case runs a pandoc, deno and dart-sass other than the ones Quarto ships. For an extension, "the same Quarto locally and in CI" has to mean the upstream bundle, which `quarto-actions/setup`'s `version` input already gives CI.
2. R and Python: no. R loses rv as its single package source and gains no version pin; Python keeps uv but moves its venv and its interpreter management under Nix.
3. Hooks: nothing to add, prek already runs them from `prek.toml`.
4. Cost: a Nix daemon on the machine for a pinning job the existing lockfiles (`prek.toml`, `package-lock.json`, rv, uv) already do per tool; the harness stays untouched unless `claude.code.enable` is set.

What devenv does well, and what versionary buys with it, is one lockfile for a polyglot toolchain (Node, Rust, Go task runner, Biome) that contributors load with one command.
That need does not exist here today: one developer, and every tool of `quarto-hebstr-doc` already pinned in its own ecosystem.

No trial was proposed: the reading settled every question.

Revisit trigger: nixpkgs' `quarto` derivation stops replacing the bundled pandoc (or pins nixpkgs' pandoc to the version Quarto's `configuration` declares) while `devenv-nixpkgs` `rolling` carries a Quarto at or above the extension's `quarto-required`; or devenv's `languages.r` gains an rv integration with an R version option (issue #1612 merged is the first sign); or a project of the user's gains outside contributors who need a one-command polyglot toolchain.

Revert path: nothing was installed and nothing remains fetched; the three source files read into the session scratchpad were deleted in the same pass.

## The concepts worth transplanting

- Pin the CI Quarto through `quarto-actions/setup`'s `version` input, which is the `devenv.lock` idea without Nix. For `quarto-hebstr-doc` this also closes the open item of its `PLAN.md` that Quarto 1.10.19, the declared minimum, is rendered nowhere: a `render.yml` matrix on `1.10.19` and `release` covers the floor and the latest. Accepted by the user and applied to `render.yml` on 2026-12-14; `pages.yml` still passes no `version`.
- A distribution's Quarto is not necessarily upstream Quarto: nixpkgs swaps the bundled pandoc for its own. Before trusting any repackaged Quarto (a distro package, a Nix shell, a container image) for extension work, compare `quarto pandoc --version` with the `PANDOC=` line of Quarto's `configuration` at the same tag.

## What stays uncovered

- What the Nix multi-user installer writes on Ubuntu (systemd units, build users, shell profile edits) was not read.
- Whether nixpkgs master's default pandoc differs from `rolling`'s was not read; only Quarto's version on master was.
- Whether Quarto 1.10.18 or 1.11.9 renders `quarto-hebstr-doc` correctly under pandoc 3.7.0.2 was not measured: the rejection rests on the substitution itself, not on a broken render.
