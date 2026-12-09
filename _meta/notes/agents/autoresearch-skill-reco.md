# autoresearch: adopt the autonomous-iteration skill or not

Evaluated on 2026-09-11, condensed on 2026-12-06.
Decision asked: does the `uditgoenka/autoresearch` skill belong in this machine's Claude Code stack.

Verdict: no, not as it stands. Its one net contribution is inoperative under the git policy in force, and the rest duplicates what is installed.
The verdict and the reopening conditions are also in `~/.claude/memory/project_closed_tool_evaluations.md`, section "uditgoenka/autoresearch"; this note holds the measurements behind them.

## The tool

Checked on 2026-09-11: repository `uditgoenka/autoresearch`, MIT, 6,288 stars, 462 forks, 4 open issues, `v2.2.2` released 2026-08-12, last commit the same day, 72 of 78 commits by one author.
It presents itself as a generalisation of Karpathy's autoresearch, a 630-line Python script that optimises a GPT unattended overnight (`karpathy/autoresearch`, created 2026-03-06, a single 26 KB `train.py`).
The content is 95% markdown: a 107-line `SKILL.md` routing to 13 command files of 94 to 136 lines.
The only executables are `scripts/orchestrate.sh` (448 lines, the "deterministic seam" where routing lives), `score-regression.sh` and 9 Node hooks of about 900 lines in total.
The repository ships the same content five times, once per supported host (Claude Code, OpenCode, Codex), hence its 256 files for a much smaller real surface.

## The mechanism

One idea carries it, and it is well written:

```
baseline (iteration 0) -> ONE atomic change -> git commit
  -> Verify: <command printing a number> -> delta
  -> Guard: <command that must always pass>
  -> keep, or `git revert HEAD --no-edit`
  -> TSV line -> next iteration
```

Git serves as memory: each round the agent reads `git log --oneline -20` and `git diff HEAD~1`; the TSV journal gives the metric's trajectory and `--evals` inserts checkpoints that detect plateaus.
The 14 commands are variants of that loop with a preset metric (`fix` on the error count, `debug` on refuted hypotheses, `security` on findings), persona protocols with no loop (`predict`, `probe`, `reason`, `improve`), or journal analyses (`evals`, `regression`).

## The hard blocker

Every looping command requires "git repo exists, clean working tree", a commit per iteration and `git revert` as rollback.
The machine's `settings.json` denied `git add`, `git commit`, `git reset`, `git checkout`, `git stash` and `git restore`, and the global `CLAUDE.md` says the user handles all git operations alone: the loop stops at the first iteration, at the commit phase.
Since 2026-09-25 `git add` and `git commit` moved from `deny` to `ask`, running only through the `commit` skill with the user's confirmation at each call (`.agents/design/DESIGN-COMMIT-GUARD.md`): an unattended loop that commits is therefore still stopped at every iteration, and the verdict holds.
Without commits the rollback disappears too and `git log` stops being a memory; what remains is "change, measure, keep or undo by hand", the private skeleton of its engine.
Lifting the guard would leave dozens of `experiment: ...` commits in the hand-kept history of `R-hebstr` or `R-edstr`.

## Redundancy with the installed stack (2026-09-11)

- `:probe` (8 personas question the requirements): `/ouroboros:interview`, `/ouroboros:pm`.
- `:predict` (5 experts debate before implementation): `ouroboros_lateral_think` (`/think`, a Waza skill removed on 2026-09-18).
- `:reason` (adversarial debate, blind judges): `/audit:blindspot`, `/audit:skill-adversary`.
- `:plan` (goal to validated Scope/Metric/Verify): the "what does done look like" discipline, `ouroboros_generate_seed`.
- `:fix` and `:debug`: the per-language lint, format and test gate, `/audit:walkthrough`.
- `:evals` and `:regression`: `/ouroboros:evaluate`, `ouroboros_measure_drift`.
- `:learn` (scout, doc generation, validation): `posit-dev:describe-design`, `/workflow:doc-structure` (removed 2026-10-14), `/init`.
- `:security`: the builtin `security-review`. `:ship`: git and deployment kept by hand. Scheduled loop: the builtin `/loop`. Endless autonomous loop: `ouroboros:ralph`.

