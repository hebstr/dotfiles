# DESIGN-AGENT-LAYOUT.md

Design note for the project-level agent-agnostic layout: the tracking notes of a project leave `.claude/` for `.agents/<type>/`.
Approved by the user on 2026-12-09, with one narrowing: step 1 covers `~/dotfiles` alone.
It sits under `PLAN-AGENT-AGNOSTIC.md`, the umbrella note of the direction stated on 2026-11-05, which records no decision of its own.
Scope: the project-level `.claude/`; `~/.claude` is unchanged.

## Premises ruled by the user on 2026-12-09, not reopened here

1. Notes written by agents are typed `plan`, `design`, `handoff`, `reco`, prefixed `PLAN-*`, `DESIGN-*`, `HANDOFF-*`, `RECO-*`, and live in a subfolder of the type's name under `.agents/`. They migrate in one move, never through an intermediate `.claude/<type>/`.
2. What Claude Code reads itself stays under `.claude/`: `settings.json`, `settings.local.json`, `CLAUDE.md`, `rules/`, `skills/`, `agents/`. Nothing under a `.agents/` directory is read by Claude Code and `.agents/skills` is not a skills location (checked against the docs on 2026-12-09).
3. The inventory of `~/dotfiles/.claude/` on 2026-12-09: 41 files, 27 tracked and 14 git-ignored (13 notes and `settings.local.json`, the buffer `HANDOFF-DESIGN.md` of the session that wrote the brief aside). `DEFERRED.md` becomes `PLAN-DEFERRED.md`, `PRUNE-OBSERVATIONS` and `TRIAGE-MEMORY` go under `plan/`, `ANTI-SYCOPHANCY-PLAN` becomes `RECO-ANTI-SYCOPHANCY`.
4. `PLAN.md` stays, moves to `.agents/plan/PLAN.md`, keeps its session-start mandate and its 20,000-byte cap (`DESIGN-INSTRUCTION-ROUTING.md`, section "The `PLAN.md` mandate stays and the plan file gets a growth cap, against the reco's verdict"). `~/dotfiles` gets no index `PLAN.md`.
5. A project's `AGENTS.md` at the root is the single source and the root `CLAUDE.md` is reduced to `@AGENTS.md` plus Claude-only lines. This re-decides the rejected per-project `AGENTS.md` symlink of `DESIGN-OPENCODE-HARNESS.md`, section "A project's `.claude/` is loaded like Claude Code loads it, 2026-09-21". It is not needed in `~/dotfiles`, which has no project `CLAUDE.md`.
6. The `audit:walkthrough` skill is corrected at its source at execution time, in `~/Documents/packages/skills`.

## Decision, six parts approved together

1. **Step 1 is `~/dotfiles` alone, where the parent repository tracks the notes.** The projects whose `.claude/` is a nested repository keep their notes under `.claude/`, untouched, until the user decides to un-nest each one as `~/dotfiles` was on 2026-11-07. Their move to `.agents/` is then made once, together with the un-nesting, which keeps premise 1's single move.
2. **A project's `.agents/` holds tracking notes only**: `plan/`, `design/`, `handoff/` and `reco/`. Overturned in part by the user on 2026-12-09: it also holds the ignored `screenshots/` when the project keeps its notes there (section "Verification captures follow the notes"). `skills/` stays reserved for the agent-skills convention and is never a note type. The global skills store `~/.agents` (`~/dotfiles/agents/.agents`, managed by `agent-skills-update`) holds `skills/` and `.skill-lock.json` and no note.
3. **No `.claude/skills` link to a shared `.agents/skills`.** No project has a `.claude/skills`, so nothing would consume it, and the link is untested at project level. Reopen at the first project-scoped skill.
4. **The handoff buffer is `.agents/handoff/HANDOFF.md`, and a topic buffer is `.agents/handoff/HANDOFF-<TOPIC>.md`.** The global `CLAUDE.md`, `rules/claude-files.md` and the skills `handoff`, `commit`, `prune`, `history`, `design` and `poc` read the new path first and the legacy `.claude/` path as a fallback. The fallback has no end date: it stays until the last nested project is un-nested.
5. **Every note of `.agents/` is published except what four paths name, and `.claude/` is gone (ruled by the user on 2026-12-09, after the move).** The deny-by-default `.agents/.gitignore` first approved was deleted by the user; the root `.gitignore` now names what stays out: `/.agents/screenshots/` (image artefacts), `/.agents/handoff/` (transient buffers), `/.agents/plan/PLAN-PRIVACY.md` (an index of the sensitive data the public repository holds) and `/.agents/design/DESIGN-SSH.md` (LAN topology and SSH posture). This lifts, for the other notes, the exclusion the confidentiality read of 2026-11-08 had ruled (`DESIGN-CLAUDE-REPO.md`); a review of those notes on 2026-12-09 found no credential. A new note is therefore publishable by default: whether it belongs in the list above is checked before the commit that adds it. `~/dotfiles/.claude/` holds no file the repository tracks, `settings.local.json` being ignored by the global `git/.config/git/ignore`.
6. **The hooks scope by type folder, never by `*/.agents/*`.** The four folders are named in the `case` patterns of every hook that today names `.claude/`.

