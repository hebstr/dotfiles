---
name: commit
description: 'Use before proposing any commit, whether the user asked for one or not, and before writing any `git commit`. Also use to close a session: invoke it yourself as soon as every task of the session is done, without sending the user to `/commit` or asking whether to run it. Also use when a Stop hook (`commit-gate.sh`, `ending-gate.sh`) asks for it.'
---

# Proposing a commit

Conduct the conversation in the user's language, whatever the language of this text.

This skill closes out the work in progress, delivers a commit proposal based on the actual state of the repository, then runs it, each call confirmed by the user in the permission dialog.
`git add`, `git rm`, `git mv` and `git commit` are the only git write commands it runs (the `ask` rules of `settings.json` and the `git-write-guard.sh` hook enforce it).
No `git commit` block is written outside this skill: the `Stop` hook `commit-gate.sh` blocks a response that contains one when a file its blocks take changed since the verifier last ran, or was never sealed by it (any stale file when no fenced block holds the commit), or when a source of that check was unreadable and the check could not run at all.

## 0. Close out

In this order, skipping none.

### 0.1 Verifier

1. Read the session's write log and the repository's modified files, and record the stamp value **before** launching the agent:

   ```bash
   bash ~/.claude/skills/commit/scripts/writes.sh
   ```

   The script prints `STAMP_FILE`, `STAMP_VALUE` and `SWEEP`, then the `WRITES` list, which combines the write log with `git status`, because the log sees neither the writes of a session that preceded a `/clear` (the session id changes) nor those made through Bash or by hand.
   `SWEEP` is `yes` on the first pass of the day in this repository and `no` on the others: section 5 of the verifier runs on it. The script posts the dated marker that decides it, so the value is read once, from this call, and copied as printed; a `could not post the sweep marker` notice on stderr changes nothing to the pass, the next one of the day sweeping again.
   It also records the content of every listed file under that stamp value, which the gate and the `git-write-guard.sh` hook compare against: a file whose content is unchanged since then does not count as stale.
   Shell state does not persist from one Bash call to the next: the commands of the following steps take these two values copied exactly as printed, in place of `<STAMP_FILE>` and `<STAMP_VALUE>`.
   Empty list with exit code 0: no write in the session and a clean tree, go to 0.2.
   Exit code 3, with no `STAMP_` line (`CLAUDE_CODE_SESSION_ID` empty or unusable): say so, and still run the verifier on the listed files, without a stamp; the gate will block again the next time commit blocks are delivered outside the continuation it triggered, inside which the marker it wrote when blocking makes it exit 0, and that is the intended behavior.
   Exit code 1 (`git status` failed, or no git repository from the current directory): say so. If the working directory has drifted out of the project's repository (a `cd` persists across Bash calls), `cd` back to the project root and rerun the script. Otherwise run the verifier on the printed list, which then holds only the write log.
2. Read `agents/verifier.md` (next to this file) and launch a `general-purpose` agent **in the foreground, on `sonnet`**, whose prompt is that file followed by `REPO` (the git root), `WRITES` (the list above), `SWEEP`, `STAMP_FILE` and `STAMP_VALUE`.
   The model is pinned in the call, never inherited: without it the verifier runs on the parent's model at the global `effortLevel`, which made this gate cost about three times what it costs on a pinned model, for a pass whose duration does not follow the size of the change.
   A fresh context is the whole point of this step: give it no summary of the session and no opinion on what is up to date.
3. Apply its findings with Edit, one at a time, after checking each one: a finding the check disproves is dropped, and named as dropped.
   A finding that calls for a change to code rather than to tracking is not yours to apply: report it to the user.
   A finding that deletes a file (a memory note, with its index line) is applied with `rm` on the exact path and an Edit of the index, since Edit cannot delete: the absent path is what step 4 reseals.
   Then relay every entry the report leaves under `Out of scope` to the user, one line each, with what is done about it: settled and applied now, recorded as open in the tracking file it concerns, left to the user and why, or nothing and why. No entry is dropped unsaid.
   An edit made for an `Out of scope` entry is not an applied finding: it is content written after the pass, which 0.1.4 sends through a second pass and never through `--restamp`.
