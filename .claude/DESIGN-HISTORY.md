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
- The light outcome is a few lines of prose in `SKILL.md`, with no script. `git history` is not used. The traps of removing text from unpushed commits come from `DESIGN-CLAUDE-REPO.md`, "The confidentiality read before the push (2026-11-08)".
- GitHub is guided, never scripted: a force push leaves the old commits readable by SHA, so deleting and recreating the repository is the user's call, after the inventory of what the deletion loses.
- The consumers of the hashes are listed before any write, by two searches that do not depend on a lockfile format, over `~/Documents` and `~/dotfiles`, ignored files included (and over the repository itself when it sits outside both).
- Citations are listed with their new hash after a rewrite and never substituted: a citation may already have been wrong, and a commit inside a squashed range maps to the squashed commit.
- The plan file and the hash map live in the target repository, `.claude/history-plan` and `.claude/history-map.tsv`, and git must ignore both (user, 2026-12-08): the convention for such files, they survive a restore of `.git`, and they never dirty the tree.
- Signed commits are accepted, the signatures of the recreated ones dropped and counted (user, 2026-12-08): 8 of 51 repositories under `~/Documents` and `~/dotfiles` held signed commits that day, committed by a forge or a third party, and no rewrite can keep the signature of a commit it recreates.
- Backup: a copy of `.git`, not a bundle (a bundle loses the reflog), outside every folder of the Syncthing configuration (the bare `~` of its defaults block excepted, see "Open"), refusing when that file cannot be read. The temporary copies of the rehearsal are held to the same rule. It holds whatever is purged, and the user destroys it last.
- No pinned `filter-repo-rs` version: `history-tool.bats` and `history-rewrite.bats` pin the behaviours relied on, and the rehearsal validates the installed binary.

## What the code cannot say for itself

- `filter-repo-rs --path` is a raw string prefix: it takes `a.bak` with `a`, and `datax/` with `data`. The purge goes through `--path-regex`, anchored and escaped.
- It prunes a commit that was already empty, and keeps a root commit the purge empties. The report lists every pruned commit rather than preventing either.
- Without `--partial` the tool removes `origin`; with it the work tree is still reset, which makes a clean tree a precondition.
- A purged path still in `HEAD` is refused: the final tree has to be identical, and that reset would delete the file from the work tree.
- A message is fed to `git commit-tree` on standard input and not through `-F`, which would add a final newline.
- A commit declaring an encoding is refused: `git commit-tree` drops the header and the tool transcodes the message.
- A remote-tracking branch holding commits `HEAD` does not is refused: deleting it would lose them, and the force push that follows would destroy them on the remote.
- `core.worktree` is refused because a copy of `.git` would write into the real work tree, a `.git` that is a link because the backup would copy the link, Git LFS content because a purge would leave it.
- `run` replays the rewrite on a throwaway copy and compares its `HEAD` with the announced one before asking anything, so a plan edited since the rehearsal is refused with nothing written and no state file is needed.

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

## Open

- Never run on a real repository: no rehearsal and no rewrite outside witness repositories. No repository was known on 2026-12-08 to be waiting for one.
- That no built-in command is named `history` rests on the commands reference of Claude Code, read on 2026-12-08; the strings of the binary prove nothing either way. Settled for good once `/history` is seen to load this skill.
- Defect: `synced_folders` of `rewrite.sh` drops every folder whose path is a bare `~`, not only the one of the defaults block, so a real share of the whole home would go unseen and a backup inside it accepted. No such folder was configured on 2026-12-08. To fix with a test that fails without it.
- Any rewrite of a history with merges or tags, purge or not, is unsupported until a real case.
- Cost grows with the commit count, several processes per commit: a rehearsal took 22 s on a witness of 400 commits, a diagnosis 23 s on 1214 (2026-12-08).
