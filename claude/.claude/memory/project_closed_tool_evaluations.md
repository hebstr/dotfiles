---
name: Closed tool evaluations, their verdicts and what reopens each
description: "Sixteen closed decisions, each with its date, its verdict and its reopening trigger: arity against the air + jarl R gate, the uditgoenka/autoresearch skill, gortex as a code-intelligence layer, pnpm against the npm footprint, acquiring SAS on Ubuntu, the git write guard's scope over sparse-checkout and submodule update, the dotfiles YAML gate, the DietrichGebert/ponytail lazy-senior-dev plugin, the graphlab-fr/cosma graph viewer for the bibliography, cachix/devenv as a Nix per-project toolchain, DrCatHicks/learning-opportunities with the author's other repos, EL4CTEO/fast-anything for slow R code, cloudflare/security-audit-skill, jolars/diplodocus, OpenMono or Maple Mono against Fira Code and the user's own ref skill; each analysis is already done, so read the verdict rather than redo it"
metadata:
  type: project
---

Each entry below cost a full session of measurement or reading, and each is closed. The point of the note is the same in all sixteen cases: do not re-run the evaluation, and do not re-propose the tool, unless the entry's revisit trigger has actually fired. Ten entries point at a `~/dotfiles/_meta/notes/` write-up that holds the full trace and one at a design note; the five that do not (gortex, pnpm, the git guard's scope, ponytail, ref) carry their measurements here, no better copy existing.

## arity, rejected as the air + jarl replacement, 2026-09-10

Arity (jolars/arity), a Rust formatter + linter + LSP for R, was tested against `air` 0.11.0 and `jarl` 0.6.0, the versions installed that day, and not adopted. The deciding blocker is structural, so a version bump does not reopen the verdict: on 2026-10-09 air read 0.12.0 and jarl 0.6.0. The 0.23.0 binary and its cache were removed on 2026-12-13 at the user's request; the project is watched through `gh api` reads, and a re-measure runs a release tarball from the session scratchpad.

- **The formatter recompacts hand-written line breaks.** No equivalent of air's `persistent-line-breaks`, and the absence is a design decision pinned by the repo's own fixture `crates/arity-formatter/tests/fixtures/formatter/call_user_line_breaks/input.R`, whose first line reads `# Unlike air, Arity doesn't cater to user line breaks`. Measured across the fourteen projects carrying an `air.toml`: air reports one file, arity would rewrite roughly nine in ten.
- **`arity lint --fix` strips rlang's `!!`.** The `comparison-negation` rule reads `!!var < inf` as the double negation R's grammar actually parses, and its fix is classed *safe*, so it applies without `--unsafe-fixes`. The corpus carries 341 `!!` lines across 110 files. Contrast: jarl refuses to apply any fix outside a version-controlled tree. <!-- prose-lint:ignore --> Avoidable rather than blocking: `[lint] ignore = ["comparison-negation"]` in `arity.toml` keeps the `!!` (measured on 1.0.0, 2026-12-14), the residual risk being a tree without that config.

The formatter is the one deciding blocker, as the user accepted on 2026-12-14: pipelines and ggplot chains keep one step per line, but every multi-argument call that fits the width collapses (`mutate()`, `case_when()`, `c()` label vectors, `tbl_summary()`). Arity as linter alone beside air removes it, but leaves `undefined-symbol` and `unused-binding` to switch off and finds nothing jarl misses.

Revisit trigger: an upstream `persistent-line-breaks` equivalent. It is not on a published roadmap; arity has no milestones, its planning living in an unpublished `TODO.md`.

Re-measured 2026-12-13 on arity 0.32.0 against air 0.13.0 and jarl 0.7.1, at the user's request: neither trigger fired (changelog, fixture, `[format]` keys and the rule source all read on `main`, the v1.0.0 release PR #201 included), and both blockers reproduced on the corpus.

