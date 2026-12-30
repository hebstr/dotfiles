# DESIGN-HANDOFF.md

Design note for the `handoff` skill, approved by the user on 2026-11-08.
It sits beside `.agents/plan/PLAN-SESSION-DISCIPLINE.md`, whose axis 3, success criteria and framing assumptions are its premises, and it is the only holder of the measurements of 2026-11-08: they were taken for the brief that opened this design, `.claude/HANDOFF.md`, which is a buffer overwritten whole.
Scope: the dotfiles `claude` package (the hooks, the skills, `CLAUDE.md`, `rules/`) and `~/Documents/packages/skills`.

## The closure is certified before the commit blocks, by one skill named `handoff`

**Decision**, nine parts approved together.

1. One skill, `handoff`, in the dotfiles `claude` package, invocable by the model and by `/handoff`, called by section 0.2 of the `commit` skill when that section concludes that nothing remains to pursue, and executed before section 0.4.
   Branch 1 is its empty outcome, the way `commit` with nothing to commit is one.
   `close` is abandoned.
2. The reread's scope is the write journal's tail, the entries of `claude-code-writes-<session>.log` whose timestamp exceeds the stamp, deduplicated, with no filter but the temporary directories.
   It is not the output of `commit-stale.sh`.
3. The reread is a pass of the existing verifier (`skills/commit/agents/verifier.md`) in a fresh context, launched as step 0.1.2 launches it, with `WRITES` holding that tail alone.
   It is not a reread by the thread that wrote the files.
4. One pass only.
   The writes its findings produce are resealed by `writes.sh --restamp <path>...` and named to the user, never reread a third time.
5. The branch is decided and the brief written **before** the reread, which covers the brief.
6. Branch 2 holds when the next step is gated on a `/name` only the user can type, or belongs to another working directory, or needs a context this conversation has burned.
   Otherwise branch 1, an unfinished workstream whose plan carries the next step included.
7. The brief's content contract is the seven points of section 3 of the skill, which carries it.
   `rules/claude-files.md`, section "The handoff buffer", keeps the buffer's lifecycle.
8. `ending-gate.sh` gains no clause.
9. `closure-check.sh` stays and is reduced to a router, its procedure moving into the skill.

**Why one skill rather than a step of `commit` or two skills.**
The branch decision is the valuable half and needs both branches' criteria side by side; splitting them puts the choice back in the caller, which is where it is lost today.
The precedent is cited by name: of the procedure skills of this package (`commit`, `design`, `poc`, `prune`, `review-comments`, `review-edits`, `review-section`, `typst-reviewer`), `commit/SKILL.md` is the only one the model may invoke, every other carrying `disable-model-invocation: true` or a "user-invocable ONLY" description, and its own `description` already carries "Also use to close a session".
A model-invoked closure skill is therefore the house form rather than an invention.
The reference skills of the same directory (`ref`, `zotero`, `bats-testing-patterns`) are loadable by the model and are not procedures, so they are no precedent either way.
Folding the procedure into `commit` instead would load the brief contract at every one of a session's median 8 commits and would leave the 12 sessions in 105 that commit nothing with no entry point, where the user wants an explicit `/handoff`.

## Placing the skill before section 0.4 resolves the order of axis 3 without demoting the commit

Axis 3 of `PLAN-SESSION-DISCIPLINE.md` declares the order "tracking recorded and up to date, then a recommendation on what comes next or the explicit indication to close, then the commit proposal, which marks the closure".
The suggestion put the handoff after the commit, which would have made every reread finding a second corrective commit and taken the closure marker away from the commit.
Running `handoff` between section 0.2 and section 0.4 keeps both: the commit still marks the closure and still records the work, the certification precedes it, and a finding's fix rides in the same commit through the reseal that step 0.1.4 already prescribes.
The order gains a fourth element rather than reversing two.

A finding whose fix touches code rather than tracking is not the skill's to apply, by the rule of step 0.1.3; it goes to the user.

## The delta to reread is the journal's tail, because `commit-stale.sh` cannot see 117 of 150 post-pass paths

