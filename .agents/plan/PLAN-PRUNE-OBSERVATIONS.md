# PLAN-PRUNE-OBSERVATIONS.md

What pruning a tracking file actually takes, as the motifs of thirty-six passes, the per-pass records they were lifted from having gone on 2026-10-14.
The criterion and three of its motifs became a rule on 2026-09-30, in the global `CLAUDE.md` and in the "Content" section of `rules/claude-files.md`, recorded in the section "The criterion is now a rule, the root carrying one clause and the scoped file the whole test" below.
The procedure was routed to a skill on 2026-10-16, once the campaign had measured that the rule alone cuts nothing; the decision is the last section of this file, and the skill was built the same day at `claude/.claude/skills/prune/SKILL.md`.

Criterion in force, from recommendation 3 of the `/workflow:reco` of 2026-09-29 on tracking-file governance: **an executed decision is deleted, unless it records a rejected alternative or a constraint that still binds future work.**
Recommendation 4 gives its positive form: a durable record is reserved for the decision whose rejected alternative would be re-proposed without it.
Everything else (a step taken, a parameter changed, a verification passed) belongs to the commit message and to `git blame`.
That reco left no report anywhere in the repository, so both recommendations survive only as quoted just above, and their ordinals resolve nowhere.

## The corpus of the deep pass, and where it stands

Opened on 2026-09-30, once `.claude/` became a repository of its own (`DESIGN-CLAUDE-REPO.md`), the notes imported as `42fb9ab`.
That nested repository is gone since 2026-11-07 and the parent tracks these notes, so every `42fb9ab`-based hash in this file, the sha bounds of the readings below included, resolves only in a clone of `~/archive/pro-dotfiles/claude-notes-2026-11-07.bundle`.
A note the repository ignores (`git check-ignore -v`) has no history from the move on, so what a pass cuts from one and nothing else holds is moved first to another holder.

**Reading the table.** The `Lines` column is the reading taken when a row was last read for a pass: it drifts with the files being worked, and a pass updates the row it touches and no other, so a wrong count there is a dated reading and a note with no row is no defect (ruled 2026-12-08).
A `Next` cell no later pass rewrote is the verdict of the corpus-grain inventory of 2026-10-13, a "migrate its N French lines" included, a row created since excepted; the migrations those cells ask for were done by the French campaign that followed, `DESIGN-CADRER.md` § "The six French `.claude/` notes are finished as a campaign".

**The per-pass records are gone, on the user's decision of 2026-10-14: the motifs, and nothing else.**
From the import to that day this file had grown by 186,159 bytes, 2.64 times what the passes had removed from every other note, and dropping the records took it from 208,337 bytes to 58,720.
Rejected: keeping the records while cutting their apparatus, which had at most 37 KB of room and reached no objective, and keeping the file as it stood on the ground that the records were the deliverable.

