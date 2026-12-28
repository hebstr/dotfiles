---
name: history
description: 'Use when the user types `/history` to decide what to do about the git history of a repository: cluttered or unreadable commits, or content that must leave the history.'
disable-model-invocation: true
---

# Deciding what to do about a git history

Conduct the conversation in the user's language, whatever the language of this text.

Three outcomes: do nothing, tidy the commits that are not pushed, or rewrite published history.
The design is `~/dotfiles/.agents/design/DESIGN-HISTORY.md`.

## What Claude never does

- No git write on a real repository, whatever the git write guard lets through.
- `rewrite.sh` is run by the user, in both modes. Claude never runs it, and never gives it a terminal through `script`, `expect` or any other wrapper: the confirmation of `run` is only a barrier as long as nobody fabricates one.
- No write to GitHub.
- Print sensitive content that is to leave a history, at any step: search its earlier names first, exclude those paths from every diff and patch (`-- . ':(exclude)<path>'`), and where a commit message may carry it, list commits by hash alone (`--format=%h`). A copy under a kept path escapes that pathspec: ask the user where one may be before showing a patch.

## 1. Diagnose

Run it yourself, it only reads:

```bash
bash ~/.claude/skills/history/scripts/diagnose.sh <repository>
```

Report what it found, every `NOT CHECKED` and `INCOMPLETE` included: neither means "none".
List the consumers of the hashes (mentions of the repository, strings resolving to a commit in files and in commit messages) before proposing anything that writes.
Then ask what no script can see: other clones, other machines, anyone who cloned or forked it.

## 2. Choose, with the user

A credential that a history holds counts as compromised: whatever is chosen, have the user revoke or rotate it first.

**Do nothing** is the default: the history is readable, or too much depends on its hashes.
A commit count is no motive.

**Tidy** when the clutter is in commits no remote holds.

**Rewrite** published history only for a real motive: content to purge, or a history nobody can read.
It changes every hash from the first touched commit onward.
A purge takes whole files, never text inside one: removing a line from a file that stays costs that file its whole history. Say so before recommending a rewrite.
Before recommending it, hold the diagnosis against what "Refusals" (section 4) lists with no way around.

State your recommendation with its reason, and stop until the user chooses.

## 3. Tidy the unpushed commits

No script. Give the command, which the user runs.
Every commit of `<base>..HEAD` has to be in the "Unpushed" list of the diagnosis: `<base>` is `@{u}` where that holds, otherwise the parent of the oldest commit to tidy, and `--root` where it has none.

- only `fixup!` or `squash!` commits to fold: `git rebase --autosquash <base>`
- anything else: `git rebase -i <base>`, with `--autosquash` when such commits are among them

A merge in that range is flattened unless `--rebase-merges` is given.

Removing text from unpushed commits has its own traps, to walk through before the user starts:

- the edit lands in the commit that introduced the text, never in a commit on top;
- a replayed `git rm --cached` deletes the copy in the work tree;
- the reflog, the unreachable objects and `.git/filter-repo/` each keep the text until cleared. Once the result is checked, the user runs `git reflog expire --expire=now --all`, then `git gc --prune=now`, and removes `.git/filter-repo/`, which no `gc` touches. Every stash but the last lives in a reflog: `git stash list` comes first. `git cat-file -e <old hash>` then has to fail, and `git fsck --unreachable --no-reflogs` to report nothing.

`git history` is not used.

## 4. Rewrite

### The plan

First have the user clear what "Refusals" lists below: several of them move `HEAD`, which the `tip` of the plan must name.

Write `<repository>/.claude/history-plan`, which git must ignore, as must `.claude/history-map.tsv`.
Where it does not, the user adds both paths to `.git/info/exclude`: an edit of `.gitignore` leaves the work tree dirty, and its commit moves `HEAD` past the `tip` of the plan.
One instruction per line, `#` opening a comment line:

```text
tip <hash of HEAD>
squash <first> <last> <message>
reword <commit> <message>
purge <path>
identity <name> <email@host in angle brackets>
```

- Lines come in any order, a hash is 7 to 40 characters, and `purge` takes the rest of its line as the path, unquoted.
- `squash` takes a contiguous range, oldest first, and gives the result the tree, author, committer and dates of `<last>`. A `reword` inside that range is refused.
- Messages are one line. Write them after reading the diffs of the range, in the convention of the repository.
- `purge` names one file exactly, or a directory with a trailing slash. A path still in `HEAD` is refused: the user removes it with a commit first.
- `identity` replaces both author and committer, on the squashed commits only.
- A replayed commit keeps its message: one citing a commit the plan changes goes stale unless a `reword` line replaces it, on one line, so its body is lost. A `purge` makes the tool rewrite a cited hash that still names a commit to its new hash, and nothing else in the message. The diagnosis lists the messages that cite a commit.

Before settling the `purge` lines, look for the earlier names of every purged path, with a command that prints names and no content: `git -c core.quotePath=false log -M --diff-filter=R --name-status --format='commit %h'`.
A row whose new name is purged gives an old name to purge too, to be followed in turn.
The survivor report of the rehearsal matches identical content only, and git misses a rename made together with a heavy edit: ask the user what else held that content.

