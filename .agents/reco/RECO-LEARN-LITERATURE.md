# Literature behind `/learn`: three attributions and four parameters

Citation check of `claude/.claude/skills/learn/`, 2026-12-22.
Not a `/workflow:reco` output: no options are compared, each item is a claim checked against its primary source.
Fork of `DrCatHicks/learning-opportunities` at `2dee72c8c4a2`, CC BY 4.0.

## Method and limits

- Full texts downloaded and read with `pdftotext` and `rg`; identity checked on the document's own header (title, authors, DOI) before reading.
- Every DOI below resolves in the Crossref record (`api.crossref.org/works/<doi>`) to the expected title, authors and year.
  The publishers (`doi.org` redirects to Annual Reviews, ACM, SAGE) answer 403 to a script, so the landing pages were not read.
- A web search returns metadata and abstracts, not the paper: no search snippet is used as evidence here.
- Zotero was running (API 200); none of the items below is in the library (136 entries, none on learning science).
  No article was added: the sources are open or reachable, and the skill is read-only on the library.

```
Source                          Read in full   Level
Bjork, Dunlosky & Kornell 2013  yes            full text, UCLA lab copy
Tankelevitch et al. 2024        yes            full text, arXiv v3 (CHI camera-ready content)
Giebl et al. 2021               indirectly     Chapter 2 of Giebl's 2023 dissertation, "a version of" the article
Cepeda et al. 2008              yes            full text, eScholarship
Alfieri et al. 2011             yes            full text, publisher PDF
Bradbury 2016                   yes            full text
Sinha & Kapur 2021              no             publisher abstract (Crossref); full text behind SAGE, 403
Vaughn & Kornell 2019           no             publisher abstract (Crossref); the open PDF URL returned an HTML wall
Kalyuga 2007                    no             abstract page only (1-page PDF)
Kalyuga et al. 2003             no             Crossref record only, no abstract
```

## Attributions

### Effort illusion (Bjork, Dunlosky & Kornell 2013): corrected

`PRINCIPLES.md` said the experience of effort passes for learning.
The paper states the opposite direction: fluency passes for learning ("learners often interpret high fluency as signaling a high rate of improvement"), and desirable difficulties "impair performance, and hence apparent learning, during acquisition, but enhance long-term learning".
Effort appears only as underappreciated ("underappreciating the roles of effort and practice") and as a necessary ingredient ("effective learning ... is seldom easy").
Tankelevitch et al. (note 8) restate it the same way: "the cognitive effort of effective learning is experienced negatively by students".
The "Effort" bullet became "Difficulty" (the reverse error); the sentence "High output can coexist with stagnating skill" was removed: it belongs to no source of the corpus checked here (possibly Hicks et al. 2025, not read).

### Calibration (Tankelevitch et al. 2024): confirmed in part, rewritten

Confirmed: the paper defines metacognition as monitoring and control, and treats calibration (bias: overall confidence against objective performance) as an aspect of confidence adjustment, distinct from resolution (note 2, section 3.2).
Not in the paper: "learners who monitor and adjust their strategies outperform those who do not, independent of raw ability", and "constant production velocity suppresses all three".
The paper is an argument built on cited work, with a one-sentence link between metacognition and academic performance; it runs no learner experiment.
The passage now states what the paper supports and labels it a review.

### Giebl et al. 2021: corrected

Design (Chapter 2 of the dissertation): undergraduates studied programming concepts, then faced a problem built to be unsolvable with the information given, with Google access either at once or after a pretest attempt; later multiple-choice transfer test; groups split post hoc by programming experience.

```
Group                     n     Pretest vs no pretest
All                       240   M .56 vs .50, d = 0.31, p = .018
Some experience           92    M .64 vs .55, F(1,90) = 4.18, p = .04, d = .31
No experience             148   not significant, F(1,146) = .95, p = .33
Experience x pretest      -     not significant, F(1,236) = 1.66, p = .20
```