```
| File                            | Lines | Pass | Next, by the inventory of 2026-10-13 |
|---------------------------------|-------|------|--------------------------------------|
| PLAN-SESSION-DISCIPLINE.md      |   409 | three passes, 2026-09-29 and 2026-09-30; 2026-10-15, the split, 242,057 B to 61,880 and 1,398 lines to 495, 835 moved out and 68 cut; 2026-12-08, 62,986 B to 43,717 and 482 lines to 409 | little left: the baseline count, "Framing of step 3", the rejected lists, the ending-gate verdict, the `reco-relance.bats` walkthrough and the open points are the reserve |
| DESIGN-COMMIT-GUARD.md          |   626 | created 2026-10-15 by that split, translated 2026-10-16; 2026-12-07, 168,872 B to 111,613 and 875 lines to 626 | little left: the fourteen walkthrough blocks, the rejected lists, the irreproducible measurements and the open residuals are the reserve |
| PLAN-TRIAGE-MEMORY.md           |   258 | 2026-10-13, 81,861 B to 35,956 and 552 lines to 281; 2026-12-08, 59,969 B to 33,939 and 420 lines to 258 | little left: the refused cuts and merges, the folds weighed and refused, the lot C table, the frontmatter-cost section, the creation gate's rejected ways and the owed sweep are the reserve |
| DESIGN-INSTRUCTION-ROUTING.md   |   483 | 2026-09-30, from 455, 75 lines cut against 29 added, 35 moved to memory; 2026-10-13, 74,035 B to 61,133 and 544 lines to 454; 2026-10-14, 61,133 B to 58,693 and 454 lines to 430; 2026-12-08, 83,441 B to 64,797 and 613 lines to 483 | little left: "Where each block goes", the `install.md` section, the walkthrough, the rejected lists and the A/B figures are the reserve |
| DESIGN-TRANSCRIPTION.md         |   263 | 2026-10-13, 71,915 B to 41,008 and 512 lines to 284; 2026-12-08, 41,367 B to 37,477 and 285 lines to 263 | little left: the reasoning behind each decision, the rejected ways and the measurements nothing else carries are the reserve |
| PLAN-PRUNE-OBSERVATIONS.md      |   333 | 2026-09-30, 60 lines cut against 49 added; 2026-10-13, 451 to 550 over four records, then 550 lines to 544 and 109,520 B down 5,765 at `a789310`, this record included; 2026-10-14, 219,997 B to 206,942 and 1,056 lines to 1,040, likewise, then 208,337 B to 58,720 and 1,042 lines to 323, the thirty-six records lifted into one motif list and dropped; 2026-12-08, 80,973 B to 52,290 and 471 lines to 333 | the motif list is the content of the file, and the tool's catalogue, the rejected lists, the thirty-seventh and thirty-eighth readings and the weakest assumption are the reserve |
| PLAN-ORPHANS.md                 |   244 | 2026-09-30, 59.2 KB to 49.4 KB, 297 lines to 264; 2026-10-13, 52,095 B to 37,623 and 270 lines to 232; 2026-12-08, 42,289 B to 39,013 and 263 lines to 244 | little left: the scan tables, the per-step rationale and the walkthrough blocks are the reserve |
| DESIGN-OPENCODE-HARNESS.md      |   461 | 2026-09-30, 32.5 KB to 29.3 KB, 261 lines to 247; 2026-10-14, 29,618 B to 22,993 and 248 lines to 201; 2026-12-08, 82,654 B to 61,937 and 569 lines to 461 | little left: the rejected ways, the 9B's live measurements, the walkthrough blocks and the open points are the reserve |
| DESIGN-GPU-REMOTE.md            |   183 | 2026-09-30, 46.1 KB to 37.5 KB, 244 lines to 215; 2026-10-14, 37,492 B to 31,036 and 215 lines to 186; 2026-12-08, 31,935 B to 29,982 and 186 lines to 183 | little left: the three rejected lists, the 2026-09-20 measurements, the step 9 ceiling table, the fragile assumptions and the three open points are the reserve |
| PLAN-PYREFLY.md                 |    12 | 2026-10-14, 16,566 B to 2,085 and 169 lines to 18; 2026-12-07, deleted | — |
| PLAN-TOOL-UPDATERS.md           |   120 | 2026-09-30, 26.3 KB to 16.3 KB, 250 lines to 159; 2026-10-14, 16,396 B to 12,252 and 159 lines to 118 | little left: the `devtools-update` rejection with its table, the skeleton `DESIGN-GPU-REMOTE.md` defers to, the RETURN-trap learning and the three zotero rejected options with the snap measurement behind the first are the reserve |
| DESIGN-AGENT-SKILLS.md          |   111 | 2026-10-13, 19,355 B to 13,479 and 154 lines to 111 | little left: the three rejected ways, the placement criterion `DESIGN-POC.md` freezes, and the first run's `OK` that no suite reproduces |
| RECO-SESSION-DISCIPLINE.md      |   115 | 2026-10-14, 18,257 B to 13,929 and 141 lines to 115 | migrate its 65 French lines; little left to prune: the two one-way research blocks, frozen by `PLAN-SESSION-DISCIPLINE.md` and by a memory, « My take », « Tradeoffs », the dated measurement table and the open item of « Final recommendation » are the reserve |
| PLAN-LUA.md                     |   116 | 2026-09-30, 25.8 KB to 15.9 KB, 184 lines to 139; 2026-10-14, 15,930 B to 12,977 and 139 lines to 116 | little left: step 8's finding classification and its refutation, the three rejected tool lists, the two `.luarc.json` rejected options, the Locked decisions with their cost acceptance, the registry baseline and the quarto-cli mocks are the reserve |
| DESIGN-POC.md                   |    80 | 2026-10-13, 14,154 B to 7,897 and 128 lines to 80 | little left: the three rejected ways, the scope exclusions, the four-instance test and the two open points are the reserve |
| DESIGN-CADRER.md                |    98 | 2026-10-08, 23.0 KB to 14.1 KB, 161 lines to 118; 2026-10-14, 14,438 B to 10,790 and 120 lines to 88; 2026-12-08, 27,107 B to 10,913 and 159 lines to 98 | little left: the 25-invocation audit, the two rejected lists, the `review-comments` residual, the `verifier.md` heading reason and the two open points are the reserve |
| RECO-CLAUDE-MD-ARCHITECTURE.md  |    81 | 2026-10-13, 18,336 B to 12,893 and 118 lines to 81 | little left: the research grounding two of the design's rejected options, and six of the seven rows of the Pocock table, are the reserve |
| DESIGN-CPD.md                   |   175 | 2026-12-08, 42,620 B to 19,997, 169 lines to 175, one sentence per line | little left: the rejected lists, the b11065 route `cpd-inference-engine-reco.md` leans on, the VRAM and trial measurements, the fork rejection and the open points are the reserve |
| DESIGN-TYPST-REVIEW.md          |    84 | — | created 2026-10-17, after the campaign closed; never read for a pass |
| RECO-ANTI-SYCOPHANCY.md         |   100 | 2026-10-14, 11,288 B to 9,927 and 111 lines to 100 | migrate its 54 French lines; little left to prune: the blinding rejection, the out-of-scope leviers, the calibration and divergence sections and the one-way sources block are the reserve |
| DESIGN-WINDOWS.md               |   101 | 2026-10-01, 21.8 KB to 13.7 KB, 182 lines to 109; 2026-10-14, 13,985 B to 11,986 and 109 lines to 101 | little left: the three-parameter table with its exclusions, the five rejected and deferred paths, the `/mnt/c` and reclaimable measurements, the seven open points and the frozen point 3 are the reserve |
| DESIGN-CLAUDE-REPO.md           |   129 | 2026-10-13, 16,075 B to 8,341 and 108 lines to 67; 2026-12-08, 30,792 B to 20,408 and 155 lines to 129 | little left: the three rejected git forms, the three rejected holders, what the paired blocks give up, the four refused gate candidates, the unimported-history analysis, the confidentiality verdicts, the open items and the one-disk price are the reserve |
| PLAN-UPDATER-HYGIENE.md         |    81 | 2026-10-01, 22.5 KB to 10.3 KB, 175 lines to 107; 2026-10-14, 10,580 B to 8,029 and 107 lines to 81 | little left: the four rejections, the npm and cache scope exclusions, the `NO_PUBKEY` measurement, the unaudited-code residual and the apt 2.8.3 open point are the reserve |
| DESIGN-SSH.md                   |    68 | 2026-10-13, 19,782 B to 12,577 and 97 lines to 69; 2026-12-28, 13,295 B to 11,922 and 70 lines to 68 | little left: the `ssh.socket` arbitration, the rejected ways and the keep-alive residual are the reserve |
| DESIGN-BATS-HOOK.md             |    61 | — | keep |
| DESIGN-POSITRON-THEME-FILTER.md |    40 | 2026-10-14, 6,255 B to 4,331 and 49 lines to 40 | little left: the `git status` size measurement, the restage and `required` rejections, the four accepted limits, the three ways ruled out and the escaping WHY are the reserve |
| PLAN-DEFERRED.md                |    51 | 2026-10-13, 49.6 KB to 40.3 KB, four rows out; 2026-10-14, 40,285 B to 33,474 and 41 lines to 41; 2026-12-08, 38,174 B to 29,469 and 51 lines to 51, fifteen rows compacted, none out | little left: every row is a live residual, and the cloudflared chantier, the chosen remedies and the triggers are the reserve |
| PLAN-AGENT-AGNOSTIC.md          |    15 | 2026-12-08, 12,186 B to 1,643 and 49 lines to 15 | little left: the direction statement, the three pointers to where it was weighed and the two open points are the reserve |
| PLAN-SQL.md                     |    99 | 2026-10-13, deleted | — |
| PROMPT-PDF-TABLES-EVAL.md       |    27 | 2026-10-02, deleted | — |
| CONTINUE-OPENCODE-CPD.md        |     0 | 2026-09-30, deleted | — |
| pdf-tables-eval/ (deleted)      |     0 | 2026-09-30, 9262 lines cut, 6 files kept; 2026-10-15, the 16 PDF copies and the 95 page renders deleted, 38.6 MB, neither ever tracked; 2026-11-08, the 6 analysis files deleted whole, 1029 lines | — |
```

