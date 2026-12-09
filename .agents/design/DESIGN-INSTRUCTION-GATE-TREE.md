# DESIGN-INSTRUCTION-GATE-TREE.md

Design of the command-position triggers of `claude/.claude/hooks/inject-rules.sh`, approved by the user on 2026-12-09, each of five parts named in the approval question.
It overturns the "Command position" paragraph and the "Residuals of the hook as built" list of `DESIGN-INSTRUCTION-ROUTING.md`, section "`install.md` travels alone and precedes the command it governs": those describe the regex reading this note replaces.
Built on 2026-12-09: the filter is `claude/.claude/hooks/inject-rules.jq`, the hook calls it through `read_calls`, and the measurement of the build is under "Acceptance for the implementation".

## The Bash triggers read command position from the shfmt tree, with no regex fallback

**Decision.** Five parts:

1. **Approach.** The `install`, `askpass`, `docx` (`libreoffice`, `soffice`), `chromium` and `showboat` triggers of the Bash branch stop using `seg_start`, `cmd_prefix`, `install_cmd` and `askpass_run`. A jq filter of the hook's own, run on `shfmt -ln bash --to-json`, walks the `CallExpr` nodes, strips the wrapper prefixes (`sudo`, `env`, `nohup`, `nice`, `exec`, `stdbuf`, `time`, `timeout`), compares the program and its first words, and returns the trigger names for the hook to `want`.
2. **No regex fallback.** `shfmt` missing, a command shfmt cannot parse, or a known shfmt-versus-bash divergence (a `#` glued to a substitution, an array literal or a `$'...'` string; a comment ending in a backslash) decides nothing: the command passes with no trigger fired.
3. **Strings are re-read as shell.** The code argument of `showboat exec <doc> bash|sh <code>` and of `bash|sh -c <code>` is parsed again, to a depth of three. An expansion inside such a string is replaced by `$name` (`$x` when it has no plain name) so that a double-quoted string holding `$S` still parses.
4. **Text stays text.** The `pdf` triggers (the tool names and `.pdf` anywhere), the `.docx` extension, and the Bash scan of secret-file paths keep their current matching. They are not position-based by design, and the secrets scan is a different heuristic with its own false positives, out of scope here.
5. **This note.**

**What the tree decides.** The identity of the program in command position, `$SUDO_ASKPASS` included (a `ParamExp` node) and the bare name `sudo-askpass`, plus `bash` or `sh` given the helper as an argument. No trigger word is read as text any more, so a quoted pattern, an `echo`, a `showboat note` or a `for` list naming a trigger word fires nothing.
Program words are compared in their placeholder form, which keeps `$HOME/.local/bin/sys-update` readable. The guard's strict literal form, where an expansion makes the word unknown, is right for a security control and wrong here: an unknown program is not a trigger.

