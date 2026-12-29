# DESIGN-AGENT-SKILLS.md

Design note for where agent skills live, both the third-party ones installed from GitHub and the ones the user writes, first applied to the prek skill, decided 2026-09-18.

## Third-party skills go through the `agents` package and its lock

Decision, implemented 2026-09-18 with the `skills` CLI 1.7.0: a third-party skill is installed at user scope with the same CLI that wrote `agents/.agents/.skill-lock.json`, so it lands in `agents/.agents/skills/<name>/` and gets a lock entry whose `skillFolderHash` tracks upstream's tree sha.
The lock holds its own fields, `agent-skills-update` holds the install form in its repair line, and `_meta/notes/system/dotfiles-bootstrap.md` § "Agent skills" holds the two-package split, the plain-`stow claude` rule a skill's symlinked directory requires and the `agents` folding carve-out.
What none of them holds: `~/.claude/skills/<name>` is a per-machine relative symlink to `../../.agents/skills/<name>`, created by the installer and never tracked in git, and it reaches the WSL machine through Syncthing, whose `syncthing/.claude/.stignore` does not exclude `skills/`, resolving there because `stow agents` provides `~/.agents` (checked on WSL for prek by the user, 2026-09-18).

The convention took its second instance on 2026-10-17, `lucifer1004/claude-skill-typst`, and that one priced a cost prek was too small to expose: a vendored skill can ship data.
Its 9.4 MB of JSON API indexes put nine files over the 500 KB of `check-added-large-files`, the one hook of `prek.toml` that had no `^agents/` exclusion, so the exclusion was added and the guard now sees nothing any installer vendors.
Verdict, measurements and revert path in `~/dotfiles/_meta/notes/agents/typst-skill-reco.md`.

## The weekly sync of a skill's data and lock stays out of git

Decided 2026-12-29.
Since 2026-10-17 the only upstream changes of `typst` are a bot refresh of `data/*.json` (the Typst Universe index: new packages, version bumps) and the lock fields that follow it, `commit`, `skillFolderHash` and `updatedAt`: ten "sync the vendored typst skill" commits by 2026-12-21 and no prose or script change among them.
Nothing reads the git history of an index, and `agent-skills-update` regenerates it.

Decision: `agents/.agents/skills/typst/data/` is untracked and in `.gitignore`, and a `clean` filter `skill-lock` (`~/.config/git/clean-skill-lock`, attached to the lock by the root `.gitattributes`) pins the three fields to zeros and `1970-01-01T00:00:00.000Z` in what git stores.
No `smudge`: the working copy keeps the real values, so `skills update -g` still compares the true hash with upstream.
The fields have a fixed width, so the working-tree size matches the index and `git status` stays clean, which a filter on the data files could not give (measured 2026-12-29: a clean filter that freezes a file whose size changes leaves `git diff` empty and `git status` on `M`, the size mismatch the Positron theme filter accepts).

What stays visible is the review gate: `agent-skills-update` prints `git status --short` under "Changes to review before committing", and prose, scripts and a new or changed lock entry (source, path) still show there.
The filter and the exclusion cover `data/` and three lock fields only.

Ways ruled out:

- **A freeze filter on the data files** (`git show HEAD:%f`): the permanent `M` above, and a bypass to commit a deliberate refresh.
- **`git update-index --skip-worktree`**: per clone, invisible, and a fresh clone brings the noise back silently.
- **Ignoring the lock**: a fresh machine without it gets "nothing to update" from `agent-skills-update` and never restores the skill.

Limits accepted:

- A `pull` or `checkout` that rewrites the lock puts zeros on disk. The next `agent-skills-update` finds the hash stale, reinstalls the skill and writes the real values.
- The pull that carries the untracking removes `data/` from another clone until that reinstall.
- The committed lock no longer names the upstream version the tracked prose matches. It keeps `source` and `skillPath`, which is what a fresh machine needs.
- The filter holds only where `git/.gitconfig` is stowed, and an undefined filter is ignored without a word.
- A skill vendored later that ships data takes its own `.gitignore` line: the exclusion is not generic.
- An `updatedAt` that does not match `YYYY-MM-DDTHH:MM:SS.mmmZ`, or a `commit` or `skillFolderHash` that is not forty lowercase hex, falls through unpinned and the lock shows a diff again.

Tests in `_meta/tests/git/clean-skill-lock.bats`.

## A single target agent makes the CLI copy instead of symlink

