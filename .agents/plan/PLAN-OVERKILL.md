# PLAN-OVERKILL.md

Inventory of the mechanisms of the dotfiles and the project repositories whose cost may exceed their use, each measured on both sides and ruled by the user: keep, lighten, remove.
Opened on 2026-12-13 at the user's request, after the Lua stub reversal.

## Why

A mechanism set up on 2026-07-20 stood unchallenged for five months before a session in quarto-hebstr-doc reversed it: the Lua type stubs vendored into each Quarto repository with a hand-managed `.luarc.json`.
Its record, `PLAN-LUA.md` « Locked decisions » (archived wording in `~/archive/pro-dotfiles/claude-notes-2026-11-07.bundle`, commit `42fb9ab`):

- it was locked « do not re-litigate »;
- its reason, « the only option that satisfies author, CI, and collaborator at once, which is a stated success criterion », cited a criterion the plan's « Success criteria » list does not hold: no CI or collaborator criterion, nothing requiring a committed `.luarc.json`, and no collaborator exists;
- it cost a silent lag (stubs of Quarto 1.9.38 under 1.11.9, nothing flagging it) and spread through `rules/lua.md` to site-alisp;
- it diverged from the reference practice (`mcanouil/quarto-code-window` gitignores `/.luarc.json`);
- no decider is named.

Reversal: quarto-hebstr-doc `0ea8d2a`, dotfiles `4656bad` and `19d9cea`, site-alisp `cd5a544`.
This chantier looks for other cases of the same kind.

## Objective and success criteria

- Every mechanism in scope carries a measured cost, a measured benefit, the signature items it matches, and the command behind each figure.
- Each candidate has a verdict ruled by the user: keep, lighten, remove.
- « Keep » is a first-class outcome: an agent asked to find overkill finds some, so no verdict is proposed without both measures.
- Each retained reversal runs in a conversation of its own, as the Lua one did.

## The signature to screen for

1. A decision locked against reopening, or promoted from one project into a global rule.
2. A justification resting on a criterion or a beneficiary that does not exist.
3. A recurring maintenance cost with nothing watching its drift.
4. A divergence from the reference practice of the field.
5. No named decider.

## Measures

