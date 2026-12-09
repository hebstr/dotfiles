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
2. **A project's `.agents/` holds tracking notes only**: `plan/`, `design/`, `handoff/`, `reco/` and a `.gitignore`. `skills/` stays reserved for the agent-skills convention and is never a note type. The global skills store `~/.agents` (`~/dotfiles/agents/.agents`, managed by `agent-skills-update`) holds `skills/` and `.skill-lock.json` and no note.
3. **No `.claude/skills` link to a shared `.agents/skills`.** No project has a `.claude/skills`, so nothing would consume it, and the link is untested at project level. Reopen at the first project-scoped skill.
4. **The handoff buffer is `.agents/handoff/HANDOFF.md`, and a topic buffer is `.agents/handoff/HANDOFF-<TOPIC>.md`.** The global `CLAUDE.md`, `rules/claude-files.md` and the skills `handoff`, `commit`, `prune`, `history`, `design` and `poc` read the new path first and the legacy `.claude/` path as a fallback. The fallback has no end date: it stays until the last nested project is un-nested.
5. **Two ignore files in dotfiles.** `.agents/.gitignore` is deny-by-default: `*`, `!*/`, `!.gitignore`, then one `!<type>/<NAME>.md` per tracked note. `.claude/.gitignore` stays with `*` and `!.gitignore`, so `screenshots/` (`rules/chromium.md`, "Where verification captures go") and `settings.local.json` stay out of the public repository. This departs from premise 3, which had the `.gitignore` move whole.
6. **The hooks scope by type folder, never by `*/.agents/*`.** The four folders are named in the `case` patterns of every hook that today names `.claude/`.

## Why `*/.agents/*` is the wrong glob

`~/.agents/skills/**` holds third-party skills. A glob on `.agents/*` would apply to them the dash exemption of `prose-lint-pretool.sh` and `format-on-edit.sh` and the `claude-files` trigger of `inject-rules.sh`, which exist for the user's own tracking notes. Four explicit alternations (`*/.agents/plan/*.md` and its three siblings) cost four lines per hook and reach nothing else. Bash `case` has no brace expansion, so they are written out.

## `excluded()` of `commit-stale.sh` must learn `.agents/`, or an ignored note blocks the gate

Read on 2026-12-09, not run. `excluded()` exempts a path only when it sits under `$base/.claude/` and the repository ignores it. In the default mode the journal loop is saved by `in_work_tree_unignored`, which skips any ignored path. In `only` mode, the explicit `WRITES` list of the verifier and the commit gate, `excluded()` is the sole filter. After the move, an ignored note such as `.agents/plan/PLAN-PRIVACY.md` would be classed as changed in `only` mode and could never be committed. The prefix test therefore extends to `.agents/`, with the same `check-ignore` condition, and `_meta/tests/claude/commit-stale.bats` gets the twins of its `.claude` cases ("leaves out the project's ignored .claude directory and the memory directory", "counts a .claude note the repository does not ignore").

## The `.gitignore` allowlist works with one added line

Tested in the scratchpad on 2026-12-09 on a throwaway repository with `.agents/.gitignore` set to `*`, `!*/`, `!.gitignore`, `!plan/PLAN-A.md`, `!design/DESIGN-A.md`. The two listed notes and the `.gitignore` showed as untracked. An unlisted note in `plan/`, an unlisted note in `design/`, the buffer in `handoff/`, a file in a new `newtype/` folder and a file at the `.agents/` root were all ignored. `!*/` is the added line against the present `.claude/.gitignore`, needed so git descends into the type folders.
The per-type `.gitignore` alternative was rejected on reasoning, not on a run: a new type folder would carry no ignore file and its notes would show as publishable by default, which is the allow-by-default failure that `DESIGN-CLAUDE-REPO.md` ("The confidentiality read before the push (2026-11-08)") left behind.
After the move, `git ls-files` over `.agents` and `.claude` must give 29 paths (27 notes, this one included, and the two `.gitignore` files, against 28 once this note is tracked), and `git status --ignored` the same ignored paths as before it: the 13 ignored notes and `settings.local.json`, plus `HANDOFF-DESIGN.md` for as long as that buffer exists.