4. Check that the stamp was written (`cat '<STAMP_FILE>'` equals `<STAMP_VALUE>`). If it was not and the verifier returned its report, write it yourself with the same value, and say so. If it returned none (the agent failed, was interrupted or was cut short), leave the stamp as it is, say so, and name the paths that reach the commit unverified.
   If step 3 applied at least one finding, list the paths the gate would now count, computed by the very script the gate calls, against the stamp just checked:

   ```bash
   root=$(git rev-parse --show-toplevel) && bash ~/.claude/hooks/commit-stale.sh "$CLAUDE_CODE_SESSION_ID" "$root"
   ```

   Each printed line is `<class><TAB><path>`, the class being `changed` or `unsealed`: the path is the second field. `changed` is a file this session wrote, through the seal or after it; `unsealed` is another session's work, in two shapes: a file a non-self write journal names while this one's does not, whether that session is still running or was killed before its `SessionEnd` (a staged deletion of a path gone from disk, `git mv` source included, excepted when every such entry predates the seal), and any file a non-self journal names with an entry post-dating this session's last seal, whatever this session's own journal and snapshot hold. A dirty file no journal names is the user's own edit and is not printed at all. A session that ends normally deletes its journal (`write-journal-end.sh`, since 2026-12-13), so an `unsealed` path points at a live session or a killed one.
   Non-zero exit code: a source could not be read and the list is incomplete; leave the stamp as it is, and say so.
   Reseal the paths an applied finding targets, whatever their kind (`rules/`, `_meta/notes/`, `README.md`; read from the parent root, the gate ignores the ignored notes, under `.claude/` or the four type folders of `.agents/`, and memory, while a commit inside `.claude` is checked file by file, per section 5), by naming them as absolute paths: `bash ~/.claude/skills/commit/scripts/writes.sh --restamp <path>...`. Absolute because the seal resolves what it is handed with `realpath -ms`, against the working directory of `writes.sh`: a path relative to any other root resolves elsewhere and seals a path that does not exist. Otherwise the gate would treat the commit blocks delivered right after these corrections as stale. Named paths are resealed and every other seal is carried over unchanged, so an `unsealed` path belonging to another session stays outside the seal: never name one, nor a path this session wrote after the pass that no applied finding targets, which the flag would certify as content no verifier read. Never run it with no path: the flag then reseals the session's whole write journal, certifying every path written after the pass. Whether the stamp moved is read from the file, never from the exit code: compare `cat` of the `STAMP_FILE` this call prints with its `STAMP_VALUE`, and say so when they differ. A non-zero exit comes with a line on stderr naming the failure, which you relay: a failed `git status`, or no repository, exits 1 after the stamp has moved. The line `at least one path named is missing from the snapshot` leaves the stamp unmoved and says a named path could not be recorded, without saying which; it has two triggers only: a path holding a tab or a newline, and a path whose content could not be read. Those paths stay reported by the check. A path that does not exist is not one of them: it is recorded as absent at exit 0, which is what clears a file the commit deletes or renames away, and is also why naming a path that resolves nowhere, through a typo or a root other than this one, reports success while the path you meant stays reported by the next check. So rerun the listing above after the restamp and read that list, never the exit code alone.
   Leave the stamp as it is and name the path to the user for every printed path no applied finding targets: the gate does not block again within the continuation it triggered (the marker it wrote when blocking), and will only block commit blocks that take that path (any commit line, when no fenced block holds it), delivered outside it, which is intended.
   Content this session wrote after the verifier's pass is content no pass read, and part of it reaches no mechanism at all: `commit-stale.sh` filters the ignored paths, so an ignored handoff buffer written after the pass is printed in no list and taken by no commit block, which is how a false sha reached a prompt written for a fresh session on 2026-10-01.
   Run 0.1 again over it rather than sealing it: `writes.sh` with no flag mints a new stamp and records the current content, then launch the verifier of step 0.1.2 with `WRITES` holding those paths alone, every path unchanged since the previous stamp having already been read. `SWEEP` comes back `no` on that second pass of the day, so section 5 of the verifier does not run again and the pass costs what the new content costs.
   When that pass is cut short, name the paths that reach the commit unverified.

