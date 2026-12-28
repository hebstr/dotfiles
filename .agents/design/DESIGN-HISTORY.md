# DESIGN: a manual `history` skill diagnoses a repository, then guides one of three outcomes

Approved by the user and implemented on 2026-12-08.
It generalizes a one-off rewrite run on 2026-12-07 on one private project.

The artefacts: `claude/.claude/skills/history/` (`SKILL.md`, `scripts/diagnose.sh`, `scripts/citations.sh`, `scripts/rewrite.sh`) and the suites `_meta/tests/claude/history-*.bats`.
Current behaviour, the refusals included, is in those files; what follows keeps the decisions, the rejected alternatives and the limits that still bind.

## Decision

- One skill, `history`, invoked by the user only (`disable-model-invocation: true`, and an `ask` rule in `opencode.json`), with its scripts beside it, on the precedent of `handoff` and its `tail.sh`.
- Three outcomes: do nothing (the default: a readable history, or too many consumers of the hashes), tidy unpushed commits, rewrite published history for a real motive only (a purge, an unreadable history).
- No trigger on a commit count, and no routine rewriting of published history.
- Claude runs no git write on a real repository: the user runs the rehearsal and the rewrite. The suites run both on witness repositories built under `mktemp`, and hold nothing from the source project.
- The light outcome is a few lines of prose in `SKILL.md`, with no script. `git history` is not used. The traps of removing text from unpushed commits come from the memory `reference_git_history_redaction`.
- GitHub is guided, never scripted: a force push leaves the old commits readable by SHA, so deleting and recreating the repository is the user's call, after the inventory of what the deletion loses.
- The consumers of the hashes are listed before any write, by two searches that do not depend on a lockfile format, over `~/Documents` and `~/dotfiles`, ignored files included (and over the repository itself when it sits outside both), the hash search reading the commit messages of the target too.
- Citations are listed with their new hash after a rewrite and never substituted: a citation may already have been wrong, and a commit inside a squashed range maps to the squashed commit.
- The plan file and the hash map live in the target repository, `.claude/history-plan` and `.claude/history-map.tsv`, and git must ignore both (user, 2026-12-08): the convention for such files, they survive a restore of `.git`, and they never dirty the tree.
- Signed commits are accepted, the signatures of the recreated ones dropped and counted (user, 2026-12-08): 8 of 51 repositories under `~/Documents` and `~/dotfiles` held signed commits that day, committed by a forge or a third party, and no rewrite can keep the signature of a commit it recreates.
- Backup: a copy of `.git`, not a bundle (a bundle loses the reflog), outside every folder of the Syncthing configuration (the one of its defaults block, told by its empty `id`, excepted), refusing when that file cannot be read. The temporary copies of the rehearsal are held to the same rule. It holds whatever is purged, and the user destroys it last.
- No pinned `filter-repo-rs` version: `history-tool.bats` and `history-rewrite.bats` pin the behaviours relied on, and the rehearsal validates the installed binary.
- The rewrite removes no text inside a file: a purge takes whole paths.
- The `description` stays as written (review of 2026-12-08): invocation is the user's alone, so findings on its breadth or narrowness are rejected.

## What the code cannot say for itself