## Why `*/.agents/*` is the wrong glob

`~/.agents/skills/**` holds third-party skills. A glob on `.agents/*` would apply to them the dash exemption of `prose-lint-pretool.sh` and `format-on-edit.sh` and the `claude-files` trigger of `inject-rules.sh`, which exist for the user's own tracking notes. Four explicit alternations (`*/.agents/plan/*.md` and its three siblings) cost four lines per hook and reach nothing else. Bash `case` has no brace expansion, so they are written out.

## `excluded()` of `commit-stale.sh` must learn `.agents/`, or an ignored note blocks the gate

`excluded()` exempts a path only when it sits under `$base/.claude/` or one of the four type folders of `$base/.agents/` and the repository ignores it. In the default mode the journal loop is saved by `in_work_tree_unignored`, which skips any ignored path. In `only` mode, the explicit `WRITES` list of the verifier and the commit gate, `excluded()` is the sole filter: without the type folders in its prefix test, an ignored note such as `.agents/plan/PLAN-PRIVACY.md` would be classed as changed and could never be committed. An ignored path elsewhere under `.agents/` stays counted, so `.agents/skills/` gets no exemption (`commit-stale.bats`, "--only keeps an ignored .agents path outside the four note folders").

## The `.gitignore` allowlist worked with one added line (superseded 2026-12-09)

The user replaced the allowlist by named exclusions the same day (part 5); what follows records the form approved first and why the per-type variant lost.
Tested in the scratchpad on 2026-12-09 on a throwaway repository with `.agents/.gitignore` set to `*`, `!*/`, `!.gitignore`, `!plan/PLAN-A.md`, `!design/DESIGN-A.md`. The two listed notes and the `.gitignore` showed as untracked. An unlisted note in `plan/`, an unlisted note in `design/`, the buffer in `handoff/`, a file in a new `newtype/` folder and a file at the `.agents/` root were all ignored. `!*/` is the added line against the present `.claude/.gitignore`, needed so git descends into the type folders.
The per-type `.gitignore` alternative was rejected on reasoning, not on a run: a new type folder would carry no ignore file and its notes would show as publishable by default, which is the allow-by-default failure that `DESIGN-CLAUDE-REPO.md` ("The confidentiality read before the push (2026-11-08)") left behind. Allow-by-default is the posture the user chose for `.agents/` once that read was redone (part 5).

## Nested projects hold only notes, so the root question waits for the un-nesting

Measured on 2026-12-09 over every `.claude/` under `~/Documents` (depth 4 at most): 11 hold a nested repository, none holds `rules/`, `skills/`, `agents/` or `settings.json`, and only `eds-prise/.claude/memory/` is a store of another kind. What those repositories version is notes, `CLAUDE.md`, `prek.toml` and `.gitignore`.
Three forms exist for where the notes repository root goes when the notes leave `.claude/`:

