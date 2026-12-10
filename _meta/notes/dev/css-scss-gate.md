# CSS/SCSS gate: toolchain bootstrap

Bootstrapped on 2026-07-26 like the shell, Python, R, Rust, Typst and Lua gates, condensed on 2026-12-06 from a 396-line replayed trace to the decisions, the traps and the measurements that still bind.
The pinned toolchain, its config and the two PATH links are tracked under `css/.local/share/css-gate/` and `css/.local/bin/`; the rule that loads on CSS and SCSS files is `claude/.claude/rules/css.md`.

## Choices (from the `/workflow:reco` research)

- **Formatter**: Prettier. Official, current SCSS support, and it preserves Quarto's region markers byte for byte (measured below).
- **Linter**: Stylelint with `stylelint-config-standard-scss`. Stylelint has been linter-only since v15 and delegates formatting to a pretty printer.
- **Rejected**: Biome (SCSS parsing and formatting only partial, lint unsupported, milestone v2.6); dprint with malva (no standalone binary, needs dprint as host); `stylelint-config-prettier-scss` (dead since 2023, disables rules removed in v15).
- **LSP**: the Positron extension `SomewhatStationery.some-sass`, which bundles `some-sass-language-server` (cross-file `@use` and `@forward` navigation, workspace-wide symbol rename, SassDoc). Published on OpenVSX, so the Positron CLI installs it. It needs no removal of the built-in CSS server: since some-sass#236 it steps back from the features the editor's `vscode-css-language-server` already covers, which is the case in a VS Code fork. Installed at v4.3.9 on 2026-07-26.
- **Deployment**: a stow package `css` carrying the pinned toolchain under `.local/share/css-gate/`, versions frozen by a tracked `package.json` and lockfile, `node_modules/` already ignored by the repository's `.gitignore`. At bootstrap: `prettier` 3.9.6, `stylelint` 17.14.1, `stylelint-config-standard-scss` 17.0.0.
- The Sass compiler that matters is the one Quarto embeds (Dart Sass 1.101.0 on 2026-07-26), not a system `sass`: every Dart Sass deprecation is live and surfaces at render.

## Where the config lives

Stylelint resolves `extends` from the directory of the config file, not from the binary's install.
A config placed outside the stow package therefore fails with `ConfigurationError: Could not find "stylelint-config-standard-scss"`.
The shared config thus sits beside its own `node_modules`, and `--config <fixed path>` is enough at invocation; a project-local config would need `--config-basedir`.

## The Quarto trap

`stylelint-config-standard-scss` turns on `comment-whitespace-inside: "always"`, which demands a space after `/*` and before `*/`.
Quarto's region markers (`/*-- scss:defaults --*/`) have none, so the preset flags them and `--fix` rewrites them to `/* -- scss:defaults -- */`.
Quarto then finds no layer boundary and refuses the file (`ERROR: The file … doesn't contain at least one layer boundary (/*-- scss:defaults --*/, /*-- scss:rules --*/, /*-- scss:mixins --*/, /*-- scss:functions --*/, or /*-- scss:uses --*/)`, exit 1).
The official preset, applied as is, breaks every Quarto theme.
Reproduced on 2026-07-26 on a two-line theme: render with the marker intact compiles the variable into the Bootstrap CSS, the bare preset reports two `comment-whitespace-inside` errors, `--fix` rewrites the marker, the next render fails.

## Hardened config

Three departures from the preset, none a matter of taste:

- `comment-whitespace-inside: null`, for the reason above.
- `selector-class-pattern` widened to camelCase: Pandoc generates `.sourceCode` and `.numberSource`, which cannot be renamed. The pattern stays strict otherwise, rather than the rule being disabled.
- `at-rule-disallowed-list: ["import"]`: Sass `@import` is deprecated since Dart Sass 1.80.0 and removed in 3.0.0, and a Quarto render swallows the compiler warning, so the gate is the only signal. The corpus held none on 2026-07-26, so the rule is purely anti-regression.

Legacy colour functions need no rule of their own: `scss/no-global-function-names`, active in the preset, already reports `lighten`, `darken`, `transparentize`, `adjust-hue`, `map-get` and `nth` with the exact replacement.

