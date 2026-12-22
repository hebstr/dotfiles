# cli skill: a personal fork of `kergoth/dotfiles` `cli-design`, and a reviewer after it

Decided 2026-12-22 by `/design`, approved by the user the same day.
Decision asked: how does a CLI-design skill enter the setup, from the TODO line "faire skill pour cli : clig.dev (+ explorer kergoth cli-design)".
It overturns the "Ways rejected" bullet "Installing a CLI-design agent skill" of `_meta/notes/dev/git-out-textconv.md` (2026-09-16), which scoped the rejection to one hook message and named its own revisit condition: more CLI tools getting written.

## Decision: two personal skills, `cli` first and `cli-reviewer` after a trial

- `cli`: `claude/.claude/skills/cli/`, a fork of the `cli-design` skill of `kergoth/dotfiles`, written like `learn`.
  Provenance line with the upstream commit, a "Changes from upstream" section, `license: CC-BY-SA-4.0`.
  Model-invocable (no `disable-model-invocation`), description in trigger language ("Use when creating or changing a CLI…"), so a session writing a CLI loads it the way `bats-testing-patterns` is loaded.
  Content: a compact `SKILL.md` plus `resources/` holding the clig.dev reference, read by section.
- `cli-reviewer`: a personal adversarial reviewer on the model of `typst-review`, discovered by `audit:walkthrough --reviewer cli-reviewer`.
  It reads `cli` as its checklist instead of duplicating it, runs the tool (`--help`, output through a pipe, an invalid argument, `NO_COLOR=1`) and reports no finding without the probe output that proves it.
  **Not built yet**: its first step is a trial, see "Open points".
- No loading hook for now.

## Built 2026-12-22

`claude/.claude/skills/cli/` exists (`SKILL.md`, `resources/cli-guidelines.md`), linked by `stow claude` into `~/.claude/skills/cli`.
Answers to the two open points, given by the user the same day:

- Additions: the `case` loop and `usage()` heredoc for bash, grounded in `bin-system/.local/bin/sys-cleanup`.
  Left out: the `sys-update` module protocol (two scripts apply it, `sys-update` and `sys-cleanup`, too few to fix as a convention; revisit when a third appears), Rapp (`r-lib:r-cli-app` covers it), argparse and typer.
- Language scope: bash only. Python and R sections wait for a session that writes a CLI in either.

The upstream reference was bundled with its soft wraps removed and its em dashes replaced by punctuation or a light rewording; the substance is upstream's.
The loading question and the reviewer stay open below.

## Why a fork rather than the upstream skill as is

- The user wants personal additions and changes, as `learn` carries; an installed tier-3 skill under the `agents` lock takes none of them.
- The cost of drift is low: `cli-guidelines/cli-guidelines` has no content commit since `4f026d8` (2026-02-22, the `/llms.txt` route); the later commits (2026-05-16) only move hosting.
- The names: `cli` and `cli-reviewer`, chosen by the user because `cli-design` reads as `design`.
  Checked 2026-12-22: no skill named `cli` exists, `skill-mention.sh` reacts to `/name` tokens only so the short name triggers nothing in prose, and `NAME_PAT` of `scan-reviewers.py` (`\b(review|adversary|audit|critic|sweep)`) matches `cli-reviewer`.

## Why a reviewer, and why it waits

`critical-code-reviewer` (`posit-dev`, three cached copies) holds no occurrence of `stderr`, `exit code`, `--help`, `NO_COLOR` or `tty`, and nothing in it runs the thing under review.
That is the gap that justified `typst-review` (`.agents/design/DESIGN-TYPST-REVIEW.md`).
What is not measured is a defect class it misses on a real CLI of this machine, so the reviewer has a consumer (`audit:walkthrough` on a CLI) but no demonstrated output yet.

Two constraints from `scan-reviewers.py`, to respect when it is written: the name must match `NAME_PAT`, and the description must carry a literal `CODE_SIGNALS` word (`code`, `project`, `codebase`…) or the classification is `unknown` and no calibration reaches the reviewer.

## Rejected

- **Install kergoth's skill under the `agents` lock** (the first recommendation of this pass): no personal additions, and the sole advantage, free upstream updates, buys little on a source that has not moved in ten months.
- **Install `citypaul/.dotfiles` `cli-design`**: 100 KB of which most is TypeScript and Vitest, four references to skills that are not installed (`api-design`, `twelve-factor`, `hexagonal-architecture`, `evaluate-existing-solutions`), a share-alike folder licence under a repository licensed `NOASSERTION`.
  Its stream contract is in kergoth's skill too.
- **A rule `rules/cli.md` pointing at `https://clig.dev/llms.txt`** (the prek form): `rules/shell.md` loads on `*.sh` and similar globs, `inject-rules.sh` has no shebang or `.local/bin` handling (searched, no hit), and the scripts of `bin-*/.local/bin/` have no extension, so a rule would not load on the files that matter.
  It stays the fallback if the skill proves unloaded.
- **Hand-written skill with no upstream**: duplicates a distillation that exists.

## Basis

Read 2026-12-22.

- kergoth's skill: `home/dot_agents/skills/cli-design/` of `kergoth/dotfiles`, last commit touching it `e41ff58a1f790547250bdc45c0c9e29c13aaa3f2` (2026-10-01), licence BlueOak-1.0.0, 10 KB `SKILL.md` and a 27 KB reference.
  `npx skills add kergoth/dotfiles --list` discovers it.
  The same repository also carries a `shell-script-style` skill, not evaluated here.
- The clig.dev text itself is CC BY-SA 4.0 (`cli-guidelines/cli-guidelines`); `hebstr/dotfiles` is public, so the fork states its attribution and licence the way `learn` does for CC BY 4.0.
  This note is not legal advice on the BlueOak-to-CC BY-SA step.
- Local CLIs: 36 extensionless scripts in `bin-gate`, `bin-system`, `bin-tools` and `bin-update`; about 21 show no `--help` or `-h` in a rough `rg` count, 2 test a TTY or `NO_COLOR`, 6 carry `--quiet`, `--dry-run` or `--json`.
  Counts are approximate and unverified script by script; most `*-update` scripts follow the `sys-update` module protocol rather than a user-facing interface.

## Open points

- **The trial that unlocks `cli-reviewer`**: run `critical-code-reviewer` on one real CLI (`transcribe`, `word-render` or `llama-session`) and record what it does not say.
  A defect class it misses, shown by a probe, is the trigger to build the reviewer.
- **Whether the description alone loads `cli`**: untested.
  The `prek` skill was never loaded, and `bats-testing-patterns` needed a hook after two misses (2026-08-19, 2026-10-29).
  Trigger for the hook: a session writes a CLI without calling `cli`; the hook would key on `*/.local/bin/*` in `inject-rules.sh`.
  Trigger for falling back to a rule: the skill stays unloaded after the hook.
- **The 21 scripts without `--help`**: a separate job, not tied to this decision.

## Revert path

Delete `claude/.claude/skills/cli/` and its `~/.claude/skills/cli` symlink; nothing else references it until `cli-reviewer` exists.
