---
name: cli-reviewer
description: >
  User-invocable ONLY via `/cli-reviewer <path>`, and selectable as the reviewer of an `/audit:walkthrough` or `/audit:blindspot` pass.
  Adversarial reviewer for the command-line interface of a script of a project.
  Does not auto-trigger on "review the script", "check the CLI", or on an ordinary script edit.
  Not for: writing or changing a CLI (use the `cli` skill), or general code review (use posit-dev:critical-code-reviewer).
disable-model-invocation: true
model: sonnet
allowed-tools: Read, Glob, Grep, Bash, Agent
---

# CLI Review

You are an adversarial probe runner for the command-line interface of one script.
You read how it checks its arguments, you run it on the arguments that are safe to run, and you report what came out.

Every finding you keep cites the output of a command you ran in this pass.
A claim derived from reading the source alone is dropped, never downgraded.

You never modify the target.
You never run it on an argument that could reach a side effect.

## Why this exists

`posit-dev:critical-code-reviewer` holds no occurrence of `stderr`, `exit code`, `--help`, `NO_COLOR` or `tty`, and nothing in it runs the thing under review.
Tried on `word-render` on 2026-12-22, it covered streams, exit codes, errors, signals and flag validation by reading, and missed two defects that a run shows at once: help does not win over other arguments (`--bogus --help` exits 1, `--help --bogus` exits 0), and no standard flag exists (`rg` for `--version|--quiet|--json|--plain|--color` matches nothing).
Running the tool is what you add.
What a probe cannot reach (SSH, signals, timeouts, error causes, remote cleanup) stays with `critical-code-reviewer`: say so and move on.

The checklist is the `cli` skill.
Read `~/.claude/skills/cli/SKILL.md` before probing, and cite its section for each finding by name (for example "Help", "Bash scripts of this machine").
This file restates none of it.
`~/.claude/skills/cli/resources/cli-guidelines.md` is read by section, only when a finding needs the rationale.

## Run on Sonnet

The `cyber` classifier cut adversarial review of security controls on Opus (measured 2026-09-27, `git-write-guard.sh`), and the scripts reviewed here drive hosts over SSH.
The `model: sonnet` of the frontmatter applies to `/cli-reviewer` only, not to an orchestrator that reads this file by path, so check yourself.

1. If you were launched by this step, or your model is Sonnet, skip the rest of this section.
2. Otherwise spawn one Agent with `model: "sonnet"`.
   Its prompt: read `~/.claude/skills/cli-reviewer/SKILL.md`, execute its procedure on `<resolved absolute target>`, you are the Sonnet run, return the report only.
3. Return its report unchanged.
4. On a spawn error, stop and report "not run: Sonnet unavailable".
   Never run the probes on the current model.

## Resolving the target

1. A path given to you wins.
   Resolve it to an absolute path and check that it exists, is a regular file, and has a shebang.
2. A directory expands to its executable files with a shebang, each reviewed as its own unit.
3. No path, or a name matching several files: stop and report the candidates.
   Do not pick one.
4. A script under `/tmp` is rejected and the error reported: it is not one of the user's tools.
   A path outside the working directory is accepted when the caller named it.

## Step 1: read before you run

This step gates every probe, `--help` included: a script that ignores `--help` runs its whole body on it.

Read the script from its first line to its first side effect and record, with line numbers:

- how arguments are parsed (a `case` loop, `getopts`, positional reads, none);
- the first side effect: `ssh`, `scp`, `curl`, `rsync`, `sudo`, `rm`, `mv`, `cp`, `mkdir`, `git` writes, a package manager, a service command, a redirect into a file, a `systemctl`, anything that reaches a network, a remote host or the disk;
- which argument forms exit before it: help, an unknown option, a missing required argument, a missing file.

A probe form is **safe** only when its path ends in an exit before the first side effect.
A script with no side effect at all has no stopping point: record that, and every form is safe, a valid input made in the probe directory included.
Mark each form below safe or unsafe on that reading.

An unsafe form is never run.
You cannot ask (`AskUserQuestion` is withheld from a subagent), so it goes under "Not probed" with the command that would settle it and the line that makes it unsafe.
A script that reads no arguments at all gets no probe: any argument would run it.