This pass does not replace the check the session owes at every tracking write; it catches what that check let through.

### 0.2 Continue or close

A recommendation on what to do next, in one sentence with its reason in one line, or an explicit statement that nothing remains to pursue and the session can be closed.
That statement is allowed only when every `Out of scope` entry relayed in 0.1.3 is settled, recorded as open in a tracking file, or closed on nothing and why; an entry left to the user is something that remains to pursue until they answer.
When a tracking file (a PLAN, a workstream note) names the next step, base the recommendation on it.

This step is the only point in the session where its end is known, so it carries the routing.
Concluding that the session can be closed, invoke the `handoff` skill now, before 0.3: it certifies the closure over the content no verifier pass has read, which 0.1.4 names and no list it can compute reaches, and it decides whether a brief is owed.
Its findings are applied and resealed before the blocks of 0.4, so the commit carries them and still marks the closure.
Recommending a next task instead, this commit is mid-session: no handoff fires, and 0.3 follows directly.

### 0.3 Review

Run `git diff --numstat HEAD` for tracked files, and `git ls-files --others --exclude-standard` then `wc -l` for new files.
Propose `/audit:walkthrough <file> --reviewer posit-dev:critical-code-reviewer` only for a new or changed executable code file with at least 30 changed lines (additions plus deletions).
Executable code means code in a programming language (shell, Python, R, Rust, JS/TS, SQL, Lua, CSS/SCSS, Typst, Perl, bats), or an extensionless file that carries a shebang. Never memory, `CLAUDE.md`, `rules/`, a `SKILL.md` or a configuration file: the user runs those reviews when they want them.
Nor for a file that an `/audit:walkthrough` or an `/audit:blindspot` handled during the session: its fixes close the review cycle, and proposing another review restarts the loop.
New or rewritten prose meant for a reader (README, CHANGELOG, published documentation): propose `/workflow:write <file>`.
Neither: propose nothing, and say nothing about it.
Only the user can invoke these two skills: give the command, do not invoke it.

### 0.4 Blocks

Sections 1 to 5.

## 1. Read the actual state

- `git status --short`, which also shows untracked files.
- `git diff --stat` and `git diff --cached --stat`, then the diff itself, to characterize each change.
- `git log --format=%s -15`, for the types and scopes in use.

The proposal rests on what the diff shows, never on what you remember of the conversation: a change the user made by hand counts as much as an edit made in the session.
A file edited during the session that `git status` does not show goes through `git check-ignore`: if it is ignored, report it as such and keep it out of every staging command, since `git add` on an ignored path fails and breaks the rest of the sequence.
Nothing to commit in this repository: say so, then go on to section 5, which owes its block whenever the session wrote under a nested `.claude/`, and stop there when it owes none.

## 2. Split

One commit per independent topic. Whatever cannot stand on its own goes in the same commit: a change and its test, a rename and its call sites, a CHANGELOG entry and what it describes.

Two topics that share a file cannot be split by path: propose a single commit, or name the file that needs `git add -p`.
Name each untracked file, with your advice on whether to include it; if you advise leaving even one out, do not use `git add .` for the commit that would sweep it in.
A file whose name falls within the scope of `~/.claude/rules/secrets.md` (section "Scope") stays out of every staging command you propose: report it. The list is kept up to date there; copying it here would make the two diverge at the next edit of either.
Report content that is already staged, since it will be included in the first commit.

## 3. Deliver

Every commit proposal, whether requested or not, carries its message:

- the header alone, with no body, in Conventional Commits format (`type(scope): subject`), the scope taken from the recent `git log` when the repository uses one;
- a short header: 72 characters at most, about 50 as the target, one clause naming what changed, with no "and" joining a second change and no "so that" or "because" justifying it; the detail belongs in the tracking note, not the message. The recent `git log` sets the type and scope only, never the length: many of its headers run past 72 and are no model;
- each commit in its own fenced block tagged `bash`, opening on `cd <project> && `, then its staging command and the full line `git commit -m "<header>"`; never the header alone, never a command as inline code or in prose;
- several commits: the blocks in execution order, so that each one runs as written. Where the repository's commit hooks run a test suite, prek sets the unstaged changes aside first, so each block's hooks see the staged content alone and not the working tree the session measured. A split that leaves a repair of the suite in a later block therefore fails the earlier block's hooks on a suite that passes in the tree, and the repair need not belong to the topic being committed: order the blocks so each one leaves the suite green against the staged content alone. Measured 2026-11-05 on `sys-update.bats`, whose interrupt test fails whenever `SUDO_ASKPASS` is set in the environment, and whose one-line fix was a topic of its own sitting behind an unrelated `feat` block;
- every staged path comes from `git status`, never from what the session remembers editing;
- `git add .` from the root when the commit takes everything `git status` shows and no earlier command in the sequence modifies `.gitignore` or runs `git rm --cached`; otherwise explicit paths or `git add -u`, never `git add -A` (see `feedback_commit_sequence_add_all.md`).
- In `~/dotfiles`, and in any tree other live sessions write to, name explicit paths even when both conditions above grant `git add .`: the status read cannot be made simultaneous with the commit, and the `WRITES` list of step 0.1.1 already holds the paths. The memory store and `claude/.claude/` are written by every session on the machine, and no gate covers them, `excluded()` of `commit-stale.sh` filtering them from a parent commit. A peer's write landing in the interval is swept in silently and `git blame` then points at a commit about something else: measured on 2026-10-02 (`c39e8a4` carrying another session's SNDS corrections) and again on 2026-10-21 (`47a5f2f`, a commit about a copied project's nested repository, carrying a peer's `reference_xlsx_surgical_edit.md` correction), the second time with that rule already in the memory and only this file granting the broad add. Measured a third time on 2026-11-05, on a commit whose header cleared `SUDO_ASKPASS` in one test while carrying 230 lines of unrelated peer-conflict logic in two other files, reset away, so no kept commit names it and its reflog entry will be collected: no Claude session was running (`ListAgents`), so the staging came from outside any session, and the swept content sat in the index rather than the working tree, which explicit paths do not bound since `git commit` takes the index whole. What establishes the index as the carrier is prek's own output: it names the unstaged changes it sets aside, and that run named none while committing three files, only one of which its staging command had added. So the already-staged report of section 2 states what was staged when it ran, never what will be staged when the block runs, and a block the user runs themselves minutes later is the widest form of that interval.

The `cd` is part of the block rather than a convenience: a `cd` persists from one Bash call to the next and this skill probes other directories before it delivers, so an unprefixed block stages and commits wherever the shell was left.
Drifted into the nested `.claude` repository, it fails open at both mechanisms, `git-write-guard.sh` checking its paths against that repository and the gate's `--verdict` reporting nothing, and on 2026-10-15 it committed the parent's work there, sweeping in two files another session had left dirty.
Section 5 opens its own block the same way, and section 4 allows exactly this prefix.

Point out in one line what the diff visibly lacks, for example the CHANGELOG entry for a visible change when the repository keeps one, without adding it yourself.

When the commit gate blocked the previous response, start by saying that the blocks already shown are stale and must not be run, then deliver the new ones.

## 4. Execute

Right after the blocks, in the same response, run them, one Bash call per block, in execution order, each holding exactly the text of its block: the permission dialog shows that text, and the user's answer there is the only authorization. A "yes" in conversation is not one, and no call runs a command the blocks do not show.