- `filter-repo-rs --path` is a raw string prefix: it takes `a.bak` with `a`, and `datax/` with `data`. The purge goes through `--path-regex`, anchored and escaped.
- It prunes a commit the purge empties, and keeps a root commit the purge empties; since 1.2.0 it also keeps a commit that was already empty. The report lists every pruned commit and prevents none; a kept commit is not listed.
- Since 1.2.0 the tool rewrites a commit hash cited in a message to its new hash on every rewrite, with no option to switch it off. The verification therefore masks hexadecimal runs of 7 to 40 characters in the message body of both sides and compares everything else byte for byte: a stricter comparison would refuse every plan with a purge whose history cites an earlier commit. Accepted limit: the mask also hides a change to any other such run (a date like `20261208`, a word like `defaced`), which the verification no longer sees.
- Without `--partial` the tool removes `origin`; with it the tool still ends on a `git reset --hard`, which overwrites what `git status` does not show (an `assume-unchanged` edit, lines a clean filter strips). The purge therefore runs in a throwaway copy of `.git` with a work tree of its own, and only the filtered branch comes back, by `git fetch` and a compare-and-swap `update-ref`: the tool never writes the real work tree or index, and restoring `.git` is a complete restore. Since 1.2.0 the tool refuses `GIT_WORK_TREE` and `GIT_INDEX_FILE` outright, so redirecting them is no longer possible; its `--no-reset` is debug-gated and no contract to build on.
- The real index is never reset, so after a purge the script clears its resolve-undo entries, which can hold a purged blob alive.
- A purged path still in `HEAD` is refused: the final tree has to be identical.
- A purge removes `.git/lost-found`, where `git fsck --lost-found` writes blobs as plain files that neither `gc` nor the verification reads. It removes `.git/rr-cache` too, whose recorded conflict resolutions hold file contents that can include purged text, and so costs the user their saved resolutions: the backup keeps them. Other plain files of `.git` are not searched for purged content (editor backups, edited patches, the state of an interrupted `am`): accepted limit, none of the 53 local git directories held such content on 2026-12-08.
- A purge takes the paths named and no other: earlier names of a purged file are looked up by hand while the plan is written (`SKILL.md`), and neither the script nor its survivor report follows a rename.
- `git commit-tree` writes the tree, the parents, the author, the committer and the message, nothing else: a recreated commit loses any other header (a `change-id` written by jj, a Gerrit or custom header). `check_repository` collects the commits holding a header key other than `tree`, `parent`, `author`, `committer`, `gpgsig` and `gpgsig-sha256` (`encoding` is refused earlier), and the report prints `recreated commits holding other headers (not kept)`, the count of those whose hash no longer exists. Counted and not refused, as signatures are. The verification compares identities and message only and cannot see such a header, so the count is the only trace. None of the 49 `.git` directories under `~/Documents` and `~/dotfiles` held one on 2026-12-28. What `filter-repo-rs` does with such a header on a purge-only plan is not measured, and the count then reads the hashes, not the headers.
- A message is fed to `git commit-tree` on standard input and not through `-F`, which would add a final newline.
- A commit declaring an encoding is refused: `git commit-tree` drops the header and the tool transcodes the message.
- A remote-tracking branch holding commits `HEAD` does not is refused: deleting it would lose them, and the force push that follows would destroy them on the remote.
- Each remote is also asked what its branch holds (`git ls-remote`), since the tracking branch only knows the last fetch (user, 2026-12-08): both modes therefore need the network, and a remote that cannot be asked refuses. Limit: only the branch of the same name is asked for, at the fetch URL; other branches and tags of the remote are not looked at, and would keep the old history after the push.
- `core.worktree` is refused because a copy of `.git` would write into the real work tree, a `.git` that is a link because the backup would copy the link, Git LFS content because a purge would leave it.
- A link anywhere inside `.git` is refused too, `hooks` excepted: `cp -a` copies it as a link, so the `gc` of a rehearsal copy would prune the real object store.
- `run` replays the rewrite on a throwaway copy and compares its `HEAD` with the announced one before asking anything, so a plan edited since the rehearsal is refused with nothing written and no state file is needed.
- The restore message does not depend on the exit status, which reads 0 in the `EXIT` trap of a script killed by a signal: it is disarmed on success, and when the branch could not be moved, nothing having been rewritten then.
- The restore command moves the current `.git` aside into the backup instead of removing it: another session may have committed since.
- The rehearsal writes no sentinel file where a link lies on its path: through one that `HEAD` holds, it would land outside the copy.
- The verification compares commit messages through `sed`, which keeps a missing final newline missing where `awk` adds one.

## The diagnosis

