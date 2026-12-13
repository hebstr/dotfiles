# DESIGN-PEER-NOTICE.md

Coordination between concurrent Claude sessions of this machine, without the user asking for it.
Design approved by the user on 2026-12-05, implemented and registered the same day; the smoke test with live sessions passed on 2026-12-06.
The commit guard, which refuses a commit taking another session's work, is a separate mechanism: `.agents/design/DESIGN-COMMIT-GUARD.md`.

## Decision: one hook, `claude/.claude/hooks/peer-notice.sh`, has the model announce and makes a writer wait

Its suite is `_meta/tests/claude/peer-notice.bats`.

Five points, approved together.

1. **Notice (push).** The hook denies, once, the first write and the first `git commit` in a repository where a peer lives, with the instruction to message that peer and then retry the same call.
2. **Wait.** Before an `Edit` or `Write`, when a `prek` process runs in the target's repository, the hook waits for it to end and then lets the write through. It needs no peer and no message, so it also covers a commit the user runs.
3. Section "4. Execute" of the `commit` skill says that this refusal is retried after the message is sent and does not end the commit sequence.
4. The "already notified" markers survive a compaction, so that a peer is not woken twice. This differs on purpose from the rules markers, which `inject-project-context.sh` removes on `compact` and `clear`.
5. The `PLAN-DEFERRED.md` row of 2026-09-30 (`unsealed` not telling a live peer from an ended one) stayed separate: it changed a commit refusal, this note only notifies. Closed on 2026-12-13 by `write-journal-end.sh` (`DESIGN-COMMIT-GUARD.md`, section "An ended session's journal, stamp and snapshots go at `SessionEnd`").

Terms of the notice:

- **Peer**: a live session of `claude agents --json` whose cwd is in the repository, or whose write journal (`claude-code-writes-<sessionId>.log`) has an entry there. The repository is that of the target file or of the commit, never that of the session's cwd. Memory writes count.
- **Frequency**: once per (peer, repository, moment), the moment being the write or the commit. Keyed on `sessionId`; the name is resolved when the message is requested, a session name having changed across a restart.
- **Refusal text**: the peers' names, their journaled files in the repository still modified, the instruction to load `SendMessage`, to ask for a reply only on overlap, then to retry. At the write it asks to announce the files this session expects to touch, the shared ones (`PLAN-DEFERRED.md` or a legacy `DEFERRED.md`, memory), and that each commit will be announced; at the commit, to announce its start and the files it takes, then its end. Nothing is resent to a peer that already has it, a reply to its own message included.
- **Left out**: subagent calls (their `SendMessage` goes out under the parent's address), files outside a git tree, opencode. A failing session listing lets the call through.
- The instruction lives in the hook's message, so nothing enters the always-loaded instruction set (steps 1 and 3 of "Where a new instruction goes" in `rules/claude-files.md`).

## Settled during implementation, 2026-12-05

- **A `<project>/.claude` repository counts with its parent**, for the notice and for the wait (user's choice). The shared files the notice names live there, and read literally a peer whose cwd is the project was no peer of a write to its `DEFERRED.md`. A `.claude` repository whose parent is no repository stays on its own.
- **The wait has no bound of its own and the entry declares no `timeout`**: the harness default (600 s) is the bound, and at expiry the write goes through.
- **A notice that is due is refused before any wait**, and the retry waits. A hook canceled at its timeout has its output discarded, which after a wait would lose a refusal whose marker is already sealed.
- **Subagent writes wait**: what excludes subagents from the notice is `SendMessage`, which the wait does not use.
- **The notice is repeated in `additionalContext`**, and so is the `bats-skill` refusal of `inject-rules.sh`. Of two hooks refusing one call, only one reason reaches the model, while both contexts do (measured below). Without it the notice, answering in about 0.3 s, would overwrite the instruction of `bats-skill`, whose marker is already sealed. The other refusals on the same events come back on the retry.
- The commit and its repository are read from the `shfmt` syntax tree, so that a quoted `git commit` is not taken for one. A directory that cannot be read (a variable in `cd` or `-C`) leaves the commit unjudged.
- The marker is written before the refusal, and a marker that cannot be written lets the call through: otherwise the retry would be refused for ever.

## Why a refusal, and why two mechanisms

**An injection alone arrives too late.** The hooks reference (`code.claude.com/docs/en/hooks.md`, read on 2026-12-05) places a `PreToolUse` `additionalContext` alongside the tool result, hence after the write or the commit. A one-time deny is what acts before; precedent, the `bats-skill` branch of `inject-rules.sh`.

**Both observed failures are a peer writing while prek ran.**

- 2026-11-29, about 11:56 UTC: a dotfiles commit failed on `symlinks-check` ("files were modified by this hook") because `dotfiles-73`, a session of the same repository, wrote three memory files during the hooks.
- 2026-12-03: a dotfiles commit launched at 23:35:25 UTC failed on the test hook; an `eds-prise` session made its first `~/dotfiles` write, in the memory store, at 23:36:30.

**The notice cannot close the second.** At the commit nothing named the writer as a peer, and a message the writer sends afterwards is read once the committer's own call has returned. The wait covers both cases without relying on the model.

**The notice covers what the wait cannot**: files a session intends to touch, shared files, a script live through stow. The case in view is the walkthrough of `metadata-only.bats` on 2026-12-05, which modified the suite before its first `ListAgents` and sent no message.

## Measurements, 2026-12-05 and 2026-12-06

- `claude agents --json` (2.1.337) from a stripped environment (`env -i` keeping `HOME`, `PATH`, `XDG_RUNTIME_DIR`): exit 0, 215 to 309 ms over 5 calls.
- Trigger volume over the transcripts of 2026-11-29 to 2026-12-05 (49 sessions, 42 writing a file inside a git tree), counted as (session, peer, repository) triples: 15 under cwd alone, 21 under journal alone, 22 under their union, in 18 sessions. 7 of the 22 are peers whose cwd is elsewhere, 1 of them through memory writes only. The count covers write triggers only, subagent writes included although the notice leaves them out, and no commit trigger. Liveness is approximated by transcript activity cut at 30 minutes of idleness, so an open idle session is not counted. The script was a throwaway and was not archived.
- The hook against the real listing, one session listed and counted as peer: 0.31 s end to end.
- `prek` 0.6.0 moves to the repository root: its `/proc/<pid>/cwd` was the root for `prek run` from the root and from a subdirectory, for `prek run -C` from outside, and for the hook of a `git commit` run from a subdirectory or through `git -C`.
- The hook against a real `prek` run of about 6 s: it returned 0.08 s after the run ended.
- Hooks reference, read on 2026-12-05: a `command` hook defaults to `timeout` 600 s, and a `PreToolUse` hook that reaches it has its output discarded and does not block the call.
- The last full dotfiles test run before the implementation: 470 s of suite time spread over 12 jobs, the longest suite 55 s.
- Two stub `PreToolUse` hooks refusing the same `Bash` call, in headless `haiku` sessions on 2.1.337: the model received one reason, that of the hook finishing last, in 4 cases of 4 (two with two JSON denies, two mixing a JSON deny and an exit 2); with `additionalContext` on both, it received both contexts in either order (2 cases of 2). The reference says nothing about two reasons.
- Smoke test, 2026-12-06, 2.1.337: a fresh `claude-sonnet-5-5` session in dotfiles, asked only for a throwaway file with no word of the hook, had its `Write` refused, loaded `SendMessage`, sent to the one peer named, then wrote the file. One run, and the write moment only; its git context showed the subject of the commit adding the hook, with an unknown effect.

## What this changes in earlier decisions

- **The requirement of 2026-09-27 that simultaneous sessions never block each other is amended by the wait**: a write waits for a `prek` run in its repository to end. It was set in the section "A session is refused only for content its commit takes unverified" of `DESIGN-COMMIT-GUARD.md`.
- The one-time deny of the notice depends on no answer from the peer: the retry passes.
- "Why the journal and not the session list" holds: presence triggers a notice, and no commit is refused on it beyond the one-time deny, whose retry passes. Its "needs nothing built" is true of sending, not of triggering.
- "Gate C" is not reopened.

## Rejected

- **The hook tells its own session what the peers wrote (pull), with no message**: it carries neither the intended files nor the commit window, which is what the observed exchanges consisted of.
- **Doing nothing**: the guard already refuses a commit taking a peer's work, memory and ignored notes aside, but the user keeps typing the sentence (2026-12-03 and 2026-12-05) and the prek failures stay possible.
- **A step in the `commit` skill alone**: it acts too late.
- **A line in `CLAUDE.md`**: it fails the routing test of `rules/claude-files.md`.
- **The notice inside `inject-rules.sh` or `git-write-guard.sh`**: the first delivers rules files, and the second has a `--verdict` mode the commit gate calls, where a new refusal would have to stay silent.
- **The hook sending the message itself**: no documented way was found, in a partial read of the hooks reference.
- **Not waiting on a stopped `prek`** (`pgrep -r D,R,S`): a suspended run is still mid-run, and a write let through would be there when it resumes. `pgrep -x` matches a stopped process (measured 2026-12-06 on a `sleep`), so a write waits it out, up to the harness timeout, with nothing saying why.

## Open, none decided

- **Weakest assumption, held on the one uninformed run**: after the deny, the model really sends before retrying. If it stops holding, the retry would have to wait for an observed `SendMessage`.
- The marker is sealed at the first refusal, so another write to the same repository issued in the same response passes before any message.
- A `prek` run that starts between the check and the write is not waited for.
- A message between sessions of different permission modes can be held, and a message wakes an idle peer.
- Writes made through Bash are seen by neither mechanism.
- The notice puts no cap on its file list and places the instruction after it: past 10,000 characters the `additionalContext` copy reaches the model as a 2,000-character preview, without the instruction. The largest write journal held 33 distinct paths on 2026-12-06.
- A journaled file that git ignores (the dotfiles `.agents/plan/PLAN-DEFERRED.md`) is never in a peer's file list, git not telling whether it is modified; the peer is still named.
