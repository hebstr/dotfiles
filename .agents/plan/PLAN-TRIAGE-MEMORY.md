# PLAN-TRIAGE-MEMORY.md

What still binds from the memory passes, from the triage of 2026-09-22 over the 114 files of `~/.claude/memory/`, framed in `PLAN-SESSION-DISCIPLINE.md` § "Third pass", to the creation gate of 2026-11-14.
The canonical store is versioned in `dotfiles`, its file count re-derived with `git ls-files claude/.claude/memory` rather than read here, so what the passes removed from it is read back in its history, `ee86678`, `1517137`, `653dc17` and `1464c2c` for 2026-09-22: that is what allows pruning their verdict tables. The legacy stores of 2026-10-13 were not versioned, so the verdicts on their deleted files are read in this note's own history.
Five headings are cited from outside the note, so renaming one repoints its citers in the same edit, the map re-derived 2026-12-08: "A non-parsing frontmatter costs nothing while the native recall stays off" (the memory-pass bullet of `PLAN-SESSION-DISCIPLINE.md` § "Open points", and `rules/memory.md` § "One store" for the file rather than the heading), "Index lines too long" (`rules/memory.md` § "One store", `DESIGN-INSTRUCTION-ROUTING.md`, and the Table paragraph of `PLAN-SESSION-DISCIPLINE.md` § "Third pass"), "Body prunes of the third pass" (that memory-pass bullet), "Fourth pass: the sweep under the admission criterion" (`DESIGN-INSTRUCTION-ROUTING.md`, `PLAN-SESSION-DISCIPLINE.md` and `PLAN-PRUNE-OBSERVATIONS.md`) and "Fifth pass: the legacy harness stores (2026-10-13)" (`claude-code-litrev/.claude/PROMPT.md`).

## Deletions: ten files go

Applied on 2026-09-22 on the user's validation: the ten files, their coverage evidence and the repointed links are in `ee86678`.
The two merges came before the deletion: the third-party scope became a bullet of `feedback_prose-lint-write.md` § "Scope", the threat model the "Threat model on the multi-user servers" paragraph of `feedback_review_severity_shell_installers.md`, each time without the "likely HPC" and without the advice to pin the installer's URL, advice that `rv-update` contradicts: neither is to be reintroduced.
The check as it then stood excluded the files git ignores, which `feedback_rg_misses_gitignored_trackers` now holds.
The R-hebstr CI item, the one live remainder of `project_review_workflow_backlog.md`, was carried over nowhere.

## Fact corrections

Applied on 2026-09-22, every fact re-verified against the evidence before the Edit: thirty corrections, in `ee86678` and `1517137` and in the memories themselves, several of which the fourth pass took up again (`feedback_r_environment` in particular, whose `.rv$sync()` state was wrong on both sides).
Two decisions outlive the table:

- `..._shell_installers` keeps its hooks section, which does not move to `..._claude_config`: both files are selected on the same hooks path, and another session was writing there the same day. Its `set -euo pipefail` exclusion is narrowed to the context injectors.
- `..._hebstr` keeps its two dead citations named (`PLAN-cran-globalenv.md`, `PROMPT-CONTINUE.md`), with the mention that they no longer exist, in order to keep the source of the author's decision. This is the decision on which the fourth pass refuses a cut, § "Batch 3".

## Body prunes of the third pass

Memory bodies rewritten on 2026-09-22; the cuts, the sizes and the pre-rewrite checks are in `653dc17` and `1464c2c`.
What is left of it and does not re-derive from the diff:

- Sixteen frontmatters were invalid YAML (a `: ` in an unquoted value, five of them written by this pass): all quoted on 2026-09-22, `yaml.safe_load` then passing on the 104 files. The fix did not hold, eight frontmatters refusing it again at the sweep of 2026-10-09: the quoting is worth a mechanism rather than a pass.
- The operator traps taken out of `..._edscrib` are deleted and not carried over.

## Index lines too long

