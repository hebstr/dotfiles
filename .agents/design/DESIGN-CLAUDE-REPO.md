# Versioning `.claude/`

The tracking notes of a project are versioned in a nested git repository that never leaves ju-TP, and the `commit` skill is what produces its commits.
`~/dotfiles` left that form on 2026-11-07 and is now the one exception, its notes tracked by the parent repository: the section "The premise that chose the nested form fell, and one refusal did not" holds what changed, and the dated sections below stay as the record of the decision they describe.

## The decision (2026-09-30)

The subtractive criterion of `rules/claude-files.md` ("Content") sends a step taken, a parameter changed and a verification passed to the commit message and to `git blame`, and no `.claude/` had either, so the criterion deleted instead of moving.
Decided by the user on 2026-09-30: a nested repository ignored by the parent becomes that destination, with no remote, so the history stays local to ju-TP; `~/dotfiles/.claude/.git` was the first, its import landing the same day as `42fb9ab`.
The initial import is the user's, by policy rather than by a check.
The other `.claude/` under `~` get a repository at the user's first visit to each project, on their request, with no script and no batch initialization, so the window where a cut would have no destination is theirs to close.
The adoptions, the count of the ones still without one and the commands that re-derive both are in `project_claude_dir_local_only_repo`.

Rejected with that on-demand rollout, and not to be re-proposed: a clause in the "Content" section of `rules/claude-files.md` warning that the criterion's destination exists only where `.claude/` has a first commit, with `git -C .claude log --oneline -1` as the check.
It answers a situation the user's plan prevents.
The routing test sends nothing to the global `CLAUDE.md` either: a deterministic mechanism already enforces the commit (section 5 of the `commit` skill, and the guard), the always-loaded set sits against its byte budget, and a new root line needs the same behaviour corrected twice.

## Why the nested form, the three others being answers to a question the user closed

Each of the three exists to make the history leave the working tree or reach another machine, and replication was refused:

- `git init --separate-git-dir` moves the history out of the synchronized tree under a name `.stignore` does not exclude. Without replication it buys a `.git` pointer file and one more path to know about.
- A bare repository with `GIT_DIR` and `GIT_WORK_TREE` leaves no `.git` in the tree and needs a wrapper, which the four scripts resolving `git rev-parse --show-toplevel` would each have to learn.
- A submodule or a subtree makes `.claude` a path the parent tracks, therefore pushed to `github.com/hebstr/dotfiles`, which the user refused.

The first clause of this section fell on 2026-11-04: see "The premise that chose the nested form fell, and one refusal did not (2026-11-07)".

## Why the skill produces the commits, a hook being the wrong holder

The destination the criterion names is the commit message, so what writes that message decides whether the discipline works at all.

- A hook or a cron committing on its own writes no message worth reading, and puts a git write outside the contract that `git-write-guard.sh` and the `ask` rules of `settings.json` enforce, where every git write is confirmed by the user.
- The user committing by hand costs nothing to build, and makes the destination exist only when they think of it, while the criterion fires in every session. `PLAN-PRUNE-OBSERVATIONS.md` records that over-firing has a backstop and under-firing has none.
- Narrowing the rule instead, so it stops naming a destination that does not exist, is the alternative that builds nothing. It reinstates the inflation the rule of 2026-09-30 was written against.

## `commit-stale.sh` checks every file of a nested `.claude` commit

The `excluded()` of `commit-stale.sh` matches a path against `$root/.claude/` and `$top/.claude/`, which become `.claude/.claude/` when the root is `.claude` itself, so the exemption never applies there and every file of such a commit is checked.
That was left uncorrected on 2026-09-30 because a corrected prefix would then have exempted all of them.
Since 2026-11-07 the exemption also requires `git check-ignore`, which a nested repository's own notes do not satisfy, so they would stay checked whatever the prefix.
Pinned in `_meta/tests/claude/commit-stale.bats` by "checks the files of a .claude commit when .claude itself is the root".

## What the paired blocks give up, and it is not the check

Delivered in the same response as the parent's block, the `.claude` block escapes the `Stop` gate: `git-write-guard.sh --verdict` refuses the pair, so `commit-gate.sh` falls back to the repository-wide `commit-stale.sh` on the parent root, which excludes `.claude/`.
Nothing is unchecked when it runs: at `PreToolUse` each command is judged on its own, and exactly.
What is lost is the early warning, not the enforcement.

## What the repository leaves out, and why the capture rule still holds