The suggestion named `commit-stale.sh` as the source of the delta.
Measured on 2026-11-08 over the transcripts of `~/.claude/projects`, that list misses most of the hole the skill exists to close.

```
| Measure (2026-11-08)                                          | Value          |
|---|---|
| Sessions carrying at least one `writes.sh` call               | 94             |
| Verifier passes per session: median / max                     | 2 / 11         |
| Files written after the last pass: median / mean / max        | 1 / 1.6 / 8    |
| Sessions with at least one post-pass write                    | 73/94          |
| with more than one / more than three / more than five         | 41 / 9 / 2     |
| Post-pass paths in all                                        | 150            |
| of which invisible to `excluded()` of `commit-stale.sh`       | 117            |
| that 117 split: ignored `.claude/` paths / the memory store    | 105 / 12       |
| Visible: outside any `.claude/` / unignored `.claude/`        | 24 / 9         |
```

Both defects of 2026-11-08 lived on paths that list cannot print: an ignored `.claude/` note, and the brief itself.

Replay: count, per transcript and outside sidechains, the Bash calls whose command holds `writes.sh` without `--restamp`, then the distinct `file_path` of the `Edit` and `Write` calls that follow the last of them.

**The restamp window**, a hole the audit of 2026-11-08 found.
The stamp value is the tail's only input, and `writes.sh --restamp <path>...` writes a fresh `date +%s%N` there while carrying every other seal over unchanged.
Every write made between the verifier's pass and that reseal, and named by no applied finding, therefore falls behind the stamp and leaves the tail, while the gate, which reads the seals, is unaffected.
The window is usually the fix edits of step 0.1.3 alone, and the second pass step 0.1.4 prescribes over it is triggered off `commit-stale.sh`, so both mechanisms miss the paths that list filters.
L1 and L2 both returned `valid`.
Section 1 of the skill instructs adding that window to the scope; the mechanical form, a restamp marker distinct from the verifier stamp with the tail keyed on the latter, touches `writes.sh` and is left to the user.

## The reread is a verifier pass, and the brief is one of its inputs

**A fresh context, not a self-reread.** The suggestion had the skill reread the delta itself.
"What reading the repository establishes" in `PLAN-SESSION-DISCIPLINE.md` rules that out: verifying inside the build conversation is the self-critique that both that note and `CLAUDE.md` declare bound to fail, and the verifier exists for that reason.

**The brief precedes the pass.** Of the two defects of 2026-11-08, one was two wrong counts in the brief, written after everything else.
A reread placed before the branch cannot see them, which inverts the order the suggestion proposed.

**Exactly one pass runs.** Applying a finding is itself a write, so an unbounded rule would regress.

## Branch 2 is the next step this conversation cannot take

The criterion is stated so it is not re-litigated per session: the three reasons of part 6 of the decision above, numbered 1 to 3 in that order and carried by section 2 of the skill.

**Reason 3 and the review `commit` section 0.3 proposes.** The audit of 2026-11-08 found reason 3 silent on this review, which is proposed after the branch is decided, so that a session could conclude branch 1 and learn of it one step later.
The ordering was left as it is: the branch question is whether a brief carries more than the bare `/name`, which this conversation can answer without 0.3's `numstat`, and restating that threshold in the skill would drift against its owner.
Cross-model split: L2 `valid` on the ordering, L1 `invalid` on the ground that 0.3's command is self-contained while conceding the wording admits the reading.
The remedy, the same either way, is the paragraph of section 2 of the skill that makes such a review reason 3 when the fresh conversation needs what a command cannot carry; the counter-example was that audit's own brief, which routed to `/audit:walkthrough` and carried four external inputs and four interdictions.

Evidence, the four non-empty buffers on disk on 2026-11-08, which the three reasons cover exactly: `eds-prise/.claude/HANDOFF-SNDS.md` opens on `/design` and `HANDOFF-UNSLOP.md` on `/poc`, reason 1; `claude-code-litrev/.claude/PROMPT.md` states its own reason 2, its destination being a `DEFERRED.md` that a dotfiles session does not write; `eds-prise/.claude/HANDOFF.md`, a site-by-site classification of 121 citations, is reason 3.
The rate the branch criterion has to explain is 46 of 105 sessions writing a buffer against 93 of 105 committing, so both branches live inside committing sessions and "did we commit" cannot be the criterion.

