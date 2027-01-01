# DESIGN-COMMIT-GUARD.md

The commit guard: the write journal, the stamp and its content snapshot, the `Stop` gate, the `PreToolUse` guard on `Bash`, and the `commit` skill with its verifier and its scripts.
Split out of `PLAN-SESSION-DISCIPLINE.md` on 2026-10-15, where it was « Implémentation du noyau (étape 3, sous-étapes 1 à 4) ».
That plan keeps what opened the chantier and is not this mechanism: the baseline count, "Framing of step 3", the steps, and the step 4 remeasure, abandoned on 2026-12-06.

The artefacts: `claude/.claude/hooks/write-journal.sh`, `write-journal-end.sh`, `commit-gate.sh`, `commit-stale.sh`, `git-write-guard.sh` and `git-write-guard.jq`; `claude/.claude/skills/commit/` with `agents/verifier.md`, `scripts/writes.sh` and `scripts/transcripts.sh`; their suites in `_meta/tests/`; and the mirrors in `claude/.claude/settings.json`, `opencode.json` and `opencode/.config/opencode/AGENTS.md`.
Current behaviour is in those files and their suites.
What follows keeps the decisions, their rejected alternatives, the limits that still bind, and the walkthrough records.

Four live `PLAN-DEFERRED.md` rows sit against it: ownership evidence not reaching a memory file (2026-09-30), `writes.sh --restamp` moving the scope `tail.sh` reads (2026-11-08), an absent write journal that cannot be told from a lost one (2026-11-08), and two standalone `add` option arms of `git-write-guard.sh` that look dead (2027-01-01).

## Verifier and stamp

The prompt `claude/.claude/skills/commit/agents/verifier.md` has been in English like the skill since their translation of 2026-09-24, and so has the report since the fidelity review of the same day (`.agents/design/DESIGN-CADRER.md`).
The content, the parameters and the mechanics of the stamp are in `verifier.md`, `SKILL.md` and the scripts; what follows keeps the rejected alternatives and the limits that still bind.

- **Decision (2026-09-22): the verifier writes the stamp, not a `SubagentStop` hook.** The official doc (`code.claude.com/docs/en/hooks.md`, section SubagentStop, read on 2026-09-22) gives `SubagentStop` `agent_id`, `agent_type`, `agent_transcript_path` and `last_assistant_message`.
  `agent_type` identifies the type (`general-purpose` here), not the verifier among the other agents of that type.
  Identifying it would take either a dedicated agent type, which the framing rules out, or reading its transcript, whose format is undocumented.
  `last_assistant_message` does not fit either: since 2.1.271, a subagent that hands its report back through `SubagentHandback` leaves only its closing text there.