## The motifs of the thirty-six passes

Lifted on 2026-10-14 from the thirty-six per-pass records, which went in the same edit.
Each motif is stated once, at the completest grain any record reached, and where a record met it again at a new grain the grain is the clause that follows.
No motif here is dated and none claims an occurrence count: a motif a later pass withdrew is absent rather than marked, the tallies stopped at the twenty-first occurrence and the fourteenth consecutive pass, and the three motifs the campaign turned into a rule are in `rules/claude-files.md` rather than restated.

### The artefact is the better copy

- **A passage that describes an artefact the repository carries goes, the artefact establishing it better than prose.** Met at every grain from a bullet to a whole section: a hook's families of wordings, its exemption order and its failure contract; a script's exit codes, flags, defaults and thresholds; a bats suite's case names; a config file's own enumeration, where the prose copy drifts first; a step table whose every row is one of the artefact's sections, its ordinals retargeting to headings rather than to ranks; a line-for-line copy of one artefact section; a skill's own prose; a prompt that greps French strings; a TypeScript plugin whose own comments and 34-case suite pin almost every behavioural sentence a design note would write about it; a grader script holding every signal a measurement table states.
- **A script's own comments are part of the artefact**, and the suite covers every step they do not, so a pair of scripts that comment their own reasons empties the design prose around them, and a test harness's header comment holds the harness design.
- **An artefact's own `--help` empties an argument-surface section.**
- **A deleted artefact's record contracts to the one sentence its live citers rest on**, and its row in a rejected list stays; where nothing cites it, a section describing a deleted artefact goes whole, which is the motif's strongest form.
- **A list of what a file contains goes, a list of what it excludes stays.**
- **An artefact cannot state why it is not two artefacts**, and a gate claim is verified by running the hook rather than by reading the config's `types`.
- **A test inventory ages faster than any other artefact description**, and the behavioural half of a walkthrough finding belongs to the test title while its reason stays.
- **A claim that an artefact does not state something is a claim to re-verify, like a superlative**, and a cut is the right repair wherever the artefact already settles it.
- **An external quote is re-fetchable at its URL**, which is what the motif comes to on a reco; a documentation quote goes once the setup it grounded exists, and so does one grounding the accepted option.
- **A cache is not a better copy.**
- **The artefact that empties a design note need not be the script**: a committed blob showing a one-time migration cost paid, a versioned inventory against a gitignored note, a guard's refusal message quoted as a precedent, a count over a moving tree once a memory holds the command.
- **The file's own table is the artefact**, so a record's headline figures and its share ranking go, and a record that proves the motif by listing the artefact's contents commits the very duplication the motif names.
- **A motif applied section by section misses the copy that was written last**, so on a file whose steps end on the same sentences it applies as a sweep rather than as a judgement per step.
- **A decision that loosens a mechanism leaves earlier passages describing it as stricter than it is**, in sections its own supersession line never names, so each behavioural claim is read against the code rather than from the inventory's list of them.

### Holders, and what a passage is kept for want of

- **A memory found through its index line is a holder an inventory read file by file cannot see**, and it is routinely the more complete copy: of a correction paragraph, of a translation's post-mortem, of a note's whole narrative where the memory's own creation is what cut it.
- **A rules file with a `paths:` front matter is the strongest holder there is**, emptying three steps at once and the same row twice, and a live rules file holds the test a note is named for in a superset form.
- **The holder of a row's narrative is usually a memory or a note written after it**, and a row that re-measures itself every month accumulates what its holder already states better.
- **A holder is read to the end, never credited.** Three of the four holders one note credited had drifted and the fourth had moved to a stronger file; of three passages claiming nothing else in the repository held them, two were false; and reading the holders section by section is what shows how far a standing caveat goes.
- **A verified fact with no other holder is moved, not kept**, and the check is one command: to a memory found through its index line, which beats a plan only the verifier reads, or to the file whose subject it is, written in that file's language.
  The move and the cut go in two turns, never one parallel batch: the memory write can be refused while the cut beside it lands, leaving the fact in no file.
- **A fact whose subject is not the note's subject stays put while its natural holder is frozen**, and a weaker copy elsewhere changes the wording rather than the verdict.
- **The holder improves between two passes of a row**, so a passage kept for want of one is re-priced rather than re-kept.
- **A pass that consolidates measurements into a note inverts the duplicated class for the next pass of that pair.** Where the first cut the note's measurements out of the always-loaded file and left the instructions there, the second finds the note holding a second copy of those instructions, so what cuts is the invariant and what stays is the measurement, the exact opposite of the sort the first applied. The direction is re-derived per pair rather than carried, and a grep proving a note holds the measurement still says nothing about which of the two holds the invariant.
- **A memory can lose what a pass credited it with, so a homing move is not permanent**, and a memory that holds a cut passage can be the thing that dated it worse.
- **A copied chain goes, one copy holding authority**, met on one fact at three dates and on a status block of 63 lines naming a sha per sub-step; three copies of one finding collapse to the copy nearest its cause, and three checks of one conclusion to the one no URL re-serves.
- **A rule stated four times keeps its completest copy, where a measurement keeps its latest.**
- **A system log is a holder, and outlives the line citing it.** So are a versioned store, which emptied three tables of about 300 lines; a versioned sibling, which held a reproduction half without anything having to move; a trace note naming itself by the citer's own ordinals, whose findings read as the file's own; a stow package's bootstrap note; and the sibling of a precedent filter, where what survives in the note is the asymmetry.
  Between two notes holding the same content, the deciding question was which disk it sat on.
