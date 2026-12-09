# YAML gate: prior research, nothing installed

Research note from `/workflow:reco` (2026-07-30), deferred; condensed on 2026-12-06.
No tool installed, no config file written, no hook added.
It exists so that the decision does not have to be restarted from zero.

## Current state

The only YAML coverage is the `check-yaml` hook (PyYAML parse) in `prek.toml` and `_meta/profiles/prek.toml`: a syntactic validity check at commit, nothing more.
Absent: `rules/yaml.md`, a `*.yml|*.yaml` branch in `claude/.claude/hooks/format-on-edit.sh`, a `sys-update` module, a YAML extension in the Positron settings.

## Surface to cover

Hand-written files, excluding vendored `_extensions/` and `node_modules/`:

- Quarto config (`_quarto.yml`, `_metadata.yml`, `_variables.yml`, `_brand.yml`, `_extension.yml`, `_publish.yml`, `filetree.yml`): already validated by `quarto render`, which `rules/quarto.md` imposes.
- pkgdown (`_pkgdown.yml` of R-edstr and R-hebstr): `pkgdown::build_site()`.
- GitHub Actions workflows of 4 repositories (R-edstr, claude-code-plugins, quarto-hebstr-doc, pingfanhu-website): no validation.
- dotfiles: `gh/.config/gh/config.yml`, no validation.

The volume is dominated by Quarto, but that class is already validated; the class with no coverage at all is the GitHub Actions workflows.

## Recommendation retained

Three pieces, reusing what exists rather than adding a toolchain:

1. **Formatter: `prettier`**, not `yamlfmt`. Already installed, pinned in `~/.local/share/css-gate/`, already tracked by the `css-toolchain` module of `sys-update`: nothing new to maintain for this layer.
2. **Linter: `yamllint`**, through `uv tool install` (module `uv-tools`), as a validating pass with `--strict`.
3. **Workflows: `actionlint`**, on `.github/workflows/` only.

Editor: the `redhat.vscode-yaml` extension (Open VSX `redhat/vscode-yaml`) for completion and SchemaStore schema validation.
It does not replace the gate: `yaml-language-server` has no batch mode, only the LSP transports `--stdio`, `--socket` and `--node-ipc`.
The order follows the other gates: formatter first, then a validating linter whose exit code decides.

## Why prettier and not yamlfmt

