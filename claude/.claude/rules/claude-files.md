---
paths:
  - "**/.claude/rules/claude-files.md"
---

# Files written for Claude

Injected by `inject-rules.sh` on the session's first write to a file meant for Claude or another agent (`CLAUDE.md`, `AGENTS.md`, rules, skills, memory, the tracking notes: plans, design notes, handoffs, recos, the deferred list, and the decision notes of `_meta/notes/`).

## Where the notes live

- A project's tracking notes are typed by prefix and live in the folder of their type: `.agents/plan/PLAN*.md` (the deferred list is `PLAN-DEFERRED.md`), `.agents/design/DESIGN-*.md`, `.agents/handoff/HANDOFF*.md`, `.agents/reco/RECO-*.md`.
- The legacy layout keeps them flat under `.claude/` (`.claude/PLAN.md`, `.claude/DEFERRED.md`, `.claude/HANDOFF.md`), and a project whose `.claude/` is a nested repository stays on it until the user un-nests it. Read the new path first and the legacy one next; write where the project's notes already are.
- What Claude Code reads itself stays under `.claude/` (`settings*.json`, `CLAUDE.md`, `rules/`, `skills/`, `agents/`), and `.agents/skills/` belongs to the agent-skills convention, never to a note.

## Language

- Everything meant for Claude or agents is written in English, French only when the user explicitly asks for it: memory files, skills with their agents and prompts, rules files, `CLAUDE.md`, the tracking notes, and the decision notes of `_meta/notes/`. The conversation itself still mirrors the user's language.
- A stored prompt (the handoff buffer, a continuation prompt) is Claude-facing whoever pastes it, so it is English too: what decides is the reader, never the writer. A French one already in the tree is the deferred debt of the line below, never the precedent to follow.
- Existing French content of that kind moves to English at its next substantial rewrite, skills one per conversation.

## Form