- A read whose failure must stop the diagnosis is assigned before it is printed (`report`), and `count` returns the failure of its command: a substitution passed as an argument loses its status, and `count` also runs under the `if` of `probe`, where errexit is off. A failed read stops the diagnosis rather than counting zero.
- `refs/stash` is left out of the commit and merge counts: a stash commit is a merge.
- Remote branches are those of the last fetch, each with the commits `HEAD` lacks. The diagnosis does not ask the remotes (`git ls-remote`): both modes of `rewrite.sh` do before writing anything real, so what the remote branch of the same name received since the last fetch shows only there, and other branches and tags not at all.
- Accepted limit: the refusals of `rewrite.sh` that rest on the layout of `.git` (a link inside it outside `hooks`, a `.git` that is not a plain directory, alternates, `core.worktree`, Git LFS content under a purge) are not announced. The rehearsal refuses before anything real is written, and none of the 51 repositories under `~/Documents` and `~/dotfiles` was in such a state on 2026-12-08. A leftover `.git/filter-repo`, refused too and not announced, is cleared by hand before the rehearsal: one of the 51 held one that day. An empty author name, which `git commit-tree` refuses, is the same: a purge-only plan keeps such a commit, and the rehearsal fails only once a `reword`, a `squash` or a changed parent recreates it, with nothing real written.
- Accepted limit: the GitHub inventory reads the `origin` URL in its `github.com/<owner>/<repo>` forms only. An SSH host alias or another remote gets "nothing checked", without the `NOT CHECKED` marker.
- Accepted limit: issues and pull requests are counted up to 1000 and releases listed up to 1000, with no line saying so.
- Accepted limit (user, 2026-12-08): the "Unpushed" section prints the subjects of the unpushed commits, so a subject carrying sensitive content is printed before the never-print rule of `SKILL.md` ("What Claude never does") can apply.
- Webhooks are counted from their identifiers: with `--paginate`, `gh api` applies `--jq` to each page, so `length` would print one number per page.

## The citation search

- The commit messages of other repositories are not searched: correcting one would take a rewrite of that repository.
- The stash is left out of the messages: git writes the hash of `HEAD` into each stash message.
- The mention search ignores case, GitHub resolving an owner and a repository whatever theirs, and `rg` runs with `--no-config`, since a configuration file can empty a list with no error.
- Accepted limit, named by a `NOT CHECKED` line: binary files, text held compressed, and what a link leads to outside the searched folders (measurements under "Rejected").
- Accepted limit, with no line saying so: a hash glued to a word character (the `g<hash>` of `git describe`, an underscore) or in upper case, and the pin of a submodule, which lives under the excluded `.git` of the superproject. On 2026-12-08 no such string under the searched folders resolved to a commit of a local repository, and none of those repositories held a submodule.
- Accepted limits, no line saying so (walkthrough of 2026-12-28, each measured at 0 occurrences that matter on the 49 repositories under the searched folders):
  - a file name holding a tab loses its citations, `resolve` reading `path<TAB>line<TAB>match` positionally (0 such names);
  - a hash glued to an accented letter is read by the commit-message search (awk under `LC_ALL=C`) and not by the file search (ripgrep, Unicode `\b`): 27 distinct hex runs glued to a non-ASCII character, none resolving to a commit;
  - in map mode `ambiguous` is computed over the changed commits only (0 collisions of 7 characters among the 4642 commits);
  - an origin with no owner (`ssh://host/repo.git`) gives the generic slug `repo` (0 of 38 origins; an alias such as `hebstr:hebstr/R-hebstr.git` matches neither pattern and prints `NOT CHECKED`).
- The no-map list of resolvable strings includes the stash commits, which exist: only the messages searched leave `refs/stash` out.

## The terminal is the barrier, and a weak one

`~/.claude/hooks/git-write-guard.sh` does not read the git calls a script makes, nor `filter-repo-rs`, nor `gh repo delete`.
`run` therefore asks for a confirmation typed at a terminal, which the Bash tool of Claude does not have (measured 2026-12-08).
`script -qec` fabricates one (measured the same day, and the suite relies on it): the barrier stops a direct or inadvertent run, not a deliberate wrapper, which `SKILL.md` forbids by name.
Not measured: whether the shell tool of opencode has a terminal.

## Rejected

