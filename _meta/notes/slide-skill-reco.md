# slide skill: where the slide-deck discipline of the eds-prise CSI deck lives, and what it holds

2026-11-20.
Decision asked: how to persist, for future projects, the discipline settled during the first text pass of the CSI deck of `eds-prise`, as a global user-invocable skill named `slide`.
Approved by the user on 2026-11-20, each decision named separately, after `/design`.
Why a note: the decision constrains later sessions, and anyone who missed the conversation would propose the rejected homes and scopes again.

The skill persists the process and never the content of the deck.
The deck (`docs/csi/slide/docs_csi_slide.qmd` of `eds-prise`) and `.claude/DESIGN-DIAPO.md` of that project, section "The deck is a 20-minute maquette, approved 2026-11-20", are the worked example and are cited here only.

## The skill is a user-level, explicitly invoked procedure, `claude/.claude/skills/slide/`

**Decision 1, placement.**
`~/dotfiles/claude/.claude/skills/slide/SKILL.md`, stowed like the other personal skills.
The criterion is `DESIGN-AGENT-SKILLS.md`, section "Where a skill the user writes goes is decided by its coupling to this machine": the load-bearing steps (verification against Zotero PDFs through `pdftotext`, `prose-lint` in the gate) read this machine's stack, so the skill stays out of the `hebstr/skills` marketplace.
Precedents: `typst-review` (the criterion overturned the placement its brief argued for) and `diagram`.
Rejected: a third plugin in `hebstr/skills`, which costs a push, two `claude plugin update` calls and a restart per edit (measured in `DESIGN-TYPST-REVIEW.md`) and would forbid the direct calls to `~/Zotero` and `prose-lint`.

**Decision 2, trigger.**
`disable-model-invocation: true`, invoked as `/slide`, on the precedent of `design` and `diagram`.
Reason: a typed multi-step procedure (step 4 of the routing test in `rules/claude-files.md`), and an automatic trigger on "slide" or "diapo" would also fire on a revealjs CSS edit.
The `description:` carries trigger language only and is quoted when it holds a `: ` (`rules/skill.md`).

## The body holds the stack-independent discipline and no reference file for the stack

**Decision 3, scope.**
Discipline alone.
Rejected: a reference file on revealjs and `hebstr-slide`, because the retouches of the installed theme live in a copy that `quarto add` overwrites and are owed upstream (`HANDOFF-DIAPO.md` of `eds-prise`), so a file written now would describe a moving state.
Rejected: the pitfalls in the body (the retouches, the renamed colour classes, the 638 px budget, the +33 % of `embed-resources`), by the user's instruction: they stay in `DESIGN-DIAPO.md`.

**Decision 4, articulation.**
- `diagram`: the skill reports a visual candidate or "none" per slide and stops. It cannot launch `/diagram`, which the user types in the new conversation of the illustration pass.
- `zotero` and `rules/pdf.md`: point 4 names them, never copies them.
- `prose-lint`: part of the per-slide gate.
- `handoff`: carries the passage to the illustration conversation.
- `quarto:quarto-authoring`: not referenced, `rules/quarto.md` already loads on a `.qmd`.
- The Anthropic `pptx` skill: not referenced, it produces files while `slide` frames content.

**Decision 5, maturity.**
A first version with only what the user ruled, the rest marked open below.
Rejected: waiting for the second text pass and the illustration pass, which would leave the discipline unpersisted for the two passes that most need it.

## What the first version holds

The eight points ruled on 2026-11-20, in this order:

1. Frame before slides: a skeleton of sections, slide count, minutes per slide and words per slide (minutes times the declared speaking rate), validated before any slide is written. The rate is a parameter declared at framing and marked untimed.
2. Structure IMRaD for a research progress talk, then the sections the audience asks for, content aligned on the written report when one exists, otherwise on the source documents. For another kind of talk the skeleton is asked of the user.
3. Per slide: an assertion title, at most 4 bullets of at most 20 words, one figure. The notes enrich the slide (reasoning, figures the slide leaves out, limits, the link to the next slide) and never read it aloud. They use the impersonal first person of the language ("on" in French), never "je".
4. Every figure and claim of a note is checked against the rendered report and against the cited sources, the PDF read through `pdftotext` from Zotero, never against the report's paraphrase alone. A rendered report beats a number hard-coded in the deck.
5. Before writing a slide, re-read the slides already written with their notes.
6. Each slide is reported with a visual candidate or "none" and its reason. Illustrations are a second pass, in a separate conversation.
7. Gate per slide: the build exits 0, the prose lint exits 0, the notes words are counted, the plan is updated.
8. The word ceiling is soft during the text pass, and pruning comes only after the slide content is settled.