- In a tracking note, every table and every display equation goes inside a ``` fence: fenced content is the only thing a `panache` reformat leaves byte-identical, and these files are read by Claude rather than rendered. Never do this in a rendered document (`.qmd`, README, docs), where the table is the point. Rationale in `rules/quarto.md`.
- Cite by name, never by line number: code by its symbol (a function, a branch named by its guard), a test by its `test_that()`, `def test_` or `@test` title, prose by its section heading or a verbatim quote. A line number rots silently on any insertion above it, while a name either resolves under `rg -F` or fails loudly.
- A drifted line reference is never renumbered: in live text, convert it to a name in the same edit; in a dated or superseded section, leave it as record. A shift in line numbers alone is therefore never staleness for a sync or audit pass. Carve-out: a project `CLAUDE.md` that deliberately keeps `file:line` pointers in a named section owns their upkeep, and no new ones are added elsewhere. Detail and incidents in `feedback_line_number_cross_refs.md`.

## The handoff buffer

- One prompt per file: `.agents/handoff/HANDOFF.md` or the legacy `.claude/HANDOFF.md`, plus `HANDOFF-<TOPIC>.md` beside it. It is a buffer, not a document: the `handoff` skill fills it at a session boundary, and the user launches it into a fresh conversation with `claude-handoff [topic]`, which deletes it when `claude` exits 0. Empty or absent is its resting state, so finding content there usually means a previous session's prompt was never consumed: say so and ask before overwriting it.
- The fresh conversation is the point, not a preference. A skill gated on explicit invocation only fires on a `/name` the user types, so a prompt Claude prints in its own conversation can never reach one.
- A buffer that routes to such a skill opens on that `/name`, the rest of the file being its argument. The harness parses the command at the start of the pasted message only, and a skill carrying `disable-model-invocation: true` is absent from the model's own skill list, so a command line sitting under a title fires nothing and the fresh session improvises the procedure instead of loading it. Verified 2026-10-17 on `prune`: every invocation in `~/.claude/projects` opens on `<command-message>`, none follows prose.
- The `handoff` skill is its only writer; Claude never runs what it holds or proposes running it: a prompt in that file is the user's to send.
- It is overwritten whole rather than appended to, and it carries one prompt at a time. A prompt worth keeping is not kept here: the decision it serves goes to the note that owns it.
- The file was named `PROMPT.md` until 2026-11-08. A `PROMPT*.md` still in a project is the same buffer under the old name: rename it to `HANDOFF*.md` when the project is next touched, and update the `.gitignore` beside it, which lists the old pattern wherever it predates the rename.

## Content

- A tracking-file write states only what a command just confirmed (grep, count, `git log`, `git status`), never what recall suggests. The commit verifier re-derives these claims, and the ones the user's own action invalidates (a commit, a rename, a manual edit) are rechecked once they act.
- A step still open states a condition a command can check, never a command someone will type. "Zero `scoped_dir*` remain under `~/snap/chromium/common/chromium-headless/`" is one command away for any session, where "the first real `sys-cleanup chromium-headless` run takes the rest" was false for an unknown length of time and nothing could have caught it, the fact it asserted living only in whether a command had been typed. Where the act destroys its own evidence (a reclaim, a purge, a one-shot migration), the figure it produced is written as a dated measurement rather than as a live claim. Incident and the rejected tool-side remedy in `~/dotfiles/.agents/plan/PLAN-ORPHANS.md` § "A live step asserts a checkable state, and no run journal records one".
- `TODO.md` and `CALENDRIER.md` are the user's personal scratchpads: read them freely, never write to them, keep them out of every tracking update, and surface to the user a change they need. `NOTES.md` was one until 2026-11-09, when the user lifted its `permissions.deny` entry and had one rewritten and merged: it stays theirs, so it is written on their explicit request and never on a pass's own initiative.
- A tracking update deletes as well as records: an executed decision goes, unless it records a rejected alternative or a constraint that still binds future work. A step taken, a parameter changed, a verification passed belong to the commit message and to `git blame`.
- What the criterion protects, and a pass leaves alone: walkthrough blocks, the internal `Rejected` and `Voies écartées` lists, fragile hypotheses, unclosed residuals, a WHY the code cannot carry (`rules/code.md` forbids comments in code and routes it to the tracking note), a measurement no better copy holds, and everything a pending measurement step must still compare.
- A section that describes an artefact the repository carries goes: a script's exit codes, its flags and its cases are established better by its suite, which "Cite by name" above already prescribes citing by title. A verified fact with no other holder moves to a memory found through its index line, rather than staying in a plan only the verifier reads.
- After each cut, and not at the end of the pass, run `refs-lint.py <file>` on the file you cut from: it reports the named references that resolve nowhere in the project and lists every reference to an internal enumeration, which a cut breaks without breaking any name. A rename and a rewrite break a reference exactly as a deletion does. Its five kinds of false positive and the incidents behind it are in `~/dotfiles/.agents/plan/PLAN-PRUNE-OBSERVATIONS.md`.

## Where a new instruction goes

Every new instruction is routed by this test, applied in order (`~/dotfiles/.agents/design/DESIGN-INSTRUCTION-ROUTING.md`):

1. A deterministic mechanism can enforce it (a permission, a `PreToolUse` deny or ask, a `Stop` gate, a linter): it moves there, and `CLAUDE.md` keeps nothing, not even a sentence naming the hook; the hook's own message carries the instruction.
2. Its trigger is reading a file type through `Read`: a `paths:` rule. A `Write` of a new file loads no `paths:` rule.
3. Its trigger is a command, a tool, a path, a phrase or a session moment: a hook that injects the rule at that moment (`PreToolUse`, `UserPromptSubmit`, `SessionStart`), each injected file at or under 9,000 characters.
4. It is a multi-step procedure: a skill.
5. What remains stays in `CLAUDE.md` only if it applies in every session and is not derivable from the machine or the repository; its rationale goes to a note.

A new line in the global `CLAUDE.md` needs the user to have corrected the same behavior at least twice. The always-loaded set, `CLAUDE.md` plus every rules file without `paths:`, has a byte budget: an addition names what it displaces, and raising the budget is a recorded decision.
