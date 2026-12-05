---
name: unslop-comments
description: Use when the user types `/unslop-comments [<path>...]` to clear the comments of source files.
disable-model-invocation: true
---

# Clearing the comments of a codebase

The pass takes the paths of the invocation, the project root when none is given, and returns code whose only comments are the forms that stay, with what the others carried moved to where it belongs.
The rule it applies is "Comments and code text" in `rules/code.md`.

Conduct the conversation in the user's language, whatever the language of this text.
A tracking note keeps its own language.

Nothing is edited before the user has validated the table of fates.
"Nothing to clear" is a complete result.

## 1. Take the inventory from the detector

Give the paths as absolute paths, which the later steps reuse:

```
comment-lint.py <path>... | rg ': candidate: '; echo "status=${PIPESTATUS[0]}"
```

Status 0 means no candidate, 1 candidates, 2 that some file was not analysed reliably, with or without candidates, or that the call itself was refused, a missing path for one.
The detector is the only source of the inventory: no regex search for comments, no other comment tool.

Tell the user what the run left out: the trees under `skipped (vendored)`, the counts under `not analysed (unknown language)`, and, for a directory argument, what it passes over without a word: the `.bats` suites, configuration files and git-ignored files, scanned only when named, and the symlinks.
Keep the candidate count of the summary line, which step 3 has to account for.

When the flagged files are too many to read whole in one conversation, say so before reading and propose parts by directory, each part running steps 2 to 7.

## 2. Read each flagged file whole

Read every file holding a candidate and every file reported `unreliable`, from start to end.
In an unreliable file, the reading is the inventory: list the comments seen there.

Compare each reading with the whole output for those files, the `allowed` lines that step 1 filtered out included:

```
comment-lint.py <file>...
```

Note as you go the two defects of the detector, which step 7 records: a comment it listed neither as allowed nor as candidate, and a candidate that is not a comment.

For each comment, settle two things before giving it a fate.

**Does anything read it?**
Check whether the file reads its own source (`$0`, `BASH_SOURCE`, `__file__`, `readLines`), whether anything searches for its text, a test included, and whether its shape is a tool's marker (a managed block delimiter, an editor region, a coverage or security pragma), in which case the tool's documentation decides.

```
rg -n --hidden --no-ignore -g '!.git' -F -e '<comment text>' <repo>
```

**Is what it says true?**
Check a reason against the code, a run or the documentation before it moves anywhere: a comment can name the wrong cause, and a tracking note can already repeat it.
A reason that cannot be checked is shown to the user as unchecked, and is never written as fact.

## 3. Give each candidate a fate, and the user validates the table

```
Fate    When                                                      The row names
delete  restates the code, is false, is commented-out code,       which of these, and the holder
        or is already held elsewhere
note    a reason a reader would need, checked                     the note and its section
rule    a constraint that binds beyond this code                  the target, by the routing test
                                                                  of rules/claude-files.md
fix     the code can carry it (a name, a test, a message),        the change to the code
        or the comment exposes a defect
keep    something reads it, or a rule excepts it                  the reader or the rule
```

A reason with no note to receive it gets a proposed new note, never a place back in the code.
Work still owed that a comment records goes to a tracking note, never to `TODO.md` or `CALENDRIER.md`.
A false comment's row also names every other place that repeats the claim.
Commented-out code is said to be so, since a disabled line can be a switch the user flips.
In a `.bats` suite, what `rules/code.md` excepts about the harness is kept.
Perl POD has no ruling: ask.
Vendored and generated files are not edited.

Present the table in the conversation, grouped by file, one row per candidate or per run of consecutive lines sharing a fate, with line numbers and enough of the text to judge.
Every candidate of the inventory is in exactly one row: give the count and compare it with the detector's.
A comment the reading alone found gets a row too, marked as such and left out of that count.
Then stop until the user has ruled.

## 4. Before the first edit, take the baseline

Copy every file about to be edited, byte for byte, into a new empty directory of the session scratchpad.
This `cp` is the one shell write of the pass: it authors nothing, and a copy retyped through `Write` would prove nothing.
The absolute paths keep each file's name, which `--verify` reads the language from.

```
cp --parents -t <before-dir> <file>...
```

Say which of these files already carry uncommitted changes.

Find what can settle the cleanup, file by file, and run it now:

- the project's test suite, when it runs the file;
- otherwise compiled output built from the file (a rendered document, compiled CSS), kept aside for comparison, and built twice to learn what differs between two builds of an unchanged source.

A suite that never runs a file, or an artefact not built from it, settles nothing about it.

## 5. Apply the removals

First write the notes and rules, so that no reason exists only in a deleted line.
Then remove the comments with `Edit`, following the `delete`, `note` and `rule` rows only.
The `fix` rows wait for step 7, so that the proof of step 6 bears on removals alone.
A formatter hook may rewrite the whole file after an edit.

## 6. Prove each file

```
for f in <file>...; do comment-lint.py --verify "<before-dir>$f" "$f"; echo "status=$? $f"; done
```

- **`identical` (0)** does not settle the file on its own: `--verify` has given false `identical` verdicts, and nothing shows that none is left.
- **`differs` (1)**: read `git diff --no-index <before-dir><file> <file>` hunk by hunk.
  It can be wrong in the safe direction on a Typst file, a `.bats` suite or a comment on a heredoc line: there the file holds if every hunk removes comments and whitespace alone.
  A hunk that changes code, a formatter's included, is shown to the user, who keeps or reverts it.
  Check in the same reading that no shebang, directive, API documentation or shell file header comment went or moved, since their places are not compared once another difference is reported.
- **`differs: added` or `moved`**: a comment became a directive, API documentation or file header, or changed place, because another went.
  Read what now obeys it, and restore or repair when the behaviour changed.
- **`differs: removed or edited`**: one of those comments was touched: restore it.
- **`unproven` (2)**: read the diff the same way.

Then run again what step 4 ran, for every file, and compare with the baseline.
A failure or a changed artefact the baseline does not explain is investigated before anything else.

A file with neither a test suite nor compiled output is **not settled**, whatever `--verify` answered: say so by name.

Run the inventory of step 1 again: what remains is the `keep` and `fix` rows.

## 7. Apply the fixes, report, record

Apply the `fix` rows as ordinary code changes, each removing its comment, with the gate of their `rules/<lang>.md` and their tests.

Report the count per fate, then for each file the `--verify` verdict, what else checked it, or that it is not settled.

Record the pass under "Triage passes" in `~/dotfiles/.claude/DESIGN-UNSLOP-COMMENTS.md`, which the hook planned there waits on: date, repository, files read, comments missed (apart for those in files reported unreliable) and non-comments reported.
Describe a miss by its language and form, never by quoting the project's text, that repository being public.
A detector defect, a `keep` for an unknown marker included, is reported and not repaired during the pass.