- Cost: files and lines carried, steps added per session or per commit, maintenance events in `git log` (commits touching the mechanism's paths).
- Benefit: incidents the mechanism actually caught, found in `git log`, the tracking notes and the transcripts of `~/.claude/projects/`.
- Transcripts are kept for `cleanupPeriodDays`, which `claude/.claude/settings.json` sets to 7: a mechanism with no catch there over a week proves nothing, and a catch found there is a lower bound.
- The template for a verdict is `DESIGN-INSTRUCTION-GATE-TREE.md`, which weighs « doing nothing » against a build with measured costs.

## Scope (counts measured 2026-12-13)

```
facet                         path                                         count  command
hooks                         claude/.claude/hooks/                        19     ls | wc -l
rules                         claude/.claude/rules/                        21     ls | wc -l
skills                        claude/.claude/skills/                       17     ls | wc -l
updater and installer scripts bin-update/.local/bin/                       19     ls | wc -l
prek configs, dotfiles        prek.toml, prek/.config/prek/prek.toml,      3      fdfind -H prek.toml
                              _meta/profiles/prek.toml
prek configs, projects        ~/Documents/{packages,services,des/eds}/*    14     fdfind -H prek.toml
CI workflow folders           R-edstr, quarto-hebstr-doc,                  4      fdfind -H -t d workflows
                              quarto-hebstr-slide, skills
« do not reopen » markers     see below                                    47     rg ... | wc -l
```

Marker count command: `rg -n -i "do not re-?litigate|do not re-?open|don.t redo|do not redo|do not re-propose|do not re-flag|locked decision" ~/dotfiles/.agents ~/dotfiles/claude/.claude/memory ~/dotfiles/claude/.claude/rules ~/Documents/packages/*/.agents ~/Documents/services/*/.agents ~/Documents/des/*/*/.agents | wc -l`.
Sort before counting any hit as a candidate: about 22 are review-calibration memory files (`feedback_review_severity_*`) blocking the re-flag of a rejected finding, a different thing from a locked mechanism; 2 are `MEMORY.md` index lines duplicating a file's hit; 2 are the closed Lua case in `PLAN-LUA.md`.

Also in scope: the global `CLAUDE.md`, the `sys-update` modules, the commit and handoff machinery.

### The commit machinery

A candidate like any other, with a measure to take rather than a verdict.
The session of 2026-12-13 ran seven verifier passes for commits of a few lines, and a one-line memory edit went through a verifier pass, a reseal and a guard refusal.
Its record and rationale come first: `DESIGN-COMMIT-GUARD.md` and `PLAN-SESSION-DISCIPLINE.md`, whose objective is to remove the relances the user made at almost every session.
A lighter guard has to keep that outcome.

### Prior measurement to reuse, not re-derive

- `PLAN-SESSION-DISCIPLINE.md` is itself a cost-against-use campaign: its « Measured baseline (transcripts, 2026-09-22) » holds the « maintained » and « reversed » shares of the user's relances, and it names what stayed unmeasured (the recall of `closure-check.sh`, the effect of `reco-relance.sh`, the uncalibrated review threshold), its step 4 remeasure abandoned by the user on 2026-12-06. An unmeasured mechanism there is a known gap, not a finding.
- `PLAN-UPDATER-HYGIENE.md` already audited whether the `sys-update` modules still do work: the precedent for that facet, whose « Scope » closes `npm` as idle rather than broken.

## Out of scope

- Fixing anything during the inventory: no mechanism is edited before the user rules it.
- The user's analysis code.
- Reopening a decision with no new fact.
- The Lua case: closed.
- The tracking-notes cleanup campaign (`PLAN-CLEANUP.txt`) and the confidentiality chantier (`.agents/handoff/HANDOFF.md`, `PLAN-PRIVACY.md`): open chantiers of their own.
- `~/Documents/sandbox/`: third-party site copies, not the user's mechanisms.
- No existing pass covers this one: `/prune` cuts notes, not mechanisms; `/audit:sweep` judges a project's code quality, not tooling cost against use. No `/design` is owed (nothing is built); `/workflow:reco` serves per candidate where a reference practice exists to compare against.

## Steps

Steps 1 to 4 done on 2026-12-13, every retained reversal executed; O4 executed on 2026-12-31 as a deletion (`project_closed_tool_evaluations.md`).

1. This plan, validated by the user before any inventory.
2. Inventory in parallel, one agent per facet below, the split validated by the user first. Each agent returns candidates with both measures and the command behind each figure, never a verdict.
3. Triage with the user, item by item; rulings recorded under « Rulings ».
4. One conversation per retained reversal: its rationale goes to the note of the mechanism it touches, its execution to the commit message.

### Proposed split for step 2

```
agent  facet                                   paths
A      rules and CLAUDE.md                     claude/.claude/CLAUDE.md, claude/.claude/rules/,
                                               the always-loaded byte budget
B      hooks, gates, commit and handoff        claude/.claude/hooks/, skills commit and handoff,
       machinery                               the verifier and its stamp, the dotfiles prek configs
C      skills and sys-update modules           claude/.claude/skills/ except commit and handoff,
                                               bin-update/.local/bin/,
                                               bin-system/.local/bin/sys-cleanup
D      project repositories and markers        the 14 project prek.toml, the 4 CI workflow folders,
                                               the 47 « do not reopen » markers, sorted
```

### Candidate record

```
field             content
mechanism         name and paths
signature         which of items 1-5 it matches, with the quote or command that shows it
cost              files and lines; steps per session or per commit; maintenance commits
benefit           incidents caught, each with its source (commit, note section, transcript)
commands          the command behind each figure
reference         the field's practice, where one exists
verdict           blank until the user rules
```

## Inventory and rulings

Step 2 ran on 2026-12-13: four read-only agents over a transcript window of 2026-12-05 to 2026-12-13 (149 sessions).
Agent scan scripts and extracts sit under `/tmp/claude-1000/s/501027114981/scratchpad/agent{A,B,C,D}/`, which a reboot clears: the figures below are dated measurements.
The marker command of « Scope » now returns 52, the 5 extra hits being this file's own quotations: add `| rg -v PLAN-OVERKILL` to reproduce 47.
Rechecked by the main thread on 2026-12-13: the lock sweeper's wiring and `autoDreamEnabled`, `word-render` absent from `rules/docx.md`, DuckDB 2.0.1 listing `-format`, `CLAUDE.md` at 12,286 of 12,288 bytes, `ref` lacking `disable-model-invocation`, the prek steps in the three CI files.

### Candidates, ordered by signature strength

```
id   mechanism                                         items   cost headline                          benefit headline
O1   hook sweep-stale-consolidate-locks.sh             2 3 5   fires every startup; fix 2026-12-05    0 locks on record; autoDreamEnabled false
O2   rules/docx.md « What nothing on this machine      3 1 5p  8,926 of 9,000 chars; 22 injections    one re-proposal caught (2026-10-01)
     settles »
O3   rules/sql.md « Watch item »                       3       13,026 B; 0 .sql Reads                 no incident found
O4   skill ref                                         3       2,537 lines; 774 B model-visible       no use evidenced
O5   CLAUDE.md "No comments in code" + code.md         2       217 B always loaded                    hook blocked 38 paths anyway
     self-check step
O6   prek run again in CI (R-edstr, hebstr-doc,        3 2p 5p 7 runner-sync commits                  0 catches; 4 infra failures
     skills)
O7   commit machinery                                  2p      166 verifier passes/week, 83 commits   12/12 sampled findings genuine
O8   hook ending-gate.sh                               3p      48 forced turns/week                   precision 0.299, never ruled on
O9   14 project prek.toml copies                       3       95 commits; 45/157 revs drift          formatter passes, no catch visible
O10  rules/r.md « Analysis project conventions »       1 weak  9,139 B on every .R Read               cited by 5 memory files
O11  CLAUDE.md "Every file write goes through Edit     1 4     856 B always loaded (7.0%)             none counted; mechanical rationale
     or Write"
O12  skill history                                     none    1,085 + 1,118 test lines               5 days old; build-day runs only
O13  sys-update module anki-update                     none    sudo module; 666 MB install            collection untouched since 2026-06-25
O14  skill bash-defensive-patterns                     none    597 lines; 212 B model-visible         0 calls, 0 Reads
O15  skill typst-reviewer                               1 weak  241 lines + design note                one run, 2026-10-17
```

`p`: partial match.

### O1. `claude/.claude/hooks/sweep-stale-consolidate-locks.sh`

- Signature 2: it sweeps `~/.claude/projects/*/memory/.consolidate-lock` for the auto-dream consolidation, while `settings.json` holds `"autoDreamEnabled": false` since `78a40b0` (2026-09-27, decided in `DESIGN-INSTRUCTION-ROUTING.md`). Signature 3: still maintained after that, `d12fd2a` (2026-12-05, fix) and a test-hardening commit. Signature 5: no note records keeping it once dream was off (`rg -l -i 'consolidate-lock|sweep-stale' .agents claude/.claude/memory` hits only `DESIGN-OPENCODE-HARNESS.md` and two memory files).
- Cost: 32 lines, a 148-line bats suite (10 tests), a SessionStart startup firing.
- Benefit: `~/.claude/logs/` holds no `dream-sweeper.log`; `fdfind -H -I '^\.consolidate-lock$' ~/.claude/projects` returns 0. Unverified: whether the harness still creates the lock with dream off.

### O2. `claude/.claude/rules/docx.md`

- Signature 3: « No installed tool renders a docx the way Word does … say plainly that a pass on a real Word install is owed », while `word-render` (`~/.local/bin/word-render`, approved 2026-10-04 in `_meta/notes/docs/docx-verification.md`) drives the real Word on ju-TP2; `rg -c word-render rules/docx.md` is 0. Signature 1: the section locks three routes, « propose none of them, and no trial to compare them » (`17a1fd9`, 2026-10-01). Signature 5 partial: the closure names no decider.
- Cost: 8,960 B, 16 commits (2026-09-10 to 2026-12-09), 22 injections in 7 days, body at 8,926 of the 9,000-character cap.
- Benefit: measured defects with incidents (ambiguous cell mapping, unresolved style inheritance); the lock caught one re-proposal on 2026-10-01.

### O3. `claude/.claude/rules/sql.md`

- Signature 3: the « Watch item » says the DuckDB formatter « is in no released version (absent from the installed 1.5.6 …) »; installed DuckDB is 2.0.1 and `duckdb -no-agent -help` lists `-format` and `-format-file`. The smoke test is anchored on sqlfluff 4.3.0 against 4.6.0 installed.
- Cost: 13,026 B, 165 lines, 5 commits (2026-08-09 to 2026-12-07).
- Benefit: 0 `.sql` Reads in 7 days; 3 `.sql` files across `~/Documents`, `~/admin`, `~/dotfiles` (`fdfind -t f -e sql`), newest 2026-09-22; no incident in notes, memory or `git log`. eds-prise seeds the sqlfluff hooks with no `.sql` file.

### O4. `claude/.claude/skills/ref/`

- Signature 3: all 33 `captured:` dates are 2026-04-25 (17) or 2026-09-20 (16); no `--check` or `--update` evidenced after 2026-09-20; `canouil-extensions.md` pins `quarto-code-window` 1.5.0 while quarto-hebstr-doc vendors 1.5.1. A `PLAN-DEFERRED.md` row of 2026-09-20 (split `sjoberg-gtsummary.md`) is still open.
- Inconsistency: the description says « Invoke ONLY when the user explicitly types `/ref` », but the frontmatter lacks `disable-model-invocation: true`, which 11 of the 17 skills carry, so the 774-byte description is model-visible in every session (twice in dotfiles sessions, as `ref` and `claude:ref`).
- Cost: 12 files, 2,537 lines, 10 commits (8 on 2026-09-20, last two documentation).
- Benefit: 0 invocations in transcripts; no commit message naming `/ref` in any repository; no `.agents` note citing a ref note.

### O5. `CLAUDE.md` « Coding » "No comments in code" and the comment-grep step of `rules/code.md`

- Signature 2: `rules/code.md` justifies keeping the bullet with « a `Write` of a new file loads nothing, which is why `CLAUDE.md` keeps the bare "no comments" and "run the gate" rules »; `unslop-comments-pretool.sh` (`beaa016`, 2026-12-06) now blocks on `Edit|Write` and its message carries the instruction. Routing step 1 of `rules/claude-files.md` (« it moves there, and `CLAUDE.md` keeps nothing ») applies. The "run the gate" half is not covered by the hook.
- Cost: 217 B always loaded, against 2 B of headroom under the 12,288-byte budget.
- Benefit: the hook still blocked 38 distinct paths in 7 days (17 `.py`, 4 `.sh`, others; fixtures not sorted out); any round trip the bullet saves is unmeasurable.

### O6. prek re-run in CI

- Paths: `R-edstr/.github/workflows/prek.yaml`, the « Pre-commit hooks (prek) » step of `quarto-hebstr-doc/.github/workflows/render.yml` and of `skills/.github/workflows/ci.yml`.
- Signature 3: 7 commits only to align the runner with local hooks (hebstr-doc `a8e0704`, `b4fca99`, `eac648c`, `e939afc`, `05a40a7`; R-edstr `9c10e54`; skills `5a86626`), and an open `PLAN-DEFERRED.md` row in hebstr-doc (2026-10-26, stylua 403 on the runner). Signature 2 partial: all three repos have `.git/hooks/pre-commit` installed and their only PRs come from Dependabot (9, 2, 3). Signature 5 partial: no user ruling on the CI gate itself found.
- Benefit: R-edstr 12/12 green, skills 86/86 green, hebstr-doc 4 failures all runner config or a 504. No catch found (`gh run list`, `gh run view --log-failed`).
- Reference: running pre-commit in CI is common practice, its value being for repositories that receive outside PRs.

### O7. Commit machinery

- Paths: hooks `write-journal.sh`, `commit-gate.sh`, `commit-stale.sh`, `git-write-guard.sh`/`.jq`; skill `commit` (`SKILL.md`, `agents/verifier.md`, `scripts/writes.sh`, `scripts/transcripts.sh`); record `DESIGN-COMMIT-GUARD.md`.
- Signature 2 partial: the « unsealed » refusal class protects a live peer's work; the 7 unsealed guard refusals of the window (sessions `6db8b38c`, `9fa4fb79`, `a374046a`, `7df7fd06`, `bdf2b1fa`, `addc3a44`, `6cf1db3f`) all refused the session's own deletions, rename sources or a file an ended session left, none a live peer's, and each ended with the commit handed to the user. An open `PLAN-DEFERRED.md` row (« unsealed » not telling a live peer from an ended one, 2026-09-30) until its closure by the « unsealed » half on 2026-12-13; three refusals and two gate blocks came after the `aa2699b` relaxation of 2026-12-08. Signatures 1, 3, 5: no match (evidence-conditional reopen clauses; 314 bats tests; 14 user approvals recorded).
- Cost: 1,894 code lines, 3,442 test lines (314 `@test`); 83 commits 2026-09-15 to 2026-12-13, 37 `fix` (45%). Per week: 166 verifier passes in 77 sessions (median 2, max 10), median 50.5 s, p90 152.5 s, 3.2 h in total; 337 stamp mints, 245 reseals; 236 agent commits succeeded (about 0.70 pass per commit); 64 commit calls refused (56 by `peer-notice.sh`, 8 by the guard).
- The trigger session (quarto-hebstr-doc `582fd645`, 2026-12-13): 7 passes before this chantier, 484 s of verifier wall for all 8; the one-line memory edit `838bb0f` took about 50 s end to end, its refusal being a block-shape refusal (`git diff --stat &&` in the commit block, against the skill), not a stale verdict.
- Benefit: 114 of 166 passes reported findings (lexical); 12 of 12 sampled named a specific false or stale tracking claim; one changed a commit (`0ea8d2a` gained `git rm -r --cached`). The share of findings the main thread applied is not measured.
- Objective proxy: `closure-check.sh` fired in 22 of the 59 sessions with at least 5 typed prompts, all genuine closure questions; not comparable with the 2026-09-22 baseline (34/79), the pattern having changed.
- Guard refusals on read forms: 44 of 47 history-verb refusals were `git stash list`, `git tag -l` and the like (inventory count; 46 of 47 on the re-measure of 2026-12-13 in `DESIGN-COMMIT-GUARD.md`); `settings.json` `permissions.deny` held `Bash(git stash*)` and `Bash(git tag*)`, which refused the same read forms, until their replacement by the write forms on 2026-12-13.

### O8. `claude/.claude/hooks/ending-gate.sh`

- Signature 3 partial: `PLAN-SESSION-DISCIPLINE.md` measured the offer half at precision 0.299, recall 0.212 (« It fires wrongly seven times out of ten and catches one true offer in five »), with no ruling recorded since.
- Cost: 48 forced continuation turns per week (46 « offer », 2 « close »); 42 lines, 25 tests, 3 commits.
- Benefit: 37 of 48 blocked responses already held « recommand* » or « recommend* » (lexical); in a sample of 8, 3 lacked a recommendation and gained one.

### O9. The 14 project copies of `_meta/profiles/prek.toml`

- Signature 3: `_meta/notes/dev/prek-hook-versions-reco.md`, « Each hook `rev` is a copy of a tool version that nothing syncs »; 45 of 157 hook entries differ from the scaffold's rev, lagging or ahead. Known and « deferred by the user on 2026-12-03 », its remedy being rev alignment, not removal: the drift figures are the only new fact. The same drift reaches the dotfiles scaffold (ruff v0.17.6 vs 0.17.7 installed, pyrefly 1.5.2 vs 1.5.3, panache v3.20.0 vs 3.20.1, sqlfluff 4.5.0 vs 4.6.0), which `rules/python.md` and `rules/quarto.md` prescribe aligning by hand.
- Cost: 95 commits on project `prek.toml`, 33 since 2026-12-01; the scaffold 111 lines, 20 commits. Hooks with no file to act on: eds-epimad (ruff, ruff-format, shellcheck, shfmt), etude-marche (ruff, ruff-format, air-format, jarl-check, check-yaml), skills (shellcheck, shfmt).
- Benefit: formatter passes and lint fixes in `git log`, never a visible catch, a formatter fixing inside the commit it gates; 0 « Failed » project-hook lines in 7 days of transcripts, 9 of 14 repositories having no transcript in the window.

### O10. `rules/r.md` « Analysis project conventions (hebstr stack) »

- Signature 1, weak: « `~/Documents/services/md-N/` is the reference implementation », loaded on every `.R` Read including R packages; md-N has no `CLAUDE.md` or `AGENTS.md`. Mitigation: 13 of 15 `rproject.toml` mention hebstr, so the stack spans projects.
- Cost: 9,139 B of r.md's 20,416; 7 commits on the range; 12 `.R` Reads in 4 sessions in 7 days.
- Benefit: cited by `feedback_gtsummary_stacked_blocks`, `feedback_verify_gt_output_on_render`, `reference_hebstr_theme_bar_facets`, `project_md_n_render_pitfalls`, `reference_pandoc_312_data_uri`.

### O11. `CLAUDE.md` « Communication » "Every file write goes through Edit or Write"

- Signature 1: locked wording (« this conflict, already decided here: follow this bullet and never mention the conflict »). Signature 4: deliberately overrides the harness's auto-mode guidance. Signature 5: no match, « Confirmed by the user 2026-09-07, announcement ban 2026-10-03 », rationale in `DESIGN-INSTRUCTION-ROUTING.md` « The Edit-or-Write rule stays prose … (decided on 2026-09-28) ».
- Cost: 856 B always loaded (7.0% of `CLAUDE.md`). Benefit: no incident counted; the rationale is mechanical (Edit fails loudly where a shell write can half-match).

### O12–O15. Low-use skills and module

- O12 `skills/history/`: decider named (« Approved by the user and implemented on 2026-12-08 »), drift of `filter-repo-rs` watched by `history-tool.bats`; 4 files, 1,085 lines (`rewrite.sh` 701), 1,118 test lines; 5 slash invocations and 1 Skill call, all on the build day 2026-12-08; `.agents/handoff/HANDOFF.md` currently says « Do not run `/history` or its `rewrite.sh` ». Five days old: the use window is too short to judge.
- O13 `bin-update/.local/bin/anki-update`: 115 lines, 265 test lines, in `SUDO_MODULES`, 666 MB install refreshed 2026-12-09; on ju-TP the collection and `prefs21.db` were last modified 2026-06-25; ju-TP2 and AnkiWeb not checked. The module already skips when `anki` is off the PATH.
- O14 `skills/bash-defensive-patterns/`: community skill vendored 2026-02-27, nothing tracking upstream; 597 lines, 4 commits, last 2026-07-23; 0 Skill calls and 0 Reads in 7 days, against 38 calls for its sibling `bats-testing-patterns`; not cited by `rules/shell.md`.
- O15 `skills/typst-reviewer/`: one evidenced run, pro-cv `d4b7e67` on 2026-10-17, its creation day; `DESIGN-TYPST-REVIEW.md` « Open » says the `/audit:walkthrough` consumer path was « never exercised live ». User-invocable only, so no skill-list cost.

### Examined, not candidates

```
facet  mechanism                           why not
A      CLAUDE.md overall                   12,286 B before O5, 99 commits; every edit since daa2729 rewrote a line (87 -> 86)
A      instructions-budget gate            caught install.md at 9,018 > 9,000 chars (2026-12-07); 2 B headroom before O5
A      code.md, claude-files.md, agents.md heavily loaded, catches recorded (refs-lint, PLAN-ORPHANS live-step)
A      memory, install, showboat, secrets  catches or measured content; memory ceiling 170 kept by the user 2026-12-07
A      pdf, prek, skill, python, quarto,   measured traps; path-scoped; quarto's skip-list prose still agrees with
       shell, css, typst, rust, chromium   format-on-edit.sh and prek.toml
B      handoff skill, closure-check.sh     163 + 23 runs/week; closure-check 23/23 genuine; recall a known gap
B      reco-relance.sh                     234 injections/week; effect a known gap (PLAN-SESSION-DISCIPLINE)
B      peer-notice.sh                      141 deny-then-retry/week; one week old, benefit unmeasured
B      inject-rules.sh                     597 injections, 2.78 M chars/week (claude-files.md 1.13 M); 21 commits, 9 fix
B      format-on-edit, prose-lint,         used, low fix share; unslop-comments 5 of 7 blocks on scratchpad files
       unslop-comments, skill-mention,
       inject-project-context, notify,
       instructions-log, write-journal
B      prek bats-tests hook (dotfiles)     median 181 s vs 58 s commit wall when it runs; 10 Failed unclassified
C      bats-testing-patterns, design,      used in the window
       prune, unslop-comments, poc,
       zotero, review-section, slide
C      review-comments, review-edits       last use 2026-10-24 / none since 2026-10-23; low cost
C      diagram                             waiting for a need, accepted by the user (PLAN-DEFERRED 2026-11-29)
C      sys-update, sys-cleanup and the     tools present and used; 95 of 162 updater commits have message "."
       other 16 updaters and installers
D      the 47 markers                      22 review calibration, 2 index lines, 2 Lua, 2 closed evaluations,
                                           4 locks with a named decider and an existing criterion, 15 other
D      R-edstr R-CMD-check, coverage,      1 real catch (R-devel, 2026-10-19); deploys; release.yml caught an
       pkgdown; hebstr-doc render, pages,  empty changelog section (4ce143e)
       release; hebstr-slide; skills
```

### Side findings outside this chantier

- `inject-rules.sh` raised « unexpected EOF » three times in one session of the window (agent B); not investigated.
- The 10 « Failed » runs of the dotfiles `bats-tests` prek hook in the window are unclassified (catch or flake).
- Every model-visible skill of `claude/.claude/skills/` is listed twice in dotfiles sessions (unscoped and `claude:`); its byte cost is unmeasured.

### Rulings (the user, 2026-12-13)

```
id   ruling        scope of the reversal
O1   remove        the hook, its settings.json wiring, its bats suite; executed 2026-12-13, commit
                   "chore(claude): remove the stale consolidate-lock sweeper hook"
O2   lighten       point the section at word-render; name a decider for the three locked routes or drop
                   the lock; regain room under the 9,000-character cap; executed 2026-12-13, lock
                   dropped, commit "docs(claude): point the docx Word check at word-render"
O3   lighten       settle the DuckDB formatter watch item (adopt or set aside), re-anchor the smoke test
                   on the installed sqlfluff, trim what serves nothing; executed 2026-12-13, formatter
                   set aside (exits 0 on invalid SQL, no check mode), commit
                   "docs(sql): set the DuckDB formatter aside, re-anchor on sqlfluff 4.6.0"
O4   remove        deferred 2026-12-13 to a rework; executed 2026-12-31, skill deleted, nothing folded
                   into reco (project_closed_tool_evaluations.md)
O5   lighten       drop the "no comments" half of the CLAUDE.md bullet and the comment-grep step of
                   rules/code.md; keep "run the gate"; the hook carries the rule alone; executed
                   2026-12-13, opencode's AGENTS.md copy dropped too, commit
                   "docs(claude): let the comment hook carry the no-comments rule"
O6   remove        the prek job or step in all three CI (R-edstr, quarto-hebstr-doc, skills); R CMD
                   check, render, pages, release stay; executed 2026-12-13, with hebstr-doc's setup-node
                   and npm ci steps, which only fed prek; commits R-edstr
                   "ci(prek): drop the CI job, the local hook gates alone", R-edstr/.claude
                   "docs(ci): drop the CI prek job from the notes", quarto-hebstr-doc
                   "ci(prek): drop the CI step and the node toolchain it needed", skills
                   "ci(prek): drop the CI step, the local hook gates alone"; pushes and runs the user's
O7   lighten       keep the verifier; revisit the « unsealed » refusal class; let the read forms of the
                   history verbs through, in the guard and in the settings.json deny entries;
                   read-forms half executed 2026-12-13 (stash, tag), commit
                   "chore(claude): let the read forms of git stash and git tag through";
                   « unsealed » half executed 2026-12-13, commit
                   "chore(claude): delete an ended session's write journal at SessionEnd"
O8   lighten       drop the « offer » half of ending-gate.sh, keep the « close » half; executed 2026-12-13,
                   commit "chore(claude): drop the offer family of the ending gate"
O9   keep          the 2026-12-03 deferral of rev alignment stands
O10  keep
O11  keep
O12  keep
O13  keep          the user still uses Anki
O14  remove        executed 2026-12-29 after the chantier the keep row left open: 20 scripts (5 tasks,
                   63 probes, with and without the skill, Sonnet) all passed every probe either way,
                   so the skill adds no measured correctness; 0 Skill calls in all transcripts; the
                   only difference is style (more `local`, `readonly`, 4-space indent against the
                   `shfmt -i 2` gate); untested: hardening an existing script, other models
O15  keep
```

O7 against the outcome of `PLAN-SESSION-DISCIPLINE.md`, weighed 2026-12-13: both halves leave the verifier, the gate's blocking logic and the closure order untouched, and the « unsealed » half removes a refusal that handed the commit to the user, so neither adds a relance that plan set out to remove.

## A next pass runs from this plan, and a skill waits for a second pass (decided 2026-12-13)

Approved by the user on 2026-12-13 through `/design`, three decisions: no skill now, no separate design note, this section.

**Why no skill.** The precedent is `prune`, routed to a skill after thirty-six passes and a measurement that the rule alone cut nothing (`PLAN-PRUNE-OBSERVATIONS.md`, header); this method has run once. The only generic count is one line of shell (`git log --oneline -- <paths> | wc -l`); a catch count reads each mechanism's own refusal text, which is why the step 2 scan scripts were written per facet and kept only in the scratchpad. A user-invocable skill would add the `/overkill` completion and nothing else: the user triggers a pass either way.

**Promotion condition.** Reopen `/design` on a skill when a second pass, run from this plan, has to rewrite the same scan scripts.

**Rejected.** A separate `DESIGN-OVERKILL-PASS.md` holding the method without the figures: the figures above are the baseline a next pass remeasures against (O7 verifier passes, O8 forced turns), so the split leaves two files to keep in step. A skill, with or without scripts: frozen on one pass, and itself a carrier of signature item 3.

**What binds the next pass.**

- The sections « The signature to screen for », « Measures », « Candidate record » and « Rulings » are a constraint that still binds future work, which the « Content » criterion of `rules/claude-files.md` keeps: a prune of this plan leaves them. The inventory figures are dated measurements, kept as the baseline.
- No quota: a facet may return no candidate. A mechanism ruled here returns only on a new fact, cited in its record; agents return no verdict.
- The split of step 2 is redrawn from a fresh « Scope » table, the 2026-12-13 facets being tied to that day's layout. The marker command counts this plan's own quotations: filter it out.
- One conversation per reversal by default; several share one on the user's agreement, as O6 and O3 did (session `925f535d`, 2026-12-13). Each goes through the `handoff` buffer, one prompt at a time, and the rulings table records what is executed.
- Transcripts are kept 7 days (`cleanupPeriodDays`), so cadence does not widen the benefit evidence: a pass monthly or yearly sees the same week.

**Open.** Whether to lengthen transcript retention for a pass, which touches the confidentiality chantier (`PLAN-PRIVACY.md`): not decided here.