- **The root follows the notes**, `.git` moving from `.claude/` to `.agents/` and the notes arriving as renames. Cost: the skill `commit` (section 5, "The tracking repository"), `git-write-guard.sh`, `commit-stale.sh`, `peer-notice.sh` and `refs-lint.py` (`default_root` tests `root.name == ".claude"`) each learn `.agents`.
- **Two nested repositories**, one per directory. Disqualified: `.claude/` would version a one-line `CLAUDE.md` and a `prek.toml`, for two commit blocks per closure.
- **The parent tracks `.agents/`**, the `~/dotfiles` form. It publishes the notes wherever the parent has a public remote (`quarto-hebstr-doc` does), which the refusal of 2026-09-30 in `DESIGN-CLAUDE-REPO.md` covers and which only the user lifts, project by project.

None is chosen here. The user's decision to un-nest a project is the trigger, and the choice belongs to it.

## Verification captures follow the notes (ruled by the user on 2026-12-09)

Once `.claude/` left `~/dotfiles`, `rules/chromium.md`, the skill `diagram` and `word-render` still wrote to `<project>/.claude/screenshots/`, which nothing ignored there, while the ignored `/.agents/screenshots/` had no writer.
The ruling: captures go to `<project>/.agents/screenshots/` when the project has a note folder under `.agents/` (`plan/`, `design/`, `handoff/` or `reco/`), and to `<project>/.claude/screenshots/` otherwise, mirroring the dual-path reading of the notes in `rules/claude-files.md`. The nested projects stay on `.claude/screenshots/` and move with their notes at the un-nesting, which keeps part 1's single move.
The test is a note folder, never `.agents/` alone: `~/.agents` is the global skills store, so a document sitting in `$HOME` itself, outside any repository, would otherwise send captures there.
An ignore check on the folder itself queries it with a trailing slash (`git check-ignore -q <dir>/`): git matches a directory-only pattern such as `/.agents/screenshots/` against a bare path only once the directory exists, so the bare query refused `~/dotfiles`'s own ignored folder before its first capture (measured 2026-12-09).

## Rejected

- **Keeping `.claude/screenshots/` everywhere and ignoring it again in `~/dotfiles`**: one line, but `.claude/` would reappear there on the first capture, against part 5.
- **`.agents/screenshots/` in every project now**: it creates `.agents/` in the nested projects before their un-nesting, against part 1, and `word-render`'s ignore guard refuses there until each parent `.gitignore` gains a line.
- **A shared `.agents/skills` that `.claude/skills` links to**: no consumer (part 3 of the decision).
- **Two repositories for a nested project**: part of the section above.
- **One glob on `.agents/*` in the hooks**: the section "Why `*/.agents/*` is the wrong glob".
- **A per-type `.gitignore` under `.agents/`**: the section on the allowlist.
- **Migrating the nested projects in step 1 for uniformity**: their layout decision is the user's, un-nesting changes who can read the notes, and the dual-path reading of part 4 already makes both layouts work.

## What step 1 left in place

- Section 5 of the skill `commit` (skipped for dotfiles), `git-write-guard.sh` and `peer-notice.sh`'s nested case, `refs-lint.py` (`git rev-parse --show-toplevel` from `.agents/` resolves to the dotfiles root), and `opencode.json`.
- The `_meta/profiles/prek.toml` scaffold keeps its `.claude/` excludes: the projects it serves are nested and stay on the legacy layout, so it learns `.agents/` with the first un-nesting.
- Test fixtures under `projet/.claude/` and `$PROJECT/.claude/` stay: they pin the legacy layout the dual-path reading still serves.
- A bare note name such as `DESIGN-HANDOFF.md` resolves by text in the corpus, not by path, so citations by name survived the subfolder move and the type prefix keeps them unambiguous.

## What step 1 leaves open