`-a claude-code` alone installs a plain copy into `~/.claude/skills/prek` and nothing under `~/.agents/skills/`, while still writing the lock entry, so the skill silently misses the dotfiles.
The CLI forces copy mode whenever the targets resolve to one directory (`uniqueDirs.size <= 1` in `dist/cli.mjs` of 1.7.0) and `--copy` has no symlink counterpart.
Adding `cline`, whose skills directory is the canonical `~/.agents/skills` itself, makes two directories, so the CLI keeps symlink mode and writes no extra file for Cline.

## The prek skill was removed

Decided 2026-12-03: `rules/prek.md` takes its place, loaded on reading a `prek.toml` and pointing to `https://prek.j178.dev/llms.txt`.
The skill had been adopted because prek's config surface is thin in training data and reading the docs on demand depends on remembering to look.
Against it: the user never invoked it, it was not loaded during a full day of prek work its description matched, it covers none of the traps that day met, and its example uses the legacy `ruff` hook id.
Accepted loss: creating a first `prek.toml` reads no file that would load the rule.

## `gh skill install`, the README's method, was rejected

`gh skill install j178/prek prek` is the only install method prek documents (README, "prek skill for agents").
At its default user scope it writes into `~/.claude/skills/`, a plain directory outside stow, so the skill would be synced by Syncthing but never tracked in git.
With `--dir ~/dotfiles/agents/.agents/skills` it reaches the dotfiles, but puts a second installer in the directory: `gh skill` injects its own metadata into the `SKILL.md` frontmatter and the lock would not know the skill; `gh skill update` scans a fixed list of host directories (whether it reads a custom `--dir` is unverified) and prompts for the source of every skill lacking its metadata.

Vendoring a copy into `claude/.claude/skills/` was rejected: that directory holds the user's own skills, and a copy has no update path.

## Updates run through a dedicated `agent-skills-update` script and module

Decision, implemented 2026-09-18: `bin-update/.local/bin/agent-skills-update`, wired into `sys-update` as the `agent-skills` module (no sudo), on the model of `claude-plugins-update` and its `update_claude_plugins` wrapper.
Its steps and its exit codes are established by the script and by `_meta/tests/bin-update/agent-skills-update.bats`, the module's wiring by `_meta/tests/bin-update/sys-update.bats`, both guards included: it skips when the directory `~/.agents` resolves into is outside a git working tree, and it exits non-zero when a lock entry is not current upstream.
What neither states: the currency check joins the lock fields on the unit separator `\x1f` rather than with `@tsv`, because `read` collapses consecutive tabs as whitespace and an empty hash would otherwise take the `ref` value and be reported stale.

Why `update -g` is safe to drive: in `skills` 1.7.0 it compares each lock entry's `skillFolderHash` with GitHub and reinstalls a changed skill through `add <source> --skill <name> -g -y`, whose targets are the detected agents plus every agent reading `~/.agents/skills` (`ensureUniversalAgents`).
That is always at least two directories, so the copy trap above does not apply to updates.

The CLI version is not pinned: `npx -y skills` runs the latest release, the same move-to-latest behavior `css-toolchain-update` has; the post-update check is what catches a release that changes the layout.

Rejected:

- An extra step inside `claude-plugins-update` (the user's initial suggestion): that script runs on both machines while skills must update on the main one only, it drives another CLI (`claude`, not npm's `skills`, which serves Copilot too), and a skills failure would share the plugins row of the status table.
- An inline one-liner module in `sys-update`, as for `npm`: `rules/install.md` keeps that form for tools with no bespoke shape, and here the git guard and the post-check are one; inline, only the dispatch would be testable.
- Running `npx -y skills update -g` by hand: nothing prompts it and nothing keeps it off the WSL machine.

## The CLI can skip a skill and still report success

The currency check exists because the first real run, 2026-09-18, reported `OK` while updating nothing.
`tw93/Waza` had just duplicated every skill under both `skills/<name>/` and `plugins/waza/skills/<name>/` (identical for some, divergent for `health`, `read` and `write`) and renamed `design` to `ui` ("so it stops shadowing Claude Code's /design").
`skills update -g` skipped the six ambiguous skills ("Multiple current paths match"), left `design` in place ("Skipping deletion in non-interactive mode"), then printed "All global skills are up to date" and exited 0.
Comparing the lock hash against the upstream tree SHA is what makes the check exact without parsing the CLI's wording.

## The Waza skills were removed, not migrated

Decided 2026-09-18: the seven Waza skills went with their lock entries and their `~/.claude/skills/` links, and the lock held prek alone from that date until `typst` joined it on 2026-10-17.
No replacement was installed.
Two migrations were weighed and dropped by the user: the full `waza@waza` Claude Code plugin (it also brings `write`, which would auto-trigger on prose work that `CLAUDE.md` routes to `/workflow:write`, and `ui`, overlapping `frontend-design`), and one `waza-<name>@waza` plugin per skill.
Side effects accepted: GitHub Copilot lost the same skills (it read them from `~/.agents/skills`), and `/read` no longer takes URLs ahead of WebFetch.