The only brick truly absent from the stack is the keep/discard metric loop with a TSV journal, the one the git policy renders inoperative.

## Cost of the hooks

The plugin install registers 9 global hooks, active in every session and not only during a loop:

- `scout-block` on `Read|Edit|Write|Glob|Grep|Bash`: blocks paths containing `.git/`, `node_modules/`, `__pycache__/`.
- `privacy-block` on the same events: blocks `.env`, `.pem`, `.ssh/`, `credentials.json`. It overlaps `rules/secrets.md` and ignores its exemptions (`.env.example`, the `~/dotfiles/**` allowlist).
- `simplify-gate` on `UserPromptSubmit`, 30 s timeout: if the prompt holds `ship|merge|deploy|pr|publish|release` as a whole word and `git diff HEAD --numstat` exceeds 800 cumulated lines, it blocks the prompt. Its defusing phrases are English only, so a French "do not merge yet" does not cancel it, and it reads every untracked file in full to count lines.
- `dev-rules-reminder` and `session-init` re-inject their own project context, competing with `inject-project-context.sh`.

Three local hooks already occupy `PreToolUse(Edit|Write)`, `PostToolUse(Edit|Write)` and `SessionStart`. Nothing breaks mechanically, but it adds 9 Node processes on very frequent events for a tool whose main function stays out of reach.
The manual-copy install (option C of its README) lays down the skill and the commands without the hooks: the only defensible form of adoption if the question reopens.

## The one viable niche, and what to take instead

R package test coverage: `covr`, `testthat` and `devtools` are installed, `covr::package_coverage()` returns a scalar and `devtools::test()` is a credible Guard. `R-hebstr` (55 `.R` files, 22 test files on 2026-09-11) and `R-edstr` (43 and 12) are the natural targets: Karpathy's canonical case transposed as is.
Two reservations: the git guard would have to be lifted on that project, and every check is a full `package_coverage()`, so the loop is slow.

The other candidates collapse on inspection:

- Shell scripts of `~/dotfiles` (shellcheck violation count, bats tests): the metric exists, but the lint, format and test gate runs at every edit, so the "broken base with N errors to flatten" state that `:fix` presupposes never occurs. Nothing would consume the loop.
- Quarto, Typst, docx: out of reach by construction. `rules/docx.md` establishes that no tool on the machine renders a docx like Word, and the LibreOffice divergence falls precisely on justification and line breaks; `hyphens: auto` is not measurable locally either, Chromium lacking a hyphenation dictionary. No mechanical metric, no loop.
- Biostatistics analysis code: out of scope by the preservation rule.
- Repository conventions: the examples and the auto-detection are npm and TypeScript (`npm test`, `tsc --noEmit`, bundle size). Nothing knows R, Quarto, `air`, `jarl` or `rv`.

What remains to take is the pattern, not the tooling. On R coverage a dedicated session is enough: fix the `covr::package_coverage()` baseline, apply one atomic change per round, run the existing gate as Guard, journal in a TSV, keep or undo through git by hand. That reproduces Karpathy's mechanism without surrendering the git guard or installing 9 hooks; `/loop` can pace the rounds if automation becomes desirable.

## Reopening conditions

The decision changes if one of these holds:

1. The git policy loosens on a specific repository, for instance a throwaway `experiment/` branch where automatic commits are acceptable: the loop becomes executable again and the R coverage niche opens.
2. A project of the stack acquires a fast scalar metric it lacks today, typically a Quarto render time or a measurable conformance score on a template.
3. The tool decouples the loop from git, for instance with a file-copy rollback. Nothing in the current repository goes that way.

Do not redo the analysis: the measurements and the redundancy survey above hold as long as the stack does not move.

## References

- Repository: https://github.com/uditgoenka/autoresearch
- Origin: https://github.com/karpathy/autoresearch