**A bash-side prefilter keeps the fast path.** The shfmt call runs only when the command holds a trigger word (case-insensitive, a superset of the tree's own triggers: the `trigger_words` variable of the hook). The figures of this note (1,738 of 10,062 commands on 2026-12-09, and the 17 % derived from them) were counted with the `trigger` variable of the deleted `replay.sh`, which adds `pdf|docx`: the hook's own list admits fewer. The backslash-newline joining loop, which exists only so that the regex sees command position, goes with the regex.

## Why: the regex fires on text and needs a fix per gap, and the tree removes both at a measured cost of nothing lost

**Measured on 2026-12-09**, replaying the 10,062 unique Bash commands of `~/.claude/projects` through the real hook (a throwaway harness of three scripts, deleted on 2026-12-09 when the review closed the chantier), then through a throwaway prototype of the filter kept in the scratchpad:

```
|                                      | regex hook   | tree prototype |
|---|---|---|
| install gate fired                   | 194          | 120            |
| confirmed by the oracle              | 116          | 116            |
| showboat exec code, real installs    | 4 (by text)  | 4 (re-read)    |
| fired on text only                   | 74           | 0              |
| confirmed commands lost              | -            | 0              |
| askpass refusals                     | 6, all false | 0              |
```

- The 74 commands the tree drops were read: `rg`, `echo`, `ls` and `for` holding a trigger word in a quoted pattern, `showboat note` and `init` prose, and one `showboat exec` that quotes a command inside a test string. The 4 real `showboat exec ... bash "..."` installs are fired by both; one of them, `sudo -A apt install -y $S/...`, was lost by a first prototype to the `$S` expansion, which is why the placeholder rule is part of the decision.
- `cargo install-update -l` fires the regex (`cargo[[:space:]]+install` has no word end) and not the tree, which is the more precise reading.
- shfmt failed to parse 1 of the 10,062 commands and 0 of the 1,738 prefiltered ones.
- Cost: about 7 ms for the shfmt parse plus jq against about 10 ms for a hook call that fires nothing, on the 17 % of Bash calls the prefilter admits. The same order as the 6 ms measured for the guard in `DESIGN-COMMIT-GUARD.md`, "A session is refused only for content its commit takes unverified".
- Probes of the documented residuals, same day: the tree reads `env stow x`, a stow inside backticks, `T=$(mktemp -d) stow x`, `PATH="$HOME/bin":$PATH stow x` and `bash --posix sudo-askpass`, none of which the regex saw. No probe lost a case the regex caught, except the shfmt divergences below.

**The precedent.** The guard took the same step, "Option B, decided (user, 2026-09-27)" in `DESIGN-COMMIT-GUARD.md`, after the same pattern of gap-by-gap fixes. The hook went through three of them in one day, `68e181f`, `1a184a8` and `3420a39` (2026-12-07).

**What it costs.** The code does not shrink: 94 lines of jq and 28 of bash came in, 34 lines of dense regex and the joining loop went out (`git diff --stat` of the hook, 2026-12-09). The gain is precision and the end of the per-gap churn, not size. The askpass gain is the sharper one: that refusal is unconditional, no marker lifts it, and each false positive forces a rewrite (the author's own first command of the session was refused this way, and so was a heredoc of probe lines during this design).

**Why the hook's own filter.** The guard's token stream is shaped for the guard's deny logic: event kinds, per-word flags, the `X` and `Y` markers, and since `ef2601c` a `--rawfile` input. Reading it would make the hook depend on a file the guard owns and consume tokens it has no use for. What the two filters share is a prefix-stripping idea of a few lines, which does not justify a shared module.

**Why no regex fallback.** Four facts decided it, against the lean toward keeping the regex:

- The hook already fails open when `jq` is missing (its first guard line), so a missing dependency passing silently is its own convention.
- `shfmt` is already required wherever this config runs: `git-write-guard.sh` denies every `git` command without it, so a machine lacking it announces itself loudly.
- Parse failure measured at 0 of 1,738 on the prefiltered set.
- A regex that runs almost never is a second implementation that rots untested. The install gate and the askpass refusal protect against mistakes, not against an adversary, and a miss costs one late read of `install.md`.

## Rejected

- **Doing nothing.** 74 false install deliveries (one refused call and about 8 KB of context each, once per session) and 6 askpass refusals out of 6 wrong on the replay, three correctives in one day, thirteen documented residuals. Its cost is measured; its benefit is the absence of work.
- **Reusing the guard's token stream.** Couples the hook to a file the guard owns, changed twice in two days, for a few lines of saved filter.
- **The tree with the regex kept as a frozen fallback.** Two implementations for a path that ran 0 times in 1,738 prefiltered commands; the fallback would also need a bats case that hides `shfmt` to stay honest.
- **Blanking quoted text before the regex.** Already rejected on 2026-09-26 in `DESIGN-INSTRUCTION-ROUTING.md` ("Walkthrough of `inject-rules.sh`"): `ssh host '...'` strings and, since 2026-12-07, the code of `showboat exec` are quoted text that must stay readable.
- **Stripping `command` and `xargs` as wrapper prefixes.** The first prototype read `command -v stow` as an install. A wrapper with an option that takes a value (`timeout -k 5 10`, `xargs -n1`) is not read either; the regex did not read it, so this is not a regression.

## Accepted residuals

- A `#` glued to a substitution, array literal or `$'...'` string (`echo $(true)#; stow x`) and a comment ending in a backslash: shfmt reads a comment where bash runs a command, the tree misses the call, and the regex caught it. Detectable through the `Hash` node as `git-write-guard.jq` does for `X` and `Y`; the hook treats it as unreadable and decides nothing. Measured on a probe, 2026-12-09. Contrived forms, and the gate is no security boundary.
- A command substitution inside a re-read string is replaced by a placeholder, so an install written inside `showboat exec ... bash "$(...)"` is not seen.
- `eval`, `ssh host '...'` and an interpreter other than `bash` or `sh` are not re-read. `ssh` stays out for the reason of 2026-09-26: the install is remote.
- `timeout` and the other wrapper prefixes with an option that takes a value, as before.

## Weakest assumption, tested in part

Holds as long as shfmt's tree is bash's reading for a command holding a trigger word. The probe above shows it failing on the glued `#` form and the backslash comment, documented in `reference_shfmt_ast_divergences.md`. If it fails more widely, the hook silently loses the gate on those commands. The remedy then is to detect the divergence (a copy of the few lines of `glued` in the guard's `.jq`, not its stream) and fall back to the regex for that command only, which reopens the fallback rejected above.
The corpus spans 7 days (2026-12-02 to 2026-12-09), most of it sessions that study this gate. The false-positive rate in ordinary use is not measured, and part of the benefit may be concentrated in such audit sessions.

## Acceptance for the implementation

Met on 2026-12-09:

- The replay of the design request, run on the built hook over 10,099 unique Bash commands (1,739 after the prefilter, the corpus having grown by 37 commands since the design measurement): install gate fired 120, of which 116 confirmed by the oracle and 4 gate-only, all four real installs inside a `showboat exec ... bash '...'` code (`uv tool install`, `sudo -A apt install`, a release download and `stow`, which the oracle does not read); oracle only 0 (`fn.tsv` empty); askpass refusals 0. The prototype's figures reproduce.
- `_meta/tests/claude/inject-rules.bats` passes (64 cases at the build, 65 after the review) with the real `shfmt` linked into the stub directory. The carrier cases kept their title. The three divergence entries (`# note \` followed by `stow x` or `sudo-askpass`, and the same after `ls`) left the lists of "refuses the first install command with install.md injected, for each trigger" and "denies a direct run of sudo-askpass, every time" for the new case "decides nothing on the shfmt divergences, where bash would run the command". New cases: "does not take a quoted pattern or a text argument naming a trigger for the command", "reads a double-quoted showboat exec code holding an expansion", "re-reads a shell string to a depth of three and no further", "decides nothing on a command shfmt cannot parse, or when shfmt is absent". The probes of the note (`env stow x`, backticks, `T=$(mktemp -d) stow x`, `PATH="$HOME/bin":$PATH stow x`, `bash --posix`, `/bin/bash $SUDO_ASKPASS`, the quoted `sys-update` path) joined the trigger lists.
- The "Command position" paragraph and the residual list of `DESIGN-INSTRUCTION-ROUTING.md` are rewritten to name this note, the residuals the tree closes deleted rather than annotated.

Divergences from the prototype shape, decided while building: `env` also skips its `VAR=value` words; `bash` and `sh` are compared by basename (`/bin/bash`); a divergence anywhere in a parse level empties that level, the top level included, so an install earlier in such a command is not seen.

Review of the build, 2026-12-09 (`/audit:walkthrough`, reviewer `posit-dev:critical-code-reviewer`, 11 points, the suite at 65 cases):

- Fixed, correctness: an empty comment (`stow x #`, a lone `#` line) gives shfmt `Text: null`, `test()` raised in the filter, nothing was printed and the install passed unseen. `(.Text // "")` closes it, and the case "reads a command followed by an empty comment" holds it. Corpus: 0 of the 1,576 commands the hook's own prefilter admitted carry an empty comment, so the replay never exercised it.
- Tests: the review added cases to the existing lists of the suite for each behaviour a mutant survived on. Thirteen mutants of the filter, one per behaviour, were run on scratch copies of the suite: twelve are killed. The thirteenth, the `c` exclusion of `askpass`, is equivalent: the code string after `-c` is the first word the helper test sees, and its re-read already fires the same verdict, bar a string at the depth bound.
- Noted, not fixed, each at 0 occurrences (exact count of commands taking the divergence branch: 0 of the 1,573 admitted by the same prefilter on an earlier run, the corpus growing during the review): the level emptied on a divergence where every call before the first `Hash` offset is read right (the decision stands, an offset filter adds surface to a branch that never fires); `glued` taking a `)` before a real comment (`(true)#c`) for a divergence, which needs the preceding node type; the `time` entry of `strip` and the continuation `gsub` of `dpart`, both no-ops on shfmt 3.8.0, kept as insurance against another version; the prefilter's `ln` and `uv` wanting whitespace after them. The list of residuals is in `DESIGN-INSTRUCTION-ROUTING.md`.
- Replay after the fixes, 10,202 commands (1,765 after the replay's prefilter, which adds `pdf|docx`, so more than the hook's own admits): install gate fired 120, 116 confirmed and 4 gate-only, oracle only 0, askpass refusals 0.

## Open

- The false-positive rate of the tree hook in ordinary use, outside gate-study sessions, is unmeasured: the build replayed the same corpus.
- Whether the Bash scan of secret-file paths, still a word scan, deserves the same treatment is not decided here.