## What a brief must carry

The seven points of section 3 of the skill were derived from `eds-prise/.claude/HANDOFF-COMMENTS.md` of 2026-11-08, the only worked example, which satisfied all seven.
It was good because the writing session held the whole context, which is what the contract replaces.
That buffer was consumed the same day, measured at 0 bytes while this design ran, so no session can reread the example.

The contract lives in the skill because the skill is the only writer of a brief.

## The trigger is section 0.2 of `commit`, not a git event and not a phrase

**A git event cannot carry it.** Measured on 2026-11-08 over 105 transcripts: 93 sessions commit, median 8 commits, maximum 63; 99 % of sessions continue with a user turn after the first commit and 73 % with more than two; 62 % still carry a user turn after the **last** commit, 28 % more than one, 20 % more than two.
A hook has no lookahead, so a trigger on a commit's passage fires at the first of a median eight, and even an oracle firing on the last would be wrong 62 % of the time.

**A phrase cannot carry it either**, and that is the user's own complaint: the locution is a manual step they want gone.
Two false positives of `closure-check.sh` were observed on 2026-11-08, on two consecutive messages that were *about* the locution rather than posing it.

**Section 0.2 is the only point where the end of the session is known**, since it already demands, at every invocation, either a recommendation on what comes next or an explicit statement that nothing remains.
That statement is the branch decision.
Its lever is an instruction, the weakest by the ruling of `RECO-ANTI-SYCOPHANCY.md`, with one difference that is measured here: an instruction in the body of a skill the model is executing holds, 94 of 105 transcripts carrying at least one `writes.sh` call at a median of 2 passes, where the rules of `CLAUDE.md` that this chantier replaced held at 31 % contestation.

**Cost of making 0.2 the single decider.** `commit` is invoked mid-session, so 0.2 rules on "is the session over" about eight times a session and must route only on the "nothing remains" branch.
A wrong "closable" costs one reread of one to eight files and a brief nobody consumes, both visible.
A missing conclusion fires nothing, and the fallback is the user's question through `closure-check.sh`.

## `ending-gate.sh` gains nothing, and `closure-check.sh` becomes a router

The symmetric clause considered was a refusal of a response that asserts the session closable without `handoff` having been invoked.
Its deterministic half is a per-session marker under `$XDG_RUNTIME_DIR`, as `commit-gate.sh` and `write-journal.sh` already keep one.
Its other half, recognising that a response asserts closability, is a list of natural-language wordings over the model's own output, which is the family measured on 2026-09-29: precision 0.299 and recall 0.212 for "offer", precision 0.867 and recall 0.063 for "close".
A list in that family buys too little to pay for a gate, and `feedback_no_literal_matching_on_natural_language.md` rules against it.
The route that would be deterministic, firing when commit blocks are delivered with no handoff marker, is refuted by the same lookahead measurement: it would demand a handoff at the first of a median eight commits.

`closure-check.sh` stays, for the 90 % of sessions where the user still asks and as the net under the instruction lever.
Its injected reminder carried the whole procedure, which duplicated the skill once the skill existed, and is now a routing line sending the model to `handoff`.
That also makes the two false positives cheap: firing on a message about the locution then costs a reread, not a wrong answer.
Narrowing its regex further is not attempted: distinguishing a message about the locution from one posing it is the same natural-language problem as above.

## Rejected approaches

- **No new skill, `commit` 0.1.4 extended into an unconditional closing pass.** The brief contract would load at every mid-session commit, a median of eight a session, and the 12 sessions in 105 that commit nothing would lose any entry point, where the user asks for an explicit `/handoff`.
- **Two skills, `close` routing to `handoff`.** The branch criterion would live in two files and the decision would return to the caller, which is where it is lost today.
- **Doing nothing, keeping the locution and the hook.** The user stays the mechanism, and the 117 post-pass paths of 150 that no list prints stay unread by anything.
  The ritual's productivity makes the hole real: 194 relances over 95 sessions on 2026-11-08, 117 of them followed by a tracking edit, and 74 of the 95 sessions with at least one relance that produced one.
