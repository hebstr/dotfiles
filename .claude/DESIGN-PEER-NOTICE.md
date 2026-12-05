# DESIGN-PEER-NOTICE.md

Coordination between concurrent Claude sessions of this machine, without the user asking for it.
Design approved by the user on 2026-12-05; nothing is implemented yet.
The commit guard, which refuses a commit taking another session's work, is a separate mechanism: `.claude/DESIGN-COMMIT-GUARD.md`.

## Decision: one hook, `claude/.claude/hooks/peer-notice.sh`, has the model announce and makes a writer wait

Five points, approved together.

1. **Notice (push).** The hook denies, once, the first write and the first `git commit` in a repository where a peer lives, with the instruction to message that peer and then retry the same call.
2. **Wait.** Before an `Edit` or `Write`, when a `prek` process runs in the target's repository, the hook waits for it to end and then lets the write through. It needs no peer and no message, so it also covers a commit the user runs.
3. Section "4. Execute" of the `commit` skill gains one sentence: this refusal is retried after the message is sent and does not end the commit sequence.
4. The "already notified" markers survive a compaction, so that a peer is not woken twice. This differs on purpose from the rules markers, which `inject-project-context.sh` removes on `compact` and `clear`.
5. The `DEFERRED.md` row of 2026-09-30 (`unsealed` not telling a live peer from an ended one) stays separate: it changes a commit refusal, this note only notifies.

Terms of the notice:

- **Peer**: a live session of `claude agents --json` whose cwd is in the repository, or whose write journal (`claude-code-writes-<sessionId>.log`) has an entry there. The repository is that of the target file or of the commit, never that of the session's cwd. Memory writes count.
- **Frequency**: once per (peer, repository, moment), the moment being the write or the commit. Keyed on `sessionId`; the name is resolved when the message is requested, a session name having changed across a restart.
- **Refusal text**: the peers' names, their journaled files in the repository still modified, the instruction to load `SendMessage`, to announce the files this session expects to touch and the shared ones (`DEFERRED.md`, memory), to ask for a reply only on overlap, to announce the start and the end of a commit, then to retry. Nothing is resent to a peer that already has it, a reply to its own message included.
- **Left out**: subagent calls (their `SendMessage` goes out under the parent's address), files outside a git tree, opencode. A failing session listing lets the call through.
- The instruction lives in the hook's message, so nothing enters the always-loaded instruction set (steps 1 and 3 of "Where a new instruction goes" in `rules/claude-files.md`).

## Why a refusal, and why two mechanisms

**An injection alone arrives too late.** The hooks reference (`code.claude.com/docs/en/hooks.md`, read on 2026-12-05) places a `PreToolUse` `additionalContext` alongside the tool result, hence after the write or the commit. A one-time deny is what acts before; precedent, the `bats-skill` branch of `inject-rules.sh`.

**Both observed failures are a peer writing while prek ran.**

- 2026-11-29, about 11:56 UTC: a dotfiles commit failed on `symlinks-check` ("files were modified by this hook") because `dotfiles-73`, a session of the same repository, wrote three memory files during the hooks.
- 2026-12-03: a dotfiles commit launched at 23:35:25 UTC failed on the test hook; an `eds-prise` session made its first `~/dotfiles` write, in the memory store, at 23:36:30.

**The notice cannot close the second.** At the commit nothing named the writer as a peer, and a message the writer sends afterwards is read once the committer's own call has returned. The wait covers both cases without relying on the model.

**The notice covers what the wait cannot**: files a session intends to touch, shared files, a script live through stow. The case in view is the walkthrough of `metadata-only.bats` on 2026-12-05, which modified the suite before its first `ListAgents` and sent no message.

## Measurements, 2026-12-05

- `claude agents --json` (2.1.337) from a stripped environment (`env -i` keeping `HOME`, `PATH`, `XDG_RUNTIME_DIR`): exit 0, 215 to 309 ms over 5 calls.
- Trigger volume over the transcripts of 2026-11-29 to 2026-12-05 (49 sessions, 42 writing a file inside a git tree), counted as (session, peer, repository) triples: 15 under cwd alone, 21 under journal alone, 22 under their union, in 18 sessions. 7 of the 22 are peers whose cwd is elsewhere, 1 of them through memory writes only. The count covers write triggers only, subagent writes included although the notice leaves them out, and no commit trigger. Liveness is approximated by transcript activity cut at 30 minutes of idleness, so an open idle session is not counted. The script was a throwaway and was not archived.

## What this changes in earlier decisions

- **The requirement of 2026-09-27 that simultaneous sessions never block each other is amended by the wait**: a write will wait for a `prek` run in its repository to end. It was set in the section "A session is refused only for content its commit takes unverified" of `DESIGN-COMMIT-GUARD.md`.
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

## Open, none decided

- **Weakest assumption, untested**: after the deny, the model really sends before retrying. It takes two live sessions, and is the smoke test of the implementation. If it fails, the retry would have to wait for an observed `SendMessage`.
- Detecting a running `prek` through its working directory is untested.
- How long a hook may wait, and what the hook does when that runs out.
- `claude agents --json` has not been called from a registered hook.
- A message between sessions of different permission modes can be held, and a message wakes an idle peer.
- Writes made through Bash are seen by neither mechanism.

Trap for the suite: it runs under `prek`, so the process lookup of the wait has to be stubbed or a case would wait on the very run that executes it.