## `~/.agents/skills` is not a second home for the skills the user writes

Decided 2026-09-20, after the proposal to consolidate every personal skill into `~/.agents/skills` for harness portability.
The split stands: `agents/.agents/skills/` holds what an installer vendors and the lock tracks, `claude/.claude/skills/` holds what the user writes.

Claude Code does not read `.agents/skills`, settled in the installed 2.1.278 bundle: runtime discovery resolves the six sources its documentation lists (https://code.claude.com/docs/en/skills, "Choose where skills load"), and every occurrence of the string `.agents/skills` sits instead in an importer that reads `~/.agents/skills` and `~/.cursor/skills` to copy into `~/.claude/skills`, a one-way migration bridge rather than a read path.
No setting and no environment variable adds a skills directory, and `--add-dir` is session-scoped and still expects the `.claude/skills/` shape.

The portability the proposal sought is real but points elsewhere: Codex reads `$HOME/.agents/skills` as its primary user path, Gemini CLI treats `~/.agents/skills` as an alias taking precedence over `~/.gemini/skills`, and Cursor and GitHub Copilot read it too.
None of those harnesses is installed on this machine, so `~/.agents/skills` has exactly one reader here, Claude Code, through the per-skill symlinks.

What condemns the move regardless of who reads what: `skills update -g` reinstalls a changed skill by replacing its directory wholesale rather than merging, so a hand-written skill sitting in the installer's canonical directory is one name collision away from being overwritten with no prompt (`vercel-labs/skills` issues #455 and #1906, both open 2026-09-20).
The separation is what lets `agent-skills-update` treat everything under `~/.agents/skills` as replaceable without loss.
The mirror move, folding everything into `claude/.claude/skills/`, was already measured and rejected in "A single target agent makes the CLI copy instead of symlink" above.

This holds as long as Claude Code ignores `.agents/skills`.
If https://github.com/anthropics/claude-code/issues/16345 ships, `claude/.claude/skills/` becomes the redundant half and the split is worth reopening, but not in the direction proposed here: the overwrite argument survives that change untouched.

## The `skills` CLI lands in `~/.agents/skills` whatever agent is named, measured 2026-11-08

The question arose from the other end on 2026-11-08: whether `npx skills add hebstr/skills` is the route serving the user's own seven skills to opencode on `cpd`, which has no Claude Code and no link farm.
It is not, and the reason is where the CLI writes rather than what it fetches.

Measured that day, twice, in a throwaway `HOME` under the session scratchpad, the second run with `CLAUDECODE` unset so that `@vercel/detect-agent` would name opencode instead of the calling agent: `npx -y skills add hebstr/skills -g -a opencode -s '*' -y` copies the seven into `~/.agents/skills/<name>` and creates nothing whatsoever under `~/.config/opencode/`.
That is not what either the CLI or its documentation announces: its bundle declares `globalSkillsDir: join(configHome, "opencode/skills")` for the `opencode` agent and detects it by `existsSync` on `~/.config/opencode`, which the scratch `HOME` provided, and `docs/agents.md` gives `~/.config/opencode/skills/` as the global path.
So the installer's canonical store is the only destination it uses, and the documented per-agent path is not honoured on this build.

Why that disqualifies the route here, and it is not the overwrite argument above: `~/.agents` is a stow link into `~/dotfiles/agents/.agents`, whose files, `.skill-lock.json` included, are tracked by git.
The only destination therefore sits inside the dotfiles working tree, which `DESIGN-CPD.md` § "Open points" declares read-only on `cpd` ("The clone is a consumer, never a place the repository is edited").
An install there leaves seven untracked directories and one modified tracked file in a clone whose update path is `git pull --ff-only`, which refuses rather than reconciles, and `_meta/notes/system/backup-cpd000001-setup.md` would copy the duplicates out.
Committing them instead would duplicate 30 prose files in a second repository, against the one-`SKILL.md` rule of `_meta/notes/agents/skills-repo-portability-reco.md`, and would hand the user's own skills to `agent-skills-update`, which exists to treat that store as wholly replaceable.
The route also needs node and npx on `cpd`, which nothing establishes: what is measured there is that the npm registry answers for the dependency opencode fetches with its own runtime.

What the measurement does not condemn: the fetch itself, which is faithful (see the reco note's "What public sources cannot settle"), and the route for a third party or for any harness outside this machine's git transport, where it stays the recommended one.

Reopening conditions, either of which makes the route clean and then better than the clone, being zero-configuration and carrying an update verb: `~/.agents` stops being tracked by the dotfiles, or the CLI starts honouring its own `~/.config/opencode/skills`.
The route taken instead on 2026-11-08 is in `DESIGN-OPENCODE-HARNESS.md` § "The seven skills of `hebstr/skills` leave the farm for the clone, 2026-11-08".

## Where a skill the user writes goes is decided by its coupling to this machine

Decided 2026-10-08, while designing `poc` (`DESIGN-POC.md`), the two candidate homes being `claude/.claude/skills/` and the `hebstr` marketplace, whose repository was named `claude-code-plugins` then and `hebstr/skills` since 2026-11-08.
The criterion was never written down although both precedents existed, so a session without it argued the placement from scratch.

The criterion: a skill whose load-bearing steps read this machine's stack, harness or corpus stays in `claude/.claude/skills/`; the marketplace takes only what someone else can install and run.

The split is already clean enough to be read off the tree, by one `rg` for markers of this machine (`dotfiles`, `/home/julien`, `Zotero`, `ju-TP`, `_meta/notes`): one file carries them across the published `audit/` and `workflow/` plugins of `~/Documents/packages/skills`, against several under `claude/.claude/skills/`, where `zotero/SKILL.md` hardcodes `~/Zotero` and `design/SKILL.md` names `_meta/notes/`.
The marketplace skills that do need environment facts discover them at runtime instead, which is what the reviewer scan of `audit/walkthrough/scripts/scan-reviewers.py` does for `walkthrough` and `blindspot`: the available reviewers are read off the installed plugins, with no hardcoded list.

What the criterion costs on the user-level side, accepted: nothing lints those skills, nothing tests them, and they exist on one machine.
What it buys is a skill naming the hook surface of `~/.claude/settings.json` directly rather than discovering it, which is the difference between a pass worth starting and one that is not.

The criterion took its second application on 2026-10-17 with `typst-reviewer`, where it overturned the placement the brief had argued for: `DESIGN-TYPST-REVIEW.md` holds that decision, and the premise it refutes, that `scan-reviewers.py` discovers reviewers off the installed plugins alone, when it scans `~/.claude/skills/` first.
The third application, on 2026-10-23 with `review-prose`, took it the other way round: the route is distributable, pandoc plus `rg`, and what keeps the skill user-level is that it cites `rules/docx.md`, defers to `review-comments` and closes by writing into this user's tracking files (`DESIGN-REVIEW-PROSE.md`).

This rules on user level against marketplace only.
Whether a project-level `.claude/skills/` ever holds one of these is open.

## The four skills outside stow are resolved

The `DEFERRED.md` entry of 2026-06-01 listed `bookmarks-manager`, `history-analyze`, `model-extract` and `ref` as living in `~/.claude/skills` outside git.
Settled 2026-09-20:

- `ref` was vendored into `claude/.claude/skills/ref/` and its nested `.git` removed.
  Its remote `github.com/hebstr/ref-skill` was deleted 2026-09-20, so the dotfiles hold the only copy and its one-commit history is gone.
- `bookmarks-manager` was vendored the same day, then deprecated and deleted.
  Its concept, its tracking to rebuild and the dead ends of the search for its code are in `_meta/notes/apps/bookmarks-manager-archive.md`, where they moved on 2026-10-13 out of a `DEFERRED.md` row that had no trigger.
- `history-analyze` and `model-extract` were deleted.
  This reverses the 2026-06-01 reading that they "belong in the hebstr plugin": no migration was performed and none is planned.

`developing-with-streamlit` keeps two byte-identical copies, one tracked under `agents/.agents/skills/` and one untracked in `~/.claude/skills/`, and that is deliberate.
`uv run streamlit skills --global --yes` writes both locations in a single pass, which `_meta/notes/agents/streamlit-agent-skills.md` records, so replacing the second with a symlink would diverge from the installer and be undone on its next run.
Deduplicating it was proposed and dropped on 2026-09-20; the copy costs 24 KB and Claude Code loads only the `~/.claude/skills/` one.

Vendoring these was consistent with the rejection of vendoring recorded for prek above, not a contradiction of it: that rejection turns on a third party's upstream moving underneath a copy, and here the upstream was the user.

What vendoring costs, before the next one: a skill developed under its own conventions enters the repository's commit gate on arrival, `prek.toml` exempting the `agents` package from most hooks and `claude/.claude/skills/` from `panache-format` alone, so `ref` arrived with a `prose-lint` backlog that had to be cleared file by file through `/workflow:write`.
Two constraints shaped that pass and will shape the next one.
The `prose-lint-pretool` hook rejects any write leaving the file with a violation, so a file carrying several is rewritten whole in one call rather than corrected line by line.
And a dash inside a verbatim quotation cannot be edited away without falsifying the quote: the one case, Heiss on generated chunks in `quarto/heiss-snippets.md`, was converted to indirect speech instead.

## A third-party skill the user means to extend is forked into `claude/.claude/skills/`

Decided 2026-12-21 with `learn`, adapted from `DrCatHicks/learning-opportunities` (CC BY 4.0) at commit `2dee72c8c4a2` and invocable by `/learn` only, after an in-context trial of the upstream skill the same day (memory `project_closed_tool_evaluations`).
The rejection of vendoring for prek above does not apply: it turns on a copy having no update path, while here the user means to diverge with their own rules, so the copy is the user's skill and upstream is a source rather than a dependency.
Rejected: the `skills` CLI install with local edits, which `update -g` would overwrite whole, and a GitHub fork, a second repository holding nothing the dotfiles do not.
The licence binds because the dotfiles are public: `SKILL.md` and the header of `resources/PRINCIPLES.md` carry the credit, the licence link, the source commit and the list of changes, the em dashes among them, since `prose-lint-pretool` refuses one even in a verbatim copy.
Upstream is followed by hand: `gh api repos/DrCatHicks/learning-opportunities/compare/2dee72c8c4a2...main` lists what moved since the fork (`identical` on 2026-12-21).
`resources/PRINCIPLES.md` was condensed on 2026-12-22 (15 Ko to 5.5 Ko, bibliography moved to `resources/SOURCES.md`, never read in a session), so it no longer matches upstream line for line: an upstream change to that file is merged by hand, section by section.
Its claims were then checked against the full texts of the cited papers and restated to what they say, a paper named beside each and "(no source)" where none carries it (6.8 Ko after the pass): they diverge from upstream on purpose, `.agents/reco/RECO-LEARN-LITERATURE.md` holds the evidence, and a merge keeps the corrected wording.
`SOURCES.md` carries its own credit header.

Second instance, 2026-12-24: `unslop-ui`, forked from `heydamir/unslop` (CC BY 4.0), folder `skills/unslop/` at commit `7b01aa91a3f0`, renamed to complete the `unslop-*` family beside `unslop-comments`.
The tree was copied byte for byte and every later change is an Edit, so `diff -r` against a clone of upstream shows exactly the fork's changes (`SKILL.md` and `agents/openai.yaml` on the day of the fork).
Upstream already carries its credit in each reference file and prints `unslop by @heydamir` on every story video, so those stay; `SKILL.md` adds the source commit and a "Changes from upstream" list.
Upstream is followed by `gh api repos/heydamir/unslop/compare/86c7e48a902b...main`, the commit the fork was last merged with.
Its 14 commits since the fork (`7b01aa91a3f0...86c7e48a902b`) were merged by hand into the scripts on 2026-12-27, hunk by hunk, gated by a diff of upstream's scripts stripped of their `//` lines against the fork's: the gate and the record are in the "Merge of 2026-12-27" section of `DESIGN-UNSLOP-UI-SCRIPTS.md`.
The comments of its four scripts (`story-letters.mjs` arrived with the merge) were removed on 2026-12-24 (`/unslop-comments`), so `diff -r` against upstream also shows that; the reasons they held are in `DESIGN-UNSLOP-UI-SCRIPTS.md`, which an upstream merge of those scripts has to keep true.
The walkthrough of 2026-12-27 on its three scripts (`posit-dev:critical-code-reviewer`) changed two behaviours, one in `snapshot.mjs` and one in `story.mjs`, so `diff -r` shows them too; they are in the "Changes from upstream" list of its `SKILL.md` and the record is in `DESIGN-UNSLOP-UI-SCRIPTS.md`.
The walkthrough of 2026-12-28 on `snapshot.mjs` added two more, an error-status warning and the `color-scheme` pin, recorded the same way.
Walkthrough of 2026-12-24 (`audit:skill-adversary`): `unslop-ui` is explicit-only like its sibling, and the other changes it led to are in the "Changes from upstream" list of its `SKILL.md`.
The 34 KB `SKILL.md`, the story video, the image-generation material and the RTL and CJK references stay as upstream: they cost nothing unless asked for, and moving them would widen the `diff -r` against upstream.
Open, written only if the skill is used on those screens: a Streamlit, Quarto and pkgdown note (the skill names none of them) and a line saying the house typography wins over the copy rules (French spacing, caption periods).

## Open points

- The post-update check detects a layout change after the files are rewritten; recovery then goes through git.
