# RECO-SESSION-DISCIPLINE.md

`/workflow:reco` report of 2026-09-22, step 1 of `PLAN-SESSION-DISCIPLINE.md` (section "Steps").
Input: the question of that note's section "Sequence chosen", with its measured baseline.

Method: two subagents in parallel, one on the official sources, the other on practitioner practice, Matt Pocock and his circle included.
Every URL cited here was refetched in the main thread and its key quotation found again by `rg -F` in the raw text, or by `gh api` for GitHub.

## My take

Written before any agent result, unedited since.

Written instructions have hit their ceiling here: closure discipline has to go through an executable mechanism. I propose a single closure skill that delegates the tracking check to a subagent in a clean context, then orders recommendation and commit, with a light `Stop` hook that blocks the end of the turn until that skill has run on a session that modified files. For recommendations, I would replace the rule "re-evaluate on every relaunch" with "hold unless named new information", and I would require the verification before a recommendation is first issued. Adversarial reviews would be proposed on explicit criteria only (executable code, risk, size) and no longer by reflex. Finally, `CLAUDE.md` would be pruned to a short core, the rest loaded on demand.

## Tradeoffs

- **A blocking hook against an instruction.** The hook is deterministic but blind to meaning: all it can test is a pattern (a commit proposal in the last message, an edit log). Judging whether the tracking is up to date takes a model, so a subagent, which the hook can only demand.
- **A `Stop` hook on every turn.** It fires at the end of every turn, not only at closure. A hook of type `prompt` or `agent` would cost one model call per turn, and the `agent` type is marked experimental. A `command` hook that fires only on a precise pattern costs nothing.
- **A fresh context against its cost.** A verifier subagent escapes the build conversation's self-approval, but it rereads the files and never sees the session's reasoning. So it has to be handed the list of files touched.
- **A harness that decides against understanding.** Ronacher warns against a harness that decides unilaterally that the work is done: the human becomes a messenger. Here the gate blocks only the commit proposal, never the work, and the commit stays the user's.
- **Pruning against adding after every mistake.** Cherny adds a line to `CLAUDE.md` after every fault; Anthropic, HumanLayer and Pocock prune. The two reconcile only if the pruning is regular, and `CLAUDE.md` here is the product of the first regime without the second.

## What the official documentation says