- A procedure note alone: nothing tested, and the script is adapted by hand each time.
- A command in `bin-tools/.local/bin/` with a thin skill: a command-line surface to maintain for a rare operation, in two places.
- Two skills: the light outcome needs no script.
- `git history` (EXPERIMENTAL in git 2.56.1): its subcommands are `drop`, `fixup`, `reword` and `split`, it runs no hook and it refuses merges.
- Merge support now: no repository with a motive is known to ask for it (4 of 50 local repositories hold merges, 9 hold tags, counted 2026-12-08).
- Refusing signed commits: it would block the repositories holding them for signatures nothing can keep.
- `--prune-empty never`: it also keeps every commit the purge empties.
- `rg --text` in the citation search (measured 2026-12-08 on 316 000 files, 89 000 of them holding a NUL byte): one search went from 13 s to 211 s, the 10 rows it added were 7-character strings in 3 data files, 9 of them digits only, and text held compressed stays unread.
- `rg --follow` there (same day): no added row, 74 000 more files listed, and the 194 broken links under the searched folders would print `INCOMPLETE` on every run. 21 links led outside them, all to files.
- A record written by the rehearsal for `run` to check: the replay on a copy covers it.
- `jj` (v0.48.0, read from its documentation and source on 2026-12-08, never installed or run):
  - no purge over the whole history was found in its documentation, so `filter-repo-rs` stays;
  - it replaces only the regrouping, a small part of the script;
  - every rewrite updates the committer date, rebased descendants included, so kept commits change beyond their parent;
  - pinning that date goes through a debug key (`debug.commit-timestamp`, `JJ_TIMESTAMP`), one value per command as the source reads;
  - the git write guard does not see its commands, `jj git push` aside;
  - `refs/jj/` refs and its operation log keep old commits, one more cleanup after a purge.

  Revisit `jj` on a real need to split or reorder commits finely, or across merges.
  Its use to retouch unpushed commits day to day is a separate subject, not decided.

## Walkthrough of 2026-12-28 (reviewer `posit-dev:critical-code-reviewer` on Sonnet, 7 points: 4 accepted, 0 rejected, 3 noted)

Scope: `rewrite.sh` alone, its suite beside it; `diagnose.sh` and `citations.sh` are separate passes, not run.
The reviewer ran `history-rewrite.bats` once (38 of 38, 1m57s, `filter-repo-rs` 1.3.1, git 2.56.1) and probed `rehearse` only, on witnesses under `mktemp -d` with a private HOME and git config.
It found the change of `9215aeb` (the purge in a throwaway copy of `.git`) sound: the compare-and-swap, the untouched work tree and index, the restore keeping the current `.git` as `replaced.git`.
Cross-model: L1 on points 1, 5 and 6 (Agent opus, 3 valid), L2 on point 1 (`openai/gpt-6.1-sol`, valid, generation verified 1/1, 0.003896 USD).
After the fixes: `history-rewrite.bats` 41 of 41, `shellharden`, `shfmt -w -i 2` and `shellcheck` clean on `rewrite.sh`.

- Point 1, accepted (Required Changes, data integrity): a recreated commit lost every header other than the identities, with no count and no sight of it from the verification.
  Reproduced by the reviewer on a witness (a `change-id` header after a commit a `reword` rewrites: `REHEARSAL PASSED`, no line naming it).
  Measured today: no header of that kind in the 49 `.git` directories under `~/Documents` and `~/dotfiles`, and the filter used for it found a synthetic `change-id` and ignored a `gpgsig` block.
  Fix: `check_repository` collects the commits holding one, `report()` prints `recreated commits holding other headers (not kept): N`, and `SKILL.md` names the line among those to read with the user.
  Counted rather than refused, as signatures are; the section "What the code cannot say for itself" carries the rule.
- Point 2, accepted (Suggestion): nothing pinned the compare-and-swap of `purge()`, the mechanism of `9215aeb`.
  Measured discriminating: with `"$new_tip"` dropped from that `update-ref`, the test fails; restored, it passes.
  The stub pattern must carry `-C $REPO`, or it also fires in the replay on a copy and commits into the real repository before the run starts.
- Point 3, accepted (Suggestion): the `die` on a `commit-map` lacking a commit had no test.
  The stub empties the map only once `$BACKUP/.git` exists, or the replay on a copy fails first and the real run never starts.
- Point 4, accepted (Suggestion): the removal of `.git/rr-cache` on a purge was written nowhere.
  Recorded next to the `lost-found` entry of "What the code cannot say for itself".