## Nested projects hold only notes, so the root question waits for the un-nesting

Measured on 2026-12-09 over every `.claude/` under `~/Documents` (depth 4 at most): 11 hold a nested repository, none holds `rules/`, `skills/`, `agents/` or `settings.json`, and only `eds-prise/.claude/memory/` is a store of another kind. What those repositories version is notes, `CLAUDE.md`, `prek.toml` and `.gitignore`.
Three forms exist for where the notes repository root goes when the notes leave `.claude/`:

- **The root follows the notes**, `.git` moving from `.claude/` to `.agents/` and the notes arriving as renames. Cost: the skill `commit` (section 5, "The tracking repository"), `git-write-guard.sh`, `commit-stale.sh`, `peer-notice.sh` and `refs-lint.py` (`default_root` tests `root.name == ".claude"`) each learn `.agents`.
- **Two nested repositories**, one per directory. Disqualified: `.claude/` would version a one-line `CLAUDE.md` and a `prek.toml`, for two commit blocks per closure.
- **The parent tracks `.agents/`**, the `~/dotfiles` form. It publishes the notes wherever the parent has a public remote (`quarto-hebstr-doc` does), which the refusal of 2026-09-30 in `DESIGN-CLAUDE-REPO.md` covers and which only the user lifts, project by project.

None is chosen here. The user's decision to un-nest a project is the trigger, and the choice belongs to it.

## Rejected

- **A shared `.agents/skills` that `.claude/skills` links to**: no consumer (part 3 of the decision).
- **Two repositories for a nested project**: part of the section above.
- **One glob on `.agents/*` in the hooks**: the section "Why `*/.agents/*` is the wrong glob".
- **A per-type `.gitignore` under `.agents/`**: the section on the allowlist.
- **Migrating the nested projects in step 1 for uniformity**: their layout decision is the user's, un-nesting changes who can read the notes, and the dual-path reading of part 4 already makes both layouts work.

## What step 1 touches in `~/dotfiles`

Re-derive with `rg` before relying on it. `format-on-edit.sh` and `prose-lint-pretool.sh` (the `.claude/*` exemptions and the `PLAN.md` and `DEFERRED.md` names), `inject-rules.sh` (the `claude-files` trigger, the `PLAN.md` cap case, which already matches `*/PLAN.md`), `commit-stale.sh` (`excluded()`), `inject-project-context.sh` (reads `.agents/plan/PLAN.md` first, `.claude/PLAN.md` next), `peer-notice.sh` (the `DEFERRED.md` mention), the skills named in part 4 with `commit/agents/verifier.md`, `rules/claude-files.md`, the global `CLAUDE.md` sentence "created under the project's `.claude/`", `opencode/.config/opencode/AGENTS.md`, the scopes of `bin-gate/.local/bin/prose-lint`, `prek.toml` (`panache-format`, `end-of-file-fixer`) and `panache/.config/panache/config.toml`, `rules/quarto.md` and `rules/code.md`, `bin-gate/.local/bin/instructions-budget` (a cited path only), the bats suites under `_meta/tests/claude/`, and the 154 files and 571 lines of the blast radius counted on 2026-12-09 by `rg -c --hidden -g '!.git' -e '\.claude/[A-Z][A-Z-]+\.md|\b(PLAN|DESIGN|HANDOFF|RECO)-[A-Z-]+\.md' ~/dotfiles`, a count this note itself raises.
Not touched in step 1: section 5 of the skill `commit` (skipped for dotfiles), `git-write-guard.sh` and `peer-notice.sh`'s nested case, `refs-lint.py` (`git rev-parse --show-toplevel` from `.agents/` resolves to the dotfiles root), and `opencode.json`.
A bare note name such as `DESIGN-HANDOFF.md` resolves by text in the corpus, not by path, so citations by name survive the subfolder move and the type prefix keeps them unambiguous.

## Execution order, ruled 2026-12-09

