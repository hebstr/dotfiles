# DESIGN: a manual `history` skill diagnoses a repository, then guides one of three outcomes

Approved by the user on 2026-12-08, not implemented.
It generalizes a one-off rewrite run on 2026-12-07 on one private project, whose scripts are the source material; their location is in the private `DEFERRED.md`.

## Decision

- One skill, `history`, invoked by the user only (`disable-model-invocation: true`), with its scripts under `claude/.claude/skills/history/scripts/`, on the precedent of `handoff` and its `tail.sh`.
- Three outcomes: do nothing (the default: a readable history, or too many consumers of the hashes), tidy unpushed commits, rewrite published history for a real motive only (a purge, an unreadable history).
- No trigger on a commit count, and no routine rewriting of published history.
- Claude runs no git write on a real repository: the user runs the rehearsal and the rewrite.

## The light outcome is a few lines of prose, with no script

- With `fixup!` commits: `git rebase --autosquash @{u}`. Without: `git rebase -i @{u}`.
- Text to remove from unpushed commits has its own traps (the edit lands in the introducing commit, a replayed `git rm --cached` deletes the worktree copy, the reflog, the unreachable objects and `.git/filter-repo/` each need clearing): `DESIGN-CLAUDE-REPO.md`, "The confidentiality read before the push (2026-11-08)".
- `git history` is not used.

## The diagnosis is a read-only script

- State: what is unpushed, merges, tags, branches, stashes, worktrees, signed commits.
- Consumers, by two searches that do not depend on a lockfile format, over `~/Documents` and `~/dotfiles`, ignored files included: the mentions of `owner/repo` (pins by tag), and the hexadecimal strings that resolve to a commit of the repository (lockfiles, notes).
- GitHub side through `gh` reads. Other clones and machines cannot be detected: the skill asks.
- The consumers are listed before any write.

## The rewrite reads a plan file, and `run` needs a rehearsed result and a terminal

- `rewrite.sh rehearse|run`. The plan file replaces the constants: `tip`, `squash <first> <last> <message>`, `reword`, `purge`, optional identity. Counts and branch name are derived.
- Mechanism kept from the source script: `git commit-tree` to regroup, then `filter-repo-rs --partial --invert-paths` to purge. Without `--partial` the tool removes `origin`; with it the work tree is still reset, so a clean tree is a precondition.
- Backup: a copy of `.git`, not a bundle (a bundle loses the reflog), outside every folder listed in the Syncthing configuration (the bare `~` of its defaults block excepted), refusing when that file cannot be read. It holds whatever is purged and is destroyed by the user, last.
- Rehearsal on copies of `.git`: refusals, two runs ending on the same `HEAD`, untracked files surviving, restore from the backup, real repository untouched.
- Verification: identical final tree, purged paths absent from every commit, purged blobs unreadable, no other ref, reflog expired, objects pruned, `.git/filter-repo/` removed.
- `run` takes the `HEAD` announced by `rehearse` and asks for a confirmation typed at a terminal.
- No pinned `filter-repo-rs` version: the rehearsal validates the installed one.
- Refused in the first version: merges, tags, any other ref.
- The old-to-new map composes the regrouping with the `commit-map` of `filter-repo-rs`. The source script paired commits by rank, which a commit pruned by the purge would shift.
- The hash search of the diagnosis runs again afterwards and lists each citation with its new hash. Nothing is substituted: a citation may already have been wrong, and a commit inside a squashed range maps to the episode commit.
- `~/.claude/hooks/git-write-guard.sh` does not read the git calls a script makes, nor `filter-repo-rs`, nor `gh repo delete`: the terminal confirmation is the barrier, the Bash tool of Claude having no terminal (measured 2026-12-08).

## GitHub is guided, never scripted

- A force push leaves the old commits readable by SHA: deleting and recreating the repository is the user's call, after the inventory of what the deletion loses.
- The command shows the target derived from `origin`, without `--yes`.
- No fetch from the old remote and no push from an old clone: either brings the old history back.

## Tests run on synthetic witness repositories

Bats suites under `_meta/tests/claude/`, building their repositories under `mktemp`, run by Claude like the other suites.
Nothing from the source project enters them.

## Rejected

- A procedure note alone: nothing tested, and the script is adapted by hand each time.
- A command in `bin-tools/.local/bin/` with a thin skill: a command-line surface to maintain for a rare operation, in two places.
- Two skills: the light outcome needs no script.
- `git history` (EXPERIMENTAL in git 2.56.1): its subcommands are `drop`, `fixup`, `reword` and `split`, it runs no hook and it refuses merges.
- Merge support now: no repository with a motive is known to ask for it (4 of 50 local repositories hold merges, 9 hold tags, counted 2026-12-08).
- `jj` (v0.48.0, read from its documentation and source on 2026-12-08, never installed or run):
  - no purge over the whole history was found in its documentation, so `filter-repo-rs` stays;
  - it replaces only the regrouping, about 35 of the 302 lines of the source script;
  - every rewrite updates the committer date, rebased descendants included, so kept commits change beyond their parent;
  - pinning that date goes through a debug key (`debug.commit-timestamp`, `JJ_TIMESTAMP`), one value per command as the source reads;
  - the git write guard does not see its commands, `jj git push` aside;
  - `refs/jj/` refs and its operation log keep old commits, one more cleanup after a purge.

  Revisit `jj` on a real need to split or reorder commits finely, or across merges.
  Its use to retouch unpushed commits day to day is a separate subject, not decided.

## Open

- Untested, the weakest assumption: the `commit-map` of `filter-repo-rs` 1.0.5 accounts for the commits the purge prunes. If it does not, the map has to be built another way. First test of the implementation.
- Unchecked: that no built-in command is already named `history`.
- Not decided: where the plan file and the hash map live.
- Not decided: whether signed commits are refused (`git commit-tree` without a signing option drops the signature).
- A purge on a history with merges or tags is unsupported until a real case.
- No repository was known on 2026-12-08 to be waiting for a rewrite.