- **A measurement window freezes writing, not reading**, so a mechanism inside it still reads as a holder; when the window stops freezing a tree it deletes passages rather than unblocking moves.
- **A WHY the text itself routes to a memory file is safe to cut, and the citation is the proof.**
- **A private memory is no holder for a note bound for a public repository**: the published reader sees the note alone, so a measurement the memory duplicates stays in the note, the reverse of a published copy counting as the better one.

### What the reserve protects, and where it inverts

- **A WHY the code cannot carry stays, even inside an executed section**, which is what keeps a reduction modest; a one-clause WHY nothing else holds survives the bullet it lived in.
- **The reserve's "a WHY the code cannot carry" inverts wherever the artefact does carry it**, a script comment and two function bodies being holders in their own right.
- **The reserve's "a measurement no better copy holds" is unconditional**, and it protected a whole section a brief expected to be a pass's mechanical half.
- **A rejected alternative does not stay a reserve once the mechanism that applies it makes it structural**, decided no three times, each verified before the cut rather than after.
- **A verified fact absent from every memory stays, however executed the decision it justifies.**
- **A fragile hypothesis the world has since measured stops being a reserve item**, keeping its statement and gaining its verdict while losing the lever it announced.
- **A decision not to build is reserve only while the plan holds its best copy**, and a never-launched review proposal goes where the one the user owns stays verbatim.
- **A scope exclusion is spent once the deliverable's own rules file carries it**, and a closed plan's binds nothing.
- **A survey whose conclusion was replaced by a construction stops constraining anything.**
- **A reversed decision keeps its rejected ways and loses its own statement**, each way being one that would be re-proposed without it, and its acknowledged weak point goes where the successor measured what that point called unmeasurable.
- **A refutation narrative is cut to the clause that stops the claim being re-raised**; a rejected finding stays where a superseded wording goes.
- **The research is the reserve, and an executed recommendation does not release it**, while a source goes whole when every one of its quotes has a stronger holder, and a checklist can stay whole although some of its bullets have holders.
- **A "keep" clause inside an applied verdict row is reserve only where it says nothing holds the passage.**
- **A protected section loses a bullet when the rule states its constraint in its own words**, and the reserve's walkthrough clause does not protect a bullet a memory holds better.
- **A reserve block's applied commands are still applied**, and a spent consumer cannot always be deleted because the reserve quotes it.
- **A gitignored input is not the measurement**, and what decides its fate is recoverability rather than the criterion.
- **The one item of a section nobody executed stays**, where the executed ones around it go.

### The executed shapes a pass takes whole

- **A status block duplicating the steps below goes, and is read to the end first**: one hid a unique record, its decision, its two rejected alternatives and its measurement, which no numbered step held, and reading a duplicate block to the end is what separates the copy from the original.
- **A bullet whose head carries an executed state word and whose body ends on a sha goes whole.**
- **A block whose own header says it is superseded, by a section that survives, goes**, one line naming what superseded it replacing the whole record.
- **An approved list of parts goes once each part is either in the code or in a memory**, except the items that are decisions rather than settings: refusing a mechanism, accepting a behaviour rather than blocking it.
- **An objective section, a success-criteria block and an executed implementation order each go whole**, and so does a verification narrative ending in a committed artefact; a paragraph that names its own two holders goes with them.
- **A design-time decision list or protocol is the duplicate when the arbitration protects its as-built record**, and a design-time table superseded by an as-built one goes.
- **A section of open questions all answered goes**, the answers folding into the line that already held them; where they were resolved against real releases it is a dated to-do list whose answers are the implementation.
- **An "Open points" section is where executed verifications go to hide**, and a bullet headed "Closed <date>" is the criterion's target wearing a label; one of them hid a retraction rather than a verification.
- **An open point keeps its question and loses its inventory**, and a section whose decision cannot be re-proposed folds into `Open` as its residual.
- **An open item can be closed by the world rather than by a decision**, and checking cost one command.
- **A closure by decision is not a closure while the mechanism it routes to is not in service**: a struck-through "Closed" bullet moving a guard to a fork whose install the user had deferred read as done while nothing caught the failure, so the cut keeps the residual and states the condition that puts it in force.
- **A residual named in a plan is checked against the code before it is carried forward**, one verification having overturned a residual rather than a measurement.
- **An arbitration's reason can expire while its conclusion holds.**
- **A section whose heading announces a decision and whose body states a constraint is retitled rather than halved**, and a dated heading that makes a claim holds its own decision line.
- **A probe narrative reduces to what it established once the fact has moved**, and a step whose record lives in a trace note to its criterion and the pointer.
- **A decision list and its closing check are one list written twice**, a propagation record rots from both ends, and a section whose body never arrived goes.
- **A section listed as an implementation record can be a pending plan**: scoping by section title over-counts, and reading the section is what settles it; a heading's own participle can say the opposite of its content, « complété le <date> » meaning supplemented by a second review and read as completed, which put a corpus register, a brief and a campaign's pass order on 134 lines of open findings. The remedy is retitling the heading in the same pass, since nothing else stops the next reader repeating it.
- **A reco's recommendation section is the ladder its design climbed**, and what survives is the paragraph the design cites as its input and the confidence verdict.
- **A completeness list whose criterion was voided rather than met goes with the criterion**, and an inventory of what was updated in the pass goes with it.
- **A doctrine quoted in quotation marks can be a paraphrase of its source**, which reads exactly like a cut.
- **Reading a section closely protects more than an estimate predicts.**

