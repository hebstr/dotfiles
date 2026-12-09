# DESIGN-CADRER.md

Design note for the skill `design` (`claude/.claude/skills/design/SKILL.md`), called `cadrer` until its rename on 2026-09-24; the sections dated 2026-09-24 and earlier predate the rename and name it `cadrer`.

## The skill becomes `design`, rewritten in English

Decision (validated by the user on 2026-09-24, implemented the same day): the skill is renamed `design` and its text is translated into English.

The name's one real cost is that a personal skill replaces the bundled, policy-gated `/design` command ("Make a new Design artifact from a brief", present in Claude Code 2.1.281; precedence per the "Skills" doc page, "Your skill replaces the bundled command"); no transcript shows the user ever typed it.

Rejected names:

- `frame`: a literal translation the user found flat.
- `decide`: describes the outcome, but the skill recommends and the user decides; the user was not convinced.
- `plan`: a built-in command.
- `scope`: overloaded in `CLAUDE.md`.
- `brainstorm`: the best-known community name (obra/superpowers), but it connotes divergent ideation where the skill converges on one recommendation.
- `tradeoffs`, `adr`, `shape`, `approach`, `weigh`: names the method or the record rather than the act, or a vocabulary (Shape Up) less known than design docs.

The opening line "Conduct the conversation in the user's language, whatever the language of this text."
was added rather than translated, no French source having carried it, and the risk it covers was measured on 2026-09-24 over 31 past loads of English skills (`workflow:*`, `audit:*`, `ref`): 27 replies in French, the one English reply in a French conversation being `/workflow:write` on the English `README.md`; word-count language detection, so indicative.
The old name stays wherever it is record, with one class of exception: a replayable check must name the live skill, which is why the skill-discovery check of `_meta/notes/agents/opencode-harness-setup.md` was updated to `design`, `showboat verify` being bound to fail on it otherwise.

Deferred, one pass each: the French skills meant for Claude move to English at their next substantial rewrite rather than in a translation campaign.
No skill is left to move since 2026-11-16.
**A finished pass can still leave French behind, measured on `review-comments` on 2026-10-26**: its translation of 2026-09-29 had kept the register's labels and verdict strings as quoted literals, and the user ruled that day that a skill's own text carries no French at all, whatever a string's role in the artefact. The standard of such a pass is therefore that the skill names its artefact's fields in English and points at the script or at the artefact for the exact strings, the script going on writing the deliverable in the user's language; a tally or a check that greps those strings names where they are read off rather than retyping them translated, which is the defect `feedback_fr_to_en_translation.md` already records.
The `.claude/` notes left that deferral on 2026-10-16 for the campaign of the section below.

Decision (validated by the user on 2026-09-24, applied in the fidelity-review conversation of the `commit` translation): the report of `skills/commit/agents/verifier.md` moves to English (`Findings`, `Greps`, `Out of scope`, `No findings.`, "no match", "not applicable"), because its only reader is the main session, which relays it in the user's language, and no hook or script parses its headings.

## The six French `.claude/` notes are finished as a campaign (decided 2026-10-16)

**Decision.** The six notes then carrying French go to English one note per pass, rather than waiting for each one's next substantial rewrite.
That withdraws the opportunistic rule above for the notes and leaves it in force for the skills: a note is read on demand and can go a year without a rewrite, and the prune campaign closed around this debt without moving it, the three French notes it pruned on 2026-10-14 coming out of that pass still French.

All six were done on 2026-10-16: `PLAN-PYREFLY.md` (deleted since), `RECO-ANTI-SYCOPHANCY.md`, `RECO-SESSION-DISCIPLINE.md`, `PLAN-TRIAGE-MEMORY.md`, `PLAN-SESSION-DISCIPLINE.md` and `DESIGN-COMMIT-GUARD.md`.
The accented lines left in the five that remain quote French or name a French heading, none being unfinished migration (read 2026-12-08).

Outside the campaign's scope and still open: the French of `_meta/notes/`, and every other project's `.claude/`.
A count of accented lines misses unaccented French, so a pass reads its headings off `rg '^#{2,6} '`, and an accent class takes the uppercase letters too.

`skills/commit/agents/verifier.md` names "Points ouverts" among the live-passage headings its section 5 matches, and that French string stays for good, "Open points" sitting beside it rather than replacing it: section 5 matches the notes of whatever repository the verifier runs on, and `md-nesrine` and `eds-prise` still head sections that way (checked 2026-12-08).
A heading list inside a mechanism is scoped to every repository the mechanism runs on, never to the corpus a campaign is migrating.

A pass translates and never prunes: the reserve of `rules/claude-files.md` § Content is carried over in English rather than cut, and the standard is the migration case of `feedback_fr_to_en_translation`, fidelity to each rule line by line.

## `depouiller` becomes `review-comments`, translated in the same pass (2026-09-29)