- **The confidentiality prompt crossed unconsumed (ruled 2026-12-09)** to `.agents/handoff/HANDOFF.md`, unedited: the `.claude/` paths it quotes, `PLAN-PRIVACY.md` among them, are stale until the confidentiality chantier resumes and rewrites them.
- **The cleanup campaign's plan is `.agents/plan/PLAN-CLEANUP.txt`** (ruled 2026-12-09), the `.txt` its header always declared so that `refs-lint.py`, which reads every `*.md` ignored or not, does not take its section names for citers; on disk it was `.md` until then. Its brief `.agents/handoff/HANDOFF-CLEANUP.md` points at the new paths; the plan's own inventory lines keep the bare note names they were written with.

## Open

- **Where `AGENTS.md` lives in a nested-repo project.** At the root it is either published by the parent or versioned nowhere. A root symlink into `.agents/` is a lead, and it is not the symlink `DESIGN-OPENCODE-HARNESS.md` rejected. Decided per project at its un-nesting: the first, `site-alisp` on 2026-12-09, took the parent form with the root `AGENTS.md` published (`site-alisp/.agents/design/DESIGN-AGENTS-MIGRATION.md`), a precedent for the other public-parent projects and not a ruling on them.
- **The root of the notes repository** in a nested project: the three forms above, chosen per project; `site-alisp` took the third, `eds-prise` took the third too on 2026-12-10, behind a private parent (`eds-prise/.agents/design/DESIGN-AGENTS-MIGRATION.md`), `quarto-hebstr-doc` on 2026-12-13, behind a public one (`quarto-hebstr-doc/.agents/design/DESIGN-AGENTS-MIGRATION.md`), and `skills` on 2026-12-14, behind a public one too (`skills/.agents/design/DESIGN-AGENTS-MIGRATION.md`).
- **`eds-prise/.claude/memory/`** closed: the folder was deleted in eds-prise's nested repository at `1940d83` before its un-nesting, which left no store of another kind.
- **`inject-project-context.sh` still prescribes the opposite of premise 5 for a project not yet migrated.** Since 2026-12-10 a root `CLAUDE.md` holding the line `@AGENTS.md` beside a root `AGENTS.md` is neither reported as legacy nor as masking `.claude/CLAUDE.md` (`site-alisp`, the first adopter); any other root `CLAUDE.md` is still told to move into `.claude/` rather than to become `AGENTS.md`.
- **Section 5 of the `commit` skill misreads a `.claude/` that holds no repository of its own.** Read in the skill text on 2026-12-10, not measured: `git -C <project>/.claude rev-parse --git-dir` climbs to the parent there and succeeds, so the "No repository there" case written for that shape never fires, and a note written under such a `.claude/` meets a block that runs `cd .claude && git add` in the parent, failing where the parent ignores `.claude/` and committing the note where it does not. Ten projects had that shape on 2026-12-10, two of them (`sandbox/pingfanhu-website`, `sandbox/transcribe`) not ignoring `.claude/`. The test that tells it apart is `test -d <project>/.claude/.git`. The no-`.claude/`-with-`.agents/` shape was fixed the same day, by skipping the section.
- **opencode's reading of a root `AGENTS.md`** is recorded from `anomalyco/opencode#17436` and not re-tested. Re-test it before `opencode.json` changes.
- **The same name at two depths**: `~/dotfiles/.agents/` (notes) and `~/dotfiles/agents/.agents/` (the stow package that becomes `~/.agents`). `~/dotfiles/.claude/` beside `claude/.claude/` is the precedent and has caused no recorded trouble, but no script iterating the root's dot-directories was checked.
- **The weakest assumption, untested for nested repositories**: that a nested repository's history survives its `.git` moving to a new root, through `git log --follow` on renames. The check was blocked on 2026-12-09, `git-write-guard.sh` refusing a commit in the scratchpad and the guard not being bypassed. A proxy ran the same day on a clone of `site-alisp/.claude`: with `.git` moved to `.agents/` and the notes renamed into their type folders, `git diff --cached -M` reports `R100` for all four, the rename detection `--follow` relies on; the commit was refused again. For `~/dotfiles` the parent's history carries pure renames, which git detects at 100 % similarity.