This reversed the initial intuition, which leaned to yamlfmt.
`yamlfmt` converts `|` block scalars into escaped strings with `\n` (google/yamlfmt issue #185, open, labelled `yaml_v3_problem`, "A bug in the underlying yaml library. These issues are vastly harder to fix"), and `run: |` blocks are exactly the content of the four workflow repositories.
Its single maintainer explains that yamlfmt parses nothing itself and inherits `gopkg.in/yaml.v3`, whose change is out of reach; the README states the project is not officially supported by Google.

Prettier leaves `|` and `>` blocks intact. Its cost is elsewhere and is settled by one setting: it rewrites `'simple'` to `"double"` and brings end-of-line comment padding down to one space, which conflicts with yamllint's default `comments.min-spaces-from-content: 2`, hence the setting at 1 on the `.yamllint` side.
Trap to avoid: `proseWrap: always`, which reflows and corrupts quoted scalars; the default `preserve` is safe.

`yq` is ruled out without hesitation: it swallows leading comments, flattens blank lines and flattens `|-`; it is not a formatter, as its maintainer admits.
`Biome` is unusable, not only "not yet": on its language-support matrix YAML parsing and formatting are "in progress" but **linting is "not in progress"**.

## yamllint config to plan

The three rules everyone disables, measured on about 8,200 public `.yamllint` files: `line-length` (6,944 occurrences), `truthy` (6,056), `document-start` (5,376). `extends: relaxed` stays a minority (876): the practice is to adjust `default`, not to fall to relaxed.

The false positive to know is the `on:` key of GitHub workflows, which yamllint treats as a boolean under YAML 1.1 semantics (adrienverge/yamllint issue #430, closed).
Three fixes, narrowest first: `truthy: {check-keys: false}`, `truthy: {allowed-values: [..., 'on']}`, or `# yamllint disable-line rule:truthy`.
The official documentation never mentions this case; it is knowledge passed on by the community.

Config discovery: `.yamllint`, `.yamllint.yaml`, `.yamllint.yml`, then `$YAMLLINT_CONFIG_FILE`, then `~/.config/yamllint/config`.
Exit codes: 1 on error; 2 on a warning alone, and only with `--strict`.

## Blocker to lift first: lifted

On 2026-07-30, `/usr/local/bin/yamllint` was not `adrienverge/yamllint` but a symlink to the npm package `yaml-lint` 1.7.0, which only parses and has no style rule.
Lifted 2026-09-25: that npm package was uninstalled and the path no longer exists (`.agents/plan/PLAN-ORPHANS.md`, pass of 2026-09-24).
The real yamllint is not installed: noble's apt offers 1.33.0-1 against 1.38.0 upstream, so `uv tool install yamllint` is the right channel.
Also absent from the machine: `yamlfmt`, `actionlint`, `go`, `yaml-language-server`.

## Schema validation: what exists and what does not

The SchemaStore catalogue was downloaded and inspected directly (HTTP 200, 1,402 schemas):

- **Present**: `GitHub Workflow`, `yamllint`, `.pre-commit-config`.
- **Absent**: zero occurrence of `quarto` or `pkgdown`, zero schema whose `fileMatch` targets `_quarto`, `_brand`, `_extension` or `_pkgdown`.

Schema validation is therefore useful only on `.github/workflows/`; do not seek one for the Quarto configs, `rules/quarto.md` already imposing a full `quarto render` on any edit of `_quarto.yml`, stricter than any generic schema.

One exception: `_brand.yml` has a valid JSON Schema draft 2020-12, outside the catalogue, at Posit: `posit-dev/brand-yml/schema/brand.schema.json`, root `$ref: #/$defs/Brand`.
It is generated from `quarto-cli` at a pinned tag, so it lags Quarto releases. Usable through a `# yaml-language-server: $schema=...` modeline or through `yaml.schemas`.

The `json-schemas.json` shipped by quarto-cli is not conformant JSON Schema (about fifty of its `$defs` wrap their body in a non-standard `object:` keyword, which a conformant validator ignores, so those defs accept anything).
Quarto's editor tooling is an in-house tree-sitter worker shipped in the CLI, not an LSP plus JSON Schema stack.

## Points not rechecked

Reported by the research agents, not confirmed live; plausible, not established.

- Quarto would catch `toc: yes` with an explicit YAML 1.2 message but **not** unknown keys under `format: html:`: a typo would pass silently as pandoc metadata. This is the real validation gap if it holds.
- `actionlint` would have a possible deadlock of its shellcheck integration on a large `run:` script, fixed on `main` and in no published binary (last release v1.7.12 of 2026-03-30, last commit 2026-04-19).
- Reformatting and even reordering all keys of a `_quarto.yml` would produce a bit-identical `index.html` on Quarto 1.10.18.

## Further points to keep in mind

- `check-yaml` accepts `--unsafe`, which switches to a syntax-only check and allows custom YAML tags: relevant if a `_quarto.yml` or `_metadata.yml` carries an `!expr` tag. The current hook does not pass it.
- Never point a YAML linter at a `.qmd`: it parses past the closing `---` and breaks on the first markdown bullet; yamllint declines to assume that case upstream. Front matter is already better covered by `panache`, which also diagnoses the js-yaml (YAML 1.2, Quarto) against libyaml (YAML 1.1, pandoc) divergence on `yes` / `no` values.
- `actionlint` is commonly paired with `zizmor` (correctness on one side, security on the other); out of scope for now.
- actionlint's shellcheck noise: SC2086 is not pre-disabled and inline `# shellcheck disable=` directives are not honoured. The escape hatches are `SHELLCHECK_OPTS`, an `-ignore` regex, or an empty `-shellcheck=`.
- Official pre-commit hooks exist for the three tools, and `prek` reads upstream `.pre-commit-hooks.yaml` files without adaptation.
- A `yamlfmt` hook, if ever retained, is configured only through a `.yamlfmt` file at the root, with `language: system` to target a local binary and `pass_filenames: false` as soon as a config is supplied.

## Proposed next step

Install and frame yamllint first, then measure the violation count on the existing files before freezing the config: the number of `line-length` and `truthy` reports on the `_quarto.yml` files and workflows already written will decide the config better than an a priori choice.
Only then: `rules/yaml.md` on the model of `rules/css.md`, a branch in `format-on-edit.sh`, hooks in `prek.toml` and `_meta/profiles/prek.toml`.