Name: four candidates were put up, `adjudicate` (recommended), `respond`, `review-comments` and `triage`, and the user picked `review-comments`.
No bundled command collides with any of them: the strings of the 2.1.284 binary carry no `name:"<candidate>"` declaration, the form in which the bundled `/design` declares itself, so the check is bounded to commands declared that way.
`triage` was argued against because the skill's own stage 2 is the triage, so the name would cover one stage out of three.

Left open by the fidelity review of 2026-09-29, checked and deliberately not flagged: `startswith("non")` and `("ambigu")` couple the English summary to `locate()`'s French output, a coupling that predates the pass.
`chantier` was weighed the same way and kept, already established in this repo's English notes (`DESIGN-SSH.md`, `DESIGN-WINDOWS.md`, `PLAN-DEFERRED.md`).

## Four targeted corrections to the skill text, nothing else

Decision (validated by the user on 2026-09-24, implemented the same day): the `design` skill keeps its structure and gains four corrections, each aimed at a defect seen in at least two of the three audit batches.
The skill holds their text; the audit below cites them by label.

- **B1:** dead references and a narrow entry search.
- **B2:** an open point a read settles is not an assumption (step 1).
- **B3:** the weakest assumption is tested before the recommendation (step 4).
- **B4:** validation.

## The audit behind it

Corpus: 25 invocations from 2026-09-18 to 2026-09-23 across four projects (dotfiles, md-nesrine, quarto-hebstr-doc, claude-code-plugins), eleven under the version before `790d114`, read in three batches by sub-agents over transcripts condensed from `~/.claude/projects/`.
The tally matched `<command-name>/cadrer</command-name>` only, which left seven invocations loaded through the `Skill` tool unread; the three batches converged, so the corpus was not extended, and no transcript of that window is left under `~/.claude/projects/` (checked 2026-12-08).

What holds and is left untouched:

- Step 2 carries the most value: it found the `bslib` code-font key for R-edstr's pkgdown fonts, the prior decision in `DESIGN-AGENT-SKILLS.md`, and overturned the model's own sshd recommendation.
- The stop at validation holds: no code before validation under the current version; the two slips (note and code validated together, a detail answer taken as a go) predate it.
- The entry exits apply (Zotero sent to `/workflow:reco`, the hebstr-doc entry check spoken aloud), with one miss: the second Positron framing re-ran a full cadrage on a decision already taken in the conversation.
- No complaint about length or tone; proposals ran 4 000 to 10 000 characters.

Defects the corrections target:

- Recommendations resting on unverified claims, about nine cases in three batches (B3, B2): the Positron filter claimed to clear `git status` and did not, found after the commit; two code-window premises fell during implementation; "qwen3.8" read as Qwen3 8B and copied into a note three times; a partial read of `DESIGN-GPU-REMOTE.md` recommended a voie that note already rejected.
  The one fragile hypothesis tested before deciding, the Zotero local API port, held.
- The blocking-ambiguity rule never fires (B2): "aucun ne bloque" almost every time, `zotero-update` labelled a point blocking and proposed anyway, the sshd framing wrote "dis-le et la conclusion change" without asking.
- Dead references and a narrow entry search (B1), checked directly: the dotfiles have no `PLAN.md`, only `PLAN-*.md`; no project among the four has the project section the skill pointed at for code references; decisions also live in `PLAN-*.md`, `RECO-*.md`, `DEFERRED.md` and `_meta/notes/*-reco.md`.
- Thin validation on long bundled proposals (B4): one "ok" covered three decisions of the session-discipline step 3, one of them a convention reversal; a post-validation "ok" was a go in two sessions and not in a third, which left the user asking where the framing stood.
- Unbounded probes in step 2 (B3): useful when read-only or in the scratchpad, harmful once, when a probe started and killed processes on ju-TP2 and a `pkill` ended its own session.

## Rejected ways

- **Do nothing.** The core holds and `CLAUDE.md` already requires running the verification a recommendation depends on, yet the unverified-claim defect cost a reverted commit and a note wrong in three places under that same global rule.
- **A mechanical check by hook.** A hook cannot tell that a reply belongs to a framing without reading the transcript, whose format is undocumented, the reason `SubagentStop` was rejected in `DESIGN-COMMIT-GUARD.md` § "Verifier and stamp"; the targeted defects are judgements, not patterns.
- **Rewriting or condensing the skill.** No complaint about length, and the step that works best is the most detailed one.
- **Tightening the exits.** Off-core uses (feasibility, audit method, memory cleanup) went well, and the pkgdown framing that a "bug à corriger" exit would drop is the one that found the fix.

## Open

- Whether a placement next to the need changes behaviour where the equivalent global rule did not.
  If later framings still recommend on untested claims, the lever becomes the `commit` verifier, which already corrects notes after the fact.
- "Do nothing" is dismissed in one line, without its cost and without the prohibition: the skill's text is clear, so the drift is execution rather than wording.