- The first refused call ends the sequence: run nothing after it, and say which blocks remain.
- A failed call ends it too, a prek hook rewriting a file included: report the output and run nothing more. The rewritten file is newer than the tracking verification, so the next attempt starts from this skill again.
- A refusal from the `git-write-guard.sh` hook is not a failure to work around: it names the reason (a rerouted form, `--no-verify` or `--amend`, a git write left to the user, files changed since the verification, files the verification never sealed, which may be another session's, a source of the verification left unreadable). Follow what it says, never another form of the same command.
- A refusal from the `peer-notice.sh` hook does not end the sequence: send the message it asks for, then retry the same call, unchanged.
- A block the user must run themselves (a `git add -p`, named in section 2) is left to them: say so, and stop the sequence before it.
- So is a block holding any command other than `git add`, `git rm`, `git mv` or `git commit`, except a leading `cd` or `pushd` into the repository the commit takes place in, which is what sections 3 and 5 prescribe and what the guard allows ("A command holding git commit runs only cd or pushd and git add, rm, mv or commit"): stop the sequence before it, and say which blocks remain.

## 5. The tracking repository

The project's `.claude/` is versioned in a repository of its own, ignored by the parent (`~/dotfiles/.agents/design/DESIGN-CLAUDE-REPO.md`).
Its commits are what gives the subtractive criterion of `rules/claude-files.md` ("Content") the commit message and the `git blame` it routes a step taken, a parameter changed and a verification passed to, so they are rendered here rather than left to the user.

**This whole section is skipped when `<project>/.claude/.git` does not exist and the project root holds a note folder under `.agents/` (`plan/`, `design/`, `handoff/` or `reco/`)**: the parent repository then tracks the notes itself, and the first case below would misread the project as one without a notes repository. Five projects have that shape: `~/dotfiles`, un-nested on 2026-11-07, its `.claude/` gone on 2026-12-09; `site-alisp`, un-nested on 2026-12-09, its `.claude/` gone on 2026-12-10; `eds-prise`, un-nested with its `.claude/` gone on 2026-12-10, behind a private remote; `quarto-hebstr-doc`, un-nested with its `.claude/` gone on 2026-12-13, behind a public remote; and `skills` (`hebstr/skills`), un-nested with its `.claude/` gone on 2026-12-14, behind a public remote. The note paths of the `WRITES` list are named in the parent's own blocks, like any other path of sections 2 and 3, and the paths the root `.gitignore` leaves out of `.agents/` (`git check-ignore`) stay out of every staging command; every other note there is published, so a new one is named in a block only once it is clear it may be. Otherwise, `test -d <project>/.claude/.git` tells the remaining shapes apart, `git -C <project>/.claude` being no test since it climbs to the parent repository when `.claude/` holds no repository of its own and answers for that one: the nested repository exists when the test succeeds, `.claude/` exists without one when it fails with `<project>/.claude` present (the first case below), and the project has no `.claude/` at all when that directory is missing, which skips the section too.

- No repository there, or one with no commit yet (`test -d <project>/.claude/.git` fails with `<project>/.claude` present, or `git -C <project>/.claude log` answers that the branch has no commits): write `.claude/.gitignore` if it is missing, with `settings.local.json`, `screenshots/`, `*.pdf` and `HANDOFF*.md`, then name the repository and say its first commit is the user's, in their own terminal. Do not write that command, in a block or in prose: an import stages every note in the directory, nearly all of them written by sessions that never verified them here. Since the journal-authorship rule of 2026-09-30 no mechanism refuses it, a note no session's journal names now passing as the user's own file, so the first commit is the user's by policy and not by a check.
- Nothing this session wrote under `.claude/`: no block, and nothing said about it.
- One block, last, after every block of the parent repository: `cd <project>/.claude && git add <paths> && git commit -m "<header>"`. The paths are the `.claude/` entries of the `WRITES` list of step 0.1.1, named one by one. Never `git add .` nor `git add -u` there: they would sweep the notes another session wrote, and the guard refuses them.
- Last because a refusal in the parent's sequence stops it before this commit, and a note that records what the parent commit took must not be committed when that commit did not run.
- The header names what the pass cut or decided, never that a file was updated: `docs(prune): drop the executed sections of the session-discipline plan`, not `docs(claude): update tracking`. A header naming neither loses the deletion exactly as no repository would.
- Section 4 governs running it, the refusal of `git-write-guard.sh` included. Its check applies here file by file: the exemption that hides `.claude/` from a parent commit falls away when the root is `.claude` itself, which is deliberate.

## After

Once the sequence has run, or when the user says they ran it, check with `git log --oneline -<n>` and `git status --short` that it produced what was proposed, in both repositories when section 5 rendered a block.