- Point 5, noted: an empty author name fails the rehearsal late, once a `reword`, a `squash` or a changed parent recreates the commit; a purge-only plan keeps it.
  Loud, nothing real written, the same shape as the unannounced layout refusals; recorded in "The diagnosis".
  L1: valid, with two limits: `filter-repo-rs` keeping the empty name was not executed, and a squash fails only if its last commit has the empty name and the plan has no `identity` line.
- Point 6, noted: `ls-remote "$remote" "$branch"` reads only the first line, and `check_remotes` runs once, before the typed confirmation.
  A second line needs a remote ref ending in `/refs/heads/<name>`, not reproduced; the window is covered by the `<held>` against the `old` column of `.claude/history-map.tsv` in "After the run" of `SKILL.md`.
  L1: valid.
- Point 7, noted: a positive record, no defect.
  A global `fetch.prune`, `log.showSignature` or `core.abbrev` changes nothing in a rehearsal with a purge and a reword; an empty message, leading blank lines and a Latin-1 body with no encoding header pass; an originally empty commit is kept.
  Not probed, and not filed: partial clones, submodule recursion in the `fetch`, `protocol.file.allow=never`; each would fail loudly in a rehearsal.

## Walkthrough of 2026-12-28 on `diagnose.sh` (reviewer `posit-dev:critical-code-reviewer` on Sonnet, 6 points: 3 accepted, 3 noted, 1 remainder deferred)

Scope: `diagnose.sh` alone, its suite beside it; `citations.sh` is a separate pass, not run.
The reviewer ran `history-diagnose.bats` once (18 of 18) and probed on witnesses under `mktemp -d`.
Cross-model: L1 on points 1, 2, 5 and 6 (Agent opus, 4 valid), L2 on points 1 and 2 (`openai/gpt-6.1-sol`, 2 valid, generations verified 2/2, 0.006682 USD).
After the fixes: `history-diagnose.bats` 20 of 20, `history-tool.bats` and `history-rewrite.bats` 48 of 48, `shellharden`, `shfmt -w -i 2` and `shellcheck` clean on `diagnose.sh`.

- Point 1, accepted (Required Changes): with an upstream configured but gone (`[origin/main: gone]` after `git fetch --prune`), `git rev-parse --abbrev-ref '@{u}'` prints `@{u}` on stdout and exits 128, so the `upstream` line read `@{u}` then a stray `none`.
  With no upstream configured stdout stays empty and `none` was right.
  Fix: `--verify -q`. The test "reports the upstream, and none when it is absent or gone" fails on the old line and passes on the new.
- Point 2, accepted (Required Changes): `status.showUntrackedFiles=no` made `uncommitted entries` read 0 over untracked files.
  Measured 2026-12-28: no git configuration of the machine sets it (global, `~/.config/git`, `~/dotfiles` and the 32 other repositories at depth 1 and 2 of `~/Documents`), so the reviewer's "common" is false; accepted anyway as a free flag whose direction is the conservative one.
  Fix: `--untracked-files=normal`, pinned by "counts untracked files whatever status.showUntrackedFiles says".
  `rewrite.sh` keeps a bare `status --porcelain` at its two dirty-tree checks, out of this pass: under that setting the diagnosis now reports entries the rewrite does not see.
- Point 3, accepted (Strong Suggestions): `gh secret list -R` reads the Actions app only, and `--app` takes `actions`, `agents`, `codespaces` and `dependabot` (read from `gh secret list --help`).
  Probes added for `dependabot` and `codespaces`, pinned in "reads the whole GitHub inventory and names what it leaves out"; the `agents` app is not probed.
  The remainder, naming further objects in the `NOT CHECKED` line, is a hardcoded list left to the user and sits in `PLAN-DEFERRED.md`.
- Point 4, noted (Strong Suggestions): `log.showSignature=true` adds signature-check lines to the "Unpushed" list.
  The setting is unset on the machine, the defect is visible rather than a falsified count, and the fixup count is anchored on the hash.
  A fix is `-c log.showSignature=false` in `g()`; re-raise only with the setting found in a configuration.