## Open, none decided by default

- The speaking rate of 130 words per minute was never timed. The deck defers the timed read to the end of its rewrite.
- The skill carries no procedure for the second text pass, the pruning of the notes or the illustration pass. The sourcing of illustrations has one in `DESIGN-ILLUSTRATIONS.md` of `eds-prise`, written as raw material for a future user-level skill.
- Whether the eight points hold beyond a CSI, a French talk and a deck with a written report behind it. This is the weakest assumption of the decision, untested without a second deck.
- Whether the revealjs limits move into the `quarto-hebstr-slide` repository once the theme retouches are ported upstream, the skill then reading them by absolute path as `diagram` reads `DIAGRAM-OUT.md`.

Revisit trigger: after the second text pass and the illustration pass of the CSI deck, re-read the skill against what happened and retire any point that proved specific to that deck.

## Implemented 2026-11-20

`claude/.claude/skills/slide/SKILL.md` carries the eight points and the speaking-rate parameter, with no deviation from this note.
Nothing lints or tests a user-level skill beyond `prose-lint` and a `yaml.safe_load` of its frontmatter, which the placement criterion names and accepts.
The stow trace is `_meta/notes/stow-slide-skill.md`.
An empty `/slide` run headless from a directory outside any project loaded the skill and asked for the framing.

## Adversarial review, 2026-11-29

`/audit:skill-adversary` on the skill as committed at `3696f37`: 20 trigger prompts and 24 instruction findings.
Applied the same day on the user's approval, all seven accepted points and the two rules listed at the end of this section.
This amends points 1, 3, 4, 6 and 7 above, as the list below says.

Accepted:

1. No stop after a slide (critical). The writing, report and gate steps never wait for the user, so a session may chain the whole deck. The worked example ruled one slide per turn, each validated (`DESIGN-DIAPO.md` of `eds-prise`), and the eight points lost it.
2. Verification covers the notes only (important): the title and bullets the audience reads are unchecked. Closing this extends point 4.
3. No continuation path (important): the validated skeleton, the rate and the visual candidates have no named home, and a bare `/slide` on a started deck asks for the framing again.
4. A report that overstates its source (important): the deck is rewritten to the source and nothing says to tell the user that the report diverges.
5. "Propose a skeleton" is unconditional, then "propose none" for other kinds of talk (minor).
6. "figure" means a graphic in the slide spec and a number in the notes and verification steps (minor).
7. A source in the library with no readable PDF, and a claim that neither report nor source carries, have no verdict (minor).

Rejected:

- The 20 trigger prompts, merged: the skill is explicit-only (pattern 4 of `feedback_review_severity_skill_audits.md`).
- "The build" is undefined: the skill is stack-independent (decision 3), and `rules/quarto.md` carries the render gate for a `.qmd`.
- Fixing a failed build contradicts "carries nothing about the slide stack": that sentence governs what the skill holds, not what a session may fix.
- `rules/pdf.md` prescribes more than `pdftotext`: `inject-rules.sh` injects the whole rule on a Bash command naming `pdftotext`, and `zotero` routes to it with `detect-pdf` first.
- "The project's plan" is unidentified: `CLAUDE.md`, "Plans and tracking", owns it.
- Which words the count and the soft ceiling cover: the framing step defines the budget as words of notes and the pruning step names the notes. The counting command belongs to the stack.
- Inserting an existing figure: "writes no illustration" forbids creating one.
- Which talk is a research progress talk, the audience's sections, the split of the minutes, divider slides: the user names the kind of talk and validates the skeleton before any slide.
- The voice of an English deck, and what to do on a pruning request: both restate open items above, and the pruning step already says what happens.
- A deck file absent or already holding slides: the framing step asks for the file, and the writing step orders a re-read, never a rewrite.
- `prose-lint` failures that predate the slide: `CLAUDE.md` already has every error investigated.
- A stale render of the report: speculative, no clause earned.
- "End of the text pass" and the language of the word "untimed": cosmetic.

Found while adjudicating, outside the skill directory the attackers read:

- Two rules acquired in the second text pass of the CSI deck, absent from the skill until this day: a number spoken in a note is on its slide, and a term is defined at its first use. The first reverses "the figures the slide leaves out" of point 3.
- The `eds-prise` notes record the second text pass and the illustration pass as done, so the revisit trigger above has fired. This review did not discharge it.