- **A `Stop` hook as the trigger, instead of section 0.2.** Refuted by the 62 % of sessions carrying a user turn after their last commit, and by the precision of the only detector a hook could use.
- **`commit-stale.sh` as the source of the reread's scope.** It filters 117 of the 150 post-pass paths, including both carriers of the defects of 2026-11-08.
- **A self-reread by the thread that wrote the files.** The chantier's own finding on axis 1, and the reason the verifier runs in a subagent.
- **A mechanism for the writes made before a `/clear`.** A post-`/clear` context cannot enumerate what the earlier one wrote (audit of 2026-11-08), so section 1 of the skill names the residual instead.

## Measurements this note now holds

The figures of 2026-11-08 lived only in `.claude/HANDOFF.md`, a buffer overwritten whole, so they are recorded here.
They are **not comparable to the measured baseline** of 2026-09-22 in `PLAN-SESSION-DISCIPLINE.md` (34/79 sessions with a closure relance, 40 relances): different patterns, a different window, and no filter on session length.

```
| Measure (2026-11-08, 105 transcripts)                          | Value        |
|---|---|
| Sessions carrying a message matching the closing locution      | 95 (90 %)    |
| Closure relances in all                                        | 194          |
| of which followed by an edit to a tracking file                | 117 (60 %)   |
| Sessions with at least one relance that produced one           | 74/95 (78 %) |
| Sessions writing a `PROMPT*.md` or `HANDOFF*.md`               | 46 (44 %)    |
| Project `.claude/` directories holding a buffer                | 11           |
| Sessions with at least one commit                              | 93           |
| Commits per session: median / max                              | 8 / 63       |
| Sessions continuing after the first commit                     | 99 %         |
| with more than two further user turns                          | 73 %         |
| Sessions with a user turn after the last commit                | 62 %         |
| with more than one / more than two                             | 28 % / 20 %  |
```

The locution figure is the prevalence of the pattern under a reduced copy of the hook's own regex, replayed on the transcripts that regex was fitted on, so it does not measure the recall of `closure-check.sh`, which needs a ground truth built independently of it.
"Followed by" is not "caused by" in the 60 %; the two defects of 2026-11-08 are what give that figure its mechanism.

## Open

- **The recall of `closure-check.sh`** stays unmeasured: step 4 of `PLAN-SESSION-DISCIPLINE.md`, which owed it, was closed on 2026-12-06.
- **Whether section 0.2 concludes at the right moment** is the weakest assumption and is untested: the step 4 remeasure that was to judge it was abandoned.
- **The `description` stays closure-shaped**, and deliberately since 2026-11-08: its clauses all name the end of a session, while branch-2 reasons 2 and 3 are not closure-shaped, so the audit asked for a session-boundary trigger clause.
  Declined under "Test the premise before building": the `CLAUDE.md` bullet on prompts, which the same audit made name the skill as the only writer, is always loaded and already sends the model to invoke it at a context limit or from another working directory, so the clause would duplicate an always-on mechanism. L1 agreed.
  The residual is a deliberate handover request that is neither of those triggers, "what do I need to resume this in a fresh conversation"; reopen on one that fired nothing.
- **The `handoff` name** is the user's, after Matt Pocock's; nothing in `~/Documents/packages/skills` or this package held that name before 2026-11-08.

## The journal's tail is a tested script, 2026-11-08

**Decision: the computation lives in `claude/.claude/skills/handoff/scripts/tail.sh` with `_meta/tests/claude/handoff-tail.bats`, and section 1 of the skill calls it.**
What governs is the approved decision "The shell of the `commit` skill moves into tested scripts" of `DESIGN-COMMIT-GUARD.md`, whose motive applies verbatim: the text of a `SKILL.md` is seen neither by shellcheck, nor by bats, nor by the review criterion of section 0.3 of `commit`.
The block the skill first inlined answered, in the session of 2026-11-08, a bare `No such file or directory` with no path on stdout, indistinguishable from an empty scope, which section 4 of the skill reads as "the pass already covered everything".
Drift measured on the twin block, that of step 0.1.1 of `commit`: 28 of 31 launches conformed, three paraphrased, one losing the union.

