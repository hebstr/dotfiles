# DESIGN-REVIEW-PROSE.md

Design note for `review-edits`, the pass that carries a reviewer's direct text edits on a rendered `.docx` back into the authored `.qmd`, decided 2026-10-23.
The skill was called `review-prose`, and `review-section` was called `relire`, until the rename of 2026-12-09 (ruled by the user): `review-prose` read as proofreading the prose, which is what the other skill does. This file keeps its name.
The skill is at `claude/.claude/skills/review-edits/SKILL.md`, written 2026-10-23 from this note, which holds the decisions and the measurements behind them.
Every measurement below was taken on 2026-10-23 with pandoc 3.10 against `~/Documents/des/eds/eds-prise/docs/review/2026-09-29_prise_review-manuscrit.docx` (4.9 MB), the artifact of the manual pass the method comes from.

## The pass is a skill with no script and no register, because its output is the edited source

`review-edits` lives in `claude/.claude/skills/review-edits/`, reached at `~/.claude/skills/review-edits`, carries `disable-model-invocation: true` and opens on a `/review-edits <docx>` the user types.
It is the sibling of `review-comments` and inverts that skill's invariant, stated there as "The authored source is not edited during the pass": here the edited source is the whole deliverable.
This skill names its sibling, which does not name it back, and the two stay separate, comments belonging to `review-comments` and text edits to this pass.

The register question is settled by what the record already holds rather than by symmetry with `review-comments`.
The `Relecture externe` row of the `eds-prise` plan, kept as `e7818c0:archive/2026-11-10_plan-avant-condensation.md` of eds-prise's notes bundle (read per its `AGENTS.md`, section « Notes »), carried the entire 2026-10-23 pass: the eleven edits, their content, the method, the route rejected below, both residue classes and the unresolved `comptent` arbitrage.
A register file would have held a copy of that, next to a diff git already holds.
`review-comments` needs one because its output is a set of replies owed to a human, with numbering that must stay stable across passes; an applied edit owes nothing to anyone and is readable in `git diff`.

No register means no file to create, which removes the only job a script had.
What is left is three shell commands and a grouping judgement, so the skill ships as prose, on the model of `review-section/SKILL.md`, whose `Step 2: the edits` already states the three rules this pass needs: one point per response validated before the next, the region re-read from disk before each `Edit`, and one intention sentence with no prose diff, the permission dialog showing the diff.

Placement is the third application of the criterion of `DESIGN-AGENT-SKILLS.md` § "Where a skill the user writes goes is decided by its coupling to this machine".
The route itself is distributable, being pandoc plus `rg`, but the pass cites `rules/docx.md`, defers comments to `review-comments`, follows `review-section`'s pacing and closes by writing into this user's tracking files, so its load-bearing steps read this machine.

## Two conversions of the one reviewed file are the whole input

```
pandoc --track-changes=reject -t markdown --wrap=none <docx> -o rej.md
pandoc --track-changes=accept -t markdown --wrap=none <docx> -o acc.md
diff rej.md acc.md
```

On the artifact: 729 lines each, 8 changed lines, zero added and zero removed.
Zero noise, and the zero added and zero removed is what makes line-pair alignment safe, since an inserted paragraph would break the pairing while still showing up as an added line.
No render is needed, nothing has to be sorted, and the scratchpad holds both conversions.

## The diff gives edit sites, the pass gives reviewer intents

`git diff --no-index --word-diff=plain --unified=0 rej.md acc.md` returns 16 word-level sites inside those 8 paragraphs, which the manual pass grouped into the 11 edits it reported.
The eleven is a judgement, not a count any tool produces: the four verbs that one paragraph moves to the past are one reviewer intent.
The unit is therefore the intent, one `Edit` per intent in document order, split into two calls only when two sites in one paragraph are two intents.

## The anchor is an `rg -F` search, and `skeleton.py`'s `locate()` is not reused

The rendered string cannot be the anchor: a citation key comes out as a superscripted number, `^1.^` in both conversions where the source carries `@lucas2022`, and an inline R expression renders as its value.
The anchor is a distinctive substring of the rejected paragraph chosen outside those spans, searched with `rg -F -n`, which returns the hit count and the line in one call.