There is no Prettier config in the package: the defaults suit, and a config that only repeated them would have no consumer. A project-local `.prettierrc` takes precedence, which is intended.

Validated on 2026-07-26 on a real theme of `quarto-hebstr-doc` (745 lines) through the whole gate chain, `stylelint --fix`, `prettier --write`, validating `stylelint`: 58 findings brought down to 6 genuine defects (two `font-family` without a generic fallback, four global `nth()` calls instead of `list.nth()`, a Dart Sass deprecation).
The region markers survived and Prettier was idempotent after the chain.
Those 6 were manual fixes to make in the theme, not noise to neutralise, and have since been made.

## State at the end of the bootstrap, and the final wiring

The `css-lint` wrapper first planned was dropped: with the shared config beside `node_modules` and both binaries on the PATH, it would have been an alias in disguise, where the other gates of the repository are bare chains inlined in the hook.

Delivered:

- `css/.local/bin/{stylelint,prettier}`, stow symlinks to the pinned toolchain, so both tools are on the PATH;
- a `*.css | *.scss` arm in `claude/.claude/hooks/format-on-edit.sh`, modelled on the R, Python and shell arms and covered by the CSS and SCSS tests of `_meta/tests/claude/format-on-edit.bats` (including the order of the passes, formatting continuing when `stylelint --fix` exits 2, and the exclusion of generated CSS);
- `claude/.claude/rules/css.md`, the auto-loaded gate rule on `**/*.{css,scss}`;
- `bin-update/.local/bin/css-toolchain-update`, wired as the `css-toolchain` module of `sys-update` (the existing `npm` module covers global packages only, not this pinned directory);
- `css` in the stow package list, `stylelint` and `prettier` in the CLI inventory.

`~/dotfiles/prek.toml` gets no CSS hook: the only CSS the repository tracks is a vendored Obsidian theme (`obsidian/notes/.obsidian/themes/Minimal/theme.css`), never hand-written, which the hook would exclude anyway.
The snippet for repositories that do carry hand-written CSS (`quarto-hebstr-doc` and the other Quarto extensions) is documented in `rules/css.md`.
No upstream hook is usable: stylelint publishes no `.pre-commit-hooks.yaml`, `pre-commit/mirrors-prettier` has been archived since April 2024, and `awebdeveloper/pre-commit-stylelint` has not moved since July 2023.

## Deployment of the gate at commit

`quarto-hebstr-doc` was the first repository wired: `package.json`, `package-lock.json` and `stylelint.config.mjs` at the root, `node_modules/` added to its `.gitignore`, and two prek hooks whose `entry` points at `node_modules/.bin/` (a relative path prek resolves from the repository root, hence the repository's pinned version and not the PATH's).

Three side effects had to be fixed in that repository, and will recur in every repository wired next:

- `.github/workflows/render.yml` ran `prek --all-files` with no Node and no `npm ci`: CI would have failed on the first push, the binaries named by `entry` not being committed. An `actions/setup-node` step plus `npm ci` was added before the hook.
- `filetree.yml` feeds the `filetree` shortcode, which walks the repository on disk at `depth: 2`: `node_modules/` would have appeared in `example.qmd`. It went into `exclude`, and the two new root files were described.
- `CONTRIBUTING.md` listed the hook set without CSS/SCSS and did not mention the prior `npm ci`.

The cases `css-toolchain-update` covers are enumerated by the `@test` titles of `_meta/tests/bin-update/css-toolchain-update.bats`.
The suite was validated by mutating the script on copies, through the `CSS_TOOLCHAIN_UPDATE` override: loss of `--save-exact`, `--check` installing anyway, the empty/null guard neutralised, the curl failure guard removed, the `none` fallback of a corrupted manifest removed, the `npm ci` advice made unconditional. Each mutation fails only the tests of its own perimeter.
Outside that validation: the peer-conflict tests added on 2026-11-05 (no mutation targets the probe, `--strict-peer-deps` or the `ERESOLVE` discrimination), and the three tests of 2026-11-06, "drift is still reported when every bump is held back", "a partial hold-back still suppresses the hint the install makes moot" and "every registry call is bounded by a timeout" (the mutation "`npm ci` advice made unconditional" stays discriminating after the move to `report_drift`, but none targets the hold-back path or the timeout flags).