**Cap in force since 2026-10-04: 130 bytes per whole line, including the `- <file>.md: ` prefix.**
That is where the harness's two caps meet (200 lines at 130 bytes make about 26,000 against a 25,000-byte cap): below it, lines stay unused; above it, the byte cap bites with half the lines still free.
It replaces the 200-character threshold on the description alone, set on 2026-09-22, which the lines' drift carried to 98 % of the byte cap.

Each line is derived from the target file's frontmatter `description`, never from the index line in place, which is the thing that drifts.
The frontmatter keeps the long form for whoever opens the file: shortening the index removes a duplicate, not a piece of information. What reads that long form today is a reader rather than a selector, the native recall being gated off on this account, which "A non-parsing frontmatter costs nothing while the native recall stays off" below settles with what would change if the flag turned on.
Two standing refusals: do not merge the `feedback_review_severity_*` entries as a family, whose recall is by target and where a merged file would load every calibration at every review; do not raise `--index-bytes` or `--index-lines` of `instructions-budget` past 25,000 and 200, which would change only what the check reports, both limits belonging to the harness.

## Outside memory, noted in passing

- `~/Documents/packages/skills/.claude/DEFERRED.md`, the repository then named `claude-code-plugins`, says that the per-bucket rates of the blindspot pass of 2026-09-20 stay in `feedback_audit_walkthrough.md`, which holds them alone.
  That memory keeps only one (11 of 11, 2026-09-20) and makes it a rule never to cite a bucket's rate without saying what the judge was seeing, so the pointer is false, in another repository: left to the user, read again on 2026-12-08.
- `~/admin/pro-ordo/.claude/DESIGN.md` says `mssante` where the template's parameter is `email` (`project_ordo_typst_template`): left as it is on 2026-09-22, still so on 2026-12-08.
- The scope filter of `orchestrator.md` reads the description of every `review_severity` file at every walkthrough, whatever the target: that is the ground of the refusal to merge them above, and § "Batch 3" measures it.

# Fourth pass: the sweep under the admission criterion (2026-10-09)

Step two of the pass framed in `DESIGN-INSTRUCTION-ROUTING.md` § "The store admits a note only when no mechanism already produces the behaviour, and the guard counts index lines", run with the machinery of "Third pass" in `PLAN-SESSION-DISCIPLINE.md`: four read-only subagents on `sonnet`, one per family, every file read in full.

**Step 1 of the admission test admitted all 129 files, so the sweep proposed no deletion**, and the store left it one entry down only because of the single approved merge, `reference_hebstr_gt_table_width` into `reference_table_column_width_layout`.
Pruning a body never changes the dimension the ceiling counts, so a ceiling re-set can draw on no pruning dividend.
This is a fact the framing of 2026-10-06 did not have, and it bears on the margin: the deny message tells a session to prune before adding, and this pass establishes that the entry dimension has nothing to give.

## Batch 1: facts verified false today

Applied on 2026-10-09, 20 corrections over 17 files, 22 lines replaced, `refs-lint.py` clean on each: every corrected text is in the memory it belongs to and in that day's commit.
Two of the twenty left something the correction itself does not carry.
A memory that pins a tool version dates its measurement instead (the arity verdict, since merged into `project_closed_tool_evaluations`, read air 0.11.0 against the 0.12.0 installed, `jarl` and `arity` unchanged), and `..._hebstr`'s "decision D, permet des profils" was never located, so it stays unverified rather than corrected.

## Batch 2: body prunes outside the severity family

**Applied on 2026-10-09**, 27 of the 29 files, each row having named the passage and the holder that establishes it better, per `rules/claude-files.md` § "Content"; the cut text and its holder are in that day's commit.