**Instructions: advisory by construction.**
The memory page: "Claude treats them as context, not enforced configuration", then "target under 200 lines per CLAUDE.md file. Longer files consume more context and reduce adherence" (https://code.claude.com/docs/en/memory).
The same page states that `@path` imports are loaded at launch: splitting into imports "doesn't reduce context". Only `paths:` rules and skills leave the permanent context.
Two contradictory rules: "Claude may pick one arbitrarily".
The best-practices page: "Unlike CLAUDE.md instructions which are advisory, hooks are deterministic", and the diagnosis that describes this very finding: "If Claude keeps doing something you don't want despite having a rule against it, the file is probably too long and the rule is getting lost". The pruning method: "Would removing this cause Claude to make mistakes? If not, cut it" (https://code.claude.com/docs/en/best-practices).

**`Stop` hook** (https://code.claude.com/docs/en/hooks, raw markdown):
- blocking through `decision: "block"` at the root level with a `reason`, or through exit code 2, stderr fed back to Claude;
- the `stop_hook_active` input to avoid the loop, and a ceiling: "Claude Code overrides the hook and ends the turn after 8 consecutive blocks";
- the `last_assistant_message` input, recommended over `transcript_path`, which can lag behind the conversation;
- hooks of `"type": "prompt"` (Haiku by default, answering `ok`/`reason`/`impossible`) and of `"type": "agent"` (a read-only subagent), both accepted on `Stop`, `SubagentStop`, `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, on neither `SessionEnd` nor `SessionStart`: "Agent hooks are experimental";
- `SessionEnd`: "SessionEnd hooks have no decision control". It can neither block nor inject anything, so it is no closure gate.

**Review.** The best-practices page warns: "A reviewer prompted to find gaps will usually report some, even when the work is sound", and asks that only what bears on correctness or the stated requirements be reported. That is the official argument against systematic review.

**Context.** Anthropic, "Effective context engineering for AI agents" (29 September 2025): aim for "the minimal set of information that fully outlines your expected behavior" (https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents).
Chroma, "Context Rot" (July 2025, 18 models): performance becomes "increasingly unreliable as input length grows" (https://www.trychroma.com/research/context-rot).
IFScale (July 2025): at 500 instructions, 68% accuracy at best, with a bias toward the instructions placed early (https://arxiv.org/abs/2507.11538).

**Sycophancy and calibration.** No official documentation covers the stability of recommendations. The literature:
- FlipFlop: after "Are you sure?", a flip rate of about 46% and a 17% accuracy loss on average (https://arxiv.org/abs/2311.08596);
- SycEval: 58.19% sycophancy, of which only 14.66% "regressive", toward the wrong answer (https://arxiv.org/abs/2502.08177). So not every flip is a capitulation: the useful measure is the regressive share;
- "Not All Flips Are Conformity" goes the same way (https://arxiv.org/abs/2606.00820); "Who Flips?" (June 2026) measures flip rates from 17.5% to 97.3% depending on the model and offers no countermeasure (https://arxiv.org/abs/2606.16011);
- verbalized confidence is overestimated, and consistency across samples is worth more (https://arxiv.org/abs/2306.13063);
- a jury of small models beats a single large judge for seven times less cost (https://arxiv.org/abs/2404.18796), but that is a result about evaluating outputs, not about recommending in session.

Reservation: most of these papers test models older than Claude 4, and the transfer is unmeasured.

## What the community recommends

**Consensus: whatever has to happen every time leaves the instruction file.**
Issue anthropics/claude-code#33603, open, 19 comments, describes the same picture: `CLAUDE.md` rules "consistently ignored", with violations worsening from one session to the next despite repeated explicit reminders (https://github.com/anthropics/claude-code/issues/33603).
Merlin Mann's gist puts a figure on the gap for a single user, self-measured: a 253-line file followed 25 to 40% of the time, a blocking hook (exit code 2) around 95% (https://gist.github.com/merlinmann/34708a72be7ed2e3aad013a2bbeb7f83). The sentence he attributes to Simon Willison was not found in Willison's own writing.
Boris Cherny (a thread picked up as a gist) proposes, for long tasks, a background verification agent or "an agent Stop hook" (https://gist.github.com/changtimwu/48a6daaa6d8343174a5b8a2eab60a70d). His "2 to 3 times the quality" is anecdotal.

**(a) Tracking.** In the "ralph" loop, updating the progress file is part of every iteration, and the script rather than the model decides when to stop:
- Pocock: "After completing each task, append to progress.txt" (https://www.aihero.dev/tips-for-ai-coding-with-ralph-wiggum);
- Huntley, who originated the pattern, keeps the loop for new projects: "There's no way in heck would I use Ralph in an existing code base" (https://ghuntley.com/ralph/).

**(b) Recommendations.** No tool enforces stability. The closest mechanism is Compound Engineering's `ce-pov` skill (Kieran Klaassen, `EveryInc/compound-engineering-plugin`, `skills/ce-pov/SKILL.md`, read through `gh api`):
- it forms an independent opinion, freezes it ("Freeze that position") and keeps it out of the initial context of the peers it consults;
- it answers "Blocked" when it lacks context, rather than returning a verdict its evidence does not support.

On the instruction side, `obra/superpowers` (Jesse Vincent) forbids performative agreement in its `receiving-code-review` skill.

**(c) Targeted review.** `ce-code-review` has a script decide the review depth (`skills/ce-code-review/scripts/review-scope.py`): changed lines and path classes, three levels, some classes forced to the full level, and one rule: an adequate change calls for no finding.
Pocock proposes no review: it is a fixed step of his `implement` skill, before the commit.
Dex Horthy (HumanLayer) puts the human review on the research and the plan rather than on the code.

**(d) Closure.** The sources converge on a single user-triggered command, preceded by a verification gate:
- superpowers' `verification-before-completion`: "NO COMPLETION CLAIMS WITHOUT FRESH VERIFICATION EVIDENCE", then `finishing-a-development-branch` and its closed menu of three options;
- Pocock's `handoff` skill (`skills/productivity/handoff/SKILL.md`), `disable-model-invocation: true`, writes into the system temporary directory rather than into the repository, copying nothing other artifacts already carry: "Do not duplicate content already captured in other artifacts (specs, plans, ADRs, issues, commits, diffs). Reference them by path or URL instead."

Nobody relies on the model to decide unilaterally that it is time to close.
Superpowers has one hook only (`session-start`): there, the chaining rests on the skills' text rather than on an executable gate.

**Size of the instruction file.**
- HumanLayer: under 300 lines, their own file under 60. Their estimate, unsourced, is that a model follows 150 to 200 instructions with reasonable consistency, some fifty of them already taken by the system prompt. And: "Never send an LLM to do a linter's job" (https://www.humanlayer.dev/blog/writing-a-good-claude-md).
- Pocock takes up the 150-to-200 figure and titles a section "Stale Documentation Poisons Context". He reduces the root file to the essential and sends the rest to linked files, loaded on demand (https://www.aihero.dev/a-complete-guide-to-agents-md). His repository `CLAUDE.md` is 25 lines (https://github.com/mattpocock/skills). <!-- prose-lint:ignore -->

**Matt Pocock and his circle.**
With him, the discipline rests on a chain of skills (`implement` then `/tdd`, `/code-review`, commit) more than on hooks. His only hook, in `misc/git-guardrails-claude-code`, blocks dangerous git commands at `PreToolUse`.
Around him, on this subject: Huntley (the ralph loop), Horthy (intentional compaction, context held at 40 to 60%), Vincent (superpowers), Klaassen (Compound Engineering, who files the lessons under `docs/solutions/` rather than in the always-loaded file).
The personal links between them (who cites whom) were not verified.

**Divergence.** Ronacher, "The Coming Loop": when the harness decides that the work is done, the human becomes "a messenger" (https://lucumr.pocoo.org/2026/6/23/the-coming-loop/). He does not dispute the effectiveness, he puts a figure on its price.

## Local state measured on 2026-09-22

```
| Item | Measure |
|---|---|
| ~/.claude/CLAUDE.md | 175 lines, 8,899 words (~12k tokens) |
| Memory index injected by inject-project-context.sh | 51,348 bytes, 123 entries |
| rules/*.md (on demand) | 14 files, 22,632 words |
| IMPORTANT / MUST / never / bold occurrences in CLAUDE.md | 54 lines |
| Stop hooks in place | 1 (moves an ouroboros artifact) |
```

The 175 lines come in under the 200 bar, but every line is a paragraph: what counts is the number of instructions (IFScale, HumanLayer), and it is well past a hundred.

## Final recommendation

Consumed: the commit gate and the closure order of the `commit` skill are in place under the framing of `PLAN-SESSION-DISCIPLINE.md` (section "Framing of step 3"), and the pruning went through `RECO-CLAUDE-MD-ARCHITECTURE.md` and then `DESIGN-INSTRUCTION-ROUTING.md`, whose routing test lives in `rules/claude-files.md`.
The two re-measurements it asked for went with step 4 of that plan, closed on 2026-12-06.
What it leaves open:

- Reduce the emphasis of `CLAUDE.md`, which neutralizes itself when it is everywhere: never done, and no other file carries it.

Confidence: high on the executable-over-written principle and on the pruning, where the official documentation, practice and the local finding agree. Medium on the precise shape of the `Stop` gate, designed here and not observed in this form at any practitioner's. Low on (b): no source shows a mechanism that stabilizes a recommendation, and the sycophancy literature covers earlier models.