## Peer conflict: a held-back bump is not a broken gate

The three pinned packages are not three independent axes, which the script assumed by resolving each one's `latest` separately: `stylelint-config-standard-scss` declares a peer on `stylelint`, through `stylelint-config-recommended-scss` and `stylelint-config-standard`.
The SCSS variant of those configs lags the CSS variant by a major, measured on 2026-11-05 when `stylelint` 18.0.0 sent the module out with exit 1 on an `ERESOLVE`: `stylelint-config-standard` 41.0.0 already accepted `stylelint ^18.0.0` where `stylelint-config-recommended-scss` still capped at `^17.0.0`.
The latest of each package is therefore not always an installable set, and the wait is counted in weeks, not hours.

The trap is not that npm refuses, it is that npm accepts.
By default npm satisfies a peer conflict by nesting the offending subtree rather than rejecting it.
Replay of 2026-11-05 on the `package-lock.json` from before commit `1cbda89`: `npm install stylelint@18.0.0` exits 0 on `added 43 packages` and moves the whole SCSS family under `node_modules/stylelint-config-standard-scss/node_modules/`, including a `stylelint-config-standard` 40.0.0 whose `stylelint ^17.0.0` peer is structurally satisfied, at a level where no stylelint 17 exists.
The root `stylelint` 18 then loads that config, which declares a rule it removed, and every invocation exits 2 on `Unknown rule`.
That is the outage of 2026-11-04, and a probe that merely asks npm its opinion would have let it through: from the current state npm refuses the same pair, but its answer depends on the state of the lockfile it starts from.

`--strict-peer-deps` is what forbids the nesting, on the probe as on the install, both having to ask the same question.
Measured on the replay: rc=1 and `npm error code ERESOLVE` on the offending bump, rc=0 on a valid candidate, so no false positive.

What npm's answer depends on is a *different* lockfile, not a derived tree: the drift the script measures is read from `node_modules/`, and it does not enter the resolution.
Measured on 2026-11-06 with npm 11.19.1, four copies of the gate probed with the command of `probe_set`: intact tree, `node_modules/` removed, `node_modules/` derived by a planted `stylelint` 15.0.0, and `package-lock.json` removed. All four return `rc=1` plus `ERESOLVE` on `stylelint@18.0.0` and `rc=0` on `prettier@3.9.10`.
Only the `added/removed/changed` count line varies, which the script does not read: it reads the exit code and the presence of `ERESOLVE` only.
The `drifted` array therefore cannot bias a hold-back, and the two axes the suite preamble names under `Two distinct version axes` stay separate.

Two decisions of 2026-11-06, after the walkthrough of the script.
The `npm ci` advice is now emitted by `report_drift` on every path that returns without reifying the tree, full hold-back included, where its guard used to cover only "nothing stale" and `--check`: the intended invariant was always "paths that return without touching the tree", and a hold-back is one.
The registry call of `latest_version` carries `--connect-timeout 10 --max-time 120 --retry 2`, the house form of `rv-update` and `devtools-update`, without which a slow registry also suspends the `sys-update` that calls the module.

The advice `report_drift` prints had nonetheless been dead for two days, found on 2026-11-06 while checking whether `--ignore-scripts` would break the gate: `npm ci` refused the committed pair on `EUSAGE`, the three pinned packages missing from the lockfile.
Its 127 `packages` keys were paths leaving the project (`../../../dotfiles/css/.local/share/css-gate/node_modules/...`), with a single origin, `a58299a`, the hand revert of 2026-11-04; the eight earlier lockfiles are sound, `1cbda89` of the same day included, so no install that went through the script produced that shape and the stow link of `GATE_DIR` is not at fault (a logical `cd` through a link was reproduced writing correct keys).
Measured on copies: any install repairs the desynchronisation and makes `npm ci` pass again, but carries the keys over as they are, so only a from-scratch regeneration cleans them.
Done on 2026-11-06, lockfile deleted then `npm install` from the physical path: 0 leaking keys out of 127, the three pins resolved to the committed versions, `npm ci --dry-run` exit 0, and `prettier` 3.9.10 as well as `stylelint` 17.16.0 answer from `node_modules/.bin`.