Three memories were kept against their own citers: `skills/commit/SKILL.md` cites `feedback_commit_sequence_add_all`, `rules/claude-files.md` § Form cites `feedback_line_number_cross_refs` and `rules/code.md` cites `feedback_verify_before_claiming`, each for a detail the memory alone holds, so a pointer in a citer constrains the cited memory exactly as a quoted title does.
Four passages stayed for having no holder at all: the prek stash trap of `reference_git_html_id_filter`, still absent from `_meta/notes/dev/git-html-id-filter.md` on 2026-10-13; the Lit, SglQuoted, heredoc and brace facts of `reference_shfmt_ast_divergences`, the WHY `git-write-guard.jq` cannot carry; the 30-run measurement and the self-matching-glob fact of `reference_claude_code_best_practices`; the `pyvenv.cfg` against `readlink -f` tip of `reference_tool_update_routines`.
One cut was a contradiction rather than a duplicate: `feedback_browser_layout_probe` had Firefox hanging until timeout where `rules/chromium.md` gives `unshare(CLONE_NEWPID): EPERM` misreported as "already running", and the memory now defers to the rule.

Two cuts refused.

- **The md-nesrine re-assert workaround of `project_md_nesrine_render_pitfalls` pitfall 1.** It is resolved at the root in md-nesrine alone, and the same note establishes that the pitfall still bites the siblings: 10 of the 15 `.Rprofile` under `~/Documents` still call `conflicts_prefer` on 2026-10-09.
  Cutting the remedy would leave the diagnosis without a remedy for them.
- **The V8 and `libnode.so.109` paragraph of `reference_gt_reactable_css_theming`.** It is phrased conditionally ("on a machine whose V8 build wants a missing `libnode.so.109`"), so it is a correct conditional fact rather than a stale claim about this machine, and it costs two lines.

One conflict with a verification recorded on 2026-09-22, settled on the current state: the `git check-ignore` half of `feedback_commit_sequence_add_all` was kept then for want of a holder, and `skills/commit/SKILL.md` § "1. Read the actual state" carries it now, so the cut went through.

## Batch 3: the severity family, its own batch

The scope filter, established from `orchestrator.md` § "Load target project memories": at every walkthrough the `name` and `description` of each file of the family are read, and the body only if the description names the target's project, names an artifact kind present in the target, or names neither.
Calibration is injected into the reviewer prompt only for `code`-category reviewers; for a `skill-tool` reviewer the loaded block acts through Step 2b of the walkthrough skill alone.
No step-1 deletion was found: the walkthrough runs from its own cwd, so the reviewer never auto-loads the target project's `CLAUDE.md`, which is why the hebstr, edstr and eds-\* calibrations are not covered by those projects' own rules.

**Applied on 2026-10-09**, 17 of the 19 files, the family going from 159,906 to 151,849 bytes, `refs-lint.py` clean on each: what went was the per-walkthrough tallies, the retired items, the dated "Why" paragraphs and the finding ids, each in that day's commit.
`..._md_nesrine` and `..._profiles_scaffolds` were kept as they are, the second having only a "12 findings, 5 rejected" count not worth a pass.
What stayed for having no holder, and what a later pass meets again: the measured mutants of `..._bats_tests` (`STUB_LOCKED`, the `reco-relance` `strings`, the `GATE_DIR` inversion), item 6's 24 of 27 install triggers found only inside quotes in `..._claude_config`, the probe numbers of patterns 13, 15 and 16 of `..._claude_rules`, the guard-preservation lines of `..._eds_avc` on a project that forbids comments in code, the measurement traps and the gt `tab_style` measurement of `..._eds_prise`, the "Standing rejections", "What to keep flagging" and "Facts established" blocks of `..._edscrib`, the policy and the CRAN, `Suggests` and CI rules of `..._edstr`, and the `car::Anova` quasi-family and `nullfile()` facts of `..._stat_reports_fr`.

**Four cuts the sorting agent proposed and this pass refused, with the ground.**

- **Every "(`<script>` walkthrough, `<date>`)" provenance tag of `..._shell_installers`**, about twenty of them.
  They are the only trace of which pass established each dismissal, which is what lets a later reviewer judge whether the dismissal still applies, and `rules/claude-files.md` § "Content" protects walkthrough blocks.
  Cutting them is the largest single saving in the family and also the one with no holder.
