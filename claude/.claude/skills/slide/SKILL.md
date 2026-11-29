---
name: slide
description: >
  User-invocable ONLY via `/slide <talk>`.
  Does not auto-trigger on mentions of "slide", "deck", "presentation", "revealjs", "diapo", "diaporama", or French equivalents ("présentation", "soutenance", "exposé").
  Use when the user starts or continues the text pass of a talk deck: framing its time budget and skeleton, then writing each slide with its speaker notes.
  Not for: a revealjs, CSS or theme edit, the illustration pass of a deck (use `/diagram` for a diagram), pruning the notes of a settled deck, building a `.pptx` file.
disable-model-invocation: true
---

# Writing the text of a talk deck, slide by slide

The argument is the talk, in the user's words: its kind, its length, the documents it draws on.
When the project's plan already holds a validated skeleton, the pass continues from it and from its speaking rate, without framing again.
Otherwise, with no argument, ask for the framing of step 1.
Conduct the conversation in the user's language and write the slides and notes in the deck's language.
The pass writes the slide text and the speaker notes of the deck source and updates the project's plan.
It writes no illustration, never prunes the notes, and carries nothing about the slide stack: a limit of the theme or the renderer belongs to the project's own notes.

## 1. Frame before any slide

Ask for what the user has not given: the kind of talk, the time cap, the documents it rests on (a written report, or source documents alone), the deck's language, the deck source file.
No slide is written before the user has validated the skeleton.
Record the validated skeleton and its speaking rate in the project's plan.
The skeleton states:

- the sections and the slides of each;
- the slide count;
- the minutes of each slide;
- the words of each slide's notes, which is its minutes times the speaking rate.

The speaking rate is a parameter declared here, 130 words per minute by default.
That rate was never timed: say "untimed" each time the budget is reported, and let the user change it.

Structure of the skeleton:

- For a research progress talk, propose the skeleton: IMRaD (introduction, methods, results, conclusion), then the sections the audience asks for.
- For any other kind of talk, ask the user for the skeleton and propose none.
- With a written report behind the talk, the content aligns on the report.
  Without one, it aligns on the source documents.

## 2. Write one slide

Before writing it, re-read every slide already written, each with its notes, to keep terms, numbers, and what each slide announces and the next one delivers consistent across the deck.

A slide holds:

- an assertion title, a sentence that states the claim;
- at most 4 bullets, each at most 20 words;
- at most one figure.

The notes enrich the slide: the reasoning, the limits, the link to the next slide.
They never read the slide aloud.
A number spoken in a note is written on its slide: either it matters and goes on the slide, or it leaves the note.
A term is defined at its first use.
They use the impersonal first person of the deck's language ("on" in French) and never the singular first person or its possessives.

## 3. Verify the slide and its notes

Every number and every claim of the title, the bullets and the notes is checked against two things:

- the rendered report, when one exists: a rendered report beats a number hard-coded in the deck, and a disagreement is fixed in the deck;
- the cited sources, read in their PDF and never through the report's paraphrase alone.

Find each source and its PDF with the `zotero` skill, and read it with `pdftotext` as `rules/pdf.md` prescribes.
A claim that goes beyond its source is rewritten to what the source says.
When the report itself goes beyond its source, tell the user: this pass does not edit the report.
A source absent from the library or without a readable PDF, and a claim that neither the report nor a source carries, are reported as unverified, never passed.

## 4. Report the slide

End each slide with:

- its word count against its budget, the budget marked untimed;
- a visual candidate for the slide, or "none", with the reason.

Record each candidate in the project's plan.

The word ceiling is soft during the text pass: report an overrun and keep the notes that enrich the slide.
The illustration is a second pass in a separate conversation, started by the user: this skill cannot launch `/diagram`, and it routes there by naming the candidates.
At the end of the text pass, the `handoff` skill carries the passage to that conversation.

## 5. Gate each slide

Before reporting the slide done:

- the deck's build exits 0;
- `prose-lint` exits 0 on the deck source;
- the words of the notes are counted by a command, never estimated;
- the project's plan is updated with the slide done.

A failure of any of the four is investigated and fixed before the next slide.
Write one slide per turn: the next one waits for the user's validation of this one.

## 6. Pruning

Pruning the notes to the word ceiling waits until the content of the slides is settled: the notes follow what is presented, and the presentation does not bend to the notes.
During the text pass, propose no pruning.
When the user asks for it, it is a pass of its own, which this skill does not carry.