Rejected the same day, `--ignore-scripts` on both npm calls: no `preinstall`, `install` or `postinstall` in the 134 manifests of the tree, the 14 occurrences being `prepare`, which npm does not run for a registry dependency.
Set in the script alone it is undone at the next `npm ci`, and set on that one too it imposes a permanent constraint on three pure-JS packages that never needed it, to close a window on a hypothetical compromised release.
Reopen on a measured `postinstall` landing in the gate's tree.

Hence the stance: a set npm refuses under that flag is a held-back bump, the pin does not move and the exit stays 0.
The `sys-update` module stays green while upstream catches up, and the `↑` line keeps showing the pending bump at every run, so nothing is lost silently.
An npm failure of another kind stays a hard error, trace relayed.

Two points the code does not carry:

- the discrimination is on the string `ERESOLVE` in npm's output, never on its exit code, which is 1 for a peer conflict as for an unreachable registry;
- the `--dry-run` probe is replayed candidate by candidate after the set is refused, because an outdated `prettier` would otherwise stay blocked by a conflict that does not concern it. The candidates that pass alone are probed together again before the install, the conflict possibly appearing only in company.

Rejected: `--force` and `--legacy-peer-deps`, which go the opposite way from the chosen flag, and a range pin in `package.json`, which would make drift silent where the whole package rests on exact pinning.
Also rejected, reading the registry's `peerDependencies` directly (a lead noted on 2026-11-04): `--strict-peer-deps` has npm's semver evaluate the same constraints, transitive peers included, without adding a dependency or a range engine to the script.

## The edit-time verdict: findings advisory, a gate that cannot run reported

Decided on 2026-12-10 on the recommendation given that day, the user agreeing.
The CSS and SCSS arm of `format-on-edit.sh` captures its three passes and their status in that arm alone, the hook setting no `pipefail`, and only the final `stylelint`, the one without `--fix`, decides.

Stylelint's statuses, from `lib/constants.mjs` of 18.2.0 (the package ships no `docs/`): 0 success, 1 fatal error, 2 lint problem, 64 invalid usage, 78 invalid config; 127 is the shell's command not found.
Measured on 2026-12-10: a clean file exits 0, findings 2, a missing config 1, an invalid `extends` 78, an absent binary 127, and an unclosed block in the edited SCSS 2, so a syntax error stays advisory like any finding.

- The behaviour is pinned by `format-on-edit.bats`, `@test` "keeps stylelint findings advisory: exit 0 and a silent stderr when the final pass exits 2", "ignores the status of the --fix pass: exit 0 and a silent stderr when only that pass fails" and "reports a broken css-gate on stderr and exits 2 when the final stylelint cannot run".
  Stderr and exit 2 because Claude Code shows a `PostToolUse` hook's stderr to Claude on exit 2 and never on exit 0 (`code.claude.com/docs/en/hooks.md`, sections "Exit code 0" and "Exit code 2 behavior per event", read on 2026-12-10); opencode's `claude-hooks.ts` appends stdout and stderr to the tool result whatever the status.
- The `unslop-comments` hook fires on the same SCSS write and lets it through when `comment-lint.py`'s `postcss-scss` fallback cannot load the same toolchain: this one signal covers that silence too.
- The final pass carries `--allow-empty-input`: without it, a file a `.stylelintignore` excludes exits 1 on `AllFilesIgnoredError` and would report a working gate as broken on every edit of that file. With it that case exits 0 and a missing config still exits 1 (measured on 2026-12-10, when no `.stylelintignore` existed under `~`).
- `prettier` stays out of the verdict: its exit 2 also marks a syntax error in the edited file, and it ships in the same stow package as `stylelint`.

Residual limit: a toolchain broken so that every call exits 2, the outage of 2026-11-04 (`Unknown rule`, section above), stays silent, the status alone telling it from findings in no way.
The bump script's `--strict-peer-deps` probe is what keeps that cause out; matching `Unknown rule` in the output was rejected.