- **Compressing the `commit-stale.sh` seal and carry pair of `..._shell_installers` to one line.** The second bullet carries a measurement no copy holds: all four truncation shapes traced on the read side, each falling back to `changed` or `unsealed` rather than to silence, so the direction of the degradation is itself the guard.
- **The "Method that settled points on this target" bullets of `..._edscrib`**, called generic repeats of the probe-discipline memories.
  They are not: the `filelock` floor sweep, the vendored Streamlit bundle decode, MS-OI29500 18.3.1.13, the `unresolved` guard and `load_frames`, the `{user}` placeholder walk are all specific to this target.
- **The generic "Lessons beyond the patterns" bullets of `..._skill_audits`**, called walkthrough procedure held by `feedback_audit_walkthrough`.
  That file does not hold them.
  Only the "run the walkthrough's final evaluate" bullet was cut, as moot: the Step 3 evaluate went with Ouroboros on 2026-10-08.

**One cut refused on a standing decision.** `..._hebstr` item 1's pointer to `PLAN-cran-globalenv.md` and `PROMPT-CONTINUE.md` stays: "Fact corrections" above records the user's decision of 2026-09-22 to keep both dead citations named, with the mention that they no longer exist, in order to keep the source of the author's decision.

Numbered patterns retired in `..._claude_config` (item 3) and `..._claude_rules` (items 6 and 14) were compressed to one line each rather than deleted, their numbers kept: deleting them renumbers the list and silently breaks every reference to a later pattern, which is the hazard `refs-lint.py` reports as an enumeration reference.

## Batch 4: index lines and frontmatter descriptions

Ten index lines and frontmatter descriptions rewritten downstream of batches 1 to 3, `MEMORY.md` and the frontmatters holding the applied text.
Three things the applied text does not carry.
The five severity descriptions that state a count or an enumeration of the body are the ones the scope filter reads at every walkthrough, so they drift whenever the body is pruned, which is what batches 2 and 3 forced here.
`..._stat_reports_fr` names `md-nesrine` because an R-only md-nesrine target would otherwise skip the file.
One line measured 131 bytes at the write against the 130-byte cap and was re-shortened, so the cap is checked on the composed line rather than on the description.

## Merges

- **The one exception to the family refusal is a pair aimed at one project:** `..._md_nesrine` went into `..._stat_reports_fr` on 2026-10-19, once the ceiling bound.
- Refused on their triggers, one description not recalling both symptoms: the two dbplyr notes, the two pkgdown notes, the three Quarto notes (crossref, include, outside-render-list), the Zotero cluster, and `reference_flextable_grouped_rows` against `reference_table_column_width_layout`.
  The pkgdown refusal is spent: a session that had not read this file merged that pair on 2026-10-26, and the user kept the result, whose description names both triggers.
  The others stand.

## Keep an index line, do not delete

The weakest assumption of "Third pass" bites on two files.

- `feedback_r_environment`: `rules/r.md` carries "Never use `renv`; `rv` replaces it" under `paths: **/*.R`, so a package-management discussion or an `rv add` from Bash escapes it.
- `project_shellharden_dotfiles_normalized`: `format-on-edit.sh` runs `shellharden --replace` on every `*.sh` edit, but the extensionless `bash/` dotfiles miss that case, and the "do not raise it as a finding" half serves review judgment, which fires on no edit.

## Out of memory, found by this pass

- **Withdrawn on 2026-10-09, and not to be re-flagged:** the `Supported: 0` of `_meta/notes/system/ubuntu-26-04-migration-reco.md`, filed as stale by the sorting agent and again by the commit verifier.
  It sits inside `## État au 2026-09-09`, a dated snapshot that "Form" of `rules/claude-files.md` protects as record, and the note's one live mention, criterion 1 of `## Décision`, states the condition to meet (`Supported: 1`) rather than the current state, so it is not false either; the live fact that the flag has fired is carried by `project_ubuntu_26_04_migration`.