**An absent journal exits 0 and an unreadable one exits 1**, a split the audit of 2026-11-08 made: `write-journal.sh` creates the log only at its first append, so a session that wrote nothing is the ordinary standalone shape through `closure-check.sh`, and `writes.sh` already read that state as no journaled path.
The stamp takes the same split, an unreadable one having been taken for a missing one, which made the whole journal the scope at exit 0.
Rejected at the same pass: that the exit codes are unobservable because the tool merges the streams, refuted by the measurement section 1 of the skill records.

A parent-directory discriminator was considered, to tell "this session wrote nothing" from "the runtime location is wrong", and rejected: all three scripts resolve `${XDG_RUNTIME_DIR:-/tmp}`, and that fallback always exists, so the test is inert in every drift case.
What remains is a residual section 1 of the skill states rather than a guard: an absent journal never proves nothing was written.
The strict form would be a positive marker, the hook touching the journal at session start, which changes `write-journal.sh` and is left to the user.

Not folded into `writes.sh` as a flag: the rule is not the gate's (section 1 declines `commit-stale.sh` and its `excluded()`), it has one caller, and `writes.sh` then sat in the frozen path list of the step 4 preflight.

**Two WHYs of the loop.** Tab is an IFS whitespace character, so a journal line opening on a tab collapses to a single field: `IFS=$'\t' read -r ts path` yields the path in `ts` and an empty `path`, which the loop therefore counts as malformed rather than skipping.
`read` returns non-zero on a final line carrying no newline, so the loop body never runs for it and the residual test after the loop is what counts it; at EOF after a terminated line `read` clears both variables, so a normal pass counts nothing (measured 2026-11-08).
Cross-model split on the finding about that final line, raised by the audit of 2026-11-08: L1 `invalid` on the ground that no producer exists, `write-journal.sh` appending one terminated line per `printf`, L2 `valid` on the mechanism. Accepted on the direction of the degradation rather than on its frequency, the fix being two lines and one test.

## Three contract decisions of the audit, 2026-11-08

**The temporary filter** names `$TMPDIR` and `/tmp` and strips a trailing slash; the two shapes section 1 of the skill leaves uncovered stay so by the stop rule of `feedback_review_severity_heuristic_code`.

**A brief names no sha the commit about to run can rewrite.** The brief is composed before the blocks of `commit` section 0.4 and nothing re-checks it after, so point 2 of section 3 of the skill bounds what may be claimed rather than adding a step that does not exist.
The brief that opened this audit carried both shapes, a claim the next commit falsifies and a HEAD sha, and the rebase of the same evening proved the second.

**An unconsumed brief the user declines to overwrite goes to a topic-suffixed buffer**, the form `eds-prise` and `R-hebstr` already carry rather than a new one; the line of `rules/claude-files.md` it contradicts is filed in `PLAN-DEFERRED.md`.

## Contract changes of the audit, 2026-12-30

**An empty scope has two shapes in section 4 of the skill.**
After a stamp it means the verifier's pass covered every journaled write; with no stamp it means no pass ran, and it is reported as the residual of section 1, never as coverage.
The reading of 2026-11-08 quoted above ("the pass already covered everything") held only for the first.

**The buffer is the one of the project the next step runs in.**
Under reason 2 that is another repository, since `claude-handoff` reads only the repository it is launched from.

**For a review of the session's own work, the bare-`/name` test outranks reason 1.**
An `/audit:` pass is gated on a `/name` all the same, and the brief is owed only when it carries more than that command.

**The introduction says "no git write command".**
The scope never uses git: `writes.sh` runs `git status` for its own seal and the verifier runs `git log`, and the path list of the former is ignored.