### Measurements, figures and superlatives

- **A measurement goes when a better copy exists, reproducible or not**, the test being whether a better copy exists rather than whether the measurement can be rerun, and a published copy counts.
- **An irreproducible measurement attached to a closed point is moved, not kept in place**; attached to a point still open, it stays.
- **A measured cost stays when it prices the design and no other copy exists**, however long since implemented.
- **A decayed measurement is dated, not cut, and the decay is the finding.**
- **A refuted measurement is cut, not dated, even inside a dated table**: a row the same note refutes in prose sections away reads as a live observation to anyone who meets the table alone, and only a cross-read of the note's own measurement tables against its corrections finds it.
- **A measurement table reduces to its distribution once its consumers hold the figures they cite**, and in a dated section it keeps its drifted rows while the lines reading it go.
- **A design-time estimate superseded by an as-built measurement goes**, and a superseded value goes with the estimate that carried it.
- **A red-then-green count is not a verification passed**: what a test proves is a finding, where the suite totals are not.
- **A fact whose measuring command has changed meaning is repaired, not cut**, and so is a comparison whose two terms are both false, which an earlier pass of this campaign had created.
- **A count dropped as drift-prone was worth re-deriving instead.**
- **A superlative is a count restated, and it rots in silence as every later pass lands**, three having drifted into falsehood unseen: `refs-lint.py` resolves a name and never a claim.
- **The rule a memory quotes from here is that a count restated is a count to redo.** The sites met: a map inherited rather than re-taken, a margin carried rather than re-measured, a figure lifted from the very paragraph being rewritten, since rewriting it feels like deriving it; a superlative derived over a handover's sample of recent figures instead of over the column; a language reading carried past the cut that moved it; a head's count of its own evidence one short of what the page held.
- **A figure or a name written from recall reaches the record and the handover alike**, and it is the verifier rather than a reread that catches it.
- **Rewriting an inventory into a rule is where an unverified claim enters.**
- **A claim about an artefact written without reading the artefact is the same defect at its source.**
- **A list of carriers is one grep's snapshot, not an inventory**, one pass having found a fourth carrier of a deleted rules file that a list of three had missed.
- **A window start read from `git log` alone is a floor, never the date.**
- **A pass priced from the wrong repository reads as zero**, `.claude/` being a repository of its own.
- **Bytes are the honest measure wherever lines are long**, a line count having understated one cut by half, the two shares diverging by a factor of three to five.
- **A price figure is a record's own datum; its ranking is a count restated.**
- **Repeated readings of one quantity reduce to the latest, the inflections and the standing rules.**
- **An occurrence tally counts occurrences met, not bullets on a page**, and it is not resumable without recounting every record it ran over.
- **An estimate carries no direction**: a pass undershoots, overshoots and meets its reading, and what an inventory reliably under-reads is a note whose content sits in another file the same lot wrote.
- **A split is priced on the pair and not on the file it empties.** The split of 2026-10-15 took `PLAN-SESSION-DISCIPLINE.md` from 1,398 lines to 495, which reads as 65 % and is 835 lines moved; the pair fell 1,398 to 1,340 and 242,057 bytes to 226,418, so the corpus gained a note and lost 58 lines, the 68 cut less the heads and pointers the split had to write.
  A move is not a cut, and a per-file reading of one says the opposite of the corpus reading.
- **A section counted by its title over-reads it, and so does a block count.** The inventory sized « Implémentation du noyau » at 724 lines against 719 and its walkthrough blocks at eleven against fourteen, both read from the outline rather than from the file, which is the same defect as scoping by section title.

### The citers

- **The citation map is the first check, and it decides the scope.**
- **A map is re-taken per hit and never inherited**, a brief and a handover of the same session having been wrong on which section a citer freezes, and a map counted by file hides hits a per-hit map shows.
- **A per-hit map is what says which hit may not be touched**, and it answers the homing question too.
- **A recorded citation map is never a holder**, being the one thing the campaign's own motif forbids reusing.
- **A citer freezing a section does not freeze each of its rows**, and one claiming N kinds of content freezes the shape rather than the text.
- **A citer that defers to a section for a shape freezes the whole shape**, and the section keeps exactly what the citer defers to it.
- **A citer can be right about where a passage belongs and wrong about where it is.**
- **A citer that names a correction as owed is a cut instruction, not a freeze.**
- **A verbatim citer can license the cut of the sentence it quotes, and the tense is what decides**; a citer's present tense froze a measurement whose own subject had moved.
- **A citer that says the target "records this standard" freezes the standard even when the citer is the better copy.**
- **A citer's quotation marks can hold a paraphrase**, and a citer can name a form rather than a title.
- **A citer falsified by a cut is repaired in the citer**, and a cut can repair a dead file name rather than keep it as record, where a pending command keeps its own.
- **A protected passage's antecedent is protected with it.**
- **An ordinal cited from outside freezes a list's numbering**, so executed steps collapse to one line each rather than disappearing: the remedy is keeping the ordinal, never repairing citations afterwards, and the note that carries such a list says so in its own head so a later pass does not renumber.
- **A stale ordinal is repaired in the citer**, an ordinal grep over the citers is read rather than counted, and a freeze list can grow on re-derivation or on a second surface rather than a second citer.
- **An owed record is a reason not to cut, and checking cost one grep.**
- **A passage can cite a `DEFERRED.md` row that no longer exists**, and a cross-reference to a conditional step that has since run is executed.
- **A cut can remove someone else's citation**, and cutting a list orphans what its readers still name inside the same file.
- **The file that owns a ruling owns the evidence for it**, even when the importing file holds a finer copy.
- **Obeying "Cite by name" can create a pass's only dangling hit.**
- **Where every dated section title is quoted by a citer, a pass removes no heading at all.**

### What a cut breaks, and what the cut writes

