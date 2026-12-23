---
name: cli
description: 'Use when creating or changing a command-line tool: a new executable script, a subcommand or flag, help text, error messages, exit codes, stdout and stderr output, color, prompts or configuration of a CLI. Also when reviewing a CLI for usability.'
license: CC-BY-SA-4.0
---

# CLI design guidelines

Adapted from the `cli-design` skill of [kergoth/dotfiles](https://github.com/kergoth/dotfiles), directory `home/dot_agents/skills/cli-design/` at commit `e41ff58a1f790547250bdc45c0c9e29c13aaa3f2` (2026-10-01, licensed BlueOak-1.0.0), which distills the [Command Line Interface Guidelines](https://clig.dev/) (CC BY-SA 4.0).
This version is shared under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
What it changes is listed under "Changes from upstream" at the end.

When designing or implementing a CLI, follow these rules.
Breaking one is fine with a clear reason; the default is to follow them.

`resources/cli-guidelines.md` holds the rationale, examples and edge cases behind each rule.
It has a table of contents: read the section of the topic at hand (`rg -n '^## ' resources/cli-guidelines.md` lists them), never the whole file except for a full review.

## Principles

Design for humans first, but keep programs composable.
Follow existing CLI conventions unless breaking them clearly improves usability.
Say just enough: don't hang silently, don't dump pages of noise.
Make functionality discoverable through help text, examples and suggestions.

## Foundations

- Use an argument parsing library where the language has one; in bash, the `case` loop below is the form.
- Return 0 on success, non-zero on failure; map distinct exit codes to distinct failure modes.
- Primary output to stdout; messages, errors and progress to stderr.

## Help

- Support both `-h` and `--help`, ignore other arguments when help is requested, and don't overload `-h`.
- With no arguments (and arguments required), show concise help: what it does, an example or two, a pointer to `--help`.
- For git-style tools, also support `help` as a subcommand.
- Lead with examples; show the most common flags and subcommands first.
- Suggest corrections for typos; ask, never auto-execute.
- If the command expects piped stdin and stdin is a TTY, show help and exit.

## Output

- Detect a TTY to decide formatting: human-readable by default, machine-readable when piped.
- Support `--json` for structured output and `--plain` for strict line-oriented output.
- When state changes, say what changed; suggest the next command when commands form a workflow.
- Support `-q`/`--quiet` for scripts that want silence.
- No developer-only debug output by default; no log-level labels on stderr.
- Disable animations when not a TTY; page long output only when interactive (`less -FIRX`).

### Color

Prefer `--color=always|auto|never` to a bare `--no-color` (accepted as an alias of `--color=never`).
Evaluation order:

1. `NO_COLOR` set and non-empty: off.
2. `--color` flag: `always` on, `never` off, `auto` falls through.
3. `TERM=dumb`: off.
4. TTY detection per stream: on if the stream is a TTY.
5. `FORCE_COLOR` set and non-empty: on, final override.

Palette: the 16 ANSI colors, never 256-color or truecolor, so the terminal theme decides the shades.
In a bash script of this machine the roles are variables, empty unless color is on: `C_BOLD`, `C_OK` (green), `C_FAIL` (red), `C_WARN` (yellow), `C_HINT` (cyan), `C_DIM` (bright black), `C_RESET`.
Color wraps the visible word only, never the padding: pad with `printf` before the color code so that escape sequences never skew a width, and the stripped colored output equals the plain one byte for byte.
Only stdout is colored; usage errors on stderr stay plain.

Help text follows uv and ruff:
- headings (`Usage:`, `Options:`, `Modules:`) are bold green (`C_BOLD` then `C_OK`);
- the program name on the usage line, option names and subcommand or module names are bold cyan (`C_BOLD` then `C_HINT`), the comma of `-h, --help` stays plain;
- placeholders and the value of an option (`[options] [module...]`, `=always|auto|never`) are plain cyan (`C_HINT`);
- descriptions and padding stay uncolored.

## Errors

- Rewrite errors for humans, as guidance toward a fix rather than a raw diagnostic.
- Keep signal-to-noise high: group similar errors, put the most important line last.
- For unexpected errors, write debug details to a file and give bug-reporting instructions.

## Arguments and flags

- Prefer flags to positional arguments; give every flag a long form; reserve single letters for common options.
- Standard names: `--force`, `--dry-run` (`-n`), `--quiet`, `--json`, `--output`, `--version`, `--no-input`; the full table is in the reference, section "Arguments and Flags".
- The default behavior is right for the common case; good UX is never hidden behind a flag.
- Flags, arguments and subcommands are order-independent where possible.
- Never accept a secret through a flag (it leaks to `ps` and shell history): use a file option, stdin or a credential store.
- Never read a secret from an environment variable either.

## Interactivity

- Prompt only when stdin is a TTY; otherwise fail and name the flag to pass.
- `--no-input` disables every prompt, and a prompt is never the only way to supply a value.
- Confirm dangerous actions in proportion: mild optional, moderate prompt plus dry-run, severe type the resource name.
- `-` means stdin or stdout for file arguments.

## Subcommands

- Same flag names and output formatting across subcommands, one noun-verb or verb-noun order throughout.
- No ambiguous pair of names (`update` and `upgrade`).

## Robustness

- Validate input early and fail before any side effect.
- Print something within 100 ms; before a network request, say what is about to happen.
- Show progress for long operations; set network timeouts.
- Make operations recoverable: re-running after a failure resumes rather than restarts.
- On Ctrl-C exit fast and say so; a second Ctrl-C skips cleanup.

## Configuration and environment

- Precedence, highest first: flags, environment variables, project config, user config, system config.
- Follow the XDG Base Directory Specification; ask before modifying a config file the tool does not own.
- Honor `NO_COLOR`, `FORCE_COLOR`, `DEBUG`, `VISUAL` then `EDITOR`, `PAGER`, `TMPDIR`, `HOME`, `LINES`, `COLUMNS`, the proxy variables.
- Own variables: uppercase, digits and underscores, single-line values.

## Naming, distribution, analytics

- A simple, memorable, lowercase name, dashes if needed, easy to type.
- Easy to uninstall, documented next to the install instructions.
- Never phone home without consent; prefer opt-in.

## Future-proofing

- Keep changes additive; warn before a breaking change and say how to adapt.
- No catch-all subcommand, no implicit abbreviation of subcommands.
- Encourage `--plain` and `--json` in scripts so the human-readable output can evolve.

## Agent consumers

Agents read CLI output too, and the same information serves them.

- Exploration goes narrow to deep: top-level help, then subcommand help, then one command; consider a machine-readable help (`--help-json`).
- With `--json`, an error carries `type`, `message`, `recoverable` and `suggestions`.
- `--json` is as informative as the human output, never a stripped subset.

## Bash scripts of this machine

Scripts of `bin-*/.local/bin/` have no extension and no argument-parsing library, so the parsing is a `case` loop over `"$@"` and the help a `usage()` heredoc.
`bin-system/.local/bin/sys-cleanup` is the working instance of this shape; read it before writing a new one.

```bash
#!/usr/bin/env bash
set -Eeuo pipefail

DRY_RUN=0
COLOR_MODE=auto
ARGS=()

usage() {
  local head="${C_BOLD}${C_OK}" name="${C_BOLD}${C_HINT}" ph="$C_HINT" rs="$C_RESET"
  cat <<EOF
name: one-line purpose

${head}Usage:${rs}
  ${name}name${rs} ${ph}[options] [arg...]${rs}

${head}Options:${rs}
  ${name}--dry-run${rs}                  print what would change, change nothing
  ${name}--color${rs}${ph}=always|auto|never${rs}  colorize the output (default: auto)
  ${name}-h${rs}, ${name}--help${rs}                 show this help

${head}Example:${rs}
  name --dry-run foo
EOF
}

main() {
  local want_help=0 arg_error=''
  while [[ $# -gt 0 ]]; do
    case "$1" in
    -h | --help)
      want_help=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --color=always | --color=auto | --color=never)
      COLOR_MODE="${1#--color=}"
      shift
      ;;
    --color=*)
      : "${arg_error:=$(printf 'name: invalid --color value: %s (expected always, auto or never)' "${1#--color=}")}"
      shift
      ;;
    --)
      shift
      ARGS+=("$@")
      break
      ;;
    -*)
      : "${arg_error:=$(printf 'name: unknown option: %s' "$1")}"
      shift
      ;;
    *)
      ARGS+=("$1")
      shift
      ;;
    esac
  done

  # the color block of sys-cleanup main(), copied verbatim, goes here

  if ((want_help)); then
    usage
    return 0
  fi
  if [[ -n $arg_error ]]; then
    printf '%s\n' "$arg_error" >&2
    return 2
  fi
}

main "$@"
```

- Help goes to stdout and exits 0; a usage error goes to stderr, prefixed with the script name, and exits 2 so that it stays distinct from a runtime failure (1).
- The loop only records `-h`, the first argument error and the other flags, and `usage()` runs after the color block: that is how `-h` wins over every other argument wherever it sits and still prints in color, with `--color=always` before or after it. A script that cannot defer scans `"$@"` for `-h` before the loop.
- The color block is the one of `bin-system/.local/bin/sys-cleanup`, from the `# shellcheck disable=SC2034` line above `C_BOLD=''` through the `fi` that ends the `NO_COLOR` chain: copy it verbatim, never edit it in one script, because the parity test `_meta/tests/color-block.bats` compares every holder with it: add the new script to its `HOLDERS` list. A script with no option loop takes no `--color` flag, keeps `COLOR_MODE=auto` and relies on `NO_COLOR` and `FORCE_COLOR`.- Validate the parsed values (an unknown module name, a missing file) right after the loop, before the first side effect, with the same stderr and exit 2 form.
- Case branches sit at the `case` indentation, which is what `shfmt -i 2` writes (see `rules/shell.md`).
- `usage()` lists the modules or subcommands from the same array the dispatcher uses, as `sys-cleanup` does with `ALL_MODULES`, so the help cannot drift from the code.
- A script that runs under `/bin/sh` (dash on this machine) has no `[[ ]]` and no arrays: the POSIX section of the reference applies.

## Changes from upstream

- Renamed `cli`, to read as the tool it guides rather than a design exercise; the description is reworded as trigger language for this setup and `license: CC-BY-SA-4.0` is declared, the licence of the clig.dev text.
- `references/cli-guidelines.md` bundled as `resources/cli-guidelines.md`: soft wraps removed (one sentence per line), em dashes replaced by a colon, parentheses or a light rewording, the header repointed at this file's provenance; the substance is otherwise upstream's.
- The "Beyond clig" prose of upstream's `SKILL.md` folded into the sections above (color order, agent consumers, `VISUAL` before `EDITOR`); the POSIX sh portability paragraph stays in the reference only, the scripts here being bash.
- The upstream `CHANGELOG.md` is not carried: it lists additions to clig.dev that this file already marks as such, and this fork keeps its own record here.
- Rewritten more tersely: each rule is one line, the rationale being in the reference.
- Added: "Bash scripts of this machine", a `case` loop and `usage()` heredoc template taken from `sys-cleanup`, with the exit-code, stream and validation conventions of this repository's scripts.
- Added: the palette, the seven color roles and the colored help text of the "Color" section, and the deferred `-h` with the verbatim color block in the bash template, after the pilot of `DESIGN-CLI-COLOR.md` (2026-12-23).
- Not added: the `sys-update` module protocol (two scripts apply it, too few to fix as a convention), and Python and R sections (`r-lib:r-cli-app` already covers Rapp).