Ignoring `screenshots/` is what keeps "a capture is never versioned" of `rules/chromium.md` ("Where verification captures go") literally true in the nested repository as in the parent.
The ignore rule for PDF files is `*.pdf` rather than a directory name because the directory it was written for held Markdown results worth versioning beside its PDF files.

## The gate the repository carries (2026-09-30)

`~/dotfiles/.claude/prek.toml` went with the nested repository on 2026-11-07, so what follows is the prescription an adopting project applies rather than a file this tree carries.

`.claude/prek.toml` holds three hooks, installed on 2026-09-30, the day the repository took its first commits: `end-of-file-fixer` and `check-merge-conflict` from `pre-commit/pre-commit-hooks`, `gitleaks` from its own repository, both revs already pinned in the parent's `prek.toml` so only two upstreams need keeping in step. That same file travels byte for byte to an adopting repository, decided on 2026-10-04 at the user's request, so an adoption adds no upstream to keep in step.
`gitleaks` is what makes the set worth having: the parent ignores `.claude/`, so 855 KB of notes had never been scanned at commit time, and a hand run on 2026-09-30 found nothing, which makes it a forward guard rather than a backlog.
Four candidates were measured and refused on their backlog, and that measurement is the refusal's whole ground. `prose-lint` fails 0 of the 25 it lints, `DEFERRED.md` being exempt by basename, the `PreToolUse` hook having kept them clean. `trailing-whitespace` finds none. `check-added-large-files` sits at 500 KB against a 206 KB maximum and would never fire. `refs-lint.py` exits 1 on 5 of the 26 with false positives verified one by one, and its second pass returns no verdict by construction, so it stays hand-run per `rules/claude-files.md`.
`panache-format` is excluded by policy, every `.claude/` tree being Claude-facing.
Re-measured on `R-hebstr/.claude` before installing there, the four came back with the same empty backlog; `eds-prise/.claude` on 2026-10-04 is the one exception recorded, with **2 trailing-space hits**, both the `metadata: ` line of a memory frontmatter. They do not reopen the refusal of 2026-09-30 on their own, sitting in YAML where the space changes no parse, so the hook would buy a cosmetic rewrite of two files. Whether that is worth a fourth hook is the user's call and nothing here depends on it.

## The premise that chose the nested form fell, and one refusal did not (2026-11-07)

The section "Why the nested form" rejects its three alternatives on one premise, that each "exists to make the history leave the working tree or reach another machine, and replication was refused".
Replication now has a consumer: `cpd000001` runs opencode since 2026-11-04, has no network path from ju-TP, and reaches the public dotfiles repository alone (`_meta/notes/agents/opencode-cpd-setup.md`), so the tracking notes have a reader on another machine.
What did not fall is the other refusal of that section, pushing `.claude/` to `github.com/hebstr/dotfiles`, which is public (`gh api repos/hebstr/dotfiles`, `"private": false`).
That refusal alone then decided the form, and it was the user's to lift, which the ruling below did.

**Ruled on 2026-11-07: the past history is archived as a bundle and not imported into the parent, the notes being tracked there from the next commit on.**
The user stopped the import on its length, twice, against a session that had come to recommend it: the filter, the aside move, the fetch, the merge and the copy-back are five steps and one unmeasurable one for a gain of `git blame` in place.
The import analysis below stays as the rejected alternative, with its measurements, so that reopening it costs a reading rather than a rerun.

Carried out the same day: the history went to `~/archive/pro-dotfiles/claude-notes-2026-11-07.bundle`, `.claude/.git` was removed, and the parent tracks the notes.
What still binds from that change:

- `end-of-file-fixer`, the one hook of the nested gate the parent did not already carry, is scoped to `files = '^\.claude/'` because repo-wide it would fight, at every commit, tracked files their own tools rewrite without a final newline (Positron profiles, `graph.json`, Handy's settings store, `.skill-lock.json`, `rstudio-prefs.json`);
- `.claude/prek.toml` was deleted rather than tracked, nothing being able to run it: prek 0.5.10 does not discover it as a sub-project, tracked or not. The `_meta/profiles/` entry of `.prekignore` may be obsolete for the same reason and was left alone;
- `excluded()` of `commit-stale.sh` exempts a `.claude/` path only while the repository ignores it, so the exemption follows the convention instead of the path;
- section 5 of the `commit` skill is skipped for dotfiles, by its test of a project with no `.claude/` and a note folder under `.agents/`, which since 2026-12-10 covers `site-alisp` and `eds-prise` too.

What this costs from now on, stated once: the notes and every tracking commit message are public, and the two excluded notes, `DESIGN-SSH.md` and `DESIGN-GPU-REMOTE.md`, are versioned nowhere, their history living only in that bundle.

Open, found by the commit verifier the same day and left to the user: that exclusion protects less than it looks. `_meta/notes/network/ssh-lan-server.md`, `ssh-lan-wsl.md`, `ssh-lan-mdns.md` and `_meta/notes/system/wsl-init-tuto.md` are tracked and already public, and they carry two of the host names and one of the addresses. What the two excluded notes still keep out is the remaining address, the second private range and the SSH and GPU reasoning around them. It predates this change and is no regression, so nothing was scrubbed: deciding whether those four notes should be redacted, or whether the exclusion of the two is then pointless, is the user's.
Measured the same day, so that nothing below is re-derived:

- Any resolvable `.git` entry at `.claude/` makes the path a gitlink to the parent, and the parent's ignore rule is not what hides the content. On a fixture holding the notes and their history, `git add .claude` stages `160000` under `warning: adding embedded git repository`, while `git add .claude/<note>` exits 0 and stages nothing at all. Tested with `.git` as a directory and as a `git clone --separate-git-dir` pointer file to a live repository: both give the gitlink, so moving the git directory out of the tree buys nothing while its pointer stays. With no `.git` entry, the same `git add .claude` indexes the 37 files.
- The parent honours `.claude/.gitignore`, so the convention's four exclusions need no restating in the parent's own file: on that fixture `PROMPT.md` and `settings.local.json` come back `!!`.
- The parent's gate takes the notes as they stand: `prose-lint` over the 31 notes and the 6 of `pdf-tables-eval/` exits 0 with no output, `panache-format` already excludes `^\.claude/`, and the largest note is 164K against the 500K of `check-added-large-files`. The expectation that `.claude/prek.toml` would be discovered as a sub-project was disproved the same day, above.
- What a push would publish beyond the notes themselves: `DESIGN-SSH.md` and `DESIGN-GPU-REMOTE.md` carry the LAN topology, private ranges holding no credential, and every future tracking commit message, which the subtractive criterion fills with what a pass cut. Excluding those two notes through `.claude/.gitignore` costs their future versioning and nothing else, their history staying in whatever the nested repository becomes.
- The 266 past commits are not importable as they stand: `git log --diff-filter=D --name-only` lists 16 deleted `pdf-tables-eval/*.md` totalling 1.27 MB, which are full-text Markdown conversions of published articles rather than table excerpts, the `vaswaniAttentionAllYou2023.md` blob alone running to 42 KB and carrying Google's own notice limiting reproduction permission to tables and figures. A git history does not publish in part: a push carries every blob it ever held.
- Scanned over `git rev-list --all` on 2026-11-07, which bounds what a filtered import would still carry: the twelve author e-mail addresses found are third parties' personal data and sit in those same files only; so do every digit run of eleven characters or more, three of them traced individually to an ISSN, a phone number and a table figure, with no credential and no patient identifier anywhere. The LAN topology is the one thing outside them, in all 266 commits. A filter removing `pdf-tables-eval/`, `DESIGN-SSH.md` and `DESIGN-GPU-REMOTE.md` therefore makes the history publishable, and the only price left is those two notes having a history nowhere but the backup bundle. One correction to that scan, so it is not repeated: the hospital markers it first reported in ten notes were `IPP` matching inside "skipping", "flipping" and "stripping", and the notes hold no patient data. `filter-repo-rs --detect-secrets` over the same reachable history reports 0, which is the tool-side confirmation of the manual greps.
- The filter is one pass of `filter-repo-rs`, the tool the user already runs (1.0.5 in `~/.cargo/bin`, kept current by `sys-update cargo` per `_meta/notes/system/environment-archive.md`), so no tool has to be installed and `git-filter-repo` is not the reference here. Measured on a clone on 2026-11-07: `--path pdf-tables-eval --path DESIGN-SSH.md --path DESIGN-GPU-REMOTE.md --invert-paths --to-subdirectory-filter .claude` keeps all 266 commits, puts every surviving path under `.claude/`, and leaves the three removed paths in no commit of `--all` with no `pdf-tables-eval` blob reachable. It writes `.git/filter-repo/commit-map`, 266 lines, in which all 20 cited hashes resolve, so re-anchoring those citations is mechanical rather than archaeology. `--backup --backup-path <file>` folds the archive bundle into the same command, taken before the rewrite. Run it on a clone and never in place: `--to-subdirectory-filter .claude` applied inside `~/dotfiles/.claude` would relocate the worktree to `.claude/.claude/`.
- The import step itself is unmeasured and stays so: `git-write-guard.sh` leaves `git merge` to the user, so nothing here establishes how `git merge --allow-unrelated-histories` behaves. What is known independently is that git refuses a merge that would overwrite untracked files, so the notes are moved aside before it and the files the filtered history does not carry are copied back after, rather than relying on the merge to tolerate them.
- The archive form is a bundle rather than a moved git directory, measured the same day: `git bundle create … --all` from `.claude` writes **1.8 MB** where the loose objects occupy 16 MB, `git bundle verify` reports a complete history, and `git clone` on that file returns the 266 commits at `151f58e`. `~/archive` is a send-only Syncthing folder shared with ju-TP2-ubuntu, ju-GO and ju-DG, where `~/.local/share` is in no folder, so a bundle placed there replicates to three machines and closes the one-disk point of the section below. The bundle is taken before any filter, which is what keeps the two excluded notes' history.

### The confidentiality read before the push (2026-11-08)

Four parallel agents read the 28 tracked paths plus the 6 `pdf-tables-eval/*.md` the move commit still held, 34 files and 6,282 lines, each applying an eight-category taxonomy to its own group so no file was read twice.
Do not rerun it.

Two measurements of this section are wrong and are corrected here, which `git log --all -S` over every reachable commit established where a grep of the two tips had missed it.
The author e-mail addresses did not sit in the deleted article conversions only: three were quoted as examples in this note, and the LAN values were too, so the note reporting the scan carried what the scan found.

Five passages were ruled unpublishable and are redacted inside the commits that introduced them, never in a commit on top: the warehouse schema with the study table name, the three e-mail addresses, the three LAN values, the named reviewer's graded work, and the whole-table reproductions of the deleted corpus.
Two findings are already public and no remedy reaches them.
The warehouse schema pair shipped in a memory since deleted, reachable from `2520b65`, an ancestor of `origin/main`.
The `cpd` machine identity, its account names, its hardware and its free-port census shipped in a `cpd-recon-*.log` under `_meta/cpd000001/probes/`, deleted 2026-12-13, and in four `_meta/notes/` files.
Removing either means rewriting published history on a public remote, weighed and refused: the exposure predates the push, and a force-push breaks the one replication channel `cpd` depends on.
Lifted by the user on 2026-12-13: the published history is to be rewritten once and the repository recreated, `cpd` re-cloned; the recon logs and the warehouse memory leave the history, while the machine identity and hardware stay.

`.claude/.gitignore` became deny-by-default on 2026-11-08, `*` followed by one exception per tracked file, superseding the two named exclusions recorded above.
Seven tracked notes are left out deliberately, four because the read found a passage in them and three because no opencode session on `cpd` could act on their subject.
The form was chosen over a longer exclusion list because a note written next month is then private until someone lists it, where allow-by-default made every future note public and owed a fresh read each time.
The cost is that an unlisted note stops reaching `cpd`, which for these seven is nothing.

The move was pushed on 2026-11-08 (`fea38bd..2a8c3e3`), after the redaction and with no published commit rewritten.
The git mechanics of such a redaction, its traps and what it leaves behind in the clone are in `reference_git_history_redaction`.
Measured on 2026-11-08 once the rewrite's backup ref was deleted: of the strings this read redacted, the e-mail addresses, the LAN values and the study table name are in no reachable commit at all, while the reviewer's name, the second user's login, the variable name and the guard spelling remain in nine tracked files and the warehouse schema pair in one the tip no longer holds. Every one of those files was already public at `fea38bd`, checked one by one with `git cat-file -e`, so this push published no new instance of any of them. What it removed was each string's `.claude` occurrence and, for the reviewer, the judgement attached to it.
Also open, and now past tense: the archive bundle's filename sits in five tracked files that all reached the push, so redacting it in one is void and the five are one decision, which the session recommended accepting (a local filename in a directory this note already names, on a machine whose host names the four public network and WSL notes named above already carry).

## Open

The weakest assumption, untested before a real closure: that a commit message written at closure carries what the criterion deleted.
A message reading "update tracking" loses the deletion exactly as no repository would, which is why section 5 of the skill prescribes naming what was cut.

The history of a nested repository exists in exactly one place: `.stignore` excludes `.git` at any depth, so Syncthing replicates the notes and not their history, and no backup covers it either.
A reinstall or a lost disk therefore keeps the notes and loses their history, and `git clean -xdff` in the parent destroys it outright, which is why `git-write-guard.sh` leaves `git clean` to the user.
That is the price of the replication the user refused, not an oversight.
