# cli skill: a personal fork of `kergoth/dotfiles` `cli-design`, and a reviewer after it

Decided 2026-12-22 by `/design`, approved by the user the same day.
Decision asked: how does a CLI-design skill enter the setup, from the TODO line "faire skill pour cli : clig.dev (+ explorer kergoth cli-design)".
It overturns the "Ways rejected" bullet "Installing a CLI-design agent skill" of `_meta/notes/dev/git-out-textconv.md` (2026-09-16), which scoped the rejection to one hook message and named its own revisit condition: more CLI tools getting written.

## Decision: two personal skills, `cli` first and `cli-reviewer` after a trial

- `cli`: `claude/.claude/skills/cli/`, a fork of the `cli-design` skill of `kergoth/dotfiles`, written like `learn`.
  Provenance line with the upstream commit, a "Changes from upstream" section, `license: CC-BY-SA-4.0`.
  Model-invocable (no `disable-model-invocation`), description in trigger language ("Use when creating or changing a CLI…"), so a session writing a CLI loads it the way `bats-testing-patterns` is loaded.
  Content: a compact `SKILL.md` plus `resources/` holding the clig.dev reference, read by section.
- `cli-reviewer`: a personal adversarial reviewer on the model of `typst-reviewer`, discovered by `audit:walkthrough --reviewer cli-reviewer`.
  It reads `cli` as its checklist instead of duplicating it, runs the tool (`--help`, output through a pipe, an invalid argument, `NO_COLOR=1`) and reports no finding without the probe output that proves it.
  Built 2026-12-22 after the trial recorded under "`cli-reviewer`, built 2026-12-22" below.
- No loading hook for now.

## Built 2026-12-22

`claude/.claude/skills/cli/` exists (`SKILL.md`, `resources/cli-guidelines.md`), linked by `stow claude` into `~/.claude/skills/cli`.
Answers to the two open points, given by the user the same day:

- Additions: the `case` loop and `usage()` heredoc for bash, grounded in `bin-system/.local/bin/sys-cleanup`.
  Left out: the `sys-update` module protocol (two scripts apply it, `sys-update` and `sys-cleanup`, too few to fix as a convention; revisit when a third appears), Rapp (`r-lib:r-cli-app` covers it), argparse and typer.
- Language scope: bash only. Python and R sections wait for a session that writes a CLI in either.

The upstream reference was bundled with its soft wraps removed and its em dashes replaced by punctuation or a light rewording; the substance is upstream's.
The loading question stays open below.

## Why a fork rather than the upstream skill as is

- The user wants personal additions and changes, as `learn` carries; an installed tier-3 skill under the `agents` lock takes none of them.
- The cost of drift is low: `cli-guidelines/cli-guidelines` has no content commit since `4f026d8` (2026-02-22, the `/llms.txt` route); the later commits (2026-05-16) only move hosting.
- The names: `cli` and `cli-reviewer`, chosen by the user because `cli-design` reads as `design`.
  Checked 2026-12-22: no skill named `cli` exists, `skill-mention.sh` reacts to `/name` tokens only so the short name triggers nothing in prose, and `NAME_PAT` of `scan-reviewers.py` (`\b(review|adversary|audit|critic|sweep)`) matches `cli-reviewer`.

## Why a reviewer

`critical-code-reviewer` (`posit-dev`, three cached copies) holds no occurrence of `stderr`, `exit code`, `--help`, `NO_COLOR` or `tty`, and nothing in it runs the thing under review.
That is the gap that justified `typst-reviewer` (`.agents/design/DESIGN-TYPST-REVIEW.md`).
What was not measured, a defect class it misses on a real CLI of this machine, was measured on `word-render` on 2026-12-22: see "`cli-reviewer`, built 2026-12-22".

Two constraints from `scan-reviewers.py`, which the written skill respects (the scan returns `cli-reviewer` as `code`, run 2026-12-22): the name must match `NAME_PAT`, and the description must carry a literal `CODE_SIGNALS` word (`code`, `project`, `codebase`…) or the classification is `unknown` and no calibration reaches the reviewer.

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
- Local CLIs: 36 extensionless scripts in `bin-gate`, `bin-system`, `bin-tools` and `bin-update`; about 21 show no `--help` or `-h` in a rough `rg` count (most take no arguments, see "Open points"), 2 test a TTY or `NO_COLOR`, 6 carry `--quiet`, `--dry-run` or `--json`.
  Counts are approximate and unverified script by script; most `*-update` scripts follow the `sys-update` module protocol rather than a user-facing interface.