- **A reference to an internal enumeration is invisible to a check on names**: what a cut breaks is a reference to a part of what it cut, never to its name, and a dangling one is always a reference into a block the same pass cut.
- **Rename, deletion and rewrite are the same operation as far as references are concerned**, a verbatim quote broken by a rewrite and a block renamed rather than cut each breaking a citation.
- **A reference broken by a deletion is inlined, repointed or left as record**, and which of the three is the arbitration.
- **A cut orphans a deixis, a determiner, a bare flag, a bare cardinal, a title, a count or a figure's home**, each visible only in the prose the cut left behind.
- **A positional pointer drifts before any cut**: "the next section", "the previous section" or "the last item of « Open »" goes wrong on every later insertion, three having drifted unseen in one note written over two days, and no check on names sees one, so the pass reads each "next", "previous", "above" and "below" against the outline and repairs it to a heading name.
- **Cutting a numbered list to some of its sub-bullets orphans all of them**, and cutting a headline orphans the bullet that criticised it.
- **A cut takes the definition of a term the surviving frame still uses.**
- **Two references to a cut heading can resolve against each other, so nothing ever dangles.**
- **The replacement sentence is where a pass overclaims**, a compression widening a claim past the facts, a rewrite carrying a dead conditional forward, a frame claiming every "step N" of a file named one test.
- **Every defect a pass makes is in the prose the pass wrote, and the reread is what catches it**, which has paid in every pass since the motif was recorded, while the tool stays silent on all of it.
- **What a cut leaves behind is re-homed in the same pass, not only checked**, and restoring collateral is not the repair: checking the artefact is.
- **One cut unlocks another**, the last consumer of a passage kept for one purpose going with the cut that spends it.
- **Cutting an executed section also removes the stale references it carried.**
- **A quotation with no cue word before it is invisible to a check on names**, so every double-quoted span of 12 to 120 characters is swept on its own with `rg -F`; on a file made of quoted prose the sweep is read by sorting the misses, never by counting them, and three citations that had never resolved came out of one such sweep.
- **That sweep passes its span with `-e`, or every span opening on a dash reads as an `rg` flag and comes back a miss.** On 2026-10-15 it reported 16 phantom misses on one file, all of them `--seal` and `--only` bats titles that were in the suites; the tell is that the misses share a prefix.
  A sweep whose misses cluster on one shape is a bug in the sweep before it is a finding.
- **A reference can fail to resolve on capitalisation alone.**

### `refs-lint.py`

- **A 0 on dangling says the names it tested resolve, never that a claim is sound**: it resolves a name and never a figure, a sha or a superlative, and no count carries forward, each falling as a file shrinks.
- **The tool tests outward references only**, so a file whose references leave the corpus is its blind spot, and the enumeration pass is blind on the file that most needs it.
- **Its `CORPUS` is `("*.md", "*.bats", "*.sh", "*.py", "*.lua")`, so a `.qmd` and a `.yml` are never read**: citing a rendered document's section heading or a declaration key reads as dangling unless some `.md` of the project happens to name it too. Measured 2026-11-02 on eds-prise, where « Sources de données » resolved through the design notes that cite it while « Variable de confusion », which no note names, did not. The remedy is to describe the section instead of quoting it.
- **A backticked name living in another repository reads as dangling, and stays**; a record of a false positive is a holder, so the reference that causes it stays too.
- **A second holder anywhere in the corpus silences the check for a name**, so a before-and-after is taken on the file in place and never on a copy.
- **A rename or a repoint moves the count of tested names without breaking any**: a title falling under the twelve-character window stops being tested, a pointer moved to an unquoted name loses its test, and a rewording that puts a cue word before a quotation adds one, so a count read alone credits the whole move to whichever cause comes to mind first.
- **The catalogue of what it gets wrong is in § "The check after each cut"**, and it is read in one glance rather than counted.

### How a pass runs, and what a record costs

- **Cut by block, not by clause**: ten edits for 600 bytes is where a pass stops.
- **Neither size nor share picks a target**: the shape to look for is a note whose content sits in a rules file or an artefact written in the same lot, prunable to a frame from the day that lot lands.
- **One short line beats amending a third file.**
- **A user's "regroup what matters or delete" is an instruction a note can absorb**, and quantifying the loss before writing the fold is what keeps it from silently downgrading every figure that rested on the deleted files.
- **A status block gets shorter and more accurate in the same edit by being stated in the negative.**
- **A verbatim citation dictates the wording of a block the pass rewrites from scratch.**
- **A trade can be voided by the pass's own earlier cut**, and one verification can split two ways in the same pass.
- **A dated defect list reduces to one line an item.**
- **A faux ami moves rather than goes, and the move was four words.**
- **A motif recorded inside a file does not bind the records written after it**, nineteen of them having opened on the very figures a motif recorded a day or two earlier had withdrawn: nothing reads a record at writing time, so what a pass measures there is the motif's half-life.
- **A record's price is read from its own commit**, never from the difference between two readings, which credits it with every commit that fell in between; comparing two passes means measuring both the same way.
- **A reading series is pruned twice, and the second pass follows it out of the section it lived in.**
- **A handover's claim is withdrawn rather than acted on wherever the pass cannot verify it.**
- **A byte ceiling on the target's write hook dictates the order of the pass**, every edit having to be net-negative until the file is under it: a frame repair that costs bytes, an orphaned cardinal being the usual one, is refused when it is made beside the cut that orphaned it, so the deletions all land first and the prose the pass wrote is repaired last, after the ceiling is met. Met on `quarto-hebstr-doc/.claude/PLAN.md`, 118,590 bytes against a 20,000-byte ceiling: a "Trois voies écartées" left facing two routes had to wait for four further cuts before it could be written as two.

## The check after each cut

A cut breaks references, and attention does not catch them.
A mechanical sweep does, and since 2026-09-30 it is `bin-gate/.local/bin/refs-lint.py`: it reports the named references of a target that resolve nowhere, then lists every reference to an internal enumeration, which a cut breaks without breaking any name.
Run it after every cut, not at the end: without it, two references out of three cuts went through unnoticed, and once it was in place it caught two more within the second, both renames rather than deletions.