- `rules/quarto.md` § "What panache damages" says "verified against panache 3.0.2"; the installed version is 3.14.0 and two of its defects re-reproduced today, so the facts hold and the version label is stale.
- `_meta/notes/docs/pandoc-upgrade.md` documents a system pandoc installed by `.deb`; that package is purged and `rules/r.md` records the single-pandoc decision.
- `_meta/notes/dev/git-html-id-filter.md` lacks the prek stash trap that only the memory holds.
- `claude/.claude/settings.json` keeps `litrev@litrev` at `false` while `~/.claude/plugins/cache/litrev/` still holds a snapshot.

## Not settled by this pass

Claims the sweep could not verify, left as they stand rather than ruled on: the ju-TP2 Windows state (the host does not resolve here), Zotero and BBT behaviours measured on 10.0.3 and 9.0.64 against 10.0.6 and 9.0.68 installed, the SNDS documentation site, the Opus `cyber` classifier cut, Quarto render-time behaviours measured on 1.10.18 against 1.10.19 installed, the Streamlit DOM and Styler facts measured on 1.60.0 against 1.63.0 installed, the harness internals read in 2.1.283 against 2.1.295 installed, the upstream readings of gortex and arity, and the cross-model consensus counts of past review sessions, which no artifact holds.
`reference_nanoparquet_col_select` did not reproduce on two synthetic files at 0.5.1, which refutes nothing: the real file shape may be load-bearing.

# Fifth pass: the legacy harness stores (2026-10-13)

Steps 1 and 2 of the `DEFERRED.md` row dated 2026-06-02, both run that day, the row deleted with them: this section is what remains of it, and it is the single holder of lot C.
Scope: the 46 non-index memory files under the 13 `~/.claude/projects/*/memory/` directories, each read in full and judged against the canonical store, the rules files, the skills and the live code; the 13 `MEMORY.md` indexes and the stub at `~/.claude/projects/-home-julien/MEMORY.md` were outside the count.
Lots A and B were applied on the user's validation the same day, below, and lot C is the one part still open.

## What the whole lot rests on

**Ten of the thirteen project keys no longer resolve to any directory.** `~/Documents/pro/` does not exist: the tree is `~/Documents/{des,m2,packages,sandbox,services}`, so the eight keys under `-home-julien-Documents-pro-` can never be a session cwd again, and `~/.claude/plugins/marketplaces/litrev` and `~/.claude/skills/bookmarks-manager` are both gone.
Only `~/.claude`, `~/.claude/skills/ref` and `~/dotfiles` still resolve, and every project these stores describe moved, most restructured with the move.

**A migration lands as an append into an already-indexed file**, which is what kept the whole lot from costing an index line: the operative ceiling is `index_line_cap` in `inject-rules.sh` rather than the harness's 200, and its deny fires only on the creation of a file the index does not list, so editing an existing memory is unaffected and no verdict proposed a new memory file.

## Superseded and obsolete, 31 files

The per-file verdicts on the 15 superseded and 16 obsolete files, with the judgement calls under each table, are whole in this note at `06d9e36`.

## Unmigrated, 15 files

Nothing else carried these and the fact was still worth keeping.
Eight of the fifteen were migrated the same day into the store, a rules file or a skill file, each as an append into an already-indexed file, so that lot cost no index line; `project_targets` and the transcribe calibration were closed by the user's decision, below.
**The five rows left are lot C, which this file alone holds**: four destined for `eds-avc/.claude/` and one for `claude-code-litrev/.claude/`, each subject to be re-verified against the code at the Edit, all five still open on 2026-12-08.