## `cli-reviewer`, built 2026-12-22

`claude/.claude/skills/cli-reviewer/SKILL.md`, one file on the model of `typst-reviewer`, linked by `stow claude` into `~/.claude/skills/cli-reviewer`.
`scan-reviewers.py` returns it as `code` (run 2026-12-22), so `audit:walkthrough --reviewer cli-reviewer` discovers it.

- The `model: sonnet` of the frontmatter is described by the Claude Code skills docs as applying to a `/name` run only (read through a docs agent, not tested); the body delegates to a Sonnet Agent for the path-launched runs of the orchestrator.
- First run, 2026-12-22, on `bin-gate/.local/bin/prose-lint` (reads files, no remote, no write), through a Sonnet Agent: 11 probes, 4 findings each backed by a probe output (`--help` is read as a filename and exits 2; the no-argument usage has no example; no unknown-option message; no `--version`), 2 claims dropped for being read from the source, the probe directory removed.
  It was not run on `word-render`, nor through `/audit:walkthrough`, which writes without asking.
- Narrow on purpose: the trial rests on one target, so it is the probe runner only, and static findings stay with `critical-code-reviewer`.

The trial that justified it:

- **Trial answered 2026-12-22.**
  Target `bin-tools/.local/bin/word-render` (the driver, 528 lines, last commit `ecd5ace`), `critical-code-reviewer` on Sonnet, run first and alone, told neither to execute the script nor to read `cli`.
  Probes ran only on arguments that die before the first SSH call, from an empty `probe.docx` stub.
  - Covered by the reviewer (6 required items, 13 suggestions, 5 noted, all by reading): streams (progress and results share stdout), exit codes (every failure exits 1, usage is not 2, degraded renders exit 0), errors (ssh and PowerShell failures reported as the wrong cause), signals (INT and TERM leave the remote render running and cleanup removes its job directory), robustness (no `ConnectTimeout`), flag validation (`--timeout 08`, unbounded `--dpi`), help in part (no example, no exit-status section, an undocumented environment variable, no usage on no argument).
    Two of its claims reproduce: `bash -c 'T=08; echo $((T / 2))'` gives `value too great for base`, and `word-render --pages 99999999999999999999 probe.docx` prints a stray `line 489: [: integer expression expected` before the wrong-cause message.
  - Missed, with the probe that proves it:
    - Help does not win over other arguments: `word-render --bogus --help` exits 1 with `unknown argument: --bogus`, while `--help --bogus` exits 0; clig says to ignore other arguments when help is requested.
    - No standard flag: `rg -e '--version|--quiet|--json|--plain|--color' word-render` matches nothing (the only `-q` in the script are `scp -q` and `git check-ignore -q`).
      The reviewer asks for machine-readable output (its streams and degraded-render findings) without naming `--plain` or `--json`, and never mentions `--version` or `--quiet`.
  - Nothing to find: color (`word-render --help | cat -v | rg '\^\['` matches nothing, and the script has no `NO_COLOR` or TTY test), help on stdout at exit 0 with 0 bytes on stderr, `NO_COLOR=1 word-render --help | head -1` with `PIPESTATUS` `0 0`, and the four argument failures (`--bogus`, no argument, `missing.docx`, `notes.txt`) all on stderr, prefixed, at exit 1.
  - Limits: the SSH-dependent findings (error causes, `ConnectTimeout`, signals, capture cleanup, the preflight-to-claim race) were not probed, since a probe would reach `ju-TP2`.
    The reviewer was forbidden to run the tool; running it is what a `cli-reviewer` adds.
  - Close call: two narrow misses, both already named by the `cli` skill (`SKILL.md`, "Bash scripts of this machine" for the help precedence), so a session that loads `cli` while writing catches them.
    The consumer that justifies it is a script that takes arguments and has no help, where a probe-running pass finds in one run what a static read cannot: three confirmed so far (`prose-lint`, `metadata-only`, `instructions-budget`, see "Open points"), and the user expects frequent use on new CLIs, the cost accepted (2026-12-22).

## Open points

- **Whether the description alone loads `cli`**: untested.
  The `prek` skill was never loaded, and `bats-testing-patterns` needed a hook after two misses (2026-08-19, 2026-10-29).
  Trigger for the hook: a session writes a CLI without calling `cli`; the hook would key on `*/.local/bin/*` in `inject-rules.sh`.
  Trigger for falling back to a rule: the skill stays unloaded after the hook.
