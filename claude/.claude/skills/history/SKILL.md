---
name: history
description: 'Use when the user types `/history` to decide what to do about the git history of a repository: cluttered or unreadable commits, or content that must leave the history.'
disable-model-invocation: true
---

# Deciding what to do about a git history

Conduct the conversation in the user's language, whatever the language of this text.

Three outcomes: do nothing, tidy the commits that are not pushed, or rewrite published history.
The design is `~/dotfiles/.claude/DESIGN-HISTORY.md`.

## What Claude never does

- No git write on a real repository, whatever the git write guard lets through.
- `rewrite.sh` is run by the user, in both modes. Claude never runs it, and never gives it a terminal through `script`, `expect` or any other wrapper: the confirmation of `run` is only a barrier as long as nobody fabricates one.
- No write to GitHub.

## 1. Diagnose

Run it yourself, it only reads:

```bash
bash ~/.claude/skills/history/scripts/diagnose.sh <repository>
```

Report what it found, every `NOT CHECKED` and `INCOMPLETE` included: neither means "none".
List the consumers of the hashes (mentions of the repository, strings resolving to a commit) before proposing anything that writes.
Then ask what no script can see: other clones, other machines, anyone who cloned or forked it.

## 2. Choose, with the user

**Do nothing** is the default: the history is readable, or too much depends on its hashes.
A commit count is no motive.

**Tidy** when the clutter is in commits no remote holds.

**Rewrite** published history only for a real motive: content to purge, or a history nobody can read.
It changes every hash from the first touched commit onward.

State your recommendation with its reason, and stop until the user chooses.

## 3. Tidy the unpushed commits

No script. Give the command, which the user runs:

- with `fixup!` or `squash!` commits: `git rebase --autosquash @{u}`
- without: `git rebase -i @{u}`

Removing text from unpushed commits has its own traps, to walk through before the user starts:

- the edit lands in the commit that introduced the text, never in a commit on top;
- a replayed `git rm --cached` deletes the copy in the work tree;
- the reflog, the unreachable objects and `.git/filter-repo/` each keep the text until cleared.

`git history` is not used.

## 4. Rewrite

### The plan

Write `<repository>/.claude/history-plan`, which git must ignore, as must `.claude/history-map.tsv`.
One instruction per line, `#` opening a comment line:

```text
tip <hash of HEAD>
squash <first> <last> <message>
reword <commit> <message>
purge <path>
identity <name> <email@host in angle brackets>
```

- `squash` takes a contiguous range, oldest first, and gives the result the tree and dates of `<last>`.
- Messages are one line. Write them after reading the diffs of the range, in the convention of the repository.
- `purge` names one file exactly, or a directory with a trailing slash. A path still in `HEAD` is refused: the user removes it with a commit first.
- `identity` applies to the squashed commits only.

Before settling the `purge` lines, look for the earlier names of every purged path, with a command that prints names and no content: `git -c core.quotePath=false log -M --diff-filter=R --name-status --format='commit %h'`.
A row whose new name is purged gives an old name to purge too, to be followed in turn.
The survivor report of the rehearsal matches identical content only, and git misses a rename made together with a heavy edit: ask the user what else held that content.

When the motive is sensitive content, never print it: exclude the paths to purge from every diff and log that shows patches (`-- . ':(exclude)<path>'`).

Show the plan to the user and get it accepted.

### Rehearse, then run

Both are the user's commands.
Close the editor and any other session on the repository first.

```bash
bash ~/.claude/skills/history/scripts/rewrite.sh rehearse <repository>
```

It works on copies and ends on the `HEAD` it obtained.
Both modes ask each remote what its branch holds, which needs the network and the user's credentials, and refuse commits `HEAD` lacks.
Read its report with the user: the new log, the `pruned:` lines (a commit that was already empty is pruned too), the signatures dropped, and above all any purged content that survives under a kept path.
A root commit emptied by a purge stays, empty.

```bash
bash ~/.claude/skills/history/scripts/rewrite.sh run <repository> <HEAD> <new backup directory>
```

The user types it in a terminal outside Claude Code.
The backup directory must be new, outside the repository and outside every folder Syncthing shares.
On a failure once the history is being rewritten, the script prints the restore command, which sets the current `.git` aside as `replaced.git` in the backup directory.
When the branch could not be moved, it says that nothing was rewritten and prints none.

Refused, with no way around in this version: merges, tags, other branches, stashes, linked worktrees, shallow clones, declared message encodings, links inside `.git` outside `hooks`, and a purge where Git LFS holds content.

### After the run

- The script lists each citation of a changed commit with its new hash and substitutes nothing. A citation may already have been wrong, and a commit inside a squashed range maps to the squashed commit: go through them with the user.
- Remote-tracking branches are gone on purpose. From now on, no fetch or pull from the old remote and no push from an old clone: either brings the old history back. Other clones are replaced, not updated.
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