The hooks and skills learn both paths first. The tracked notes then move by `git mv` in a commit that changes no content, the renames of premise 3 included, since a rename without a content change keeps 100 % similarity; the references are rewritten last, in one sweep over paths and bare names.
`.claude/HANDOFF.md` moves unedited to `.agents/handoff/HANDOFF.md`, the paths it quotes staying stale until the confidentiality chantier resumes. The consumed, empty buffers `HANDOFF-DESIGN.md` and `HANDOFF-AGENT-LAYOUT.md` are deleted, not moved.

## The move waits on four conditions, each checkable

- **No peer session and a clean tree**: `ListAgents` shows none and `git status --short` is empty. `PLAN-CLEANUP.md` is the working file of a prune campaign opened on 2026-12-07 and deleted at its closure (its own header); whether a session still runs it is what `ListAgents` answers, and none was running when this note was written.
- **The confidentiality prompt of `HANDOFF.md` crosses unconsumed (ruled 2026-12-09).** `.claude/HANDOFF.md` held 2,683 bytes on 2026-12-09 and names `PLAN-PRIVACY.md` (`rg -c PLAN-PRIVACY .claude/HANDOFF.md`). The move changes the paths that prompt quotes, which made its consumption a condition; the user ruled that the layout runs first and the confidentiality chantier is postponed. The file is never edited by the move pass.
- **The cleanup campaign's file has two names, and the campaign owns which one stands.** `HANDOFF-CLEANUP.md` cites `PLAN-CLEANUP.txt` (`rg -n 'PLAN-CLEANUP\.txt' .claude/HANDOFF-CLEANUP.md` prints three lines), `ls .claude/PLAN-CLEANUP.txt` fails, and the file on disk is `PLAN-CLEANUP.md`, whose header declares `.txt` on purpose so that `refs-lint.py`, which reads `*.md`, does not take its section names for citers. Premise 1 places `PLAN-CLEANUP*` under `plan/`. A rename sweep rewrites neither spelling, and the move of that file waits for the campaign's closure or for the user's ruling on the name.
- **`DEFERRED.md` becomes `PLAN-DEFERRED.md`, and the bare name breaks like a path.** `rg -l --hidden -F DEFERRED -g '!.git' ~/dotfiles | wc -l` gave 60 on 2026-12-09, this note included. It is named in `peer-notice.sh`, the `commit` verifier, the `poc` skill, `prose-lint` and several bats suites. The `audit:walkthrough` correction is owed in `~/Documents/packages/skills` (`rg -c DEFERRED --glob '!CHANGELOG.md'` there gave 57 lines in 6 files, `main` in sync with `origin` on 2026-12-09): it prefers the new path and keeps `.claude/DEFERRED.md` and a legacy root `DEFERRED.md` as fallbacks, and it is committed in that repository, not folded into the move.

## Open

- **Where `AGENTS.md` lives in a nested-repo project.** At the root it is either published by the parent or versioned nowhere. A root symlink into `.agents/` is a lead, and it is not the symlink `DESIGN-OPENCODE-HARNESS.md` rejected. Decided at the first un-nesting.
- **The root of the notes repository** in a nested project: the three forms above.
- **`eds-prise/.claude/memory/`** has no destination, `inject-project-context.sh` reading it from `.claude/`.
- **`inject-project-context.sh` prescribes the opposite of premise 5**, relocating a root `CLAUDE.md` into `.claude/`. It changes when the first project adopts the root `AGENTS.md`.
- **opencode's reading of a root `AGENTS.md`** is recorded from `anomalyco/opencode#17436` and not re-tested. Re-test it before `opencode.json` changes.
- **The same name at two depths**: `~/dotfiles/.agents/` (notes) and `~/dotfiles/agents/.agents/` (the stow package that becomes `~/.agents`). `~/dotfiles/.claude/` beside `claude/.claude/` is the precedent and has caused no recorded trouble, but no script iterating the root's dot-directories was checked.
- **The weakest assumption, untested for nested repositories**: that a nested repository's history survives its `.git` moving to a new root, through `git log --follow` on renames. The check was blocked on 2026-12-09, `git-write-guard.sh` refusing a commit in the scratchpad and the guard not being bypassed. For `~/dotfiles` the parent's history carries pure renames, which git detects at 100 % similarity.