- **The conformance pass over scripts that read arguments**: done 2026-12-22 for the two scripts a consumer reaches.
  The count, script by script over the 39 with a shebang: the scripts that read arguments without `-h` or `--help` were `prose-lint`, `metadata-only` and `instructions-budget`, and no other.
  The rest take no arguments (`$1` in an `awk` program or a local function, `"$@"` passed to `main` unread, `fira-code-install` rejecting any argument with exit 2), receive their argument from another program (`sudo-askpass`), or carry `--help` or `argparse`.
  For the scripts that already have `--help`, the count checked that the string is present, not the stream or the exit code.
  Fixed on the `sys-cleanup` shape: `prose-lint` (`--help` was read as a file) and `metadata-only` (an unknown option such as `--restor` was a pathspec and the check exited 0 silently); their bats suites carry the cases.
  Closed without change: `instructions-budget`. Its usage line already lists every option, `prek` is its only caller and passes fixed arguments, so `--help` would change the stream and the exit code for no consumer.
  `prose-lint` reviewed 2026-12-23: two defects fixed (a file name containing `=` read by `awk` as an assignment and reported clean, and a raw `awk` error on an unreadable file), the bats suite carrying both cases.
  Second `/cli-reviewer` report on the fixed `prose-lint`, 2026-12-23, Sonnet, 22 probes: 0 important, 3 minor.
  Closed without change: a missing or unreadable file among several stops the run at exit 2 before the others are checked (its callers, `prek`, `prose-lint-pretool.sh` and `format-on-edit.sh`, pass existing files, so nothing consumes the fix); no `--version`; `-` is not stdin (the rules depend on the path).
  `metadata-only` reviewed 2026-12-23: four defects fixed (a check run outside a repository printed git's `--no-index` usage and exited 129, `--restore x` printed the usage with no sentence naming the mistake, a path found nowhere read as clean, the exit-status line of the help), the bats suite carrying the first three.
  Closed without change: no `--version` (its callers are `prek` and the user's own `--restore`, and the script has no version of its own).
  `sys-cleanup` reviewed 2026-12-23 on the surface the color pilot changed (option loop, color block, `usage()`, ordering in `main`), Sonnet, 49 probes: 0 important, 6 minor.
  Four fixed: a bare `--color` or `--color always` read as an unknown option (a third arm in `sys-cleanup` and `sys-update`, one case in each suite, and the three arms named in the `cli` skill), `--help` without an `Example:` section, an `unknown module` error naming no way to list the modules, and the template's `--` arm absent from its working instance (a sentence in the `cli` skill: the arm belongs to free-form positionals).
  Closed without change: the table header bolding its padding (the stripped colored output equals the plain one, so no width skews) and `-n` as a short `--dry-run` (0 uses in the shell history).
  The color work itself came back clean on every probe: the evaluation order, `--help` winning over every other argument, stdout-only color, no escape sequence on a pipe unless forced.
  `claude-handoff` reviewed 2026-12-27, `/cli-reviewer` on Sonnet, 71 probes: 0 important, 4 minor.
  One fixed: the help called the topic case-insensitive while only an upper-case file name is reachable (`--list` showed a lower-case brief that could not start), so the help now says the file name carries the topic in upper case; the suite carries the case.
  Closed without change: a whitespace-only brief counts as non-empty (`-s` tests the size; no producer, measured 2026-12-27: every brief of `.agents/handoff/` held content or was 0 bytes), the topic pattern accepts accented letters under `en_US.UTF-8` (no path character gets through, only the error status differs), and `claude` exiting 0 without a session (`-- --version`, `-- --help`: measured on the real `claude`, the brief is deleted and is in `.gitignore`; a denylist of options would be incomplete and `--keep` is the guard).
  Everything else came back clean: signals above 128, an oversized brief at `MAX_BYTES`, a brief starting with `-`, `--` or `/`, a brief rewritten, moved or turned into a symlink during the session.

## Revert path

Delete `claude/.claude/skills/cli-reviewer/` and its `~/.claude/skills/cli-reviewer` symlink; nothing else references it.
`claude/.claude/skills/cli/` and its symlink go after it, never before: `cli-reviewer` reads `cli` as its checklist.