**Why:** the formatter's recompaction is a design decision rather than a version-bound gap, and the 2026-12-13 and 2026-12-14 checks confirmed it. Checking the trigger takes three `gh api` reads (changelog, fixture, `FormatConfig` in `src/config.rs`), which is the whole re-check unless one of them moved.
**How to apply:** keep `air format` then `jarl check` as the R gate ([[feedback_r_environment]]). Do not propose arity as a drop-in replacement. The partial option recorded in September (packaging and documentation rules on `R-hebstr` and `R-edstr`) returned zero findings on 2026-12-13, and `--select` takes rule IDs rather than family names, so it brings nothing today. Findings and the dated re-measure: `~/dotfiles/_meta/notes/dev/arity-trial.md`.

## uditgoenka/autoresearch, not installed, 2026-09-11

The Claude Code skill `uditgoenka/autoresearch` (v2.2.2, a generalisation of Karpathy's autoresearch) was evaluated in full and not installed.

**Why:** its only net contribution is the keep/discard metric loop, which commits once per iteration on a clean tree, while `settings.json` denies `git reset`, `git checkout`, `git stash` and `git restore`, and, since 2026-09-25, lets `git add` and `git commit` run only through the `commit` skill with a permission prompt on every call: the loop stops at its first iteration. Its 13 other commands duplicate ouroboros, `/audit:*`, `posit-dev:describe-design`, `security-review` and `/loop`, and the plugin install would add 9 global Node hooks.
**How to apply:** three conditions reopen the decision: a throwaway branch where automatic commits are acceptable (the candidate is `covr` coverage of `R-hebstr` and `R-edstr`), a fast scalar metric appearing on a project of the stack, or a release that decouples the loop from git. If ever adopted, copy the skill and commands by hand (option C of its README), never the plugin, so as not to inherit the hooks. Analysis, measurements and reopening conditions: `~/dotfiles/_meta/notes/agents/autoresearch-skill-reco.md`.

## gortex, rejected as a code-intelligence layer, 2026-10-07

Gortex (zzet/gortex), a Go code-intelligence engine indexing repositories into a SQLite knowledge graph served over CLI, MCP, HTTP and a web UI, was evaluated and not adopted. Nothing was installed: the verdict rests on the published docs and on the extractor source, read through `gh api`.

Three blockers, none reachable by configuration:

- **`.qmd` chunk bodies produce no edges.** `internal/parser/languages/quarto.go` emits one node per top-level frontmatter key, one per heading-delimited prose section, and one `KindFunction` per executable chunk named by its label. The chunk body is never parsed into its host language, so no `calls` and no `imports` edge comes out of a `.qmd`. The one question worth the install (what breaks across `ipl-sca`, `md-N`, `eds-avc` if a `hebstr` or `edstr` export changes) is answered from call sites that live mostly inside `.qmd` chunks, so the blast radius would be silently partial, which is worse than an `rg` whose limits are known.
- **No R language server in the matrix.** `docs/lsp.md` lists sixteen servers, none for R, so every R edge stays at the `ast_inferred` provenance tier and is never confirmed. No roxygen, `NAMESPACE` or `DESCRIPTION` awareness either, so a package's export surface is not an object of the graph.
- **The install takes over the hook surface.** `gortex install` writes `~/.claude.json`, `~/.claude/settings.json`, `~/.claude/skills/gortex-*`, `~/.claude/commands/`, `~/.claude/agents/`; `gortex init` adds marker-guarded blocks to `CLAUDE.md` and `AGENTS.md`. Hooks land on eight events (PreToolUse, PostToolUse, PreCompact, Stop, SessionStart, UserPromptSubmit, SubagentStart, SubagentStop) with a PreToolUse `deny` posture meant to refuse file reads the graph can serve. Five of those eight are already occupied here by fourteen hooks, in a stow-managed, git-tracked, Syncthing-replicated `settings.json`. `gortex clean` reverts the project level; there is no machine-level uninstall.

Two findings worth keeping about the project itself. Its R extraction is better than its own documentation claims: `docs/languages.md` files R under the regex tier ("function defs; library / require / source"), while `internal/parser/languages/r.go` runs the forest tree-sitter grammar first and layers regex passes for S4 (`setClass` / `setGeneric` / `setMethod`), `R6Class`, `setRefClass`, S3 `generic.class` methods against nineteen base generics, and namespace-qualified `pkg::fn` calls, over `.R`, `.r` and `.Rmd`. And the headline "50x fewer tokens" is a symbol-lookup figure measured on gortex's own Go repository, where the baseline is `rg` plus whole-file reads; on a natural-language query the same table shows gortex costing more (1,825 tokens against 415), and `BENCHMARK-SWE.md` is an empty template, every cell `TBD`, so no end-to-end task-success evidence exists.

Revisit trigger: a Quarto extractor that parses chunk bodies into their host language, or an R entry in the LSP matrix. Either one alone moves the first two blockers; the third stays a `--no-hooks` install with a hand-written MCP stanza.

**Why:** the question "could a code graph help here" looks obviously yes in the abstract, and the answer turns entirely on two file types that the project's own documentation misdescribes, so re-asking it without re-reading `quarto.go` and `r.go` repeats a full session for the same answer.
**How to apply:** do not propose gortex, nor a graph-indexer substitute, for the hebstr / edstr cross-project impact question. Answer it with `rg -n 'hebstr::<fn>'` across the project roots, which covers the `.qmd` chunks no such indexer reads today ([[reference_hebstr_easy_out_subdir]], [[project_hebstr_add_note_migration]]). Two practices from the reading were kept: the SessionStart matcher now includes `clear` (the rules-marker cache survived a `/clear` and suppressed every re-injection), and the MCP exposure discipline applies to `litrev-mcp`, whose sixteen tools carry 15,975 characters of docstrings. <!-- prose-lint:ignore -->

## pnpm, rejected against the npm footprint, 2026-10-24

pnpm was evaluated against the actual npm footprint of this machine and not adopted. Nothing was installed: the verdict rests on local measurement plus pnpm, npm, Node and stylelint official docs.

The footprint is four manifests, all tooling, no workspace and no JS application:

- `~/.local/share/css-gate/` (stow package `css`): prettier, stylelint, stylelint-config-standard-scss pinned exact, `package-lock.json` v3 tracked, `node_modules/` ignored, config beside its own `node_modules` so `extends` resolves from there
- `bin-update/.local/bin/css-toolchain-update`: wraps `npm install --save-exact`; 69 lines across three bats files cite `npm`, including a full `npm` stub in `css-toolchain-update.bats`
- `sys-update` and `sys-cleanup`: `npm update -g`, `npm cache verify`
- `~/.npmrc` (machine-local, never stowed): `prefix=~/.npm-global`, `allow-scripts=opencode-ai`; no global package since 2026-11-11, `opencode-ai` having been uninstalled when opencode V2 moved to its own binary installer, which leaves that `allow-scripts` entry vestigial
- `quarto-hebstr-doc`: repo-local install, no CI step, two prek hooks on `node_modules/.bin/`, pins bumped by a monthly Dependabot `npm` group (see `rules/css.md`, "Commit gate (prek)")

Four measurements that decide it:

- **The disk gain is marginal.** pnpm dedups by hardlink across projects, and the only duplication here is two toolchain trees of about 30 MB, which is therefore the ceiling. Measured on 2026-10-24 they sat on different versions, so only part of the transitive set would have linked; `b772d84` of `quarto-hebstr-doc` aligned them to the gate's pins the same day, which reaches that ceiling and goes no further. The large posts are elsewhere: 1.4 GB in `~/.npm/_cacache` and 410 MB of global package.
- **The strictness gain is already acquired.** `stylelint-config-recommended-scss` declares `stylelint-scss` and `postcss-scss` as real `dependencies`, and `postcss` is a dependency of `stylelint` itself. None of the 123 packages npm hoists to the gate's root (112 top-level entries, six of them scope directories) is reached by phantom resolution, so pnpm's isolated layout would find nothing.
- **npm 12 ships both transferable arguments.** npm 12.2.1 (2026-10-15, `node ^22.22.2 || ^24.15.0 || >=26.0.0`) documents `install-strategy=linked` ("install in node_modules/.store, link in place, unhoisted") and recommends it to catch phantom dependencies, and npm 12.0.0 blocks dependency lifecycle scripts by default behind an `allowScripts` policy.
- **The premise is population-dependent.** Stack Overflow Developer Survey 2025, n = 24,473: npm 56.8%, Yarn 21.1%, pnpm 13.4%. State of JS 2025 monorepo tools: pnpm 3,940 responses against npm Workspaces 2,129. pnpm leads among monorepo users and trails badly in the general population; this footprint is the second case.

Two upstream facts worth keeping. pnpm's own docs concede the layout breaks tools (`publicHoistPattern`, default `[]`: "useful when dealing with some flawed pluggable tools that don't resolve dependencies properly"), and pnpm#8378 removed `*eslint*` and `*prettier*` from its defaults in October 2024, after which prettier 3.5.3 was reported as finding no plugin at all without the pattern put back. And pnpm cut two majors in four months (11.0.0 on 2026-04-28, 12.0.0 on 2026-08-26, a Rust rewrite), dropping `onlyBuiltDependencies` in 11, against an npm that arrives with Node from apt and does not move.

Revisit trigger: a real monorepo or multi-package Node project, which is the one population where the evidence supports pnpm. Decide it per project then, without touching the gate.

**Why:** "pnpm is the current standard" is true enough in JS app development that it reads as settled, and it inverts once the question is scoped to a config with one private toolchain. Re-asking it without re-measuring the plugin declaration chain and re-checking npm's current feature set repeats a full session for the same answer.
**How to apply:** do not propose migrating the CSS gate, `css-toolchain-update`, the `sys-update` / `sys-cleanup` npm modules or `~/.npmrc` to pnpm. If strictness is ever wanted on this chain, the lever is npm's own `install-strategy=linked`, tested first because npm 12 also makes unknown `.npmrc` keys throw and stops honouring `npm-shrinkwrap.json`, and because `npm install -g npm@12` under the user prefix would shadow the apt-managed npm that `rules/install.md` assumes. Corepack is end of life for this purpose: Node's v24 docs state it is removed from Node v25 onward, and pnpm 12's install page no longer mentions it, so the `corepack 0.36.0` on this machine is a vestige.

## SAS on Ubuntu, researched and deferred, 2026-10-06

The three ways to get SAS on ju-TP were researched in full and the decision was deferred by the user ("on fera ça plus tard").

**Why:** three facts close the space. SAS University Edition ended 2021-08-02, so no free local SAS exists. SAS 9.4 Foundation supports only RHEL, Oracle Enterprise Linux and SLES, never Ubuntu. The only local option left is the paid SAS Analytics Pro container (licence JWT from `my.sas.com`), whose supported host is RHEL 8.10/9.x with Docker Desktop or Podman, so Ubuntu 24.04 is out of support there too. The free path, SAS OnDemand for Academics, is browser-only, non-commercial, and sends data to SAS infrastructure, which rules it out for SNDS or any health data.
**How to apply:** the recommendation on hold is to start with OnDemand for Academics to confirm SAS is actually needed, then, if real data is involved, quote SAS France for Analytics Pro and run the container in a Rocky 9 VM (4 GB of the machine's 15) rather than out of support on Ubuntu. Two things need a fresh check at that point: whether a free Altair SLC community edition still exists under Siemens, and the actual quote, since the ~$1,850/year figure comes from third-party aggregators and not from SAS. Reading `.sas7bdat` without SAS needs only `haven::read_sas()`. Voies, concrete steps, host requirements and verified sources: `~/dotfiles/_meta/notes/system/sas-install-reco.md`.

## sparse-checkout and submodule update, left outside the git write guard, 2026-10-07

`git sparse-checkout set` and `git submodule update` are not in the gated verbs of `git-write-guard.sh`, and the decision is to leave them there. Both names suggest a working-tree rewrite on the level of the two forms the guard does deny ("git read-tree -u, which overwrites working tree files", "git checkout-index -f, which overwrites working tree files"), and that analogy is what the measurements refute.

Measured on git 2.55.0, in throwaway repositories:

- `git sparse-checkout set keep`, with a modified tracked file and an untracked file under the excluded directory, warned `The following paths are not up to date and were left despite sparse patterns` and left both in place with their content. Only files identical to HEAD leave the working tree, `disable` restores them all, and the INTERNALS section of the installed manual has the skip-worktree bit hide an unpopulated file's absence, so nothing surfaces as a deletion in `git status` for a later `git add` to stage.
- `git submodule update` on a submodule already at its pinned commit was a no-op and left the dirty file; it runs a non-forced checkout otherwise. Only `--force` discarded the local modification, while leaving the untracked file.
- `fdfind -H -t f '^\.gitmodules$' /home/julien --max-depth 4` returns nothing: no submodule exists here.

Revisit trigger: a project gaining a submodule, which would make `git submodule update --force` the one candidate worth a deny rule.

**Why:** the guard's threshold is losing working-tree content the tracking verification sealed, which neither bare form crosses, and a reviewer reading the verb list sees two obvious holes and re-proposes closing them from the names alone. The refutation costs two scratch repositories to rebuild.
**How to apply:** do not propose gating either verb in `git-write-guard.sh` or in the `deny` list of `settings.json` without a fact these measurements do not cover. The permission layer behind them is already recorded: `permissions.allow` carries a bare `"Bash"`, so every command absent from `deny` and `ask` runs with no dialog ([[reference_claude_code_best_practices]]), which is the posture, not an oversight to patch verb by verb. The guard's own suite pins its fail-closed branches, so a new gated verb needs a case there ([[project_claude_dir_local_only_repo]]).

## The dotfiles YAML gate, deferred, 2026-07-30

Researched via `/workflow:reco`, then deferred by the user. Nothing was installed, no config written, no hook added.

Conclusions that survive without reopening the research:

- **Formatter is prettier, not yamlfmt.** yamlfmt converts `|` block scalars to escaped strings (upstream issue #185, open, labelled `yaml_v3_problem`), and `run: |` blocks are exactly the content of the four repos with GitHub Actions workflows. prettier is already pinned in `~/.local/share/css-gate/` and already tracked by `sys-update`'s `css-toolchain` module, so it adds no maintenance surface. See [[project_qmd_format_hook]] for the neighbouring formatter split.
- **Linter is yamllint via `uv tool install`.** The former blocker is cleared: the npm `yaml-lint` 1.7.0 package that owned `/usr/local/bin/yamllint` was uninstalled 2026-09-25 (`.agents/plan/PLAN-ORPHANS.md`, pass of 2026-09-24), and that path no longer exists. The real yamllint is not installed.
- **`actionlint` on `.github/workflows/` only**; that is the one class with no existing coverage.
- **No schema validation on Quarto configs.** SchemaStore has zero Quarto and zero pkgdown entries (catalogue inspected directly, 1402 schemas), and `rules/quarto.md` already forces a full `quarto render` on any `_quarto.yml` edit, which is stricter than a generic schema.

**Why:** the research cost two parallel web agents and a round of URL verification, and the note captures the reasoning that overturned the obvious choice (yamlfmt), which is not recoverable from the tool docs alone.
**How to apply:** if the YAML gate comes back up, read the note first and start at its "Proposed next step" section (install yamllint, measure violations on existing files, only then write `rules/yaml.md`). Do not re-run `/workflow:reco` on this topic. Full write-up: `~/dotfiles/_meta/notes/dev/yaml-gate-reco.md`.

## ponytail, not installed, one rule borrowed, 2026-12-10

`DietrichGebert/ponytail` (v5.3.3, 208k stars in six months), a "lazy senior dev" plugin, was read in full through `gh api` (skills, `AGENTS.md`, the ten benchmark reports, the Claude Code hooks; the band UI, tests, examples and other-agent adapters only grepped for network, exec and writes) and not installed. Its substance is one 52-line prompt, a decision ladder (does it need to exist, already in the codebase, stdlib or platform, installed dependency, one line, minimum); the rest is packaging for twenty agents, a cost band and a board.

What its own benchmarks show, and why that does not transfer here:

- **The baseline is a bare agent.** The 2026-10-07 run (Opus 5.5, 39 tasks, 5 runs) switches off `CLAUDE.md` and auto memory, so the marginal gain over this harness is unmeasured. Correctness is level across arms (hidden checks 86/90, 86/90, 87/90).
- **The large code cuts are frontend**, a native input replacing a hand-built component (date picker 335 to 10 lines); on irreducible code the arms converge. The codebase-map hook's source regex has no `.R`, `.qmd`, `.sh` or `.lua`.
- **Reply quality:** a blind judge prefers the no-skill replies, 82 to 106 (p = 0.09); the closing "skipped / not checked" line only wins against ponytail's own previous version.
- **Root-cause fixing:** the "grep every caller, fix the shared function" directive moved Sonnet 4.6 and Opus 4.8 from 1/6 to 6/6 on `trace-transfer` (2026-06-22), and prose wording did not, but on Opus 5.5 the no-skill arm passes that task 5/5.
- **Reuse rung:** the duplication failure never reproduced, even without the skill. `rules/code.md` already covers it more strictly.
- **The one gain that holds on Opus 5.5 is test writing:** a test where the logic needs one in 98% of cases against 68%, injected bugs caught 66% against 46% over all cells, at the price of more unneeded tests (45% against 36%) and slightly weaker ones (69% against 77% caught where a test exists).

Conflicts that would remain: its `shortcut:` comments and "comment the why" contradict the no-comments rule; its hooks inject the prompt on SessionStart and into every subagent, write flag files under `~/.claude/`, and keep a per-project cost ledger on by default (`~/.config/ponytail/band/`); the only network call is a webhook, empty by default.

Borrowed: the test-writing threshold in `rules/code.md` § Tests (a project with an existing suite writes the test for new branching logic, no proposal). Its claim that `SessionStart` context never reaches subagents was measured true here on 2026-12-10, and `inject-project-context.sh` gained a `SubagentStart` branch for it (`DESIGN-INSTRUCTION-ROUTING.md`, "A subagent gets the project-type lines through `SubagentStart`").

**Why:** the headline numbers (-53% code, -26% cost) read as a harness upgrade, and they shrink to one rule once scoped to a configured harness, Opus 5.5 and an R, Quarto and shell stack; token cost is no criterion on this plan ([[user_profile]]).
**How to apply:** do not propose installing ponytail or porting its ladder. Reopening triggers: a benchmark of it against a configured `CLAUDE.md` rather than a bare agent, or frontend work becoming a real share of the projects here.

## cosma, rejected for the eds-prise bibliography, 2026-12-07

`graphlab-fr/cosma` 2.6.1, a Markdown graph viewer, was rejected on 2026-12-07, with the `eds-prise` bibliography as use case.
It graphs `.md` records (or CSV tables) only: no `.qmd`, and a CSL-JSON library alone gives no node.
Detail in `~/dotfiles/_meta/notes/docs/cosma-reco.md`.

Revisit trigger: a directory of `.md` reading notes with `id: <citekey>`, linked by `[[...]]`, that the user wants published as one standalone HTML file.

**Why:** the machine held no such corpus (Zotero 1 note, 0 annotations; Obsidian vault without wikilinks), so there was nothing to graph.
**How to apply:** do not re-run the pass for the bibliography alone; Obsidian's graph covers browsing notes.

## devenv, rejected as a Nix per-project toolchain, 2026-12-14

`cachix/devenv` v2.4.0 (seen in `jolars/versionary`, which runs Biome in CI through `devenv shell`) was rejected on 2026-12-14 from source reads alone, with `quarto-hebstr-doc` as the worked example; nothing was installed.
nixpkgs' `quarto` replaces Quarto's bundled pandoc, deno and dart-sass with nixpkgs builds (pandoc 3.7.0.2 against upstream's 3.10 at the `devenv-nixpkgs` `rolling` revision, whose Quarto 1.10.18 is also below the extension's `>=1.10.19`); `languages.r` has no R version option and no rv; the uv integration moves the venv to `.devenv/state/venv`; `git-hooks` already defaults to prek. Detail in `~/dotfiles/_meta/notes/dev/devenv-reco.md`.

Revisit trigger: nixpkgs' `quarto` stops swapping the bundled pandoc while `rolling` carries a Quarto at or above the extension's minimum; or `languages.r` gains rv support with an R version option (cachix/devenv #1612 merged is the first sign); or a project gains outside contributors who need a one-command polyglot toolchain.

**Why:** for a Quarto extension "the same Quarto locally and in CI" means the upstream bundle, and every other tool here is already pinned in its own ecosystem (`prek.toml`, `package-lock.json`, rv, uv).
**How to apply:** pin the CI Quarto through `quarto-dev/quarto-actions/setup`'s `version` input (a release tag without `v`, default `release`) instead; before trusting any repackaged Quarto, compare `quarto pandoc --version` with the `PANDOC=` line of Quarto's `configuration` at that tag.

## learning-opportunities, forked as `/learn`, 2026-12-21

`DrCatHicks/learning-opportunities` (CC BY 4.0, a Claude Code plugin marketplace) was tried in context on 2026-12-21, nothing installed: Claude read its `SKILL.md` from GitHub and ran its two exercises on a network lesson (journal `~/notes/learn/reseau.md`). The user kept the format, then chose explicit invocation with room for their own rules, so it was forked the same day into `claude/.claude/skills/learn/` (`disable-model-invocation: true`), without `/poc`. Rationale, rejected routes and the upstream compare command: `~/dotfiles/.agents/design/DESIGN-AGENT-SKILLS.md` § "A third-party skill the user means to extend is forked into `claude/.claude/skills/`".

Assessed the same day: the sibling plugins of the same marketplace, `orient` (writes an orientation file into the project's `.claude/`), only for taking over someone else's code, and `learning-opportunities-auto`, rejected, its hook after every `git commit` firing at every session closure here; and the author's other repos, `learning-goal` (an MCII goal-setting exercise), the candidate for the kickoff of a learning project, untried, `informed-patient`, personal health rather than practice, and `zotero-wrapped`, a web page rather than a skill.

**Why:** rationale in the design note named above.
**How to apply:** a learning session starts with `/learn [topic]`, typed by the user; never reproduce its rules from upstream. Reopen `learning-goal` if the user starts a new learning project.

## fast-anything, rejected for slow R code, 2026-11-29

`EL4CTEO/fast-anything` rejected on 2026-11-29 for the question "a slow R code", and the other uses closed the same day. Nothing installed. Its R backend accepts only atomic vectors and lists (no data frame, factor, date, matrix) from top-level functions run by `Rscript app.R`. The one fitting function found locally is edstr's `.re2_fold`, where the port could not ship in the package. Python reaches further (NumPy, dataclasses, no pandas or polars) but no local CPU-bound workload was found. A fork to close the gaps was declined the same day.

Revisit trigger: a profile of an R or Python script of the user's, outside a package and on shareable data, showing most of its runtime in a hand-written deterministic function on plain data, or upstream `.fa_json` accepting data frames, factors or matrices, or `enable` building into an R package.

**Why:** the tool cannot deliver into a package, and it hands recorded real arguments to the coding agent, which rules it out as is on clinical data.
**How to apply:** for slow R, profile first, then vectorise or use a compiled package, then port by hand with `Rcpp` or `cpp11` and a differential test. Full reading, usage warnings and revert path: `~/dotfiles/_meta/notes/dev/fast-anything-reco.md`. See [[feedback_benchmark_power_state]].

## cloudflare/security-audit-skill, rejected for site-alisp and for install, 2026-11-29

`cloudflare/security-audit-skill` was evaluated with site-alisp as the use case on 2026-11-29 and rejected, for a full audit run and for install, on reading only. Grounds, token cost excluded since the user does not count it: a few hundred lines whose decisive controls are hosted settings; no `confirmed` verdict without an OS sandbox nobody configured here; the only published comparison found (upstream #20, a competitor's, n = 3, one web service) shows the same median recall as a single agent, lower precision, longer wall time, and 8 of 15 seeds covered over three rounds against 11; upstream has merged nothing since 2026-09-10. Its lighter guidance mode overlaps reviewers already installed. Full record in `~/dotfiles/_meta/notes/agents/security-audit-skill-reco.md`.

One form was then tried the same day: the skill in guidance mode as the reviewer of `audit:walkthrough` on site-alisp (`skills/security-audit/SKILL.md` of a clone, no install). The success criterion, one real finding beyond those already known, was met; no other reviewer ran on the same files, so it is no comparison. The install verdict is unchanged.

Revisit trigger: code of the user's own, run on a server, starts accepting input from lower-trust users (a third-party CMS proxy does not count), and either upstream `main` resumes merging with a source-only confirmation path (#160), or a published comparison shows recall above a single-agent control.

**Why:** the reading cost a session and the answer does not move until the trigger fires.
**How to apply:** for a security question, review directly and keep the method's discipline: name the lower-trust principal, the boundary crossed and the observed result, otherwise it is a hardening note; mark an unobservable deployment fact as needing validation; say what was not examined; take dependency advisories from a live advisory source, which source reading does not cover.

## diplodocus, rejected for the eds-avc technical docs, 2026-12-04

`jolars/diplodocus` was rejected on 2026-12-04 for the technical documentation of eds-avc, before any install or trial.

Revisit trigger: diplodocus accepting an R target without `DESCRIPTION`, or the eds-avc R helpers becoming a package. A site shared by the user's own packages was not evaluated and is a separate question.

**Why:** eds-avc is an analysis pipeline rather than a set of packages, so its R code gets no API reference, and hand-written pages are already covered by Quarto.
**How to apply:** the technical documentation of eds-avc, written for a successor, is the section « Reprendre le projet » of its `README.md`, in plain Markdown: extend it there. Reading and trial warning (roxygen regeneration writes into the checkout): `~/dotfiles/_meta/notes/docs/diplodocus-reco.md`.

## OpenMono and Maple Mono, kept out in favour of Fira Code, 2026-12-29

OpenMono 1.002 and Maple Mono v7.9 were measured against the installed Fira Code 6.002, and the user confirmed on 2026-12-29 that Fira Code stays in Positron, VS Code, GNOME Terminal and Windows Terminal.
Nothing was installed.

Revisit trigger: italics or math glyphs (`≤ ∈ ∑`) missed in the editor or a report, OpenMono past 1.x with a release track record, or `fonts-firacode` dropped from the Ubuntu release in use.

**Why:** the comparison cost a session, and the one open question (rendering at 9 to 12 pt, unhinted files) cannot be settled without a trial in the real terminals.
**How to apply:** for a font question, read `~/dotfiles/_meta/notes/apps/monospace-font-reco.md`: the measured table, the four profiles to change, the Maple-in-Positron-only trial with its revert, and the headless capture traps.

## The `ref` skill, deleted rather than folded into `/workflow:reco`, 2026-12-31

The user's own `/ref` skill (nine notes of verbatim extracts from Heiss, Hvitfeldt, Canouil, Pingfan and Sjoberg, with a `--check` / `--update` freshness audit) was deleted on 2026-12-31, together with its pointer in `rules/quarto.md`.
Nothing was folded into `reco`: its Agent B already grounds a recommendation on named practitioners with verified citations, and a Quarto and biostat practitioner list would bias a generalist skill.

Revisit trigger: `/workflow:reco` repeatedly missing a named practitioner's repo on a Quarto or biostat question, which would justify a short seed list in Agent B's brief, never a restored library.

**Why:** about 2,550 lines pinned at upstream SHAs aged with every upstream commit, the user never invoked it, and its description sat in every session's skill list.
**How to apply:** do not propose rebuilding a curated extract library or a per-note freshness protocol. The content stays recoverable from git history (commit `7d3c103` vendored it; `git show 7d3c103:claude/.claude/skills/ref/biostat/sjoberg-gtsummary.md` reads a note), which is the answer when a past note is wanted.