- Point 5, noted: the signed and encoded loop walks `rev-list --all` where the counts exclude `refs/stash`.
  Unreachable on a default configuration (L1, read from the git source: a stash commit gets an `encoding` header only under a non-UTF-8 `i18n.commitEncoding`, and `git stash` signs nothing), unset on the machine, and `rewrite.sh` refuses `refs/stash`.
- Point 6, noted: the suite pinned none of `upstream`, `signed commits` above 0, `commits with an encoding` and a detached `branch`.
  Points 1 and 2 pin the first and the untracked count; the three others have no defect behind them.

## Walkthrough of 2026-12-28 on `citations.sh` (reviewer `posit-dev:critical-code-reviewer` on Sonnet, 7 points: 0 accepted, 1 rejected, 6 noted)

Scope: `citations.sh` alone, with the citation tests of `history-diagnose.bats`; no file changed.
The reviewer ran `shellharden --check`, `shfmt -d -i 2` and `shellcheck` (clean) and `history-diagnose.bats` (20 of 20), and probed both modes on witnesses with a private HOME.
Cross-model: L1 on points 1, 4, 5, 6 and 7 (Agent opus, 4 valid, 1 invalid), L2 on point 1 (`openai/gpt-6.1-sol`, invalid, generation verified 1/1, 0.004399 USD).

- Point 1, rejected (Required Changes): `rev-list --all` lists the stash commits as resolvable where `messages()` leaves the stash out.
  L1 and L2 both read it as accurate: the message filter chooses which messages are searched, the list names the commits that exist, and stash commits exist.
  Measured: 1 repository of 49 holds a stash (2 entries), and the prefixes of its stash-only commits are cited 0 times under the searched folders.
  The test "finds the commits cited in commit messages, the stash aside" pins the message side only.
- Point 2, noted: an origin with no owner gives the generic slug `repo`. 0 of 38 origins; the fix, if one appears, is `.+/.+` in both captures.
- Point 3, noted: the reviewer's test gaps are narrower than stated.
  The suite's repository sits under `$HOME/Documents/user`, so the `inside` branch is exercised, and `ambiguous` is pinned through a map; unpinned remain the slug forms other than the scp one, `ambiguous` in no-map mode and a symlinked root.
  No defect stands behind them, the precedent of the `diagnose.sh` pass.
- Point 4, noted: a file name holding a tab drops its citations with no `INCOMPLETE`, reproduced by the reviewer and by L1. 0 such names (`fdfind` and `find`). A fix reads the line and the match from the end of the row.
- Point 5, noted: reproduced by L1 (`éc7c3735` found by the message search, not by the file search). 27 distinct hex runs glued to a non-ASCII character under the searched folders, none resolving to a commit of the 49 repositories.
- Point 6, noted: reproduced by reading, no measurement possible beyond the count: 0 collisions of 7 characters among 4642 commits, the largest repository holding 1464.
- Point 7, noted: the mention search has no boundary, so `hebstr/hebstr` also prints `hebstr/hebstr-doc`, `-book`, `-slide`.
  Measured on the one repository with that slug: 691 of 2136 matches carry a further name character; L1 counted 116 of 1081 printed lines naming a sibling (about 11%), and the left side is unbounded too (`acme/proj`).
  Lines are added, none is missed, and the section belongs to the undecided item of "Open" (the matched lines printed up to 200 columns): a boundary regex with an escaped slug is the fix, decided with that item.

## Open

- Never run on a real repository: no rehearsal and no rewrite outside witness repositories. No repository was known on 2026-12-08 to be waiting for one.
- Never run either (2026-12-08): the push command of "After the run" in `SKILL.md`. The `git stash list` precaution under "Tidy the unpushed commits" rests on `git help stash`, with no measurement.
- Any rewrite of a history with merges or tags, purge or not, is unsupported until a real case.
- Undecided (2026-12-08): the "Mentions of the repository" section of `citations.sh` prints each matching line, up to 200 columns, so sensitive content on a line naming the repository is printed by the diagnosis, whatever the never-print rule of `SKILL.md` says.
- Cost grows with the commit count, several processes per commit: a rehearsal took 22 s on a witness of 400 commits, a diagnosis 23 s on 1214 (2026-12-08).