```
| file | store | what is left, and where it goes |
|---|---|---|
| project_mcpb_packaging | litrev-mkt | `mcpb` and `build-mcpb` appear nowhere in the repo; its only packaging row is `PLAN.md` P6 (PyPI, blocked on naming). A backlog item, so a row in `claude-code-litrev/.claude/DEFERRED.md`, not a memory |
| feedback_quarto_authoring | eds-avc | the skill-first half is superseded by `rules/quarto.md` ("Do not reconstruct Quarto feature syntax from memory") plus `feedback_load_matching_skill`. The residual is the project convention that a callout always carries a title, which `eds-avc/.claude/CLAUDE.md` does not state (grep for `callout` empty) and which `reference_technical_doc_pattern` prescribes only for the hebstr-doc technical-doc pattern. Goes to `eds-avc/.claude/CLAUDE.md` § Conventions |
| project_doc_scripts_issues | eds-avc | all three calls are still there and still undefined: `mkdir(` and two `diffr(` in `docs/scripts/_resultats_pred_prompt.R`, `ggcascade(` in `_resultats_pop.R`; hebstr's 77 exports include neither `mkdir` nor `ggcascade` and `cascade` matches nothing in the package; `auto_exec` is commented out in both `docs/chapters/_setup.qmd` and `docs/scripts/_setup.R`, so the latency holds. `.claude/DEFERRED.md` note 3 covers the same reactivation breakage but names a different blocker (two missing prompt directories) and not these three. Goes into that note 3 |
| project_oracle_zigzag | eds-avc | the topology is intact, split across `avc_collect_eds.R` and `avc_collect_cache.R`, and `name_tbl("DOC")` still yields the study's document table. The project's `CLAUDE.md` carries "Oracle CHU-only" and "DuckDB is the local analytical store" but no size or latency justification, and the push back to Oracle carries no written WHY anywhere. Migrate the rationale and the two standing refusals into `eds-avc/.claude/CLAUDE.md`, correcting the warehouse table name and dropping the absent `avc_query_parquet.R` |
| project_quarto_prerender | eds-avc | no `pre-render:` in `_quarto.yml` (grep count 0) and the wish is in no tracking file. The sibling `eds-prise` has `pre-render: qmd-prerender.R`, so the pattern now exists next door, un-ported. A row in `eds-avc/.claude/DEFERRED.md` citing that precedent |
```

Two rows were closed by the user rather than migrated, and neither is to be reopened.
`project_targets`: the migration was abandoned on 2026-10-13, nothing of the dossier surviving (`targets` absent from the default library and from `rv.lock`, no `_targets.R`, the `targets.md` design notes gone), so reopening it means redesigning it; the standing refusal landed as a bullet of `feedback_review_severity_eds_avc`.
The transcribe calibration was deleted on the recommendation that a review calibration is worth nothing when the review will not happen: the project is alive at `~/Documents/sandbox/transcribe` and all three of its rules keep their subject, but the dotfiles `transcribe` driver retired the prototype, so migrating it would have cost an index line for a review nobody will run.

## Applied on the user's validation, 2026-10-13

41 files deleted and 8 migrated, each legacy item dropped for having lost its subject being named in the append that replaced it, so a later reader does not re-derive it.

**Five non-index files remain under the harness path, all of lot C**, four under the eds-avc key and one under the litrev marketplace key.
When lot C closes, those two `memory/` directories go and nothing else is owed under that path: only the `memory/` subdirectory, never the project key above it, which is the harness's own and holds the transcripts.
Reading one of these paths takes a `./` prefix, the leading dash of the keys making `find` and a bare glob read them as options.

**One residual left deliberately unwritten.** Convention 3 of `mcp-config-conventions`, that editing a plugin's `mcpServers` block needs a Claude Code restart, was not measurable in that session and is not written anywhere.
This paragraph is its only record.
Re-measure before asserting it, against the opposite finding for hooks in [[reference_claude_code_best_practices]].

## Step 2, applied the same day

The harness path left the guard of `inject-rules.sh`: a `Write` under it draws no decision, which is the intended end state.
The deny row of `### Where each block goes` in `.agents/design/DESIGN-INSTRUCTION-ROUTING.md` still names that path and stays as record.

**Lot C was handed over through two prompt buffers, and neither handover closed it.**
The eds-avc one no longer exists on 2026-12-08 and none of its four items was applied, so the table above is their only holder.
`~/Documents/packages/claude-code-litrev/.claude/PROMPT.md` still sits unconsumed with its three: the `.mcpb` row, the two guards that rule 8 of `feedback_litrev_pipeline_patterns` names, and two stale pointers found in that repository in passing (phase 9b of `litrev/SKILL.md` writing memory to a path that has never existed, and row F33 naming an absent `bibliography.py`).
A prompt buffer is not a record, which is why this paragraph is the record.

# A non-parsing frontmatter costs nothing while the native recall stays off (settled 2026-11-06)

The question the fourth pass left open, what a frontmatter that does not parse costs, is closed: nothing today, so the mechanism that item was heading toward is not built on the cost alone. It closes on two conditions that hold together, neither of them permanent and neither of them ours, which is what makes the debt worth watching rather than inert.

**First condition: nothing selects on the `description`.** The native per-turn recall is a selector over exactly that field, and `reference_claude_code_best_practices` records it as gated by a server flag and off on this account, the binary dropping the index from context when it is on. So selection today is the model opening a file off the `MEMORY.md` index, which is what the vendor's `memory` doc describes under "How it works": a topic file is never loaded at startup, and "Claude reads them on demand using its standard file tools". The `description` then has one reader, whoever opened the file, and unparsed YAML is text that reads unchanged. The same page tolerates the failure explicitly for a rules file, loading it "as if it had no `paths`".

Corroborated once on the transcripts rather than taken from the flag alone, read on 2026-11-06 and not reproduced since: every `<system-reminder>` of every retained transcript naming a memory file was grouped by its opening phrase, and each group was a session-start load of `MEMORY.md`, a `paths:` rule load or a tool result, none of them a memory body surfaced per turn. The probe parses each `.jsonl` of `~/.claude/projects/`, keeps the text blocks holding both a reminder tag and a `<category>_<slug>.md` name, and counts the distinct first ninety characters. The window is what `cleanupPeriodDays` retains, seven days from 2026-10-30, so it says nothing about an earlier regime.

**Second condition: nothing writes the frontmatter either.** `stampNewMemoryContent` rewrites a written memory's frontmatter, and not only the `modified` field: `originSessionId`, `node_type: memory`, the `name:` turned into a slug and the `description` quoted, per the same memory. It never fires here because it and its three siblings key on the literal configured path and none follows a symlink, `autoMemoryDirectory` naming the `~/.claude/memory` link while every write lands at the resolved store, which the memory branch of `inject-rules.sh` enforces. Check with `rg -c '^modified:' ~/dotfiles/claude/.claude/memory/*.md`, which finds no carrier. The store nesting `type` under `metadata:`, where the doc's convention is a top-level field, costs as little and for the same reason.

**What reopens it.** The flag turning on, which the binary would show by dropping the index from context, that being the only sign the record names. At that point the files whose frontmatter does not parse are the ones the selector cannot read, and the repair cost scales with how many there are: eight on 2026-10-06, twelve on 2026-10-16, nineteen on 2026-11-06. Re-derive with `yaml.safe_load` over the frontmatter of every `.md` of the store, reading the failing key off the line the error names; the cause is an unquoted `: ` inside the `description` value, or inside the `name` value for two of them, reported as "mapping values are not allowed here" at that colon. The same unparsed-YAML reasoning covers both keys.

So the open decision is not whether the cost is real today but whether to stop the count growing while it is free to do so, a `yaml.safe_load` at the commit gate being the cheap form. That decision is the user's and it is not taken here.
**The count is 18 on 2026-11-08**, measured by `yaml.safe_load` over every `*.md` of the store but `MEMORY.md`, against 0 right after the 2026-09-22 pass quoted the sixteen it found. It would have been 19: the memory written that day carried a `: ` in an unquoted `description` from its creation, and two verifier passes read its index line and its content without parsing its frontmatter, which is what a gate would have caught and a reader does not.

**The residual, unmeasured.** Whether the `/memory` browser parses the frontmatter to list a file. It needs an interactive session and is the user's to check.

# Folds and ceiling re-sets under a bound index (2026-10-23 to 2026-11-09)

The trigger repeats: `instructions-budget` refuses a dotfiles commit, the index being over the ceiling after a note was added.
The shapes to offer the user are folding the new note or another pair into an already-indexed file, dropping the new note, and re-setting the ceiling in the four sites `rules/memory.md` § "One store" names.
`/prune` is not one of them, its `description` excluding the store.
Since 2026-10-26 the user has chosen a fold wherever one was open.

**Choosing a fold.**

- Read the refusals under "Merges" above first.
- The carrier is the file the inbound references name, and where none names either, the one whose subject takes the other.
- An entry whose full trace lives in a `_meta/notes/` write-up loses its measured detail in the fold and keeps only what binds future work, where an entry with no such copy carries its measurements over whole.
  A fact with another holder argues for dropping it, and the user may still choose the fold.
- The merged `description` names every trigger, the filename underselling the file being an accepted cost.

**Folds weighed and refused.**

- `project_typst_skill_evaluation` and `project_litrev_plugin_status` into `project_closed_tool_evaluations`: both carry live operational guidance, which a description telling the reader to take a closed verdict does not recall.
- The `quarto-hebstr-slide` calibration into the `quarto-hebstr-doc` one: two repositories, so the family refusal holds, and the scope filter of `/audit:walkthrough` would load each project's calibration into the other's reviews.
  No fold is therefore open to a new `feedback_review_severity_*` note of another project, which is the shape the store keeps receiving.
- The dbplyr, Quarto and flextable pairs refused under "Merges": their index lines ran 121 to 127 bytes against the 130 cap on 2026-11-09, leaving no room to name two triggers.

**Re-sets.**
A re-set is the user's to authorise, never a session's own call.
The `inject-rules.sh` edit it takes was refused once by the auto mode classifier as self-modification, the hook governing Claude's own writes, and went through on the user's explicit instruction.
150 went to 160 on 2026-10-23 (151 lines, 17,029 bytes) and 160 to 170 on 2026-11-09 (161 lines, 18,295 bytes), every fold being blocked that second day.
Both rest on neither harness limit being under pressure (200 lines, 25,000 bytes) and on the entry dimension having no pruning dividend to give, as the fourth pass established.
170 was kept by the user on 2026-12-07, as a margin below the cut of the loaded index at 200 lines, the compaction nudge being out of reach since memory is written at the resolved path (`reference_claude_code_best_practices`, "The auto-memory directory").
No section here states a leftover margin: re-derive it with `wc -l` on the index against `index_line_cap` of `inject-rules.sh`, whose deny fires above the ceiling rather than at it.

**Owed:** the sweep of the entries no triage pass has read.

# Creation gate on a new memory file (2026-11-14)

On 2026-11-13 the admission test of `rules/memory.md` failed twice in one session, each time at write time and on the writer's own judgment.
Hence three carriers: `inject-rules.sh` asks on every `Write` creating a file of the store, `rules/memory.md` resolves doubt to writing nothing, and the commit verifier names what consumes each addition to a note.

**Rejected.**

- An `ask` on `Edit` of an existing note: too frequent to prompt, the verifier's necessity check covering it after the fact.
- A feedback memory recording the discipline: the three carriers hold it, and such a note would fail its own test.

**Measured on 2026-11-14.** On a memory write the hook injects `rules/memory.md` and defers `rules/claude-files.md` as "not injected (size cap): read <path>" (real hook output, 5,416 bytes).
`ask` on a `Write` was probed end to end with a throwaway file: the hook logged `inject-ask` and the write completed, but whether the harness showed the reason to the user is not established from the session side.
