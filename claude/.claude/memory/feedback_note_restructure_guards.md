---
name: Guards against silent damage from an edit
description: An Edit whose old_string ends at a line's end and whose new_string is empty also eats that line's newline and merges it with the next; outside Markdown, Edit drops a trailing space of new_string and glues tokens, a bats case list losing cases while green; and a whole-file rewrite of a note needs a snapshot plus a character-level comparison of the passages meant to survive. All measured
metadata:
  type: feedback
---

The line and rewrite guards apply to a file whose structure is carried by its lines: a `PLAN.md` of one-line items, a `DEFERRED.md` table, an index, a checklist.

**An empty replacement at a line's end consumes the newline.** Measured twice on 2026-10-14, in the scratchpad, on a three-line list: an `Edit` whose `old_string` ends exactly at the end of line 1 and whose `new_string` is `""` left `- [ ] item one- [ ] item two.` and a two-line file. The same edit with a one-character replacement (`.`) kept the three lines intact. So the trigger is the empty replacement, not the position. When cutting a trailing clause, either keep one character of the sentence in the replacement, or re-split afterwards. Incident: two items of `claude-code-plugins/.claude/PLAN.md` merged this way during the prune pass of 2026-10-13/14 and the diff read as a plausible deletion.

**Count the structure after any such edit**, because the diff does not show it: `rg -c '^- \['` for a list, a column count for a table. That count is what caught the merge above, after the character-level diff had not.

**A whole-file rewrite needs a snapshot and a comparison of the survivors.** Rewriting a pruned note in one `Write` is several times cheaper than dozens of exact-match edits, and `Edit`'s loud failure on a mismatch is exactly what it gives up: a passage meant to survive can come back altered with nothing failing. Copy the file aside first, then after the write compare the kept passages character by character and print which ones are byte-identical, rather than trusting a reread.

**Outside Markdown, `Edit` drops a trailing space of `new_string`.** Measured 2026-12-08 on a `.bats` and a `.txt`, an `.md` keeping the space: with `old_string` and `new_string` both ending in a space, the result holds `'z''b'`. In `git-write-guard.bats` three insertions into `for c in 'a' 'b'; do` lists glued two cases into one word each, which still got the expected verdict, so the suite passed 119/119 with cases lost; only reading the diff showed it. End both strings on a non-space character, and after inserting into a one-line list compare its items with `HEAD` (only additions expected) before trusting a green run.

**Why:** all three failures are silent. Those of a note land in a file whose readers are future sessions, where a merged item or a drifted sentence is read as the record rather than as damage.

**How to apply:** on a note whose lines are its items, prefer a non-empty replacement, verify with a structure count after the edit, and when the pass rewrites the whole file, keep the snapshot until the survivor comparison has run. Related: [[feedback_edit_tool_unicode_escape]], [[feedback_line_number_cross_refs]].