Show the plan to the user and get it accepted.

### Rehearse, then run

Both are the user's commands.
Close the editor and any other session on the repository first. This one may stay open, and writes nothing in the repository until the run has ended.

```bash
bash ~/.claude/skills/history/scripts/rewrite.sh rehearse <repository>
```

It works on copies and ends by printing the `run` command, with the `HEAD` it obtained.
Both modes ask each remote what its branch holds, which needs the network and the user's credentials, and refuse commits `HEAD` lacks.
Ask the user to paste its whole output, once they have checked that no line shows what must not be printed.
Read its report with the user: the new log, the `pruned:` lines (a commit the purge empties is pruned, a commit that was already empty is kept), the signatures dropped, the recreated commits whose other headers (a `change-id`, say) are not kept, and above all any purged content that survives under a kept path.
A root commit emptied by a purge stays, empty.

```bash
bash ~/.claude/skills/history/scripts/rewrite.sh run <repository> <HEAD announced by rehearse> <new backup directory>
```

The user types it in a terminal outside Claude Code.
The backup directory must be new, outside the repository and outside every folder Syncthing shares.
On a failure once the history is being rewritten, the script prints the restore command, which sets the current `.git` aside as `replaced.git` in the backup directory.
When the branch could not be moved, it says that nothing was rewritten and prints none.

### Refusals

No way around in this version:

- a history with merges or tags;
- a commit declaring a message encoding;
- a `.git` that is not a plain directory (a submodule, a linked worktree checked out, a separate git directory), or that holds a link outside `hooks`;
- a purge where `.git/lfs` exists;
- a machine whose Syncthing configuration cannot be read or names no folder.

Cleared by the user, by hand, before the rehearsal:

- a work tree that is not clean: commit what it holds, a stash being refused too;
- a detached `HEAD`: switch to the branch;
- any ref besides the branch, the tracking branches of its name and the `HEAD` of each remote (tags are refused with no way around, above): other local or remote-tracking branches, stashes, notes, replace refs. Deleting one loses what only it holds, and a branch left on the remote keeps the old history;
- a remote branch of the same name, fetched or not, with commits `HEAD` lacks: integrate them without a merge;
- a remote that cannot be asked: network or credentials;
- a linked worktree: remove it;
- a shallow clone: `git fetch --unshallow`;
- borrowed objects (`.git/objects/info/alternates`): `git repack -a`, then remove that file;
- `core.worktree` set in the local configuration: unset it, only where the work tree is the repository itself;
- a leftover `.git/filter-repo`, or a `.filter-repo-rs.toml` at the top: move it aside;
- `.claude/history-plan` or `.claude/history-map.tsv` not ignored by git, or a map left by an earlier rewrite: ignore them, move the old map aside;
- a plan the script cannot apply, among them a `tip` that is not `HEAD`, a commit outside its history and a purged path still in it: the message names the cause;
- a temporary directory (`TMPDIR`) inside a folder Syncthing shares: point it elsewhere;
- a purge without `filter-repo-rs` installed.

### After the run

- The script lists the citations of a changed commit it finds, in files and in the commit messages of the repository, with the new hash, and substitutes nothing. Report its `NOT CHECKED` and `INCOMPLETE` lines with them. A citation may already have been wrong, and a commit inside a squashed range maps to the squashed commit: go through them with the user. A file changes only where the user accepts the replacement, and committing it is theirs. A commit message of the repository changes only through a rewrite, and the script itself substitutes nothing: a purge lets the tool update the hashes it resolves, so a citation the list still shows stays unless the user wants one. Claude can print the list again, which only reads: `bash ~/.claude/skills/history/scripts/citations.sh <repository> <repository>/.claude/history-map.tsv`.
- Remote-tracking branches are gone on purpose. From now on, no fetch or pull from the old remote and no push from an old clone: either brings the old history back. Other clones are replaced, not updated.
- Publishing is the user's, once they have read the new log. Where a remote is kept: `git ls-remote <remote>`, then `git push -u --force-with-lease=<branch>:<held> <remote> <branch>`, `<held>` being what that listing shows for the branch. A `<held>` absent from the `old` column of `.claude/history-map.tsv` means the remote moved since the run: stop there. The other branches and tags of the listing were never looked at, and can keep the old history.
- The backup holds everything that was removed. The user destroys it last, once the result and the remote are checked.

## 5. GitHub, guided and never scripted

A force push leaves the old commits readable by their SHA.
Whether to delete and recreate the repository is the user's call, after going through what the diagnosis listed under "GitHub": the deletion loses it, and deleting a private repository also deletes its forks.

If they choose it, show the target derived from `origin` and let them run it, without `--yes`:

```bash
gh repo delete <owner>/<repo>
```

It needs the `delete_repo` scope (`gh auth refresh -s delete_repo`).
Recreate, then push, only once the new history is verified.