- **Decision (2026-09-23): section 5 of the verifier closes every "to do" announcement of a live passage, whoever the actor.** The evidence comes from the project's transcripts rather than from a session summary, which keeps a fresh context intact: a review is a conversation event, not a write, and the verifier rereads only what the session wrote.
  Rejected ways: **doing nothing**, which covers only Claude with a write and the `/audit:` reviews, where the user's action outside the session is in scope; **closing at the source** (step 4c of `/audit:walkthrough`, a rule per actor), with no actor for an action outside the session; **verification at reading time** (`CLAUDE.md` and step 0.2 of `commit`), which rests on an instruction of the same kind as the one violated in the incident of 2026-09-23, given in the session's own context, and which closes only what is read; **closing by `/audit:walkthrough` itself**, outside this repository.
  Rereading the whole tracking is ruled out (434 KB for the dotfiles' `.claude/` alone, measured on 2026-09-23), hence the extraction of the live passages.
  Trade: closing follows the cadence of the `/commit` passes, not that of the readings.
  Superseded on 2026-09-30 by the section "Section 5 of the verifier runs once a day per repository, not once per pass": closing now follows the daily cadence, one pass per repository per day, and a pass abandoned after step 0.1.1 has spent the day's sweep.
  Framing assumptions, unchanged ("Framing assumptions" of `PLAN-SESSION-DISCIPLINE.md`): the absence of evidence closes nothing and is never flagged; an announcement is dated by the date written in its passage, a choice framed while the files of `.claude/` had no git history; each repository closes its own `.claude/` at its own `/commit`.
- **Limits of section 5, which still bind.** The retention (`cleanupPeriodDays` at 7) bounds the evidence to a week, so the absence of an invocation is worth nothing.
  An announcement in prose with no `/audit:` command escapes the `rg`: the `sys-cleanup` case of `PLAN-ORPHANS.md` carried both limits at once and would not have been flagged.
  The memory stays outside the section's scope.
  The transcript format is undocumented, but a drift in it produces no invocation, hence no finding, never a false block.
- **Weakest assumption**: a `/commit` runs in the repository between the action and the next reading that relies on it; if sessions open on a recommendation drawn from stale tracking before any `/commit`, the damage happens in that interval, and the lever then becomes verification at reading time, which this decision does not rule out.
  The frequency of sessions closed without a `/commit` is not measured.
- **Decision (2026-11-29): the verifier runs no code it is checking, tests included, and the rule is a line of its prompt.** On 2026-11-29 a pass probed `agent-skills-update` with `--help` and the real update ran, past the "Read-only" bullet.
  Rejected mechanisms: a `PreToolUse` hook, which cannot tell the verifier from another `general-purpose` agent (first bullet of this section) and would have to guess execution from a command string; a `deny` rule per script, which binds the user's own sessions too.
  Rejected carve-out: letting the cited test run. A test executes repository code and may write caches or snapshots, and the 21 verifier transcripts retained from 2026-11-22 to 2026-11-29 (12 in `eds-prise`, 9 in dotfiles) show no test run.

## Section 5 of the verifier runs once a day per repository, not once per pass (design approved on 2026-09-30)

**Decision: the live-to-do sweep of `verifier.md` section 5 runs on the first pass of the day in a given repository and is skipped by the others; the sweep itself is unchanged.** `writes.sh` reads a dated marker, prints the flag and posts the marker; `SKILL.md` passes it in the agent prompt; section 5 of `verifier.md` opens on that condition. The user approved on 2026-09-30.

**Why: a pass costs the same on a two-file commit as on a fifteen-file one, and the fixed part is the section whose yield has gone to zero.** Measured on 2026-09-30 over the retained transcripts (2026-09-23 to 2026-09-30), before the model pin: the fixed part of a pass had grown from about 150 s over 2026-09-23 to 2026-09-26 (n=52), when duration still rose with size, to about 500 s of a 576 s median since 2026-09-27 (`claude-opus-5` at effort `high`, n=36), so cost no longer followed the size of the change, and model time was 81 % of wall.
Section 5 took about 40 % of a pass on the full trace of one (582 s, 46 calls), between a 10 % floor and a 57 % ceiling that two attributions by command give.
Its yield had dried up: 0.15 marks per report over the last 41 reports (2026-09-27 to 2026-09-29), against 1.32 on 2026-09-24.

Precedent: `inject-rules.sh` already carries this pattern, its `marker` under `${XDG_RUNTIME_DIR:-/tmp}` and its `injected()` test delivering each rules file once per session, and its `log_dir` under `${XDG_STATE_HOME:-$HOME/.local/state}/claude-code` being where state that must survive a reboot goes, which a daily cadence needs. `writes.sh` computing the flag rather than the agent follows the "one rule, one computation, several callers" precedent of `commit-stale.sh`, set in the section "The shell of the `commit` skill moves into tested scripts".

**Rejected.**
- **Doing nothing and closing the point**: it neither loses nor gains anything; about 6 h of agent time over the three days 2026-09-27 to 2026-09-29, a third of it on a section that returned 6 marks over those 41 reports.
- **Restricting section 5 to the passages changed since the previous stamp**: it contradicts the written premise of section 5, "the action that carries out a to-do item often writes nothing in the file that lists it", so it forecloses exactly what the section exists to catch.
- **Two agents, sections 1 to 4 in the foreground and section 5 separately or in the background**: two launches, two prompts and a stamp to arbitrate between them, where `SKILL.md` prescribes the foreground deliberately; the second agent rereads the same corpus, so the saving is on price and not on wall time unless it goes to the background.
- **Lowering the verifier's model or effort**, the original framing of decision 5 of "A session is refused only for content its commit takes unverified": its A/B needs a ground truth on verifier findings, which does not exist, and building one is the `ending-gate` bench pattern. The cadence lever needs no bench, changing when the sweep runs and not what it finds.

**Weakest assumption, tested.** That a section-5 item persists between two sweeps, so a skipped pass delays a finding instead of losing it.
Checked on 2026-09-30 against the four leftovers of the 2026-09-26 pass: all four are still in the tracking, four days and about 80 passes later. `PLAN-PYREFLY.md` still lists `/audit:blindspot claude/.claude/rules/environment.md` with no note although `rules/environment.md` was deleted in `daa2729`; `PLAN-LUA.md` carried "3.8.3" in four places until the prune pass of the same day repaired it; `DESIGN-BATS-HOOK.md` still carries "two green runs".
If it fails, it fails on an item created and carried out the same day whose passage is deleted before the next sweep. That deletion is itself a tracking write, which sections 1 and 3 see at the pass that carries it.

**Trade.** A same-day catch, against about 40 % of every pass after the first of the day.

**The marker is keyed by the repository root alone.** `XDG_STATE_HOME` is per machine already, so a root-and-machine key would differ only if that state moved under `~/dotfiles`, which nothing proposes.
Known limit of posting it at step 0.1.1 rather than at the end of the pass, which the approved design sets: a pass abandoned after that call has spent the day's sweep, and the next one skips section 5 although nothing swept.

**Open.**
- Of the two levers decision 5 named beside the sweep, the model was pinned on 2026-10-01 without a measurement (next section); the effort stays undecided, no bench of verifier findings existing.
- Whether the daily cadence holds when a repository sees a single pass in a day, where every pass is the first of its day and nothing is saved, is not measured; the 2026-09-27 to 2026-09-30 distribution has 33 dotfiles passes over 4 days, 12, 8, 12 and 1.

## The verifier's model is pinned and a failed seal is loud (approved on 2026-10-01)

**Decision: `SKILL.md` step 0.1.2 pins the verifier to `sonnet` in the call, and `--seal` stops reporting success when a path it was named did not reach the snapshot.** Approved by the user on 2026-10-01.

**Why the model pin, the ground the cadence section lacked.** That section rejected the model and effort lever for want of a ground truth for an A/B. The new fact is not a measurement but a constraint: the user declared the current cost unviable for a per-commit gate on 2026-09-30. The four days before 2026-09-27 are the observation an A/B would have produced, so none was built. The pin also removes a coupling the cost measurements never named: without it the gate's cost is a function of the model and `effortLevel` the user happens to be running for their own work, so the same commit costs a different amount depending on an unrelated setting.

**Why the seal, and what one event it was.** `resealed[$real]=1` was set before `d=$(digest "$real") || continue`, so a digest failure both skipped the new entry and suppressed the carry of the old one, unsealing the path in silence, while `--restamp` printed a new stamp and exited 0 and `SKILL.md` reads that exit code as the signal. Two code sites, one cause.
The seal now records the path only after a successful digest, so a path it cannot read keeps its previous seal, and it exits 4 when any named path did not reach the snapshot. `writes.sh` already propagated a non-zero seal without writing the stamp; what it gained is a second notice, the existing one ("could not record the snapshot, so the stale check falls back to ctime") being false for this case, where the snapshot was written and one path is missing from it.

**One tested behaviour deliberately flipped.** A path holding a tab is a named path that cannot be recorded, so by the general form of the rule it now exits non-zero too, where the suite previously pinned a silent exit 0 on it. `commit-stale.bats` case "counts a path holding a tab, which the seal cannot record and reports as not recorded" carries both halves.

**`--only` now normalises with `realpath -ms`**, which is identity for its only caller (`git-write-guard.sh`'s `take()` pushes two already-absolute specs, the parent resolved with `-m` plus the raw basename, and the fully resolved path). It closes a fail-open of its own: a relative path missed the snapshot lookup, found no journal owner, and fell through `*) return 1`, so a sealed file that had since been modified was reported as nothing.

**Rejected: a runtime readback after sealing.** Recorded in the bullet "The seal keyed on the raw path string" of "Open points" with its two reasons (`excluded` makes it silent where the gate is silent, and its failure path is unreachable by construction), and replaced by a bats case pinning the same invariant.

What the tests of `f459966` do not prove: "--seal keeps the previous snapshot when a named path was not recorded" passes with or without the fix, the cleanup loop already keeping the snapshot the stamp names; the symlink case is a contract pin that cannot distinguish the two scripts, its subject, the `-ms` normalisation, being identity on its absolute input; and the two new `commit-writes.bats` cases were derived rather than seen failing.

**First pass under the pin, measured at this section's own closure.** 68 s of wall clock, 67 468 subagent tokens and 6 tool calls, on a six-path `WRITES` with `SWEEP=no`, reporting no findings.
Against a pass of the previous regime, also `SWEEP=no`, on four tracking files: 533 s, 166 808 tokens and 46 calls. About an eightfold drop in wall clock and a 2.5-fold one in tokens.
What that comparison does not establish: it is one pass against one pass, on different `WRITES` (six paths here against four tracking files there), and a pass that finds nothing makes fewer calls than the compared one, which found six, so part of the gap is the finding count rather than the model. The flatness of cost against change size is the one thing already established (the cadence section), so the size difference is not what moved it.

**Open.** The pin's own effect on verifier quality is unmeasured by construction, no ground truth existing.

## Gate

The gate's computation lives in `commit-gate.sh` and its tests; what follows keeps the decisions named elsewhere, their rejected alternatives and the limits left open.
Since 2026-09-27, a message whose fenced blocks carry a commit line is judged on the paths those blocks take, through `git-write-guard.sh --verdict`; the journal and `git status` check is now only the fallback (section "A session is refused only for content its commit takes unverified").

- **Decision (2026-09-24, walkthrough of `commit-gate.sh`): environment assignments before `git` are part of the commit line.** `SKIP=<hook>` is the prek bypass, and it bypasses a prek hook, not the tracking verification: the blocks it ends are as stale as the others.
  Limit left open: a single-quoted value holding a space is not recognised (`FOO='a b' git commit`, where `FOO='a' git commit` is), the jq program living inside a single-quoted bash string; no occurrence measured.
  A commit chained after anything but `git` (`echo x; git commit`) stays outside the pattern, `cd` and `pushd` excepted since 2026-09-27.
- Measurements behind the pattern and the exclusions, not reproducible (retention): three `git -C ~/dotfiles commit` proposals escaped the gate before the walkthrough of 2026-09-23, while a commit in another repository stays in its scope; `cd <repo> && git commit` had no measured occurrence on 2026-09-23 and one on 2026-09-27; 237 of the 356 Write/Edit of 2026-09-22 aimed at `/tmp/`, hence the exclusion of paths outside a git tree; of 531 Edit/Write paths outside `.claude/` and `/tmp`, a single one was ignored by its repository (the `README.md` that `quarto-hebstr-slide` ignores on purpose), hence the exclusion through `git check-ignore`, an error of which leaves the path counted.
- Why tracking is defined by the root and not by the name: the `.claude/` of another directory stays code, since in the dotfiles `claude/.claude/hooks/` and `claude/.claude/skills/` are exactly what the gate must see; the git root is added to `CLAUDE_PROJECT_DIR` without replacing it, so that a nested subproject keeps its own `.claude/` exempt while git ignores it.
  Since 2026-09-27 that rule holds in the fallback only.
- Known limit: `last_assistant_message` is only the turn's final text (the hooks doc), so blocks followed by a tool call and then a closing sentence escape the gate.
  Since "4. Execute" of `commit` runs the blocks in the response that shows them, the prescribed case rests on the guard's `PreToolUse` check, the gate judging only what the final text shows; reading `transcript_path` for the rest is ruled out, the format being undocumented.
- **Decision (2026-09-23): the gate unites the journal and `git status`.** Intended consequence, which holds in the fallback only since 2026-09-27: in a fresh session, any modified tree forces a `/commit` pass before the first commit block, the stamp being specific to the session, and a missing journal no longer makes the gate exit 0.
  The other repositories stay covered by the journal alone.
  Under the `ctime` fallback a deleted path counts while the session has no stamp, or when the session's journal holds a write of it later than the stamp (list mode); with a snapshot, a deleted path that `git status` lists counts when the snapshot holds it with content, or, absent from the snapshot, when a write journal names it, a staged deletion named only by pre-seal entries of other sessions excepted (see "A staged deletion on pre-seal evidence is not reported").
- **Decision (2026-09-23, walkthrough of `commit-gate.sh`): `ctime` instead of `mtime`.** `rename(2)` keeps the `mtime`: after an `mv` run through Bash once the stamp was written, the destination kept an earlier `mtime` and the deleted source no longer counted, so the gate let the rename through (measured).
  `stat -c %.9Z` cannot be backdated, where `touch -d` falsifies an `mtime`.
  A `chmod` after the stamp blocks too, which is intended since git tracks the executable bit.
  Rejected way: comparing the parent directory to catch pure deletions, which would block on any entry added or removed beside them.
  Since 2026-09-25, `ctime` is only the fallback: the decision "the stale check compares content, on the paths the commit takes" compares content whenever a snapshot matches the stamp.
- **Decision (2026-09-23, same walkthrough): no second block in the continuation.** The gate never reblocks in the continuation it triggers, even on a code path left stale, because a second block would relaunch the verifier (5 to 7 minutes) every time up to the ceiling of 8 consecutive blocks Claude Code imposes.
  Variant rejected for want of a consumer: reblocking if the stale set has changed, step 0.1.3 already reporting to the user the findings that bear on code.
- **Decision (2026-09-23, same walkthrough): `git --no-optional-locks status`.** The gate runs just before the user launches `git add` or `git commit`, so its `git status` does not take the optional index lock, as git's documentation (`GIT_OPTIONAL_LOCKS`) recommends for a background process.
  The skill's calls run in the foreground, where the flag has no effect.
- **Decision (2026-09-23, walkthrough of `ending-gate.sh`): the loop guard is specific to the gate.** `stop_hook_active` is a single field for every `Stop` hook, so the guard skipped the gate on every continuation `ending-gate.sh` triggered, which is exactly where the reason of the "close" family sends the model into `/commit`.
  The gate therefore writes its own marker when it blocks, consumes it on its own continuation and checks another hook's continuation normally.
  The loop stays bounded: one block from `ending-gate`, then at most one block from the gate, then the exit 0 that consumes the marker.
  Residual: if `ending-gate` blocks in turn in the gate's continuation, the next continuation is checked again, which can relaunch `/commit` once more on blocks still stale.
  `ending-gate.sh` keeps `stop_hook_active`: a closure delegation unseen in the gate's continuation costs nothing lasting, the gate having just sent the model through `/commit`.

## The `commit` skill

- **Decision (2026-09-24): the commit header is short**, a rule of "3.
  Deliver" of the skill, mirrored in `opencode/.config/opencode/AGENTS.md`.
  Rejected: a feedback memory, which loads only when its description looks relevant, and a line in `CLAUDE.md`, since the skill is the only producer of the message in Claude Code.
  Rejected on 2026-12-07: a check in `commit-gate.sh` refusing a `git commit -m` header over 72 characters, deferred on 2026-09-24 until an overlong header recurred. It did (11 of 883 subjects since 2026-09-25, at most 86, counted on 2026-12-07 over every commit whoever wrote it), and a `Stop` block for a cosmetic defect costs more than it returns.

- **Decision (2026-10-16): step 0.1.4 sends content written after the verifier's pass back through 0.1, instead of letting `--restamp` seal it.** The rule and its incident are in `SKILL.md`.
  A prohibition on naming such a path would not have reached that incident: `commit-stale.sh` filters the ignored paths and the `.claude` repository ignores the prompt buffer whatever its name (`HANDOFF*.md` since 2026-11-08, `PROMPT*.md` before it, and here under the `*` allowlist either way), so that file is printed in no stale list and taken by no commit block, hence crosses no gate.
  Rejected on 2026-10-01 and still rejected: a checker for a sha that resolves nowhere.
  Of the 113 shas asserted across `.claude/*.md`, 16 resolve in neither local repository, 11 of them session or transcript ids (8 hex, against git's 7) and 5 legitimate commits of other repositories, so the rule fires 16 times with no true positive.
  The prose half of the incident is the seventh rule of `feedback_verify_before_claiming.md`.
  Not mirrored in `opencode/.config/opencode/AGENTS.md`, which has neither verifier nor stamp.

- **Decision (2026-10-16): every commit block of "3. Deliver" opens on `cd <project> && `, as section 5's nested block already did.** `SKILL.md` states why.
  On 2026-10-15 the working directory had drifted to `~/dotfiles/.claude`, so the parent's `git add . && git commit` committed the `.claude` work under the parent's message and swept in `DESIGN-AGENT-SKILLS.md` and `DESIGN-POC.md`, two files another session had left dirty and that the proposal had explicitly excluded.
  Recovery took `git reset --soft HEAD~1`, a `git restore --staged` of the two foreign files and a recommit, all of it the user's to run, `reset` being outside the skill's four verbs.
  The mechanism did not fail: by "Authorship of a dirty file comes from the write journals", a dirty file no journal names reads as the user's own edit and never blocks.
  What each mechanism reads on each shape, measured on 2026-10-15 in a scratch parent repository holding a nested `.claude` one, both sealed, one parent file modified after the seal:

  ```
  | Parent block                                | cwd                   | Guard, PreToolUse            | Guard --verdict, which the gate calls              |
  |---------------------------------------------|-----------------------|------------------------------|----------------------------------------------------|
  | `git add . && git commit`                   | project root          | names the changed file       | names it alone; with the section 5 block, exits 1  |
  | `cd <project> && git add . && git commit`   | project root          | names the changed file       | same                                               |
  | `git add . && git commit`                   | drifted to `.claude`  | passes, nothing reported     | nothing reported, with or without that block       |
  | `cd <project> && git add . && git commit`   | drifted to `.claude`  | names the changed file       | exits 1 with that block, names the file without it |
  ```

  Reading of the table: the prefix costs nothing at the gate, whose `--verdict` already exits 1 on a response holding commits in two directories, which is every response section 5 renders a block in, falling back to the whole-`git status` check on `${CLAUDE_PROJECT_DIR:-cwd}`.
  What it buys is the guard's per-path check against the right repository once the shell has drifted, where the unprefixed form fails open at both mechanisms.
  The two-directory refusal never bites at execution, section 4 running one Bash call per block.
  That the drift is routine rather than incidental was recorded on 2026-10-16, when no transcript would hold it: in one session the working directory alternated between `~/dotfiles` and `~/dotfiles/.claude` about ten times, and all three commit blocks landed in the intended repository only because each carried an explicit `cd`.
  Prescribed on the bullet that governs every block rather than on the `git add .` one the note first named, since drift breaks an explicit pathspec identically (`git-write-guard.bats`, "resolves a pathspec from the directory a cd leads to").
  Nothing pinned the unprefixed form: no suite reads `SKILL.md` (`agent-skills-update.bats`, `skill-mention.bats` and `opencode-skills-sync.bats` name it, none of them the gate's or the guard's), while `git-write-guard.bats` pins the prefixed shape as read and allowed, by "checks the repository a cd leads to, not the directory of the session".
  Mirrored in `opencode/.config/opencode/AGENTS.md`, whose run bullet now admits `cd <project> &&` beside `cd <project>/.claude &&`.

## Any agent runs `git add` and `git commit` at closure, each call confirmed in its native permission dialog (design approved on 2026-09-25)

**Decision: one contract for every agent, one adapter per agent.** The contract: the agent displays the commit block, runs it exactly as displayed, one shell call per block, each call going through the agent's own permission dialog, which the model can neither skip nor forge; it stops at the first refusal or failure (a prek hook rewriting a file included) and reports it; every other git write verb is refused by configuration.
Adding an agent takes a native per-call confirmation on `git add` and `git commit` and a configurable refusal on the rest, nothing else.
This overturns the Git rule of `CLAUDE.md` ("Never run git write commands"), the skill intro ("It runs no git write command") and the `AGENTS.md` hard limit ("Never run a git command that writes") for `git add` and `git commit` only.
"Any agent, opencode included" is the user's requirement of 2026-09-25, added after a first, Claude Code only version of this design had been approved the same day.
Each adapter is now in place, in `claude/.claude/settings.json`, `opencode.json`, `AGENTS.md` and the skill; two of the eight approved points are decisions rather than configuration, and stay here:

- **No `AskUserQuestion` step, in any agent** (developed under "Rejected" below).
- **opencode's "always" answer is accepted and documented, not blocked**: it approves `git commit *` for the rest of the session, a deliberate click of the user's, whereas blocking it would take code on an undocumented plugin event (`permission.replied`).
- Why opencode needs no hook: without a verifier there is no stamp to check, and the `permissions` rules of `opencode.json` carry the rerouted forms (`*git -* …*` at `ask`, `git*<verb>*` at `deny`), their limits being under "Open points" of `.agents/design/DESIGN-OPENCODE-HARNESS.md`, those of the anchored denies under "Residuals" of "The verbs that rewrite history or destroy the way back to it".
  The `commit` skill stays at `ask` there, its closing procedure still needing Claude Code's journal, session id and Agent tool.

**Why the native dialog carries the confirmation.** Verified on 2026-09-25 in `code.claude.com/docs/en/permissions`: "Rules are evaluated in order: deny, then ask, then allow", so an `ask` rule beats the bare `Bash` allow and any allow rule a "don't ask again" would save.
An `ask` rule matches every subcommand, past any leading assignment, and "still prompts ... even in auto mode".
"Hook decisions don't bypass permission rules": a matching `ask` rule prompts even when a hook returns `"allow"`.
The model can neither skip nor forge the dialog.
`AskUserQuestion`, by contrast, is a tool the model chooses to call and blocks nothing unless a hook reads its answer.

**Why the guard exists.** The same page says a Bash rule "isn't a security boundary around the program": `git -C . push` and `bash -c '…'` escape it.
That hole is measured here: section "Gate" above records three `git -C ~/dotfiles commit` proposals in the transcripts, and with the bare `Bash` allow they would run with no prompt at all.
`commit-gate.sh` is a `Stop` hook that judges the displayed text at the end of the turn, so a commit executed mid-turn escapes it; the stale check in the guard closes that gap with the same computation (`commit-stale.sh`).

**Rejected.**
- `ask` rules alone: the measured `git -C` hole stays open with no prompt, and nothing checks mid-turn that the verifier ran.
- `AskUserQuestion` as the single confirmation, enforced by a `PostToolUse` hook recording the approved command and a `PreToolUse` hook allowing only that text: the `ask` rules must go, since a hook `"allow"` cannot silence them, so the whole guarantee would rest on our script and on undocumented behavior (the hooks reference never names `AskUserQuestion`, nor the shape of its `tool_response`).
A bug would open a silent execution.
- `AskUserQuestion` on top of the dialog: a double confirmation where only the second is guaranteed, and a Claude Code tool opencode does not have.
- A shared `git-commit-run` script as the only execution path in every agent, raw `git add` and `git commit` staying denied: it would centralize the checks, but the command run would differ from the blocks displayed, rendering the blocks in its form would blind `commit-gate.sh`, which detects `git commit` lines, and Claude Code's `git -C` hole would stay open.
- A git hook asking for confirmation on `/dev/tty`: an agent's shell has no terminal, so the question never reaches the user.

**Weakest assumptions.** In Claude Code, the `ask` rules cover the canonical form and the guard covers every other form Claude writes in practice; a form outside both lists (`git 'commit'`) would run unprompted, no occurrence is known, untested.
Since 2026-09-25 the guard refuses a quoted or variable subcommand (decision "every git write verb is gated" below).
In opencode, as read on 2026-09-25, the V2 core on the `dev` branch (`packages/core/src/tool/bash.ts`) carries "TODO: Port tree-sitter bash / PowerShell parser-based approval reduction" and matches the whole command string, so an allow pattern on a read verb can cover a chained write.
The four `*git <verb>*` rules `opencode.json` places last are the answer to that, at the cost of a prompt on a command that merely contains the text; source read, no live trial.
Whether either dialog renders the command with syntax highlighting is untested; the colored display comes from the ```` ```bash ```` blocks that "3.
Deliver" already requires.

**Left out, still open.** `git add -A`, which "3.
Deliver" forbids, is not refused by the guard: it was not part of the approved point 2, so the skill prescribes something the mechanism does not enforce.

**The prek mechanism behind the content snapshot, measured on 2026-09-25.** prek saves the unstaged changes to a patch before running its hooks and restores them afterwards ("Unstaged changes detected.
Temporarily saving them to ...", then "Restored unstaged changes from ..."), which rewrites every file left for the later commits and moves its `ctime` past the stamp.
A `ctime` check therefore refuses every sequence of two commits or more in a prek repository from its second commit on, and a commit made by anyone in the repository invalidates the verification of every file left out of it.
That is what the next decision answers, and what its weakest assumption rests on.

**Decision (2026-09-25, `/design` approved by the user): the stale check compares content, on the paths the commit takes.** This overturns "`ctime` instead of `mtime`" under "Gate" wherever a snapshot exists, and keeps it as the fallback.
Superseded in parts by "A session is refused only for content its commit takes unverified" (2026-09-27) below and by "Authorship of a dirty file comes from the write journals" (2026-09-30).
- Rejected: restricting the paths while keeping `ctime` (the files left for the next commit are exactly those prek rewrites); a prek `pre-commit` hook comparing the index with the snapshot (one entry per repository, none in a repository without prek, and a global `core.hooksPath` would disable prek).
- Weakest assumption: prek's restore gives back byte-identical content.
The case after `e839a00` (six unchanged files counted) supports it; a live trial in the scratchpad was refused at the dialog, since it ran `git commit`, so it is untested live.
If it fails, the commit is refused as before, never let through.

**Decision (2026-09-25, same `/design`): every git write verb is gated.
Superseded for the indirection of its weakest assumption, `git update-ref` and the branch-creating forms of `git worktree add` by "Second walkthrough of `git-write-guard.sh`" (2026-09-27).** Each point approved by name:

1. `permissions.ask` gains `git rm` and `git mv`, since "3. Deliver" foresees `git rm --cached` inside a sequence, and `permissions.deny` the other write verbs; `opencode.json` mirrors both.
   **Superseded on 2026-10-30 for the two `ask` entries, by the user, deliberately:** `permissions.ask` now holds `Bash(git add*)` and `Bash(git commit*)` alone, so a canonical `git rm` or `git mv`, which `git-write-guard.sh` still lets through, runs with no dialog.
   `opencode.json` keeps `*git rm*` and `*git mv*` at `ask`, so the two harnesses diverge on this point; whether opencode follows is open.
2. `git-write-guard.sh` lets `add`, `commit`, `rm` and `mv` through in their canonical form only, and refuses the denied verbs in every form.
3. "4. Execute" stops before a block holding any other command; the `AGENTS.md` hard limit names the four verbs.
- Rejected: an allowlist of read-only subcommands in the guard (a dozen subcommands have a read and a write mode, `branch`, `tag`, `stash`, `config`, `remote`, `worktree`, `notes`, `reflog`, `symbolic-ref`, `submodule`, each a false refusal on reads run constantly); `deny` for `rm` and `mv` (it would cut the `git rm --cached` sequence "3. Deliver" foresees).
- Weakest assumption: an indirection the segment parser does not see (`g=git; $g push`, `$(printf git) push`) runs unprompted; no occurrence is known, untested.
Closed on 2026-09-27 by point 12 of "Second walkthrough of `git-write-guard.sh`": a gated verb after a program held in a variable or a substitution is refused.
- Open, not decided: `git apply` without `-R`, `git remote add` and the `git config` writes other than `core.hooksPath` are gated by nothing. `git update-ref` and the branch-creating forms of `git worktree add` were settled by finding 9 of "Second walkthrough of `git-write-guard.sh`", `git apply -R` and the `core.hooksPath` write by finding 5 of "Third walkthrough of `git-write-guard.sh`".

**Implemented on 2026-09-25 in `4cfcd0b` and `1d81e36`**, since superseded in parts by "Second walkthrough of `commit-stale.sh`", "Second walkthrough of `git-write-guard.sh`" and "A session is refused only for content its commit takes unverified"; the current behaviour is in the scripts and their suites.
The live check of the opencode git gate is owed under "Open points" of `.agents/design/DESIGN-OPENCODE-HARNESS.md`.

**Walkthrough of `git-write-guard.sh` (2026-09-25, reviewer `posit-dev:critical-code-reviewer`, 10 findings: 8 accepted, 2 noted), fixes committed in `cb79698`.**
- Finding 1, accepted: `git stage`, git's builtin synonym for `git add`, is refused in every form with a message naming `git add`, rather than admitted as a fifth verb, so the four-verb contract stays.
- Finding 2, accepted: an apostrophe in a comment or a heredoc hid every later git call, and the guard refused an open quote; superseded by option B.
- Finding 3, accepted: the guard follows the `cd` and `pushd` targets it can resolve, passes the git toplevel of the commit's directory as the root and never that directory itself (the trap of the decision "step 0.1.4 passes the git toplevel as root"), and refuses a commit after a `cd` it cannot resolve.
Residual: a nested project's own `.claude/` counts as code for the guard, as for step 0.1.4.
- Finding 4, accepted in a closed form: a gated verb behind `setsid`, `find -exec`, a redirection or an escape ran unprompted. No open list of wrappers, which the next review would extend: a word reading `git` after another program is git behind a wrapper.
A false refusal on `echo git push` remains.
- Finding 5, accepted: the shell-string check refused read pipelines into `xargs`; superseded by finding 3 of the second walkthrough, and the git command fed as data to a shell that it let pass is read since finding 2 of the third.
- Finding 6, accepted: alias lookup by case and through chains; superseded by finding 1 of the second walkthrough, which refuses every alias.
- Finding 7, accepted: `git branch --sort -committerdate` was refused, an option whose value is required now consuming the next word.
- Finding 8, noted: a heredoc body was parsed as commands; closed by option B.
- Finding 9, noted, a limit of the decision "the stale check compares content, on the paths the commit takes": `commit-stale.sh` digests the working tree while the commit takes the index.
A path staged with content the verifier never saw (a partial `git add -p`, or a staged version whose working copy was brought back to the sealed content) passes the check and is committed.
No fix: comparing the index blob would need a second snapshot of staged content, for a case with no known occurrence.
- Finding 10, accepted: the test gaps.

**Second walkthrough of `commit-stale.sh` (2026-09-25, reviewer `posit-dev:critical-code-reviewer`, 8 findings: 6 accepted, 2 noted), fixes committed in `5de47a6`.** First real run the same day: prek saved and restored the unstaged `.gitignore` around `5de47a6`, and the guard let the next commit, `d4e2232`, through.
- Finding 1, accepted: `--seal` wrote the single snapshot `claude-code-writes-<session>.seen` under the new value at step 0.1.1 of `commit`, while the stamp keeps the old value until the verifier writes the new one.
A `/commit` stopped in between (verifier interrupted or dead) left a header that never matched the stamp again, so every check fell back to `ctime` until a `/commit` completed: prek sequences refused again, and a deletion after the stamp let through.
The snapshot is now one file per value, `claude-code-writes-<session>.<value>.seen`, read by the stamp's value; a seal prunes, after a successful write only, the snapshots matching neither the new value nor the current stamp, so at most two survive per session.
The header check stays.
- Finding 2, accepted: `--only` no longer calls `in_work_tree_unignored`, whose two git calls per path filtered nothing, since `git-write-guard.sh` passes `git status` entries only.
Measured on 500 paths in the scratchpad: 6.1 s before, 2.6 s after, the level of the list mode.
`--only` therefore applies no `.gitignore` filter beyond the exemptions of `excluded()`: a caller passes `git status` paths. Since 2026-09-30, once a snapshot exists, it does not count a path that neither the snapshot nor a write journal knows.
- Finding 3, noted: the digest `o` of a directory ignores what is inside, so a nested repository (`?? nested/`) or a submodule (` M sub`) changed after the seal passes; the `ctime` fallback had the same blind spot.
No `.gitmodules` under `~/dotfiles` or `~/Documents` (depth 5) and no nested repository in the dotfiles, measured the same day; reopen on a real case.
A real case appeared on 2026-09-30, a `.claude/` that is a repository of its own, no remote, versioned locally: `~/dotfiles` left that form on 2026-11-07, other projects keep it (`project_claude_dir_local_only_repo`, `DESIGN-CLAUDE-REPO.md`). It does not realize the blind spot from the parent root, where the nested repository never appears in the `git status` listing the digest reads, the parent's `.gitignore` keeping `/.claude/`. It can realize it from inside: a commit whose root is `.claude` reads that repository's own `git status`, where a new untracked directory of notes appears as `dir/` and digests as `o`.
- Finding 4, noted, a candidate case for the weakest assumption of the decision "the stale check compares content, on the paths the commit takes": in a repository with a content-changing clean filter (`html-id` in `eds-prise` and `md-N`, on `output/**/*.html`), prek may restore the cleaned bytes of an unstaged file rather than the originals, which would refuse the next commit of a sequence, the conservative side.
Not measured: the toy repository needs a `git add` and a commit, which the guard refuses; a `prek run` there with a staged file and an unstaged filtered one, run by the user, would settle it.
- Findings 5 to 7, accepted: the test gaps.
- Finding 8, accepted: seal mode reads its value from `${2-}` instead of the variable `root`.

## A session is refused only for content its commit takes unverified (design approved on 2026-09-27)

**Decision: the guard and the gate judge the same thing with the same computation, the paths the commit takes, compared by content with the session's snapshot; a file the commit does not take never blocks, whoever wrote it and in whichever repository.** The requirement is the user's, on 2026-09-27: simultaneous sessions never block each other, in different repositories and, by the user's choice the same day, in the same repository.
Amended on 2026-12-05: a write waits for a `prek` run in its repository to end, and the first write and the first `git commit` beside a peer are denied once, the retry passing (`.agents/design/DESIGN-PEER-NOTICE.md`). The decision on what a commit refusal judges is unchanged.
The decision of 2026-09-27 overturns four parts of the first form of the decision "the stale check compares content, on the paths the commit takes", no longer written out there: the `cd` and the `git mv` entries of its fallback list, its trade "a file another session creates still blocks a closing response that shows commit blocks, through `commit-gate.sh`", and its reason for keeping the whole `git status` in the gate ("it sees text, not the paths a block stages").
The user approved, each by name:

1. Guard: a `cd` or `pushd` no longer forces the fallback and `git mv` is read through its paths; the other fallbacks (the `fallback` flag of `git-write-guard.sh`) keep the whole `git status` of the commit's repository, since the commit may take any path there.
2. Gate, approach A: `commit-gate.sh` submits the fenced blocks holding a commit line to the guard's path computation, which returns the stale verdict alone; with no fenced block, the gate keeps its whole-`git status` check.
3. Refusal message: a path the commit takes that the session never sealed is named as possibly another session's, with the instruction to leave it out of the staging command instead of rerunning the verifier.
4. Step 0.1.4 of `commit`: the stamp is rewritten when every counted path is a file an applied finding targets, whatever its kind (`rules/`, `_meta/notes/`, `README.md`), no longer only when it is a tracking file.
5. The duration of a verifier pass (model, effort, the section 5 sweep) goes to its own `/design` in a fresh conversation, on an A/B measurement: it trades detection quality, and the data does not separate the growth of the tracking from the `xhigh` effort set on 2026-09-26 in `d374ad4`.
   Done on 2026-09-30, section "Section 5 of the verifier runs once a day per repository, not once per pass": the sweep was decided on the cadence lever, and the model and effort levers were left undecided, the A/B this point asks for having no ground truth to run against; the model was pinned on 2026-10-01.
   On 2026-09-27 the user set the `claude-opus-5-5` effort back to `high`, after a diagnosis of session cost over the transcripts of 2026-09-19 to 2026-09-27: from `d374ad4` on, thinking tokens per response (`usage.output_tokens_details.thinking_tokens`, one count per message id) went from about 250 to about 650 and agent time per user prompt from 3.6 to 10.7 min, in dotfiles and in other projects alike, while at `high` Opus 5.5 thought and wrote per response as much as Opus 5 did before 2026-09-22; committed in `bed4533`.

**Why: most refusals that cost a verifier pass named files the refused session never wrote, and one computation shared by both checks is the local precedent.** The transcript analysis of 2026-09-27 covers the 7-day retention window, `commit` invocations from 2026-09-20 and verifier passes from 2026-09-22, the verifier's first day: 95 sessions, 148 `commit` invocations, 131 verifier passes, 128 of them measured for 8.7 h in all, median 199 s, p90 435 s, 5 over 600 s, the daily median rising from 121 s to 611 s and the median tool calls per pass from 14 to 56.5, 83 % of a pass spent on model time.
Of 20 stale refusals, 7 named no file the refused session wrote through Edit or Write: 2 across repositories, the memory commits from `quarto-hebstr-doc` into `~/dotfiles` on 2026-09-27 at 01:18 and 08:41, and 5 within `~/dotfiles`; 5 more mixed its files with another session's.
A refusal sends the model back to a verifier pass: 14 passes directly followed a refusal, 80 min in all.
The largest gate block (session `9962b122`, 2026-09-26) named 10 files, all written by the concurrent session `29836738`.
In `5a47d6f6` (2026-09-27, 00:33 to 01:43) a memory commit cost a 646 s pass, a refusal on the Positron settings the session never touched, a second pass of 813 s, and was then abandoned.
Three more loops reran the verifier after a finding applied to a file the gate counts as code: `CONTRIBUTING.md` in `dca7142d`, `verifier.md` in `7a7ec02f`, and `rules/memory.md` in `b3a7e2d2`, which took 983 s then 710 s for one commit on 2026-09-27.
Precedent: `commit-stale.sh` is the executable "that the gate and step 0.1.4 both call" (section "The shell of the `commit` skill moves into tested scripts"), so that one rule has one computation and several callers, and the guard and the gate can no longer diverge.

**Rejected.**
- Gate B, the journal alone (a flag in `commit-stale.sh`): it reverses "the gate unites the journal and `git status`" for the gate, which would miss Bash writes, writes before a `/clear` and hand edits, and it would still block, and send to a pass, on the session's own code the blocks do not take.
- Gate C, attribution through the other sessions' journals under `${XDG_RUNTIME_DIR:-/tmp}`: the Positron settings named by both cross-repository refusals appear in no Edit or Write of any transcript after 2026-09-26 13:24 (the last one, in `9962b122`), so the incident of 2026-09-27 would stay blocked, and a journal written before a `/clear` reads as another session's.
- Removing the gate: it is the only check on blocks the user runs by hand.
On 2026-09-27 the command the guard refused at 08:41 ran through `!` at 08:46 (`e669269`).
- Guard, requiring `git -C` instead of resolving the `cd`: `-C` is the form the guard reroutes, because the permission dialog does not see it.
- Step 0.1.4, counting `_meta/notes/` and `rules/` as tracking: the gate must see `rules/`, and it would cover neither `CONTRIBUTING.md` nor `verifier.md`.

**Weakest assumption, tested.** Every commit block the gate must judge sits in a fenced block.
In the transcripts, 198 assistant texts out of 198 holding a line the gate's pattern matches had it inside a fence, 184 of them a `bash` fence (measured 2026-09-27).
If it fails, the gate falls back to its current check: a spurious block, never a missed one.
The 0.1.4 change rests on the main thread checking each finding before applying it (step 0.1.3), untested beyond the three loops measured.

**Trade.** The gate no longer reports the session's own unverified code that the displayed blocks do not commit; the guard sees that code at the commit that takes it.

**Open.**
- `WRITES` still holds another session's dirty files through the `git status` half of `writes.sh`, so the verifier reviews them: a cost, not a block.
`writes.sh` attributes nothing in that list; the check does since 2026-09-30.
- The verifier of a session opened in another repository applies findings in the `~/dotfiles` tracking (`5a47d6f6` edited five `.claude/` files on 2026-09-27 between 01:34 and 01:42).
`.claude/` is exempt from the stale check while its repository ignores it, so nothing blocks there, and a clashing Edit fails loudly. Since 2026-11-07 that exemption is conditional rather than absolute, `excluded()` reading `git check-ignore`, so the notes of a repository that tracks them (dotfiles) do reach the check: see `DESIGN-CLAUDE-REPO.md` § "The premise that chose the nested form fell, and one refusal did not (2026-11-07)".
- A path in another repository that the session wrote through Bash is in neither the journal nor the `git status` `writes.sh` reads: the verifier never lists it, the guard refuses it while the session has no snapshot, and once one exists a commit takes it unverified, no journal naming it.
No occurrence is known.

**Implemented on 2026-09-27 in `cda7428`, decisions 1 to 4**, the behaviour being in `git-write-guard.sh`, `commit-gate.sh`, `commit-stale.sh` and their suites.
Four points the code does not carry:
- The gate joins the matching fenced blocks in order into one command rather than calling the guard per block, because a `cd` persists across Bash calls: a block without its own `cd` runs where the previous one left the shell.
- Residual, found by the verifier on 2026-09-27 and still open: in a message holding both a fenced commit block and an unfenced commit line, only the fenced block is judged, so this section's weakest assumption ("a spurious block, never a missed one") holds only for messages with no fenced commit block.
- The exemption of a nested project's `.claude/` through `CLAUDE_PROJECT_DIR` survives in the fallback only; with fenced blocks the gate counts it as code, as the guard and step 0.1.4 already did.
- **Decision (user, 2026-09-27, after `cda7428`): the gate's pattern reaches a commit line that opens on `cd` or `pushd`.** A line that opens on prose stays unmatched, so prose quoting such a chain in inline code passes.
Replayed the same day: 199 assistant texts matched against 198 before, the one added being a memory commit of session `5a47d6f6`, no prose among the added matches; that text holds its line inside a `bash` fence, so the weakest assumption holds at 199 of 199 under the extended pattern.
A quoted target makes the guard's verdict refuse, so such a block falls back to the whole-status check.
Committed in `46a7ba5`.

**Second walkthrough of `git-write-guard.sh` (2026-09-27, reviewer `posit-dev:critical-code-reviewer`, 11 findings and one found during the walk, point 12: 12 accepted), committed in `7c01358`.**
- Finding 1, accepted, **decision (user): the agent gets no git alias; a subcommand that is not a command git lists is refused.** An alias the guard could not see at parse time ran a gated verb unprompted (`git -c alias.p=push p`, `GIT_CONFIG*`, `git config alias.p push && git p`, a relocated global config, the subsection syntax), and `git -c alias.whatchanged='!…' whatchanged` runs an alias over a deprecated command.
The guard loads `git --list-cmds=builtins,main,others` minus `git --list-cmds=deprecated`; `--list-cmds` is marked internal and experimental in git(1), so a failed or empty listing refuses every git subcommand.
Rejected: the reviewer's narrow fix (refusing `-c alias.*` and `GIT_CONFIG*`), which leaves the other forms open; keeping saved aliases next to the command list, which leaves a redefinition of a saved name open; applying the rule to git at command position only, which reopens `timeout 30 git -c alias.p=push p`, `env git p`, `xargs git p` and git by path; a list of runner programs, which any unlisted runner bypasses; skipping words shaped like paths, since `alias.src/.command` makes `git src/` an alias.
Trade: an unquoted `git` read as another program's argument and followed by a word is refused, and the message tells the agent to quote it.
- Finding 2, accepted: a backslash-newline cut a git call in two; superseded by option B, the comment case being in `reference_shfmt_ast_divergences.md`.
- Finding 3, accepted, **decision (user): inside a shell string, only a git read that git lists by name runs.** The dequoting that implemented it is superseded by option B, and finding 5 of the third walkthrough narrowed the set.
Cost: `bash -c 'git branch'` is refused even as a listing.
Residual, not closed: an interpreter that is not a shell (`python3 -c`, `perl -e`, `ssh <host> '…'`); their list is open, the limit finding 4 of the first walkthrough set, and of a script written to a file.
- Finding 4, accepted: git takes a unique prefix of a long option as the option (gitcli(7), "Abbreviating long options"), so `add` and `commit` read each `--name` as a prefix. No minimum length per option beyond three characters: widening on an ambiguous prefix costs only a command git refuses anyway. Since 2026-12-31 the value-taking options are matched by prefix too (`value_option`), so an abbreviated `--mess x` no longer leaks `x` as a pathspec.
- Finding 5, accepted, **decision (user): before add, commit, rm or mv, `SKIP=` is the only assignment kept.** `GIT_DIR=`, `GIT_INDEX_FILE=` or `GIT_CONFIG_PARAMETERS` sent the commit to another repository or index than the one checked, or turned the prek hooks off.
Rejected: the reviewer's named list, which leaves `GIT_OBJECT_DIRECTORY`, `GIT_COMMON_DIR` and a relocated global config open; every `GIT_*` plus `HOME` and `XDG_CONFIG_HOME`, which keeps a list for the rest.
Of the 13 187 Bash commands in the transcripts, the only assignment before a confirmed verb is `SKIP` (2).
- Finding 6, accepted: a directory change the guard cannot follow (`builtin cd`, `\cd`, `pushd +1`, a `CDPATH=` or `HOME=` set in the command) refuses a later commit.
`builtin` and `command` are not modelled: `command -v cd /tmp` is a lookup, and a wrong model toward a directory outside any repository opens the check, where a refusal costs one rewrite.
- Finding 7, accepted, with a fix wider than the reviewer's: a tracked symlink resolved to its target never matched its own `git status` entry.
`take` adds two specs, the physical parent followed by the last name and the full resolution: the reviewer's fix, resolving the parent only, breaks a path at the root, a trailing slash and a symlinked directory named as the pathspec. Taking both is the conservative side.
- Finding 8, accepted, **the guard enforces the block shape the `commit` skill prescribes**: a command holding a `git commit` and anything but `cd`/`pushd` and git add, rm, mv or commit is refused, since the guard runs once before the command, so a write earlier in it was compared at its sealed content and then committed.
The calibration rule of `feedback_review_severity_shell_installers.md` asking for a measured case did not apply, the category being data integrity.
Two residuals found the same day, an assignment-only segment and an unread `cd` spelling outside a repository, were closed by option B (scope point 2).
- Finding 9, accepted, **decision (user): a branch or HEAD moves only through a gated verb**, which settles for two verbs the item "Open, not decided" of "every git write verb is gated".
Left open, and why: the index and object plumbing (`update-index`, `read-tree`, `write-tree`, `commit-tree`, `hash-object -w`) moves no branch, and a later canonical commit's stale check takes the staged entries; `notes` and `replace` write their own ref namespaces (the L1 check's assumption, not verified); `bundle unbundle` updates no ref (same).
The other verbs found that day (`replay`, `filter-branch`, `bisect`, `send-pack`, a `worktree add` on a remote-only branch) were closed by option B (scope points 3 and 4).
- Finding 10, accepted: the `&` of a redirection split the segment, so `git 2>&1 push` passed; superseded by option B.
- Finding 11, accepted: the test gaps.
- Point 12, found during findings 3 and 6 outside the report, accepted, **decision (user): a targeted fix now (option A), the parser rebuilt on a real shell syntax tree later (option B, below).** A program name the parser could not read hid git (`"git" push`, `$g push`, `$(echo git) push`); the forms left to runtime word splitting fell to the expansion policy below.
- **Option B, decided (user, 2026-09-27): rebuild the guard's command parsing on `shfmt --to-json`.** Findings 2, 3, 6 and 12 of this walkthrough are all gaps of the hand-written parser, each fix adding a case; shfmt exports a typed bash syntax tree, about 6 ms a parse against about 50 ms for a guard call (measured).
- **Option B, scope decided (user, 2026-09-27)**, each point approved by name: (1) shfmt missing or failing to parse a command the fast path admits refuses it (fail closed); (2) a statement made only of assignments counts as another command, and the block-shape rule runs before the repository lookup, so a commit into a repository the command creates is refused; (3) `git bisect`, `replay`, `filter-branch` and `send-pack` are refused in every form, mirrored in the deny lists; (4) `git worktree add` with a commit-ish and no `--detach` passes only when the commit-ish resolves in the directory the guard tracks.
- **Option B, expansion policy decided (user, 2026-09-27, on the transcript numbers): a statement whose program word holds an unquoted expansion or a brace expansion (`$x`, `$(…)`, `{a,b}`, `$d/tool`) is refused in a command the fast path admits, and inside shell strings.** Measured over the 12 510 unique Bash commands of `~/.claude/projects/` (subagents included): 15 such program words, 9 in commands naming git, 8 of them guard probes, and one real read (`for src in "cat MEMORY.md" "git show …"; do $src | rg …`); no brace expansion.
Rejected: the whole-word form only (`$x` refused, `$d/tool` passed), since `IFS=/; x=git; $x/push` runs `git push`; parsing every command holding `$` or a backtick, for its cost on most Bash calls and its false refusals outside git.
The policy keeps its nested form (user, after the commit): a shell string built by a substitution, such as `sh -c "$(git config --get filter.<name>.clean)"`, stays refused in a command naming git, although the measurement shown when the policy was chosen did not count its 3 transcript commands; its content is known only when it runs, and running the filter from a command that does not name git passes.
- **Option B, implemented (2026-09-27), committed in `8f4f939`, the shfmt memory in `6004c14`.** `git-write-guard.sh` parses the command with `shfmt -ln bash --to-json` and flattens the tree with `git-write-guard.jq` beside it.
The shfmt divergence found while implementing is in `reference_shfmt_ast_divergences.md`.
- **A comment shfmt reads that bash does not is refused, on its preceding byte (2026-12-09).** A `#` glued to a substitution, an array literal or a `$'…'` string (`echo $(true)#; git push`) is a comment to shfmt and a word to bash, which runs the `git push`.
  Decision: `git-write-guard.jq` receives the command (`--rawfile c`) and refuses any comment node whose preceding byte, past `\<newline>` continuations, is not the start, a blank, a newline, `;`, `&`, `|` or `(`; `git-write-guard.sh` turns that into a deny naming the cause (token `Y`, beside `X` for the trailing-backslash comment).
  Chosen over a shell-side pre-scan because the AST offset (`Hash.Offset`, in bytes, so the filter widens each non-ASCII codepoint to its byte length) limits the rule to real comment nodes: a `)#` inside a quoted string never trips it.
  The allow-list form over a deny-list of `)`, backtick, `]` and `'` costs a false refusal on `(cd x)#c` and `}#c`, both rare, and cannot miss a glued shape not yet measured.
  Pinned by the five `git-write-guard.bats` cases on a hash after a substitution, in a shell string, before a program name not spelled `git`, in a real comment and in a word shfmt reads correctly.
Cost measured the same day, 400 git commands on battery, serial: median 56.2 to 67.5 ms (paired median +10 ms), p90 80.7 to 80.5 ms.
Residuals, none measured in use: a command that spells neither `git` nor a gated word (`$(printf '\x67\x69\x74') $(printf '\x70\x75\x73\x68')`) never reaches the parser, the fast path's price; an expansion as the program a wrapper runs (`env $x`, `timeout 5 $x`); interpreters other than a shell; a `cd` inside a function body, which only matters once the function is called, an extra program the block-shape rule already refuses.

**Third walkthrough of `git-write-guard.sh` (2026-09-27, the first after option B, reviewer `posit-dev:critical-code-reviewer`, 8 findings: 8 accepted), committed in `548bbb6`.** Latency 62 ms a call, within the 56 to 67 ms band measured at option B.
Each fix was replayed over the 16 671 unique Bash commands of `~/.claude/projects/`.
- Finding 1, accepted: the flattener's `.Cmd` dispatch tested `($pre | length) > 0` before the structural branches, so a `TimeClause` or `CoprocClause` wrapping anything but a `CallExpr` emitted `["K", "time"]` and then `nested`, which walks command substitutions only, and the wrapped body was never emitted.
`time (git push)`, `time { git push; }`, `time if true; then git push; fi`, `coproc (git push)`, `coproc C { git push; }` and `time (cd /tmp && git push origin main)` each exited 0 while `git push` exited 2, and `--verdict` stayed silent on the commit form, so the Stop gate passed too.
- Finding 2, accepted, **decision (user): a shell that reads its script on stdin is parsed when the guard can read that script, and refused when it cannot.** `shell_source` recognised only `eval` and a `-c` flag, and the flattener mined a redirection's `.Word` and `.Hdoc` for substitutions alone, so `bash <<< 'git push'`, `bash -s <<< …`, a heredoc, `echo 'git push' | bash`, `printf … | sh` and `source /dev/stdin <<< …` each exited 0.
A script operand (`bash script.sh`, `printf … | bash hook.sh`) stays the recorded residual, `--version` and `--help` are exempt (6 corpus commands).
Replay of the 1 638 commands touching a shell, a heredoc or an expansion: +2 refusals, both a pipe feeding an interactive bash, 0 lost.
- Finding 3, accepted: `symref_writes` matched `-d | --delete` exactly, while git takes a unique prefix of a long option and clusters short ones (`git symbolic-ref --sho` and `--sh` answer here, and `--n` raises git's own ambiguity error), so `--del`, `--dele`, `--d` and `-qd` deleted a symref unprompted.
The 28 corpus commands naming `symbolic-ref` give 10 flips, all probes of this walkthrough.
- Finding 4, accepted, **decision (user): a command holds commits in one directory or it is refused.** `commit_dir=$dir` kept the last commit's directory and one `top`/`git status` pass followed, so with repo A stale and repo B clean, `cd A && git add a.sh && git commit -m x` was refused while the same command continued with `&& cd B && git add b.sh && git commit -m y` exited 0.
The remedy accumulating per toplevel was rejected over this one for the single status pass it keeps, the L1 check agreeing; the `commit` skill prescribes "each commit in its own fenced block" and "one Bash call per block", so the refused shape is one the workflow never produces, and the 38 corpus commands naming two commits are probes and searches.
Two commits in the same directory still pass, with both commits' paths checked.
The comparison is on `dir` rather than the toplevel, so two subdirectories of one repository are refused as well, the conservative side.
- Finding 5, accepted, **decision (user): four narrow forms join the refusals, not `git config` as a whole.** `string_verb` admitted every subcommand git lists outside `gated|mixed`, and the plain path admitted the same, so `git config core.hooksPath /dev/null` (which disarms the prek hooks for every later commit, `.git/hooks/pre-commit` being what runs here), `git apply -R`, `git checkout-index -f` and `git read-tree --reset -u` all exited 0, inside a shell string and outside.
`hooks_path_write`, `apply_writes`, `checkout_index_writes` and `read_tree_writes` refuse those four; the verbs join `mixed`, so their read forms pass and every form is refused inside a shell string.
A blanket refusal of `git config` writes was rejected: it costs about ten real corpus commands (`user.name`, `user.email` in scratch repositories, `--unset`) for no guarantee, where the four narrow forms cost none.
`git config core.hooksPath` with no value is a read and passes, as does `--unset`.
- Finding 6, accepted, **decision (user): `git add -f` is left to the user.** The candidate paths come from `git status`, which omits ignored paths, and `-f` set neither `tracked` nor `fallback`, so a sealed then modified `.gitignore`d file was committed at exit 0.
Setting `fallback` does not close it (the `picked` loop only iterates `entries`, which never held the path), and `--ignored=matching` collapses an ignored directory into one entry, leaving `git add -f ignored_dir/file` open, `traditional` costing 2 828 entries here against 41.
The refusal is scoped to `add`, so `git rm -f` and `git add -- -f` pass.
0 real occurrence in the corpus; the calibration rule asking for a measured case did not apply, the category being data integrity.
- Finding 7, accepted: in `--verdict` mode the guard exited 0 both after judging a clean commit and when it judged no commit at all, and `commit-gate.sh` reads any exit 0 as `judged=1`, so a commit its regex matched and the parser missed made the Stop gate fail open instead of falling back to the whole-status check.
An `unjudged` helper exits 1 under `--verdict` at the fast path, the parse failure with no git, `((commits))` and the `rev-parse --show-toplevel` failure, so that exit 0 means a commit was judged.
Findings 1 and 2 were two live instances of the class.
- Finding 8, accepted: `string_verb` looked up `known[$1]` before testing `$1`, so `bash -c 'git ""'` printed `known: bad array subscript` to stderr ahead of the refusal, inside the text the model reads back; the verdict itself was right.

**Walkthrough of `git-write-guard.bats` (2026-09-27, reviewer `posit-dev:critical-code-reviewer`, 9 findings: 5 accepted, 1 rejected, 3 noted), committed in `d5dcfab` (tests) and `9b8980b` (calibration rule).** Only the suite changed, the guard is untouched.
No mutant was run by the walkthrough itself (the scratchpad copy was refused by the permissions), so each new case is tied to the branch it pins by reading, the reviewer's mutants being the only measurement.
- Findings 1 to 5, accepted: test gaps.
- Finding 6, rejected: the `git config alias.*` fixture lines stay, calibration in `feedback_review_severity_bats_tests.md`.
- Finding 7, noted: fixture git calls read the real `~/.gitconfig`; none of its keys affects a fixture today (no `core.hooksPath`, `commit.gpgsign` or `init.templateDir`), and a future one could only fail loudly.
- Findings 8 and 9, noted: moot since option B.

### Authorship of a dirty file comes from the write journals, and a pathspec commit is read as git reads it (2026-09-30)

**Decision: the seal records only what the session's own write journal names; a dirty path another session's journal names is refused as that session's work; a dirty path no journal names is the user's own edit and never blocks; and the staged set counts as taken only by a commit carrying no pathspec, or `-i`/`--include` (2026-12-31 walkthrough: `-i` takes the staged set beside its pathspec, so `include` lifts the `committed_specs` gate).**
The enclosing section, "A session is refused only for content its commit takes unverified", settled what the guard and the gate compare, the paths the commit takes, and never where the authorship of a dirty file comes from. Three bugs followed from that gap, two refusing a legitimate commit and one letting another session's work escape, all three hit on 2026-09-30 by `dotfiles-3a` and `dotfiles-78` within the same hour.

1. A2a, the staged set against a pathspec commit. `git help commit` states that with a pathspec git commits the matching files "without recording the changes already added to the index", so a peer's staged work cannot ride along; the guard counted it anyway and refused a commit naming two memory files over `README.md` and `_meta/notes/dotfiles-bootstrap.md`, staged by a peer. `commit_specs` now sets `committed_specs`, and the branch that picks every staged entry runs only when that flag is clear. Pinned by "passes a pathspec commit while another session's work sits staged" and "still denies a pathspec commit whose own file changed after the verification".
2. A2b, the all-or-nothing reseal. Step 0.1.4 leans on `writes.sh --restamp` to reseal when every counted path is a file an applied finding targets, and a single foreign path made resealing unsafe, since the new seal would take that session's work in. The flag now takes paths: the named ones are resealed and `commit-stale.sh --seal --carry` copies every other entry of the previous snapshot verbatim, so an untouched path keeps the digest it was sealed with and stays judged against it. With no path the flag still reseals the whole journal. Pinned by "--restamp given paths reseals those and carries the other seals unchanged".
   Corrected on 2026-09-30, the fix shipping with the pass that hit it: the carry loop ended on `[[ -n $p && -z ${resealed[$p]+set} ]] && printf`, so when the previous snapshot's **last** entry was one of the resealed paths the `&&` list yielded 1, and that status climbed through the loop, the `if`, the redirected group and the subshell to the `) 2>/dev/null || exit`. The reseal then aborted with exit 1, no message, and the stamp left pointing at the old value, so the session read as stale on the very files it had just resealed and the gate blocked its commit. An `if`/`fi` closes it. This is the `&&`-list shape of `feedback_shell_grep_pipefail`, and the cost of the silence is what makes it worth recording: the failure is indistinguishable from success for a session that does not read the exit code. Pinned by "--seal --carry succeeds when a resealed path is the last entry of the previous snapshot" and "--seal --carry keeps one entry per path when a resealed path was carried before".
3. A3, the seal admitting another session's work. `writes.sh` sealed the union of its journal with the whole `git status --porcelain`, and the porcelain carries no authorship, so `7d8a14d` took `claude/.claude/memory/MEMORY.md` and `claude/.claude/memory/project_claude_dir_local_only_repo.md`, live work of session `d35b65a9`, under a message describing that session's subject. `writes.sh` now seals its journal alone while still listing the porcelain for the verifier to read, and `commit-stale.sh` resolves an unsealed dirty path against every journal under `${XDG_RUNTIME_DIR:-/tmp}`: its own journal gives `changed`, another session's gives `unsealed`, no journal gives no finding at all. Pinned by "seals the journal's paths only, still listing what git status adds" and the three `--only` cases naming the user's edit, the peer's file and the session's own post-seal write.

**Why the journal and not the session list.** `ListAgents` returns the live peers by name and `SendMessage` reaches one, verified on 2026-09-30 (`dotfiles-3a [ec1d28] · interactive · idle · started 2h ago`), so telling a peer what was committed under its nose needs nothing built. Presence is the wrong signal for enforcement: knowing a session is alive says nothing about which files it holds, and a guard built on the session list would still have committed `MEMORY.md`. Per-path authorship is already on disk with no protocol, no lock and no message, one journal per session keyed by session id, eleven of them that evening, and the two files of A3 resolve to `d35b65a9` by a single `grep -l`.

This does not reopen "Gate C", rejected on 2026-09-27 for reading a pre-`/clear` journal as another session's. Gate C proposed the journals as an extra reason to block; the rule adopted here uses them mainly to stop blocking, since a dirty path in no journal is now silent where it used to be `unsealed`. Only the positively foreign case refuses.

**What the `unsealed` class now means.** Exactly what its refusal message always claimed, a file another session may be writing. Step 0.1.4 of `commit` was rewritten to match, and it now names the paths to reseal instead of resealing everything.

**Refined on 2026-10-10: ownership is consulted for a sealed path too, and a peer entry counts as foreign only when it post-dates the seal.** Until then `changed()` returned the digest comparison for every path the snapshot held and never called `read_owners`, so attribution ran only on paths the snapshot lacked. A path this session wrote, hence sealed, that a peer then modified came back `changed`, whose prescribed remedy is the `/commit` pass that reseals it at its current content and commits it: A3's failure by a route A3's fix left open, traced end to end in a sandbox. A second route reached the same verdict on an unsealed path, `owner[$path]=self` being unconditional while `peer` was set only on an unset key, so a path both journals named resolved to `self` whatever the glob order. `read_owners` now keeps the timestamp field it discarded (`read -r _ path`) and tells a peer entry post-dating the stamp, which outranks `self` and promotes a sealed path to `unsealed`, from one predating it, which keeps its former meaning on a path the snapshot lacks and leaves a sealed path `changed`. Rejected: letting `peer` outrank `self` unconditionally, which closes the same hole in two hunks and makes the first residual below worse, a file an ended session's journal names and this session then edits becoming permanently `unsealed`. The timestamp split costs no fixture change, the journal line carrying `date +%s%N` and the stamp being minted by the same clock. Pinned by "--only labels a sealed path another session wrote after the seal unsealed" and "--only labels a path both journals name unsealed when the other session's entry postdates the seal", both of which fail before the fix, and by "--only keeps a sealed path changed when the other session's entry predates the seal", which is what fails under the unconditional form and so pins the choice between the two. The same pass closed a second hole, against a requirement this note had already written down under "First red test: an unreadable stamp or journal must exit with an error, never with an empty list": `read_owners` was the one reader skipping a journal it could not read without touching `failed`, so a path a peer journal named came back silent at exit 0, which both consumers read as nothing to check and permit. It now sets `failed=1` for a journal that exists and cannot be read, after skipping the unexpanded glob, that order being what keeps a run with no journal at all at exit 0. Pinned by "--only exits non-zero when another session's journal is unreadable". Walkthrough of `commit-stale.sh` and its suite, 2026-10-10.

**A staged deletion on pre-seal evidence is not reported (2026-12-08).** A path gone from the working tree, deleted in the index (`git rm`, or the source of a `git mv`), absent from the snapshot and named only by other sessions' entries predating the seal, is silent. Reporting it `unsealed` made the commit carrying it unproposable, no staging command being able to leave it out of the index, and the path holding no content a peer could be writing: met on `eds-prise` on 2026-10-04 and on the split of `bin/` on 2026-12-07, the second time on the journal of an ended session. Rejected: exempting every staged deletion whatever the date of the entry, which would silence a path a live peer wrote after the seal. Still `unsealed`, on purpose: a deletion not yet staged when the check runs (`rm`, then `git add` inside the commit's own command), and a path dropped from the index but still on disk. Pinned by "passes a staged git mv source that only a pre-seal peer entry names", "passes a staged git rm that only a pre-seal peer entry names", "keeps a staged deletion unsealed when the peer entry postdates the seal" and "keeps a path dropped from the index but still on disk unsealed".

**Residuals, none of them closed here.**
- The Gate C hazard survives in one direction: a journal written before a `/clear`, or by a session that has since ended, still reads as a peer's, so a file the user later edits by hand can be refused on a dead session's evidence. The refusal is recoverable and names the path, where the A3 failure was silent, so the conservative side was taken deliberately. The refinement of 2026-10-10 does not narrow this, and the first draft of this sentence claimed it did: a sealed path consulted no ownership before that date, and `self` was already unconditional, so a dead session's journal refused nothing in either case, and there was nothing there to narrow. What the refinement adds is refusals, on a post-stamp peer entry alone. The hazard therefore stands in full, a staged deletion excepted since 2026-12-08, on a path this session never wrote, which is where a stale journal is the only evidence there is, and the alternative the refinement rejected would have widened it to paths this session wrote as well.
  Narrowed on 2026-12-13 by `write-journal-end.sh` (section "An ended session's journal, stamp and snapshots go at `SessionEnd`"): a session that ends or clears leaves no journal, so what remains is a session killed or crashed, and a live one left idle.
- A user hand edit is no longer sealed, so a second hand edit of the same file after the verifier ran is no longer detected as `changed`. The verifier still reads the file, since `writes.sh` keeps listing the porcelain.
- A path holding a tab or a newline can be recorded by neither the seal nor a journal, so it is classed `unsealed` on sight rather than attributed. Pinned by "counts a path holding a tab, which the seal cannot record and reports as not recorded".
- The rule voids the mechanical reason the `.claude` bulk import was left to the user. A note no live session's journal names now passes, so section 5 of `commit` and the opencode mirror were rewritten to say the first commit is the user's by policy, and `project_claude_dir_local_only_repo.md` with them.
- Two of the `.gitignore` edits of 2026-09-30 beyond the two secret globs stay unrecorded: `TODO.md` narrowed to `/TODO.md`, and `/DRAFT.md` added. The third, `PROMPT.md` dropped from the ignore list, was recorded on 2026-10-14 in the section "A prompt goes to a file" of `DESIGN-INSTRUCTION-ROUTING.md`, together with the `.claude` repository's own re-ignore of `PROMPT*.md` two days later, which leaves the buffer tracked nowhere.
- `excluded()` exempts the memory directory from the staleness check entirely, by the realpath of `~/.claude/memory`, which is `~/dotfiles/claude/.claude/memory` here. Measured on 2026-09-30 after the fix: with a peer journal naming both, `--only` reports `claude/.claude/rules/memory.md` as `unsealed` and stays silent on `claude/.claude/memory/MEMORY.md`. The two files of the A3 incident were therefore exempt for a second, independent reason, and ownership evidence does not reach them. Whether a memory file should be ownership-checked while staying exempt from staleness is open.

**The subtraction, not ordered.** The three fixes are additive, and the subtraction that would offset the growth of the guard is a redesign the user has not ordered: ask git what a command will commit (`git diff --name-only HEAD -- <pathspec>` for the pathspec form, the staged set for the bare one) instead of re-deriving pathspec and index semantics in bash, which would kill A2a by construction and retire the `specs`, `tracked` and `fallback` machinery of `staging_specs`, `commit_specs`, `move_specs` and `take` along with whichever `deny` sites stop being reachable. Its cost is that the guard runs a git command per candidate pathspec inside a `PreToolUse` hook, and that the fallback list, which today names every form it cannot resolve, becomes git's own answer.

## The verbs that rewrite history or destroy the way back to it are the user's (2026-12-08)

**Decision (user): `history`, `gc`, `prune`, `repack` and `maintenance` are refused in every form, and `reflog` is refused for `expire`, `delete`, `drop` and `write`.**
`git history` moved branches past the decision "a branch or HEAD moves only through a gated verb".
The others drop, or for `reflog write` alter, the reflog entries or the unreachable objects that lead back to a lost commit.
Current behaviour is in `git-write-guard.sh` and its suite, mirrored in the two permission files and `AGENTS.md`.

- `gc` whole: a bare `gc` already expires old reflog entries and prunes old loose objects, and `git -c gc.pruneExpire=now gc` carries no flag for a narrower test to read.
- `-h`, `--dry-run` and `prune -n` are refused with the rest. Replayed over the 13 496 unique Bash commands of the transcripts (7-day retention), 1 125 of them holding one of the six words: 7 new refusals, each one only for a `-h` usage call, and none lost. No real call of a write form was found there.
- `reflog_writes` reads the first argument alone: after an option, git 2.56.1 takes the next word as a revision of `show` (`git reflog -1 exists HEAD` fails on the revision `exists`).

**Rejected.** Gating only the pruning forms of `gc`, for the reason above; exempting `-h` or `--dry-run`, a parser per verb for a usage text.

**Residuals.**
- An expansion in an argument the guard reads can pass, the word being unreadable: `git reflog $x`, `git reflog $(echo expire)` and `git reflog {expire,--all}`, and on other verbs of `mixed` `git config {core.hooksPath,/dev/null}`, `git worktree {add,-b,x,../x}`, `git symbolic-ref {HEAD,refs/heads/x}`, `git apply {-R,x.patch}`, `git checkout-index $o -a`, `git read-tree $o -m HEAD` and `git fetch origin $r`.
- `git config gc.pruneExpire now` and the other `gc.*` writes pass, under the item "Open, not decided" of "every git write verb is gated", and bear on any later maintenance git runs on its own.
- The five new verbs of `left` join the expansion checks: `"$x" prune` is refused in a command that does not name git.
- `reflog` being in `mixed`, its reads are refused too inside a shell string (`bash -c 'git reflog'`) and behind an unreadable program name in a command that names git.
- `Bash(git prune*)` and `git prune*` also deny `git prune-packed`, which the guard passes.
- The opencode rules are anchored (`git gc*`) instead of the `git*<verb>*` form of the other denies, which would catch `git log -- claude/.claude/skills/history` and any git command quoting a `docs(prune)` header. `git -C . gc` matches no deny there.

**Walkthrough of `git-write-guard.bats` on `c67cb79` (2026-12-08, reviewer `posit-dev:critical-code-reviewer`, 4 findings, all accepted).** The guard is untouched: three of them add cases to the suite, one widens a residual above.
Each added case was run against the mutant it claims to catch, in a copied tree: an exemption of `-h` for the verbs of `left`, of `-h` or `--dry-run` for the writing `reflog` subcommands, and a `reflog_writes` regex losing an anchor all passed the suite before.
The two cases that catch the lost anchor, `git reflog drop-cache` and `git reflog feat/write`, also pin the documented read `git reflog <ref>`, which no case exercised: a `reflog_writes` refusing every first argument but `show`, `list`, `exists` and an option passed too.
Not covered: an exemption of `-n` alone for the writing `reflog` subcommands.

**Walkthrough of `git-write-guard.sh` on `ef2601c` (2026-12-09, reviewer `posit-dev:critical-code-reviewer` on Sonnet, 2 findings: 1 accepted, 1 noted).** The fix of the glued hash.
- Finding 1, accepted, L1 (Opus) and L2 (`openai/gpt-6.1-sol`) agreeing: after a misread (token `X` or `Y`) the two deny sites still tested the quote-stripped text for `git`, so a program name the guard normally decodes from tokens, here text shfmt read as a comment, ran: `echo $(true)#; $'\x67it' push`, `…; ${x:-gi}t push`, `…; g=gi; ${g}t push`, `…; $(echo gi)t push` and the `bash -c` form exited 0, where the same commands without the hash exit 2.
A misread now denies on its own (`[[ -n $misread || … == *git* ]]`), the first gate having admitted the command.
Cost: `echo $(true)#; ls push`, which passes the gate on `$` and the gated word `push`, is refused.
Pinned by a fifth case.
- Finding 2, noted: `echo x; g\<newline>it push` exits 0 without any hash, bash joining the continuation while the gate's `${cmd//[\"\'\\]/}` strips quotes and backslashes but not the newline.
It is the price of the fast path, as for the printf-built names in the residuals above, and none of the retained transcripts holds a git word split by a continuation (measured 2026-12-09 over `~/.claude/projects/`).
Re-raise only with one that is not a probe.
The remedy belongs to the filter's word decoding (`unquoted`), not to a pre-strip of `\<newline>` from the command, which would also join a comment ending in a backslash and the inside of single quotes, where bash does not.
- Measured by the reviewer, nothing to change: `$!` still names the outer process substitution with the nested `<(printf …)`, so a jq runtime failure (filter edited in a copy) denies a command naming git and passes one that does not, and a shfmt failure denies through `pipefail`; `$(true)\\<newline>#c` and `(cd x)#c` are refused although bash reads a comment there (false refusals accepted), `{ echo a; }#c` is a syntax error for bash too; about 110 glued-hash payloads (preceding bytes `\r`, form feed, `\<CR><LF>`, 2 to 4 byte characters, heredocs, `case`, `((…))`, `[[ ]]`, nested `bash -c` and `eval`) found no other pass.

**Empty comment (2026-12-09).** An empty comment (a bare `#`) has `Text: null` in shfmt 3.8.0, and `.Text | test(…)` in the backslash-comment test of `git-write-guard.jq` raised.
Probe `printf '%s' 'git status #' | shfmt -ln bash --to-json | jq -j --rawfile c <(printf '%s' 'git status #') -f claude/.claude/hooks/git-write-guard.jq`: exit 5 (`null (null) cannot be matched, as it is not a string`) before, exit 0 with no `X` or `Y` token after, for `git status #`, `git push origin main #` and `ls /tmp #`.
End to end: `git status #` was denied with the backslash-comment reason and `ls /tmp #` passed unjudged; now `git status #` and `ls /tmp #` pass as judged commands and `git push #` is denied as a push.
The fix is `(.Text // "")`, as in `inject-rules.jq`; the case "reads a command followed by an empty comment" failed on the old line and holds it.

## The read forms of `git stash` and `git tag` pass (2026-12-13)

**Decision (user, the read-forms half of O7 in `PLAN-OVERKILL.md`): `git stash list`, `git stash show` and the listing and verifying forms of `git tag` pass; every other form of both verbs stays refused.**
Measured over the transcripts kept on 2026-12-13 (641 files, 2026-12-05 to 2026-12-13): 47 guard refusals named `stash` (27) or `tag` (20), 46 of them read forms (`git stash list` and `show`, bare `git tag`, `-l`, `-n`, `--sort`, `--contains`) and 1 a write (`git stash -q` then `git stash pop -q`).
None of them reached `permissions.deny`, the PreToolUse hook answering first: narrowing the guard alone changes nothing while a deny entry holds the whole verb.
Replayed through the new guard, the 46 reads pass and the write is refused.

- Both verbs leave `left` and stay in `gated` beside `branch`, rather than joining `mixed`: a verb of `mixed` loses the refusal behind a quoted `git` after a wrapper (`env 'git' reflog expire --all` exits 0) and in a command that does not name git (`x=$(printf gi)t; $x reflog expire`), where a verb of `gated` keeps both. Every form stays refused inside a shell string.
- `stash_writes` passes a first argument `list` or `show` and nothing else, read from `git help stash` on git 2.56.1: `create` and `export --print` write objects, `export --to-ref` a ref, and an option before the subcommand (`git stash -q list`) is refused rather than parsed.
- `tag_writes` follows `branch_writes`. `-l`, `-v`, `-n<num>`, `--list`, `--verify`, `--contains`, `--no-contains` and `--points-at` set the listing mode (`-n` and the last three "imply --list" in `git help tag`); `--merged`, `--no-merged`, `--sort` and `--format` take their value as in `branch_writes`; a positional outside the listing mode, or any other option, is a write. Long options are matched whole, so an abbreviation git accepts (`--li`) is refused.
- `tag_writes` also refuses any argument built by an expansion, a brace expansion or a glob (word flags `d`, `b`, `g`), which word splitting could turn into an option: `git tag -l {-d,v1}` would otherwise read as a listing. An unquoted `git tag -l v*` is refused with them; `git tag -l 'v*'` passes.
- `settings.json` replaces `Bash(git stash*)` and `Bash(git tag*)` by the write forms a prefix can express, as for `branch` and `reflog` (decision of the user): `git stash` as an exact rule, `git stash -*`, the eleven writing subcommands, and the write options of `git tag` in short and long form. A rule with no `*` matches one exact command (Claude Code permissions page, read 2026-12-13). `git tag <name>` is refused by the guard alone, as `git branch <name>` already was.
- `opencode.json` keeps `git*stash*` and `git*tag*` (decision of the user): opencode has no guard, so its substring denies are its only layer, as `git*branch*` already refuses the branch reads there.
- Each new branch of `tag_writes` was run against a mutant in a copied tree: without the expansion test, with `d` admitted into the short cluster, and with `--contains` not setting the listing mode, the suite fails.

**Residual.** `git branch -l $x` passes (measured 2026-12-13): `branch_writes` has no expansion test, unlike `tag_writes`. Outside the scope of this change.

## An ended session's journal, stamp and snapshots go at `SessionEnd` (2026-12-13)

**Decision (user, the « unsealed » half of O7 in `PLAN-OVERKILL.md`): `write-journal-end.sh`, registered on `SessionEnd`, deletes `claude-code-writes-<id>.log`, `.stamp` and `.<value>.seen` of the session that ends; `read_owners()` and the rest of `commit-stale.sh` are unchanged.**
Measured over the transcripts kept on 2026-12-13 (2026-12-05 onward): 7 guard refusals and 3 gate blocks carried « another session may be writing them », in sessions `6db8b38c`, `9fa4fb79`, `a374046a`, `7df7fd06`, `bdf2b1fa`, `addc3a44` and `6cf1db3f`, none after 2026-12-09.
They named 17 paths. Every other session whose `Edit`/`Write` had touched one of them had no transcript activity left by the time of the refusal, except `a8445559`, a process left open and idle for 26 hours (its next record a cancelled `/resume`), which named 2 of the 8 `git mv` sources of `7df7fd06`, a shape silent since the staged-deletion change of 2026-12-08.
The machine also held, that day, the journal, stamp and two snapshots of `dc7d5ab1`, absent from `claude agents --json`.

**What `SessionEnd` does, measured on 2.1.346** with a pty driver and a `--settings` file logging each payload: `/exit`, Ctrl-D and Ctrl-C give `reason: "prompt_input_exit"`, `/clear` gives `"clear"` under the former id (the next `SessionStart` carries the new id with `source: "clear"`), a closed terminal (SIGHUP) and the end of a `claude -p` run give `"other"`, and SIGKILL gives nothing.
A subagent ending fires no `SessionEnd`, and `--resume` reopens the same `session_id`.
The hooks reference (code.claude.com/docs/en/hooks, read 2026-12-13) states that "SessionEnd hooks have no decision control. They can't block session termination", lists `clear`, `resume`, `logout`, `prompt_input_exit` and `other`, and gives the event a shared 1.5-second budget; it states nothing on a crash, a closed terminal, subagents or print mode, which is why those were measured.
No script of this repository starts `claude -p` under another session's id (`--resume`, `--session-id`, `--continue`), so no ordinary end deletes a live session's state.

- The hook runs on every reason, `clear` included: the pre-`/clear` journal was the "Session id rotation" limit below, and deleting it turns those paths from `unsealed` into paths no journal names.
- The session id passes `^[A-Za-z0-9_-]+$`, as in `write-journal.sh`, so no dot can reach the glob `<id>.*.seen` and no id matches another's files. Pinned by "leaves the state of a session whose id extends the ending one's" and "deletes nothing for a session id outside the pattern".
- The other runtime files of a session (`claude-code-rules-<id>`, `claude-code-peers-<id>`) stay: nothing reads them across sessions.

**Rejected.**
- A liveness filter in `read_owners()` on `claude agents --json`, the listing `peer-notice.sh` has used since 2026-12-06 (0.1 s a call, measured): it would also cover a crash, whose residue already over-reports, at the price of an undocumented subcommand inside the path that refuses commits, and of a fallback to treating every journal as live whenever the listing fails.
- An `mtime` window and a `SessionStart` sweep, rejected on 2026-09-30 in the `PLAN-DEFERRED.md` row this change closes: the first misreads a long-idle live session, the second deletes a live concurrent session's journal.

**Walkthrough of `write-journal-end.sh` on `9f4a7de` (2026-12-27, reviewer `posit-dev:critical-code-reviewer` on Sonnet, 3 findings: 2 accepted, 1 noted).** The hook is untouched: both fixes are cases of its suite, run against the mutant each claims to catch, and committed in `bef1928`.
- Probes, run against a scratch `XDG_RUNTIME_DIR` and found clean: truncated and malformed JSON, no `jq` on the `PATH`, a null, array, object or multi-line `session_id`, a 5000-character id, a `.log` that is a directory (left in place), a dangling `.log` symlink (removed), a `.log` symlink to a file outside the runtime directory (the link goes, the target stays), a missing or read-only runtime directory, ids `s1-b`, `s1_b`, `s1b` and `s1-200` beside `s1`.
A number or a boolean `session_id` is stringified by `jq -r` and deletes `claude-code-writes-123.*`: Claude Code sends a string, and `write-journal.sh` journals the same name.
A trailing newline is stripped by `$(…)` on both sides, so writer and reader agree.
The unset-`XDG_RUNTIME_DIR` case was read and not run, `${XDG_RUNTIME_DIR:-/tmp}` being the expansion of the writer.
- Finding 1, accepted (`Strong Suggestions`, so no cross-model check): no case pinned the id regex, although the bullets of this section name "deletes nothing for a session id outside the pattern" as its pin.
Four mutants of the id-pattern check of the hook (the check deleted, `.` admitted, `$` dropped, `+` turned into `*`) each passed the whole suite on 2026-12-27: the test created files for `s1` only, and every rejected id, quoted into `$prefix`, names a file that does not exist.
The case now creates the files each rejected id would name, `../s1` included, through a `claude-code-writes-..` directory, and asserts that the file listing is unchanged after each run; the four mutants each fail it.
- Finding 2, accepted, L1 (Opus) agreeing: "exits 0 on malformed JSON" asserted no silence while its three siblings do.
The mutant dropping the `2>/dev/null` of the `jq` call passed; with `[ -z "$output" ]` added it fails, and the title now reads "exits 0 silently on malformed JSON".
- Finding 3, noted, L1 (Opus) agreeing: `command -v jq … || exit 0` is redundant.
Without it, bash applies the `2>/dev/null` of the `jq` call before the lookup fails, so "command not found" goes to `/dev/null` and `|| exit 0` fires: same status, same silence, measured with `jq` off the `PATH`.
The line states the intent and the mutant is observationally equivalent, so no case pins it.

## The shell of the `commit` skill moves into tested scripts (framing approved on 2026-09-24)

**Decision: the three shell computations the skill and its verifier carry as text move into `claude/.claude/skills/commit/scripts/`, called by their path, tested in bats in `_meta/tests/`, and the list of step 0.1.4 comes out of the same function as `commit-gate.sh`.** The three computations are the building of `WRITES` and the minting of the stamp (0.1.1), the list of the paths later than the stamp (0.1.4), and the two `rg | jq` pipelines of the section "5.
Live to-do items already carried out" of `verifier.md`.
The `bats-tests` hook of `prek.toml` extends to `claude/.claude/skills/`; shellcheck and shfmt already cover a script with a shebang placed there.
Precedent followed: `skills/review-comments/scripts/skeleton.py` and its test (then under `skills/depouiller/`) for the placement inside the skill, `_meta/tests/commit-gate.bats` for the shape of the tests (a stamp dated by `date +%s%N`, the `ctime` not being falsifiable).

**Why: this code escapes every barrier, and two of its defects can only be fixed by a single, tested computation.**
- The text of a `SKILL.md` or of a prompt is seen neither by shellcheck, nor by bats, nor by the review criterion of section 0.3 of `commit`, which excludes `SKILL.md` files.
- Step 0.1.4 fails on the permissive side: the `2>/dev/null` of the journal half hides a token or a journal path miscopied, the `git status` half prints an error, but the list comes back empty in both cases, the condition "each of these paths is a tracking file an applied finding targets" becomes vacuously true, and the rewritten stamp hides code from the gate.
First red test: an unreadable stamp or journal must exit with an error, never with an empty list.
- Step 0.1.4 duplicated the logic of `commit-gate.sh` without its tests, and the copy had already drifted from it once.

**What the measurement establishes (transcripts of 2026-09-23): the code runs almost always as written.** Over the transcripts dated 2026-09-23 in UTC, 28 of the 31 launches of 0.1.1 conform, the other three paraphrase the block, one of them losing the union; the verifier, bounding the window at `6e91fc3`, counts 29 to 30 of them, a single one losing the union.
No real launch of 0.1.4 kept an unsubstituted `<STAMP_VALUE>` token.
Section 5, which runs in the subagents, is not measured.

**Rejected.**
- **Doing nothing**: it leaves the leak of 0.1.4 and the drift with the gate in place, and it is precisely 0.1.4 that can disarm the tested net the gate is.
- **`` !`…` `` injection in `SKILL.md`** (doc `code.claude.com/docs/en/skills`, read on 2026-09-23): it runs once only, at load time, and only in `SKILL.md`, so it covers neither 0.1.4, which runs after the verifier, nor section 5, which lives in a separate file; outside auto mode, a command no `allow` rule and no `allowed-tools` covers makes the invocation of a skill the hooks make mandatory fail; the code would stay untested, for a fidelity gain measured at 3 launches out of 31.
- **The prompt's `! cmd` prefix**: it asks the user for an action at every closure, where `ending-gate.sh` requires the model to close on its own.
- **An adversarial review alone**: it finds the defects once without preventing the drift; it comes with the extraction anyway.

**Trade**: a little execution fidelity, which the injection would guarantee better for 0.1.1, against testability.

**Weakest assumption**: the main thread calls the script instead of rewriting it.
Measured at 28 out of 31 for a six-line block, not measured for a one-line call.
If it falls, the `` !`${CLAUDE_SKILL_DIR}/scripts/…` `` injection on top of the scripts becomes the remedy.

**Decided on 2026-09-24: the sharing goes through a separate executable, `claude/.claude/hooks/commit-stale.sh <session_id> <root>`, that the gate and step 0.1.4 both call.** It prints the stale paths, exits 0 when the computation is complete and non-zero when a source failed, printing what it could compute; the gate blocks on a non-empty output whatever that code, and 0.1.4 keeps the stamp on any non-zero code.
Reasons: no sourced function has any precedent in `claude/.claude/hooks/`, a list mode would mix a command of the skill into the hook that reads its payload on stdin, and `bats-tests` already covers `hooks/`.
Since the script reads the stamp file, which 0.1.4 has just checked equal to `STAMP_VALUE`, `<JOURNAL>` disappears and `<STAMP_VALUE>` leaves the list command of 0.1.4, staying for the stamp check, which makes recording `STAMP_VALUE` through a script pointless.

**Implemented on 2026-09-24 in `0326423`**, the contracts of the three scripts being held by their bats suites.
Three points the code cannot carry, `rules/code.md` routing them here:
- The output of `commit-stale.sh` separates the paths with newlines, so a file name holding one is cut in two, a limit the journal's TSV format already carried.
- The `files` pattern of `bats-tests` targets `claude/\.claude/skills/[^/]+/scripts/`, narrower than the `claude/.claude/skills/` the decision announced: an edit of `SKILL.md` does not rerun the suite, since no bats test reads the text of a skill.
- `commit-stale.sh` does not have the executable bit, like the other hooks of this chantier, and the skill's two scripts do; all of them are called by `bash <path>`.

**Walkthrough of `commit-stale.sh` (2026-09-24, reviewer `posit-dev:critical-code-reviewer`).**
- **Decision: step 0.1.4 passes the git toplevel as root, no longer `$PWD`.** The Bash tool keeps a `cd` across calls and leaves `CLAUDE_PROJECT_DIR` unset (both measured in that walkthrough), so a `$PWD` drifted to `~/dotfiles/claude` made `excluded` drop `claude/.claude/hooks/` and `claude/.claude/skills/` as tracking, which the gate, rooted at `CLAUDE_PROJECT_DIR`, counts: 0.1.4 could then see an empty list and rewrite the stamp.
The command is now `root=$(git rev-parse --show-toplevel) && bash ~/.claude/hooks/commit-stale.sh "$CLAUDE_CODE_SESSION_ID" "$root"`: outside a repository it exits non-zero, which keeps the stamp, and in a project opened on a subdirectory of its repository the residual gap runs the safe way, 0.1.4 counting more than the gate.
The session's primary working directory was rejected as the root because it follows `cd` too.
- Noted: a journaled project file written after the stamp and then restored to its committed content still counts when the snapshot holds no entry for it, so the gate blocks on a file with no diff.
No case measured.
Filtering journal paths under the git toplevel through `git status` would fix it but give the journal two regimes, other repositories staying covered by the journal alone; decide on it only if such a block is observed.
- Not acted on: the exit status of the filtering branches (ignored, out-of-tree, deleted, renamed paths) is asserted only through `commit-gate.bats`, which discards it.
None of those branches sets `failed`, and a regression that did would only keep the stamp, reported by 0.1.4's non-zero branch.

**Walkthrough of `commit-stale.sh` (2026-09-30, reviewer `posit-dev:critical-code-reviewer`).**
5 findings and one note: 3 accepted, 1 deferred to `DEFERRED.md` (the journal lifecycle), 2 noted.
- **Decision: the seal normalises with `realpath -ms`, not the `-m` of `write-journal.sh`.** The divergence is deliberate and is what the code cannot carry.
The list side keys the snapshot on `$top/${entry:3}`, whose last component git never resolves, and `digest()` has a symlink branch of its own, so `-m` sealed a tracked symlink under its target's path and left the symlink reported `changed`, which the test "counts a symlink whose target changed since the seal" caught.
`-ms` keeps that branch reachable. Residual: a path named through a symlinked directory (`~/.claude/hooks/x`) does not align with the journal's `-m` form, and the mismatch over-reports, so it degrades the safe way.
The gap it closed was that `--restamp` passes its named paths through untouched, so a relative one sealed nothing and the gate reblocked the file the reseal claimed to clear, at exit 0.
- Noted, calibration in `feedback_review_severity_shell_installers.md`: `--seal <n> --carry` with `n` equal to the stamp's value, and the untested `printf`s of the seal group.

**Walkthrough of `writes.sh` (2026-09-24, reviewer `posit-dev:critical-code-reviewer`).**
- **Decision: outside any git repository, `writes.sh` exits 1 with `no git repository from <dir>` on stderr, still listing the journal.** The same `$PWD` drift as in 0.1.4: run from a directory outside any repository, the script skipped `git status` and exited 0, so an empty journal (a session after `/clear`, or Bash-only writes) gave 0.1.1 an empty list, read as "clean tree", and the verifier was skipped.
The gate's re-block does not rescue it, since the skill reruns `writes.sh` from the same directory and the gate's loop marker then lets the continuation through.
0.1.1's exit-1 branch now covers that case and sends the model back to the project root before rerunning, and the empty-list shortcut to 0.2 applies to exit code 0 only, since it came before the exit-code branches and would otherwise still catch an empty list that exits 1 (raised by the commit verifier of the same session).
Exit 3 keeps precedence when the session id is also missing.
Rejected: a `REPO=<top>` line for the skill to compare, since nothing reliable gives the project root to compare it with (the primary working directory follows `cd`, as the 0.1.4 decision found); passing the root as an argument through `root=$(git rev-parse --show-toplevel) && ...`, which drops the journal list of a session legitimately working outside any repository.
Drift into another repository stays uncovered, as in 0.1.4.
- Rejected, calibration in `feedback_review_severity_shell_installers.md`: filtering the journal by the stored stamp as `commit-stale.sh` does; the two scripts filter differently on purpose.
- Noted: when the session id is unusable and `git status` fails or no repository is found, the exit is 3 and 0.1.1's exit-3 branch does not say the list lacks `git status`, nor send the model back to the project root.
The stderr notice names the second failure, and the combination needs `CLAUDE_CODE_SESSION_ID` missing, which Claude Code sets in every Bash call; separate exit bits were not worth a new output contract.
Reopen only on a real exit 3.

**Walkthrough of `transcripts.sh` (2026-09-24, reviewer `posit-dev:critical-code-reviewer`).** 6 findings: 5 accepted, 1 noted.
Every accepted defect was a false negative, never a false positive, since section 5 never flags an item for lack of evidence.
- `invocations` also lists slash commands typed without arguments, which Claude Code records with no `<command-args>` tag: 52 typed-command records came out of the top-level `~/dotfiles` transcripts before, 96 after.
The capture is anchored on the start of the message (an optional `<command-message>` then `<command-name>`), so a tag quoted inside prose no longer counts, and the argument field is empty, never `null`.
- Both modes read subagent transcripts, `<proj>/<session>/subagents/*.jsonl`: 202 such files against 117 top-level ones, holding about 44% of the Bash calls.
- `bash` prints, from the first line holding `NAME`, up to 60 characters before its first occurrence and 140 after, instead of the first line cut at 160, which lacked the name for 16 of the 61 `writes.sh` commands, 41 of the 183 `sys-update` ones and 199 of the 855 `bats` ones, subagent transcripts included.
After the change, none lacks it.
The window is built with `split($n)` because jq 1.7's `index` counts bytes while its slices count characters.
Rejected: the reviewer's cut of the first matching line at 200 characters, which still lacked the name for 8 to 122 commands per name.
Left as is: `sort -u` merging lines identical within the window, which the verifier could not tell apart anyway.
`verifier.md` section 5 describes the new output.
- Dates are local days (`fromdate | strflocaltime`), no longer the UTC day that dated 10% of the records (22:00 to 24:00 UTC) a day early against local item dates.
The conversion is optional, so a record without a timestamp is skipped instead of aborting jq (0 such records in any project).
- The project directory is `${repo//[^a-zA-Z0-9]/-}`, the rule of `uC` in the Claude Code 2.1.281 binary (`e.replace(/[^a-zA-Z0-9]/g,"-")`); the same names result for all 23 current project directories.
- Noted: `rg -F "$name"` searches the JSON-encoded line, so a `NAME` holding `"` or `\` never matches; no script or command name carries either.
The two guard cases the walkthrough added to `commit-transcripts.bats` (quoted tag, missing timestamp) were not seen failing.

**Third walkthrough of `commit-gate.sh` (2026-09-24, reviewer `posit-dev:critical-code-reviewer`).** 3 findings: 1 accepted, 1 rejected, 1 noted.
- Accepted: environment assignments before `git`, decision under "Gate", committed in `b29e216`.
- Rejected: a readability check on `commit-stale.sh` so that a missing sibling fails loudly rather than exiting 0.
The trigger named, a migration that moves the gate without it, is caught at commit: `commit-gate.bats` fails on a gate copied alone, and the prek hook `bats-tests` runs `_meta/tests/` on any change under `claude/.claude/hooks/`.
- Noted: `: >"$blocked" 2>/dev/null` does not silence a failed marker write, since bash applies the redirections left to right and the failing one comes first.
The runtime directory is user-owned (`/run/user/1000`, `drwx------`), and if the write ever failed, the bash error in the block reason would be the only signal that the loop guard is lost, so the grouped form `write-journal.sh` uses would remove it for nothing.

**Fourth walkthrough of `commit-gate.sh` (2026-09-28, the first after the `--verdict` contract change of `548bbb6`, reviewer `posit-dev:critical-code-reviewer`).** 6 findings: 2 accepted, 1 rejected, 3 noted; committed in `bf02a32`.
- Accepted: the fallback branch discarded the exit status of its `commit-stale.sh` child, so an infrastructure failure of the check made the gate exit 0 where the judged branch and the guard both block.
Measured on a throwaway repository: with `.git/index` overwritten, `commit-stale.sh` exits 1 printing nothing, `git-write-guard.sh --verdict` exits 1, and the gate passed; an unreadable journal on a clean tree gives the same shape.
The branch now carries an `unchecked` flag set by `wait "$!"`, reaches the message block on it alone, and prints a refusal worded like the guard's.
The gate cannot tell a `--verdict` `deny` from an `unjudged`, both exiting 1, so a guard refusal still reaches the fallback rather than blocking on its own message: left as is, the contract change belonging to the guard.
Its test was written after the fix rather than before it.
- Accepted: list mode dropped the class `changed()` computes, so the fallback labelled every hit `changed` and told the model to invoke the commit skill, where the judged path names an `unsealed` path as possibly another session's and tells it to leave that path out of the staging commands, "now and after any new verifier pass, whose seal would take them in".
Following the fallback's remedy is what sealed a foreign file in, since `writes.sh` then sealed every `git status` entry of the repository whatever session wrote it, until the change of 2026-09-30 under "Authorship of a dirty file".
Measured: the same file after the same seal prints `unsealed<TAB><path>` through `--only` and a bare path through list mode.
List mode now prints `<class><TAB><path>` like `--only`; `commit-gate.sh` drops its `judged` split and parses one format, and step 0.1.4 of `SKILL.md` documents the two fields.
- Rejected, calibration in `feedback_review_severity_shell_installers.md`: the trigger pattern missing a commit split by a backslash continuation.
- Noted: the fence loop reads its input through an unchecked process substitution, like the fallback did.
The trigger `jq -e` of the same payload already exits non-zero on a malformed payload and on a non-string message (measured: exit 5 for a number, an object and unparsable input, 1 for `null`), and the gate exits 0 on it, so no input reaches the loop and fails there.
- Noted: three fence shapes push a matching block into the whole-status check (a fence indented four spaces, a three-backtick line inside a four-backtick fence, a closing fence carrying an info string).
All three are CommonMark, checked against pandoc 3.11: the first is an indented code block, the second does not close, the third does not close either.
Aligning the gate differently would diverge from the spec.
- Noted: a `cd` in a block the pattern does not match is dropped from the joined command, and the guard then resolves the commit against the Stop payload's `cwd`.
Unlike the fence shapes this is a miss rather than a spurious block, measured with two repositories: with the `cd` the guard reports the stale path of the target repository, without it the guard checks the payload's repository and the gate passes.
Reachability nil: of the 489 transcript files, 34 hold a bash block opening on a `cd` and one is a `cd`-only block, followed by no commit block, and `SKILL.md` puts the staging command and the commit line in every block.
No clean fix: joining every block hands the guard unrelated commands and trips its refusal of a command running something else alongside `git commit`.

**Walkthrough of `commit-gate.bats` (2026-09-28, reviewer `posit-dev:critical-code-reviewer`, the last of the four proposed at the `cda7428` closure).** 2 findings: 1 accepted, 1 noted; tests only, committed in `bd5732f`.
- Accepted: no case made two of the gate's three message blocks fire in the same run.
- Noted: two cases hand-roll `run_gate()`'s `env` line to set `CLAUDE_PROJECT_DIR`, which `run_gate()` always unsets.
The reviewer counted three; the third is `seal()`, whose inner command differs.
The three lines carry the same `PATH`, `XDG_RUNTIME_DIR` and `HOME` today, so the drift they expose is hypothetical, and parameterizing the helper would put a conditional array on the execution path of every case.

**`bats-testing-patterns` pass on `commit-writes.bats` and `commit-transcripts.bats` (2026-09-24).** Tests only, committed in `a6530e2`.
- Pinned rather than decided: `transcripts.sh` fails closed on a matching line jq cannot parse, so a truncated last line in a transcript still being written would fail the whole `invocations` or `bash` call.
No such failure has been observed; reopen only on one.

**Walkthrough of `commit-transcripts.bats` (2026-09-24, reviewer `posit-dev:critical-code-reviewer`).** 4 findings: 2 accepted, 1 rejected, 1 noted.
- Accepted: two assertions blind to what their titles claim.
- Rejected, calibration in `feedback_review_severity_bats_tests.md`: "deduplicates and sorts invocations across transcripts" checks only `lines[0]`.
- Noted: `run_transcripts` passes `RIPGREP_CONFIG_PATH` through.
It is unset on this machine, and a config truncating long lines would break the script the same way in real use, so the suite failing then is the right signal; `env -u` in the test would hide it.

**Walkthrough of `commit-writes.bats` (2026-09-25, reviewer `posit-dev:critical-code-reviewer`).** 5 findings: 4 accepted, 1 rejected.
- Accepted, confirmed by L1 and L2: `setup()` unsets the output of `git rev-parse --local-env-vars`.
Git exports `GIT_DIR` and `GIT_INDEX_FILE` to `pre-commit`, and prek's system hooks do not clear them (prek's `git.rs`: a hook operating on another repository "must clear Git's repository-local environment"), so absolute values would send the suite's `git init`/`add`/`commit` to the dotfiles repository.
The same two lines went into the other suites that write with git.
- Accepted: three test gaps; the guard-removal mutant of the exit-3 case was not rerun against it.
- Rejected, calibration in `feedback_review_severity_bats_tests.md`: pinning `LC_ALL=en_US.UTF-8` in `run_writes`.

**Open, unreproduced.** The project directory encoding of `transcripts.sh` is not reproduced for names over 200 characters, which Claude Code truncates and suffixes with a hash; no project path comes near that length.

## The `commit` skill moves to a separate plugin with its gate and its journal, once the mechanism is stable (framing approved on 2026-09-24)

**Decision: nothing moves now; the migration to the `skills` repository is triggered when step 4 is closed (closed on 2026-12-06, so the trigger has fired), the review of the scripts of "The shell of the `commit` skill moves into tested scripts" having been done on 2026-09-24 on the current paths.
It takes the form of a separate `commit` plugin, with its own source directory.**

**Why: the goal is a skill as portable and packaged as the `audit` and `workflow` plugins, and for a skill that carries hooks only a plugin reaches it.** Grouping the files in the dotfiles would leave the hooks registered in the user's `settings.json`; only a plugin's `hooks/hooks.json` makes the whole thing a unit installable and activatable in one block.
The wait is about the rate of change: the mechanism changed on 2026-09-22, 23 and 24, and every retouch of a plugin goes through the source clone, a push and a cache refresh (`CLAUDE.md`, Environment, the bullet on the downstream copies under `~/.claude/plugins/`).

**The migrated unit is the skill, `write-journal.sh`, `commit-gate.sh` and `commit-stale.sh`.** The skill without the gate is the way "The skill alone, without a hook" rejected by the framing of step 3 ("Rejected ways" of `PLAN-SESSION-DISCIPLINE.md`).
`ending-gate.sh` and `reco-relance.sh` stay in the dotfiles: the first carries the closure rule of the `commit` skill's `description`, the second a Communication rule of `CLAUDE.md`.
The gate stands on its own, its loop guard holding for any other `Stop` hook (decision "the loop guard is specific to the gate" under "Gate", test "blocks a continuation another Stop hook triggered").
The "close" family of `ending-gate.sh` looks for ` /commit`: to realign if the plugin changes the skill's invocation name.

**Target.**
- The plugin's `hooks/hooks.json` declares the gate and the journal through `${CLAUDE_PLUGIN_ROOT}`; precedent of a plugin `hooks/hooks.json`: `ouroboros` and `r-skills` installed, of `${CLAUDE_PLUGIN_ROOT}` in its commands: `ouroboros` alone.
- `commit-stale.sh` stays beside the gate; `SKILL.md` calls it through `${CLAUDE_PLUGIN_ROOT}`, which the doc (`code.claude.com/docs/en/plugins-reference`, read on 2026-09-24) substitutes in the content of a plugin's skill and agent, but which is absent from the Bash tool's environment.
- `writes.sh` and `transcripts.sh` stay in `skills/commit/scripts/`, on the precedent of `audit/walkthrough/scripts/` and the `${CLAUDE_SKILL_DIR}` of `audit/walkthrough/agents/ouroboros-bridge.md`.
- The bats of `_meta/tests/` (`commit-gate.bats`, `commit-stale.bats`, `commit-writes.bats`, `commit-transcripts.bats`, `write-journal.bats`) move beside the scripts, like the `test_*.py` of the plugins repository, and the CI of the `skills` repository, which runs the manifest validation, prek and pytest, without bats, gains a bats step.
- The dotfiles lose the `write-journal.sh` and `commit-gate.sh` entries of `claude/.claude/settings.json` and activate the plugin.

**Couplings to undo at the migration, inventory of 2026-09-24.**
- Hardcoded paths: `SKILL.md` calls `~/.claude/skills/commit/scripts/writes.sh` and `~/.claude/hooks/commit-stale.sh`, `verifier.md` calls both modes of `~/.claude/skills/commit/scripts/transcripts.sh`.
- The registration of the hooks in `claude/.claude/settings.json`.
- Conventions specific to the user, the real work of the migration: `~/.claude/memory/MEMORY.md`, `REPO/_meta/notes` and the dotfiles' `claude/.claude/CLAUDE.md` in `verifier.md`; `feedback_commit_sequence_add_all.md` and the reviewer `posit-dev:critical-code-reviewer` in `SKILL.md`; the undocumented variable `CLAUDE_CODE_SESSION_ID`.
- Remeasure before the migration: `rg -F '~/.claude/' claude/.claude/skills/commit` and the consumers of `commit-stale.sh` outside the skill and the gate.
- Added on 2026-09-25: the unit gains `git-write-guard.sh` and `_meta/tests/claude/git-write-guard.bats`, a third commit-related `settings.json` entry (its `PreToolUse` on `Bash`), and a second consumer of `commit-stale.sh` outside the skill and the gate.
The `ask` rules on `git add` and `git commit` stay in the user's own `settings.json` (section "Any agent runs `git add` and `git commit` at closure, each call confirmed in its native permission dialog").
- Added on 2026-09-27: `commit-gate.sh` calls `git-write-guard.sh --verdict` by sibling path (`${BASH_SOURCE[0]%/*}`), as it calls `commit-stale.sh`, so the gate, the guard and `commit-stale.sh` move together (section "A session is refused only for content its commit takes unverified").
- Added on 2026-12-07: the `handoff` skill calls `writes.sh` and reads `agents/verifier.md`, and the write journal is read by that skill's `tail.sh` and by the `peer-notice.sh` hook.

**Rejected.**
- **Folding `commit` into the `workflow` plugin**: a plugin is activated and deactivated only in one block (doc cited above), so whoever installs `workflow` for another skill would get a `Stop` gate and a journal; that is the reason `waza@waza` was refused in `DESIGN-AGENT-SKILLS.md`.
`commit`, invoked by the model, would also break the convention of skills reserved to the repository's user.
Lastly `audit` and `workflow` share `"source": "./"`, and a `hooks/hooks.json` at that root would be loaded by both.
- **Migrating now**: the retouch would go through a push and the cache during step 4, which remeasures a mechanism meant to stay stable.
- **Prefiguring the tree in the dotfiles**: it freezes a layout before the plugin's constraints have been checked, without advancing the generalisation of the conventions, and with no consumer before the migration.

**Weakest assumption, failed**: the `~/.claude/...` paths gain no consumers between now and the migration (4 script calls and 2 `settings.json` entries on 2026-09-24).
They did (last coupling above), so the move grows and prefiguring is worth weighing again.

**Open points, none settled by default.**
- Substitution of `${CLAUDE_PLUGIN_ROOT}` in `verifier.md`, which the skill reads through `Read` instead of loading it as a plugin agent: otherwise `SKILL.md` passes it the resolved paths.
- Declaring hooks in a marketplace entry with `strict: false`: the doc says nothing about it; the plugin's own source directory makes the question moot if it carries its own manifest.
- The form of the generalisation of the conventions specific to the user.

## Known limits of the journal

- **Writes outside Edit/Write.** The journal sees only the `Edit|Write` matcher: a file written in Bash (`sed -i`, a heredoc, a redirection) does not enter it.
  `reference_claude_code_best_practices.md` says so ("`PostToolUse` on `Edit|Write` misses files written via `Bash`").
  Since 2026-09-23, the gate and step 0.1 of the skill unite the journal and the `git status` of the project's repository (section "Gate"): such a file enters `WRITES`, but it blocks a commit only while the session has no snapshot.
  Once one exists, a path no journal names never blocks (since 2026-09-30, "Authorship of a dirty file"), and the guard left is the rule of `CLAUDE.md` (Communication, "Every file write goes through Edit or Write") that routes every write through Edit/Write; a possible way if it does not hold: a `Bash` matcher journaling the difference of `git status --porcelain`.
- **Rewriting the stamp at 0.1.4.** The check that decides whether to rewrite a fresh stamp after the verifier's corrections read the journal alone, where the gate also counts the paths of `git status` whose `mtime` is later than the stamp: a code file modified outside Edit/Write while the verifier was running would be hidden by that rewrite.
  Found by the verifier on 2026-09-23 and fixed the same day: the list of 0.1.4 now unites the paths journaled after `<STAMP_VALUE>` with those of `git status` whose `mtime` is later than it, like the gate (`ctime` since the walkthrough of 2026-09-23, see "Gate").
  Since 2026-09-24, that list comes out of `commit-stale.sh`, the gate's own computation, which also filters the exempted tracking and the ignored files (see "The shell of the `commit` skill moves into tested scripts").
- **Writes earlier than the hook's registration.** Observed at the first pass: `write-journal.sh` and `write-journal.bats`, written before the hook was registered, were missing from the journal; they were added to `WRITES` by hand from `git status`.
  A case specific to the installation session.
- **Session id rotation.** `/clear` mints a new session id, measured on 2026-09-23 on 2.1.278: the transcript `e04bba45-…` closes at 23:42:31Z, the next one `6073595b-…` opens on `/clear` at 23:43:06Z, and `CLAUDE_CODE_SESSION_ID` is `6073595b-…` there.
  Since the journal is indexed by that id, the writes from before the rotation leave the journal that `commit-gate.sh` and the verifier read: before the union of 2026-09-23, the gate exited 0 on a missing journal and code edited before the `/clear` reached a commit unchecked.
  The union of the journal and `git status`, implemented the same day (section "Gate"), covers that case in the project's repository until the new session's first seal.
  Since 2026-12-13 `/clear` fires `SessionEnd` under the former id and `write-journal-end.sh` deletes that journal, so its paths are named by no journal: from the new session's first seal on, they are silent, as after a restart, which takes every journal.
  `--resume` reopens the same id, measured on 2.1.346, after an exit that deleted its journal, stamp and snapshots: the resumed session starts at stamp 0 and the union reports its dirty paths `changed` until a new pass seals them, an over-report.
  **What the union does not cover: the attestation, measured on 2026-10-15.** A restart takes the stamp, the snapshots per value and every write journal away at once; the machine restarted at 12:00:22 between the verifier's pass and the commit, with the stamp minted at 11:48:48 and resealed at 11:51:46.
  The operator gets no error, only a false finding: `commit-stale.sh` returns the session's own modified files as `changed`, no snapshot holding their sealed content any more, and the gate would refuse the commit blocks.
  The remedy is to run step 0.1 again in full, which mints a new stamp over a snapshot holding none of those files, their journal being gone: they stop being reported and nothing seals their content; the verifier's findings still hold, only its attestation is gone.
  The sweep marker, for its part, lives under `${XDG_STATE_HOME:-$HOME/.local/state}/claude-code/` and survives the restart, so `SWEEP` stayed at `no` on both sides.
- **An ended session's journal, since 2026-12-13.** `write-journal-end.sh` deletes it at `SessionEnd`, which leaves three cases where a journal still names paths for a session that will write no more.
  A session killed by SIGKILL or crashed fires no `SessionEnd`, so its files stay until the next restart and keep its paths `unsealed`: the over-reporting direction, recoverable by the user's commit or a restart.
  A live session left idle keeps its journal, rightly so: liveness is not read, and a process open 26 hours with no activity (`a8445559`, 2026-12-06 to 2026-12-07) holds its paths as a working one does.
  Two processes on one id (`claude --resume <id>` while `<id>` is still open elsewhere) share the files, and the first to end deletes the other's: its paths then read as the user's own edits to a third session, and the survivor restarts at stamp 0. Not measured; nothing in this repository opens a session that way.

## Walkthrough of `git-write-guard.sh` (2026-12-31, `posit-dev:critical-code-reviewer`, L1 opus and L2 `openai/gpt-6.3-astra` on the two accepted)

Six findings, about 250 crafted payloads replayed by the reviewer, every wrapper, quoting, `bash -c`, `eval`, heredoc, `-c core.hooksPath` and `-C` bypass shape refused.

- Accepted and fixed, pinned by two `git-write-guard.bats` cases: `-i`/`--include` took the staged set beside its pathspec while the pick loop skipped it, and an abbreviated value-taking option (`--mess x`) left its value in the pathspec set, so staged files went unchecked.
- Noted, each measured and re-raised only with a producer exhibited: `cd <missing>; git commit` is unjudged (the `&&` form never runs the commit) and `git branch --contains X <pattern>` is refused where `git tag --contains` passes (fails safe), both with zero occurrence in the project's transcripts; `worktree remove`, `submodule`, `update-index`, `sparse-checkout`, `remote` and `notes` pass, which mirrors the deny list of `settings.json`; `git config include.path` can import a `core.hooksPath` the literal form refuses.
- `stash_writes` and `tag_writes`, the subject of the 2026-12-13 deferred review, raised nothing beyond the branch and tag asymmetry above.

## Walkthrough of `git-write-guard.bats` (2027-01-01, `posit-dev:critical-code-reviewer`, L1 sonnet on four, L2 `openai/gpt-6.3-astra` on the Required one)

Eight findings, about 30 mutants of the hook tried by the reviewer, the eleven reported as surviving replayed by the walkthrough (all eleven survived the 131 cases): every `stash_writes` and `tag_writes` mutant but the `git tag -` guard was killed, hence the four `a8e2b2d` cases are sound. The gaps sat in the `cd` and path resolution layer and in two commit option branches, each failing open (`unjudged`, exit 0) with the suite green.

- Accepted and fixed, six new cases (131 to 137): a `cd` to `~/x`, a bare `cd` or `cd ~`, a relative `cd`, a tilde pathspec, `commit --all` and its abbreviation, and `-n` in a non-first position of a short cluster plus `-uno` as a value; the `add -p`, `-i`, `-e`, `-pv` forms join the whole-tree fallback loop. Each deny-direction case fails on its mutant and passes on the hook.
- Noted: the `-C ~/x` base of `local_commit` in `worktree add` has no tilde case (the mutant survives, no consumer); the many status-0 "passes" tests cannot tell judged from unjudged, answered by the deny-direction cases above rather than a rewrite; the `--no-verify` abbreviation threshold mutants (7 and 9 instead of 6) survive and are equivalent, since `--no-veri` is the shortest abbreviation git accepts (`--no-ver` is ambiguous with `--[no-]verbose`) and the existing test pins it.
- Rejected: `git tag -` is unpinned, but git itself exits 128 on that name and writes nothing.

## Open points

- **The seal keyed on the raw path string, so a reseal named in relative form unsealed the file: observed on 2026-09-30 in `eds-prise`, fixed in `7e0f272`.**
  Naming a path in relative form on `--restamp` wrote a second key the guard never looks up and left the absolute key with its pre-correction digest, at exit 0; the only symptom came several steps later, as a refusal sending the operator back through the verifier.
  **The two code sites of the digest failure were closed on 2026-10-01** (section "The verifier's model is pinned and a failed seal is loud"): the two symptoms were one event, a digest failure, seen once from the seal and once from the exit code.
  **Still open, and deliberately not built:** nothing checks at runtime that the keys just sealed are the keys the check side will look up. Rejected on 2026-10-01 rather than deferred: `excluded` drops every git-ignored `<root>/.claude/` path and the memory from the check side, so a runtime readback is silent exactly where the gate is, and with both sides normalising through `realpath -ms` its failure path is unreachable by construction, which is why no case can drive it red. The invariant is pinned in `commit-stale.bats` instead, by "the seal keys a path named through a symlinked directory as the symlink, so the resolved path the journal names stays reported", which fails if either side's normalisation is ever changed: the same guarantee checked once at commit rather than on every reseal.
  Residual that case pins: the seal keys with `realpath -ms` while `write-journal.sh` keeps `-m`, so a path named through a symlinked directory over-reports. Flipping the journal to `-ms` was rejected on 2026-10-01: `in_work_tree_unignored` would then read `~/.claude/hooks/x` as outside the work tree and drop it, turning a safe over-report into a fail-open.

- **`command -v shfmt` on ju-TP2, for the user, pending since 2026-09-27.** Syncthing carries the working tree there without waiting for a commit, so `git-write-guard.sh` may already run on that machine and refuse every git command Claude makes if shfmt is missing.
  Pending there too: a run of the two `git-write-guard.bats` tests coupled to the installed git ("denies an alias over a deprecated command, which git lets it override" and the `git stage` tests).