Its false positives are stable, few, and of five kinds, so a run is read in one glance: a name that resolves in a test title or in the `opencode` `AGENTS.md` mirror, a Claude Code doc section cited with its URL, a fragment of prose in quotes, a name quoted precisely because it is dead, which is most of this file's own hits but not its alone, and a quoted title under twelve characters, which falls outside the span window so the text from its closing quote to the next opening one is tested instead, fixed by ordering two titles so the long one comes first.
`DESIGN-CADRER.md` reported one of the dead-name kind until 2026-12-08, the project-section pointer its correction B1 replaced with a global rule.
Writing that name out here, to document the case, silenced the check for it: the hit vanished from `DESIGN-CADRER.md` the moment this paragraph quoted it, and came back when the quotation was replaced by this description.
Second occurrence of the false negative below, caused by the very attempt to record the false positive.
**It has a false negative too, found on 2026-10-01:** the tool resolves a name found anywhere in the project, so quoting a dead name in a second file silences the check for it.
The four of the kind above went from reported to clean when a `.claude/PROMPT.md` written that day listed them verbatim as examples, and came back when it stopped.
Never quote a dangling name outside the file that owns it, and read a sudden drop to zero as a second holder rather than as a repair.
**Third occurrence, 2026-10-13, and a trap for the before-and-after:** a session checking whether its own cuts had added hits copied the `HEAD` version of this file beside the live one and linted the copy, which reported 0 against the live file's 4.
The copy was the second holder, so each file silenced the other on every name both carry.
A before-and-after is taken on the file in place, never on a copy sitting in the same corpus, and when that is awkward the cheaper answer is to grep each reported name yourself with the owner excluded, which is what settled it here.
**Fourth occurrence, 2026-11-02, and it is the variant "Never quote a dangling name outside the file that owns it" did not cover:** a second quotation of the dangling name *inside the owning file itself* silences the check too: the first clause of the `check()` predicate is `text.count(name) < 2` over the target file, and it fails before the corpus clause beside it is ever reached, so a note that documents its own dead reference loses the hit on it without any second holder.
The dead-name kind of false positive is why the tool gates nothing and stays hand-run: on the file that records deletions, every record reads as a dangling reference, which is what all of this file's own hits are.
No count carries forward, each falling as a file shrinks.

## The criterion is now a rule, the root carrying one clause and the scoped file the whole test (decided 2026-09-30)

**Decision.** The `/design` held until the pruning was over ran on 2026-09-30, its approved form is split by the routing test of `rules/claude-files.md`, and `0eb3760` carries it.
The "Plans and tracking" bullet of the global `CLAUDE.md` gains "deleting is half of updating, by the criterion of `rules/claude-files.md`", paid for by dropping its four examples of a decision accepted in conversation.
The "Content" section of `rules/claude-files.md` gains four bullets: the criterion at the top of this file, the reserve it protects, the artefact motif together with the homing of a fact that has no other holder, and the name check after each cut.
No figure from the passes went into the rule, and the motif list above is where what each pass removed has gone.
The root clause is a deliberate exemption from the section 3 check of `skills/commit/agents/verifier.md`, which fires on a root passage naming a mechanism written in the same session: the "keeps nothing, not even a sentence naming the hook" clause of the routing test belongs to its step 1, a deterministic mechanism, while a `paths:` rule is step 2, and the "+ root" rows are the precedent.
A later pass that refiles it should read this paragraph first.

**Why the split rather than one file.** The precedent is the five rows of "Where each block goes" in `.agents/design/DESIGN-INSTRUCTION-ROUTING.md` whose Step ends in "+ root": the detail goes to the rule its trigger loads, the root keeps one line.
The root bullet is what fires the behaviour and is read every turn, so leaving its sign positive would state half the rule, while `claude-files.md` loads on a `Read` of a Claude file and is injected by `inject-rules.sh` on the session's first write to one, which is when a cut is decided.

**Rejected.**

- **Everything in `claude-files.md`, the root untouched.** The root would keep prescribing an addition alone, and the injection reaches the model at the `PreToolUse` of an Edit it has already composed.
- **A check in the verifier**, symmetric to section 5 of `skills/commit/agents/verifier.md`.
  One pass already costs 577 to 816 s and has its own `/design` pending on that cost; the criterion is arbitrated rather than mechanical, so a blank-context subagent would file noise on a plan of that size; and the verifier reports without ever cutting.
- **A `prune` skill holding the motifs, the two files keeping a pointer.** A skill is invoked rather than triggered, so the everyday case of a session closing a step stays uncovered, and the condition set that day was that the skill comes after, and only if the work delivers, which the campaign met on 2026-10-16.
  What this entry does not close is the procedure, approved on 2026-10-16 in the last section of this file: the motifs stay here and the criterion stays in the two always-loaded files, and the skill carries the order of the pass alone.

**Open.** The mechanical form is `bin-gate/.local/bin/refs-lint.py`, which `rules/claude-files.md` names, pinned by `_meta/tests/bin-gate/refs-lint.bats`.
The gate half of that plan is dead and is not to be re-proposed: the tool reports a false positive on every deletion this very file records.
The weakest assumption of the approved form was that a criterion in prose produces deletions at all, which the thirty-seventh reading, in the section below, answers no.
Over-firing has a backstop (the verifier flags a false claim); under-firing has none, since the additive half is the habit.

**How a reading of the notes' line count is taken**, for the series of numbered readings this file ran: lines added against deleted over the `*.md` of `.claude/` between two shas, under two exclusions: `pdf-tables-eval/`, one decision rather than a pass, and the prompt buffers (`PROMPT*.md` when the series ran), whose resting state is empty.
A reading is bounded by a sha and never by `HEAD`, states a commit count filtered by the same pathspec beside the bare one, and counts the commit that lands it when it predicts where it will land.
The count is blind to a rewrite that removes no line and to a homing move out of the corpus, and a pass is priced by its own commit rather than by the difference between two readings.
What the series established is that **the campaign count prices the corpus and not the method**, the growth between two readings being written by ordinary sessions, and this file's records were at one point the second-largest grower.
The thirty-seventh and thirty-eighth readings are in the section below; the others are cut and the ordinals left as they were.