`review-comments/scripts/skeleton.py` carries a locator behind `--source`, its `locate()` function, and it is not reused.
It returns a French found/ambiguous/not-found string and no line number, where `rg -F -n` returns both; and the part that actually needs judgement, picking a span that survives the render, is beyond either of them.

## The opening count names what the route cannot see

The pass opens by counting the tracked runs and the distinct authors off `word/document.xml` and reporting them, so the user sees the route's blind spots before the first edit.
On the artifact: 19 `w:ins`, 13 `w:del`, 14 `w:rPrChange`, and 46 `w:author` attributes all reading the one reviewer's name, all dated 2026-09-14.

The 14 formatting-only revisions produced zero diff lines, so the route is blind to `w:rPrChange` by construction rather than by omission.
An untracked overwrite is invisible for the same structural reason: accept and reject agree on text no revision mark covers.
Both facts are stated at the opening rather than left to imply completeness.

## A caption edit lands in chunk YAML, not in prose

One of the eleven edits was the table caption `définition` to `définitions` on `Table 6.`, and it does reach the diff, as a row of the pipe table.
Its target in the source is a chunk option, `#| tbl-cap:`, so the pass searches chunk YAML as well as prose; `#| fig-cap:` takes the same treatment.

## Two residue classes are surfaced, never fixed silently

Handling these is what made the manual pass worth more than a mechanical application, and both occurred on the artifact.

- **A reviewer edit that is itself wrong** is applied in its corrected form, with the reviewer's intent kept and the correction stated to the user. The reviewer's `ne peut pas s'expliquée seulement` was applied as `s'expliquer`, keeping the restriction they added.
- **A reviewer edit left half done** is applied exactly as left and flagged as the user's arbitrage, never harmonised. Four verbs of one paragraph moved to the past while `comptent` stayed in the present.

Both go into the project's tracking files at closing, the second one as an open arbitrage rather than a closed point.

## Rejected, with what disqualified each

- **Diffing the reviewed docx against a later render of the same document**, the route the 2026-10-23 session actually took (against `docs/csi/2026-10-03_prise_csi.docx`): it converges on the same eleven edits and imports every edit the user made between the two renders as noise, a reformatted bibliography, renumbered tables, bumped Streamlit and Python versions and a rewritten calendar section, all sorted by hand. Kept only as a documented fallback for a manuscript whose reviewer never turned track changes on, a case the artifact does not exercise.
- **An inventory script** emitting the paragraph pairs and a per-edit anchor status: it mechanises `pandoc`, `diff` and `rg -F`, which is the part that was never the problem, and leaves the 16-sites-to-11-intents grouping with the model anyway. It costs a Python file with its pytest suite from the first day, against a corpus of one document.
- **A register file**, on the `review-comments` model: it records what `git diff` and the project's tracking files already record, and the never-delete-never-renumber invariant that justifies it there has no counterpart here.
- **A bullet in `rules/docx.md` with no skill**: the routing test of `rules/claude-files.md` § "Where a new instruction goes" routes a multi-step procedure to a skill, and a `paths:` rule cannot pace a turn-by-turn pass. Leaving nothing to invoke is how the 2026-10-23 session improvised the render-diff route.
- **Merging the pass into `review-comments`**, as a second mode: the two skills disagree on the one invariant that matters, whether the source is edited during the pass.
- **Merging the pass with `review-section` into one skill with a flag per mode** (ruled by the user on 2026-12-09): the two share only their pacing rules and differ in input, checks and closing, and the flag would move the choice from the skill name to the argument. One file per mode, loaded on demand, would have avoided loading both procedures, so load cost is no part of the reason.

## Open

- **Attribution when a docx carries several reviewers.** One author on all 46 attributes here, so any filter would be designed against nothing. The text diff cannot attribute at all; the per-run `w:author` read is the only channel, and no rule is written.
- **The fallback route has never been run as a procedure**, only improvised once with its noise sorted by hand. Its cost is recorded, its steps are not.
- **The weakest assumption is that the reviewer turned track changes on.** It held for all 32 text runs on this artifact. If it fails, the diff is empty and the pass has only the fallback above.
- **Nothing lints or tests a user-level skill**, the accepted cost named in `DESIGN-AGENT-SKILLS.md`. `prose-lint` is the one check that reaches the file.
