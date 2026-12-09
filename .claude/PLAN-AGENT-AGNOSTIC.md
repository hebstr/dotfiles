# Opening the harness to agents other than Claude Code

Direction stated by the user on 2026-11-05, in their own words still vague: progressively emancipate the harness from Claude-specific features and move toward something more generalisable, flexible and agent-agnostic, keeping the same harness and the same quality, while continuing to use Claude Code alongside. **An opening and not a replacement.**
This note exists so the direction is on paper before the decisions that would ignore it, and it records no decision of its own: nothing here is settled.

## Where it has been weighed

`_meta/notes/agents/agent-notes-discipline-reco.md` sorts the note-management mechanisms into portable and Claude-specific.
The design that followed moved `rules/claude-files.md` off the `paths:` layer onto a hook, a step against this direction priced in `DESIGN-INSTRUCTION-ROUTING.md` § "`claude-files.md` gives up its real globs, and no other rule changes".
The chantier the user named, opening the plugins repository to any agent, is ruled on in `_meta/notes/agents/skills-repo-portability-reco.md`, whose decomposition is only partly executed.

The project-level layout (notes to `.agents/<type>/`, a root `AGENTS.md` as the single source of project instructions, step 1 in `~/dotfiles` alone) is ruled in `DESIGN-AGENT-LAYOUT.md`, approved on 2026-12-09.

## What stays open

The global `~/.claude/CLAUDE.md` against `AGENTS.md`: whether the hand-picked digest of `DESIGN-OPENCODE-HARNESS.md` § "`AGENTS.md` keeps what any agent can apply, 2026-09-21" moves toward an aligned copy.
The project-level half is decided in `DESIGN-AGENT-LAYOUT.md`; the accepted drift risk is in memory `project_opencode_agents_md_mirror`.
What "the same quality" means operationally for an agent without subagents, without hooks and without a skill gate, which is the question underneath the whole direction and which nothing here answers.