## The procedure becomes a user-level `prune` skill while the criterion stays a rule (decided 2026-10-16)

**Decision.** The pass gets a skill, built the same day at `claude/.claude/skills/prune/SKILL.md` and stowed as a single directory link, invoked as `/prune`.
The criterion stays in the global `CLAUDE.md` and in the "Content" section of `rules/claude-files.md`, and the motif list stays in this file: the skill carries the order of the pass and nothing else.
The skill states the procedure the user approved that day; what follows is what it does not carry.

- **Why the memory store stays out, beyond what the skill's `description:` says**: it has a mechanical backstop the notes do not have in the `inject-rules.sh` deny, and "Fourth pass: the sweep under the admission criterion" of `PLAN-TRIAGE-MEMORY.md` established that a body prune cannot move the dimension the ceiling counts.
- **The skill is user level**, ruled by `DESIGN-AGENT-SKILLS.md` § "Where a skill the user writes goes is decided by its coupling to this machine": its load-bearing steps read this machine's corpus (`refs-lint.py`, pinned by `_meta/tests/bin-gate/refs-lint.bats` and present on no other machine, the motif list above, `~/.claude/memory/` as the homing destination), and a marketplace `workflow:prune` would have to ship or discover the tool and could defer to no motif list at all.
- **The mechanical half stays deferred.** Folding the per-hit citation map, the quoted-span sweep, the structure count and the survivor comparison into `refs-lint.py` or a sibling was costed and deferred: the sweep is two lines of prescription in the skill, and nothing would consume a second tool except the pass itself.

**Why the rule alone was not enough, and the reading that settles it.**
The approved form's weakest assumption, in the `Open` paragraph above, is measurable from `42fb9ab` on, and the thirty-seventh reading answers no.
Over `42fb9ab..47876d6`, 2026-09-30 to 2026-10-15, `*.md` under the two exclusions: 5,053 added against 5,466 deleted, net 413 *removed*, over 161 commits filtered and 168 bare.
Classified by commit over the same span and pathspec: 27 whose subject names a prune, net 1,855 removed; 90 net-positive, 1,473 added; 32 net-zero; and twelve other net-negative commits totalling 31 removed, of which the largest at 11 lines is `109d7fe`, the commit that opened the campaign, five are `DEFERRED.md` row closures the plan-upkeep rule already mandates, and the remaining six are a `panache` repair and five one-line corrections.
**So the criterion in prose, net of the campaign's own commits and of row closures, produced ten lines in sixteen days, against 1,855 from the invoked passes.**
Under-firing is measured rather than suspected, and the invoked procedure is the mechanism that cuts rather than a workaround for a weak rule.
Classifying by commit subject is a proxy for which session was a pass, and it was read rather than counted: the 39 net-negative subjects were listed in full before the split was taken.

That does not contradict the `Rejected` entry above.
"The everyday case of a session closing a step stays uncovered" holds, and it is what the rule must keep; it is no reason to withhold the order of the pass from the one mechanism that fires.

**Rejected.**

- **Do nothing, the rule plus `refs-lint.py`.** The reading above: the mechanical half ships, the criterion fires every session, and together they cut ten lines unprompted.
  The procedure was also rebuilt from scratch by every pass, the three-phase order having been invented on the one project repository on 2026-10-13.
- **A skill plus a harness trigger proposing a pass at a threshold.** The only approach that attacks under-firing instead of waiting for the user, and it fails on its own terms: the threshold is the figure this file says does not pick the target, share no longer picking it, and an addition to the always-loaded set has to name what it displaces.
  It is the dead gate half re-entering by another door.
- **A growth ratchet on the staged file**, refusing further growth of a note already over a watch threshold, which would mechanise "a tracking update deletes as well as records".
  Rejected 2026-10-31 on the premise test, with the backlog row of 2026-09-30 that had carried it since, no mechanism capping growth being true and deciding nothing.
  **Thirty-eighth reading, over `47876d6..119680a`, 2026-10-16 to 2026-10-30, `*.md` under the two exclusions: 1,515 added against 1,036 deleted, net 479 *added*, over 63 commits filtered and 63 bare.**
  So the direction after the campaign is additive, at about 32 lines a day spread over 29 notes, under one line per note per day.
  The distribution is flat over the fortnight: 6 notes over 40 KB against 7 on 2026-10-13, 9 over 30 against 8, 11 over 20 against 12, and one alone over 100 KB, `DESIGN-COMMIT-GUARD.md` at 167,435 B against 164,538 at `47876d6`, so 2,897 B over the fortnight.
  The drift a ratchet would catch is therefore that one, where the case it would matter in is the one the invoked pass demonstrably takes, `PLAN-SESSION-DISCIPLINE.md` going from 236 KB to 62 KB.
  Its watch threshold is also the figure this file says does not pick the target, which is the ground the harness-trigger entry above fell on.
  Cross-model L1 agreed on the day's figures; it was briefed on an unfiltered net 431 over a `--since` bound, which this reading restates under the pathspec and the sha bounds the series requires.
- **A tool and no skill**, the mechanical sweeps in code and the arbitration left to the user.
  It covers one step of six while every deciding step stays arbitrated.
  Kept as the deferred mechanical half above rather than refused.

**Weakest assumption.** That a procedure derived from thirty-six dotfiles passes transfers to another repository: if it fails, it fails as the inventory step having nothing to read, and the repair is a scope clause rather than a redesign.
Prune-labelled commits have landed since on `eds-prise`, `R-hebstr`, `quarto-hebstr-doc` and `eds-avc` (their nested `.claude/` histories, read 2026-12-08), and no verdict has been drawn from them.
