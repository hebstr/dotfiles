# Literature behind `/learn`: three attributions and six parameters

Citation check of `claude/.claude/skills/learn/`, 2026-12-22.
Not a `/workflow:reco` output: no options are compared, each item is a claim checked against its primary source.
Fork of `DrCatHicks/learning-opportunities` at `2dee72c8c4a2`, CC BY 4.0.

## Method and limits

- Full texts downloaded and read with `pdftotext` and `rg`; identity checked on the document's own header (title, authors, DOI) before reading.
- Every DOI below resolves in the Crossref record (`api.crossref.org/works/<doi>`) to the expected title, authors and year.
  The publishers (`doi.org` redirects to Annual Reviews, ACM, SAGE) answer 403 to a script, so the landing pages were not read.
- A web search returns metadata and abstracts, not the paper: no search snippet is used as evidence here.
- First pass (this section's table): none of the items was in the Zotero library (136 entries, none on learning science), and the sources read were open copies downloaded outside it.
  Second pass: the user imported 14 articles by DOI; `zotero-skill.sh cache` gave the identity verdict `match` for 13 (DOI, first author and title found in the text; Giebl 2021 matches on DOI and title, not on the year, which is its 2020 online date), and `sinha2021` had no PDF (attached later, read in the third pass).
  The three parallel readers' reports were spot-checked against the caches before use (quotes of Kornell, Kang, Rohrer & Taylor, Kalyuga 2003 and 2007, Sweller & Cooper, Vaughn & Kornell, Giebl, Soderstrom & Bjork).

```
Source                          Read in full   Level
Bjork, Dunlosky & Kornell 2013  yes            full text, UCLA lab copy
Tankelevitch et al. 2024        yes            full text, arXiv v3 (CHI camera-ready content)
Giebl et al. 2021               yes (2nd pass) first pass: Chapter 2 of the 2023 dissertation; second pass: the published article, every number agrees
Cepeda et al. 2008              yes            full text, eScholarship
Alfieri et al. 2011             yes            full text, publisher PDF
Bradbury 2016                   yes            full text
Sinha & Kapur 2021              yes (3rd pass) library cache; first pass: publisher abstract only
Hicks et al. 2025 preprint      yes (3rd pass) library cache; identity guard `no-match` explained below
Hicks 2025 blog post            yes (3rd pass) copy fetched 2026-12-22 (the library notice has no readable snapshot)
Bjork 2013, Tankelevitch 2024, Cepeda 2008, Alfieri 2011, Bradbury 2016: also in the library since the third pass, guard `match`
Vaughn & Kornell 2019           yes (2nd pass) library cache; first pass: abstract only
Kalyuga 2007                    yes (2nd pass) library cache; first pass: abstract page only
Kalyuga et al. 2003             yes (2nd pass) library cache; first pass: Crossref record only
Nine upstream references        yes (2nd pass) Roediger 2006, Dunlosky 2013, Sweller 1985, Rohrer 2007, Kornell 2009, Kang 2016, Soderstrom 2015, Murphy 2023, Skulmowski 2022
```

## Attributions

### Effort illusion (Bjork, Dunlosky & Kornell 2013): corrected

`PRINCIPLES.md` said the experience of effort passes for learning.
The paper states the opposite direction: fluency passes for learning ("learners often interpret high fluency as signaling a high rate of improvement"), and desirable difficulties "impair performance, and hence apparent learning, during acquisition, but enhance long-term learning".
Effort appears only as underappreciated ("underappreciating the roles of effort and practice") and as a necessary ingredient ("effective learning ... is seldom easy").
Tankelevitch et al. (note 8) restate it the same way: "the cognitive effort of effective learning is experienced negatively by students".
The "Effort" bullet became "Difficulty" (the reverse error); the sentence "High output can coexist with stagnating skill" was removed: it belongs to no source of the corpus checked here (the Hicks et al. 2025 preprint, read in the third pass, does not carry it either).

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
First pass: the published article was not read, the dissertation stating the chapter is "a version of" it with the same abstract; the second pass read the article and every number agrees (see below).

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

### Locating or running things rather than being shown ("Hands-on exploration"): no source

Added to the parameters after the second pass, when the sentence "Locating code beats being shown it" lost its place in `PRINCIPLES.md` and `SKILL.md` was found to rest a rule on the same claim.
None of the sixteen documents read tests it; Hicks's blog post does not mention it.
The rule stays, marked "no source" in `SKILL.md`.

### Varied practice contexts and concrete-to-abstract bridging: no source for transfer

The only support is interleaving (Rohrer & Taylor 2007: mixed problem types beat blocked practice on a test a week later, procedural maths, n = 18, transfer untested); no paper read tests varied scenarios or abstraction as a route to transfer.
The rule stays, marked "no source" in `SKILL.md`.

## Second pass: the claims of `PRINCIPLES.md` against the full texts (2026-12-22)

Verdict per claim of the file as it stood before the pass, and what became of it.

```
Claim (before)                                        Verdict           Outcome in PRINCIPLES.md
producing beats consuming ("encodes")                 partly            restated: retention, verbal material, Soderstrom & Bjork
testing beats review, worse on immediate test         supported         kept, Roediger & Karpicke
retrieval strengthens traces, passive review not      partly            dropped: mechanisms are debated, no paper states the contrast
pretest helps even if wrong, "memorable by contrast"  finding yes;      "why" kept as debated; "contrast" is in no paper
                                                      mechanism no
error + feedback beats error-free; "surprise"         partly            restated to failed attempt then answer; "surprise" and
                                                                        "softened into ambiguity" are in no paper
spacing beats massing                                 supported         kept, Dunlosky
"each spaced retrieval reconstructs"                  partly            dropped: one of three theories (Kang)
"most learners believe cramming worked better"        partly            72% of the 58 who judged one condition better, first
                                                                        session only, undergraduates, small stacks (Kornell)
worked examples beat solving, for novices             partly            restated: similar problems, school algebra, appropriately
                                                                        structured examples
effect reverses with expertise                        supported, but    "disappears, sometimes reverses"; well-defined technical
                                                      softer            domains (Kalyuga)
"schema exists, steps become extraneous load"         supported         restated with means-ends search; load wording is Kalyuga's
fade the steps progressively                          supported         kept, Renkl via Kalyuga 2003
"ask why each step works"                             not found;        removed; Kalyuga 2007 warns self-explanation prompts can
                                                      contradicted      overload novices
"learners rarely seek enough examples"                not found         removed after the third pass (no consumer, no source)
desirable difficulties                                supported         kept, with the limit "cannot be overcome"
"easy to process or look up feels learned"            first half yes    processing fluency kept; "look up" has no measurement
"retrieving, explaining, generating beat watching"    partly            retrieving and generating vs rereading only
"transfer is context-bound; vary scenarios"           not found         marked "no source"; Rohrer & Taylor left transfer untested
interleaving                                          supported, small  added with its limits (procedural maths, n = 18, one week)
```

Giebl et al. 2021, published article against the dissertation chapter: every number agrees (N = 240; some experience M .64 vs .55, F(1,90) = 4.18, p = .04; no experience M .48 vs .46, F(1,146) = .95, p = .33; interaction F(1,236) = 1.66, p = .20).
New details: the pretest group spent less time on the solution page (6 against 10 minutes), the "delayed" test followed a 10-minute distractor task, the experience groups were formed after the fact, and the test was multiple-choice on a modified Python syntax.

Parameters, what the full texts changed:

- **Hints** (Vaughn & Kornell 2019, full text): five experiments, all with cue-target word pairs and no reasoning or comprehension question; the final test followed a two-minute delay; Experiment 3a (US adults online, n = 41) and 3b (university students, n = 63) found no learning difference between no hint, a 2-letter and a 4-letter hint, all above restudy; Experiment 4 (weakly related pairs, n = 36) found the 4-letter hint worse than the 2-letter hint (p = .009, d = 0.54), the authors reading it as guessing without retrieving; the paper itself says more research is needed "with authentic educational materials". Verdict unchanged: no direct source for the pause rule.
- **Explanation first** (Kalyuga 2007, Kalyuga et al. 2003, full texts): the studies vary the level of guidance (worked examples, text help, imagining against studying), not the opening on a prediction; domains are mostly well-defined technical ones, in short lab or computer sessions or training courses; Kalyuga 2007 names the boundary ("mostly well-defined technical domains have been investigated") and says optimal adaptive methods remain to be established. The reversal also depends on high element interactivity (Kalyuga et al. 2003). Verdict unchanged: supported in direction, contested by Sinha & Kapur, rule left to the user.
- **Check-in interval** (Kang 2016): the same 10-20% rule of thumb from the single Cepeda et al. study, the expanding-against-equal question left open, and retrieval with feedback beating rereading in spaced review. Verdict unchanged.
- **Sinha & Kapur 2021** (full text, third pass): the abstract's g = 0.36 is for conceptual knowledge and transfer only, procedural knowledge shows g = -0.03; see the third-pass section below.
- **Skulmowski & Xu 2022** carries none of the claims it was cited for: it argues that extraneous load should not always be minimised and says nothing of worked examples or schemas.

## Open

- The dissertation's hint chapter (Giebl, chapter 4) is unread beyond the passages quoted.
- Decision of the user, 2026-12-22, after every paper and the two Hicks documents were read: three sentences of `PRINCIPLES.md` with no source and no consumer were deleted ("Learners rarely seek enough examples", "AI-generated solutions work as worked examples", "Fluent generated output masks the gaps"), bringing the file to 6.8 Ko against a 5.5 Ko target.
  "Locating code beats being shown it" and the advice to vary scenarios stay marked "no source": `SKILL.md` rests two rules on them ("Hands-on exploration", "Varied practice contexts"), and its section "Basis of the parameters" now says so.
  The purpose line of `SKILL.md` was softened from the upstream "high-velocity output and high fluency" to "fast, fluent answers", the velocity claim being an untested inference of the upstream author.

## Third pass: Sinha & Kapur 2021 and the two Hicks documents (2026-12-22)

- **Sinha & Kapur** (full text): the headline g = 0.36 is for conceptual knowledge and transfer; for procedural knowledge (51 of 166 comparisons) g = -0.03, not significant. The effect is stronger with high fidelity to productive-failure design: an exploration phase where students "use prior knowledge to develop approximate solutions", then instruction that builds on their solutions. The authors name the boundary conditions (fidelity, incoming student characteristics, the problem-solving task, the quality of student solutions, the wider learning design), and young learners (grades 2 to 5) lack the prior knowledge to generate several solutions. The tension with explanation first therefore holds for conceptual learning when the learner can attempt the problem, and not for procedural learning. `SKILL.md` and `PRINCIPLES.md` now say so.
- **Hicks et al. preprint** (3,267-developer survey on AI skill threat and identity): no worked example, fluency or illusion claim; it supports none of the sentences marked "(no source)". Its guard verdict is `no-match` (DOI absent from the text, year 0, title 6/9 words) because the PDF is the 2025-03-15 draft retitled "AI Skill Threat: How the Structure of Developers' Beliefs ...", with the same three authors, while the repository title is "The New Developer: ...". The document is the one cited.
- **Hicks blog post**: the author's own suggestions "based on the learning science", with "I haven't had the chance to empirically test these for developers". It carries the machine-velocity worry (massing, less encoding) and the pretest explanation that it "helps us ... direct our attention to where the gaps are", and says nothing of worked examples, fluency, examples-seeking or locating code. Grey literature; the one sentence it supports is marked as such.
- Not checked and out of scope: Ericsson et al. (a handbook), the pretesting mechanism beyond Giebl and Murphy, and the sources of the techniques listed in `SKILL.md` outside `PRINCIPLES.md`.