"Novice programmers did better" is wrong for the group the word names: the benefit was significant only with some experience, the authors call it "unclear" whether learners without experience benefited, and the experience x pretest interaction was not significant (so "larger with experience" is not established either).
The passage now says undergraduates, a transfer test, and the split.
The published article was not read: the dissertation states the chapter is "a version of" it, with the same abstract.

## Parameters of `SKILL.md`

### 2 exercises per session, 10-15 minutes: no source

The only figure in the literature that matches is the 10-15 minute attention span.
Bradbury (2016) traces it to a single 1978 report (Hartley & Davies) that "barely discusses student attention", finds the primary data do not support it, and concerns lectures.
No source on the number of retrieval exercises per session was found in the corpus allowed.
Marked "no source" in `SKILL.md`.

### No hint after the question: no direct source, no conflict established

- Alfieri et al. 2011 (164 studies): explicit instruction beat unassisted discovery (d = -0.38), enhanced discovery (feedback, worked examples, scaffolding, elicited explanations) beat other instruction (d = 0.30).
  Their "feedback" code is "experimenters responded to learners' progress to provide hints, cues, or objectives".
  `/learn` gives feedback after every answer and, when the learner is stuck, a narrower question: that is the enhanced condition, not unassisted discovery.
- Vaughn & Kornell 2019 (abstract): retrieval with no hint, a two-letter hint and a four-letter hint led to equivalent learning, all above presentation; hints made retrieval slightly less beneficial when they allowed guessing without recall; hints raised the share of learners who chose to self-test.
  Giebl's chapter 4 (an unpublished manuscript at the time) reports the same for hints before a search.
  The task is cue-target recall, not a reasoning question.
- The from-memory worry (a conflict with guidance and productive-failure work) is not confirmed: productive failure (Sinha & Kapur) withholds support during the attempt and consolidates after, which is the shape of the pause rule.
Verdict: the rule rests on the pretest rationale, not on a measurement of hints in reasoning questions; the nearest evidence says hints do not hurt in recall.
Marked "no direct source" in `SKILL.md`; the rule is unchanged.

### Retrieval check-in at the next session: supported in principle, no interval to source

Cepeda et al. 2008 (1,350+ adults, facts learned online, review after a gap, final test later): the best gap grows with the delay to the final test and shrinks as a share of it; "about 20% of the test delay for delays of a few weeks, falling to about 5% when delay was one year"; for a 350-day test delay the best gap was 23 days (7%).
`/learn` fixes no gap: the check-in happens whenever the learner returns.
Facts, not concepts or procedures, and adults in a web study: a limit on transfer to a networking course.

### Explanation before the questions on an unmet notion: supported, and contested

- For: expertise reversal (Kalyuga 2007, abstract: the effectiveness of an instructional technique interacts with prior knowledge; Kalyuga et al. 2003, record only); Alfieri et al. (explicit instruction over unassisted discovery); Giebl et al. (the pretest benefit absent in learners with no experience).
- Against: Sinha & Kapur 2021 (abstract), 53 studies, 166 comparisons: problem solving before instruction beat the reverse order for learning a new concept (g = 0.36; 0.37 to 0.58 with high fidelity to productive failure), with the opposite trend for grades 2 to 5 and for domain-general skills.
  The productive-failure designs add a consolidation phase and tasks the learner can attempt, which a short opening explanation followed by questions does not replicate.
Verdict: neither side settles it for an adult learner on a technical topic.
The rule stays, flagged "contested" in `SKILL.md`, for the user to decide.

## Open

- Full texts of Sinha & Kapur, Vaughn & Kornell, Kalyuga 2007 and Kalyuga et al. 2003 were not obtained; the verdicts that lean on them (hints, explanation first) are abstract-level.
- The published Giebl article itself, and the dissertation's hint chapter, are unread beyond the passages quoted.
- Several claims of `PRINCIPLES.md` remain unchecked and out of scope: worked examples (Sweller & Cooper), interleaving (Rohrer & Taylor), "learners rarely seek enough examples", "AI-generated solutions work as worked examples".