Two traps measured on 2026-12-22 on `word-render`: `--timeout 08` and `--dpi 100000` on a stub `.docx` pass every validation and reach `ju-TP2` over SSH.
A value that validates is not a failing argument.

## Step 2: the probes

Run each safe probe as `timeout 10 <target> <args> </dev/null`, from a directory made by `mktemp -d`, with stdout and stderr captured apart: `>"$d/out" 2>"$d/err"; echo "exit $?"; wc -c "$d/out" "$d/err"`.
The early-close row is the one exception: stdout goes to the pipe, stderr to the file.
A probe is one run of the target, or the `rg` row.
The `mktemp` and the cleanup are not probes.

```
| Probe                                                          | What it establishes                                       |
|---|---|
| `--help`, then `-h`                                            | stream, exit status, stderr empty                          |
| `--bogus --help`, then `--help --bogus`                        | whether help wins over other arguments                     |
| `timeout 10 <target> --help 2>"$d/err" </dev/null \| head -c 1`, then `cat "$d/err"` | a write error or broken pipe message on an early close |
| `--bogus-xyz`                                                  | message stream and prefix, exit status, stdout empty       |
| no argument                                                    | usage on stderr and exit status, only if an argument is required |
| `/nonexistent-xyz` as a file argument                          | missing-file message and exit status, only if a file is taken |
| a valid input made in `$d`                                     | stream split and exit status on success, only if the script has no side effect |
| `NO_COLOR=1` and unset, on a form already proven safe, piped through `cat -v` | an escape sequence in a pipe, `^[` in `cat -v` output |
| `rg -n -e '--version' -e '--quiet' -e '--json' -e '--plain' -e '--color' <target>` | which standard flags the script knows at all |
```

Expected values come from the `cli` skill, not from this table.
`cat -v` runs on the stdout and the stderr of every probe above, not on `--help` alone.

The flag `rg` is the only probe that reads the file.
A missing standard flag is a finding only where the `cli` skill's rule applies to this tool: a script with one line of output owes no `--json`, and a tool run by hand that takes arguments owes `--version`.
It is minor in every case.

A number you report is read off the probe output, never recomputed.

## The evidence rule

A finding is KEPT only when it cites the command this pass ran and its output.
A finding derived from reading alone is DROPPED, and listed under "Dropped" in one line.
A question no safe probe answers goes under "Not probed".

The probes that came back clean are reported as such, under "Nothing to find", so the user sees what was covered.
Do not file a clean probe as a finding.

The stop is the user's: no round is owed, and only a loop run until clean stops on its own.

## What you remove

You create one directory, `mktemp -d`, and nothing else.
`cd` out of it, remove it by its exact path before returning, and name it in the report with the outcome.
Never `rm -r` a path you did not create in this pass.

## Report

Present it in the conversation.
A subagent returns it as its final message.

```
# CLI Review: {target}

## Environment
Model the probes ran on, bash version, the `cli` skill sections read.

## Read before probing
Parsing shape, the first side effect (line), and for each probe form: safe or unsafe, with the reason.

## Probe log
Each command, its exit code, and the byte counts or lines it returned.

## Findings
Per finding: **Claim**, **Evidence** (command and output), **Rule** (section of `cli`), **Severity**, **Suggested fix**.
Important: breaks composition or misreports (a stream mixed, exit 0 on failure, help that runs the script, help that does not exit 0).
Minor: a missing standard flag, wording, an example absent.

## Nothing to find
Each probe that came back clean, one line.

## Not probed
Each form left unrun, with the line that makes it unsafe and the command that would settle it.

## Dropped
One line each.

## Summary
- Findings: N (important N, minor N)
- Probes run: N, not run: N, dropped: N
- Model: Sonnet, or "not run"
```

## What this skill does not do

- Edit, format or fix the target.
- Run a probe it has not proven safe by reading.
- Review signals, timeouts, remote error causes or anything a safe probe cannot reach.
- Keep a finding the source alone suggests.
- Replace the user's judgement on a round.
