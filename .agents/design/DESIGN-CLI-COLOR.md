# DESIGN-CLI-COLOR.md

Design note for color in the bash scripts of `~/.local/bin`, approved by the user on 2026-12-23 after `/design`, as one approach and four separate decisions.
The pilot is implemented in `bin-system/.local/bin/sys-cleanup`, `sys-update` carries the same block, the parity test `_meta/tests/color-block.bats` compares the two, and the `cli` skill carries the palette, the help roles and the rule of "Scope: two holders, no rollout"; nothing is owed.
Why a note: anyone who missed the conversation would propose a sourced library again, would roll the block out to every script, and would read the block of `todo-sync` as the convention rather than as the drift it is.

## The color block stays inline in each script, guarded by a parity test

Every script that colors carries the same canonical block, the one of the pilot `sys-cleanup`, and a bats test asserts that all holders carry it unchanged.
Precedent: `bin-update/.local/bin/sys-update` as it stood before the pilot, where `record()` pads the module name before the color code, so that escape sequences never skew a `printf` width; it now carries the canonical block like any holder.

Why not a sourced file: no shell script under `bin-*/.local/bin` sources anything (the `source` lines of shell files sit in `bash/`, `bash-cpd/` and two bats suites), the scripts are autonomous and the `*-update` modules are separate programs run by `sys-update`.
A sourced library would be the first of its kind, adds a bootstrap of about three lines per script and a new stow package, and makes a missing file fatal at startup, `sys-update` included, the tool that updates the rest.
Measured in the scratchpad on 2026-12-23: `readlink -f "${BASH_SOURCE[0]}"` resolves through the symlink in `~/.local/bin`, but fails with `readlink: command not found` when `PATH` lacks it.
`sys-cleanup.bats` already links `readlink` into its stub `PATH`, so the pilot's suite would cope; a suite whose stub list omits it would need the word added, a minor cost that does not decide the choice.

## State found on 2026-12-23: three blocks, three behaviors

- `sys-update`: tests stdout and `NO_COLOR`; green, red, bold, and a 256-color grey (245).
- `todo-sync`: tests stdout and `NO_COLOR`; grey 245, cyan, and a truecolor yellow (`255;255;0`) inside an awk block.
- `claude-plugins-install`: no terminal test, no `NO_COLOR` test, bold blue and bold yellow written unconditionally, `warn` included on stderr; its two `printf` calls lost their color on 2026-12-23, see "Scope: two holders, no rollout".

The first scan of the session missed all three because `rg` skips the hidden `.local` directories: scan these paths with `--hidden`.

## The palette is the 16 ANSI colors, seven roles

Roles: bold, ok (green), fail (red), warn (yellow), hint (cyan), secondary (bright black, SGR 90), reset.
Measured on 2026-12-23 with `--color always`: uv 0.14.0 and ruff 0.17.8 emit only SGR 1, 31, 32, 36, 39 and 0 (ruff adds OSC 8 hyperlinks), never 256-color or truecolor, so the terminal theme decides the shades.
That is also why the 245 grey and the truecolor yellow go: `positron/.config/Positron/User/profiles/-eb36ac2/settings.json` redefines the 16 `terminal.ansi*` colors, and bright black is `#888888` there, close to the 245 it replaces.
The yellow of astral's warnings was not captured: it comes from the local precedents (`claude-plugins-install`, `todo-sync`).

## The evaluation order is the one of the `cli` skill, and the flag travels through the environment

1. `NO_COLOR` set and non-empty: off.
2. `--color`: `always` on, `never` off, `auto` falls through.
3. `TERM=dumb`: off.
4. Stdout is a terminal: on.
5. `FORCE_COLOR` set and non-empty: on, final override.

A script that receives `--color=always` or `--color=never` exports `FORCE_COLOR` or `NO_COLOR`, so that the `*-update` modules run by `sys-update` follow without a flag of their own.
Measured on 2026-12-23: an exported `FORCE_COLOR` reaches a child process.
Measured on uv 0.14.0: `NO_COLOR=1` with `FORCE_COLOR=1` gives no color, and `FORCE_COLOR=1` or `CLICOLOR_FORCE=1` alone colors a pipe, which matches this order.
`FORCE_COLOR` is an input the scripts honor, never something to export in `bash/.bashrc`: the output of `bin-gate`, prek and Claude's Bash tool goes through pipes and must stay free of escape sequences.

## Only stdout is colored in the first version

The usage errors on stderr (`unknown option`, `unknown module`) stay plain, as in the three precedents that test stdout only.
Coloring stderr needs a second terminal test and a second set of variables, so the block doubles: decide it before a third script takes the block, if warnings on stderr should be colored.

## The help text is colored too, like uv and ruff

Decided with the user on 2026-12-23, after the pilot shipped with a plain `--help`: `usage()` is colored by the same block, so the evaluation order applies to it, `sys-cleanup --color=always --help` included.
Model, measured on 2026-12-23 with `CLICOLOR_FORCE=1` (uv 0.14.0; ruff 0.17.8 shares the clap styles): headings (`Usage:`, `Commands:`) are `ESC[1m ESC[32m` bold green, command names and the program name in the usage line are bold cyan, placeholders (`[OPTIONS]`, `<COMMAND>`) are plain cyan, descriptions and padding stay uncolored.
uv and ruff ignore `--color always` on `--help` (measured the same day): the pilot follows the `cli` skill's order instead.
The pilot shipped in `ce33cfd` with the block after the option loop and `--help` returning inside it; the help is now deferred past the block.
The option loop only records `--help`, `--list` and the first argument error, and after the block the order is: help, then the error (exit 2 on stderr, plain), then `--list`.
So `--help` wins over an unknown option, an invalid `--color` value, `--list` and an unknown module, wherever they sit, as the `cli` skill requires; a valid `--color` placed before or after it still colors the help.
One side effect: `--list --nope` now exits 2, where `--list` used to return before the option was read.
The program name on the usage line is bold cyan as in uv.
Choices measured against uv 0.14.0: the comma of `-h, --help` stays plain (uv colors `-h` and `--help` separately); `--color` is bold cyan and its value `=always|auto|never` plain cyan, as uv colors `--color` bold and `<COLOR_CHOICE>` plain.

## Scope: two holders, no rollout

Decided with the user on 2026-12-23, after the pilot and the migration of `sys-update`: color stays in `sys-cleanup` and `sys-update`, the two scripts whose output is a long multi-line report a person reads on a terminal, and the planned rollout to the other scripts that print to a person is dropped.
Measured on 2026-12-23 (`git show --numstat` on `ce33cfd`, `1f195a8` and `8a158f0`): the block is 19 lines; the pilot grew by 34 net lines with the block and the `--color` arms (`ce33cfd`) and by 18 more with the colored `usage()` and the deferred `--help` (`1f195a8`), 52 in all; `sys-update`, which already had a block of its own, grew by 35 net lines in `8a158f0`, and its suite gained 15 cases.
Estimated the same day: 35 to 50 lines per script, 315 to 450 for the nine others, for tools run rarely with short output.
The canonical block is the one of `sys-cleanup`, from the `# shellcheck disable=SC2034` line above `C_BOLD=''` through the `fi` that closes the `NO_COLOR` chain: the parity test extracts it from that script and compares every holder listed in `HOLDERS` to it.
A fragment file, as a skill resource, was rejected: it needs its own `shellcheck` directive, differs in indentation from the block inside `main()`, and a copy in the skill would be a second exemplar to keep in step.
A holder sets `COLOR_MODE=auto` among its globals and takes `--color=always|auto|never`.
A bare `--color` (including `--color always`, the form uv and ruff take) records an `arg_error` naming the missing value rather than reading as an unknown option; the arm sits outside the block, so the parity test does not cover it (`cli-reviewer` pass on `sys-cleanup`, 2026-12-23).
The `cli` skill makes color the exception: its bash template is plain, and a script that prints a long report adds the block, the `--color` arms and a colored `usage()` by copying `sys-cleanup`.
`todo-sync` keeps its own coloring, consistent with itself (terminal and `NO_COLOR`, an awk block with its own constants) and ignorant of `FORCE_COLOR` and `--color`: an accepted divergence.
`claude-plugins-install` lost its color: it was the only script writing escape sequences without a terminal test, into pipes and on stderr, and ignoring `NO_COLOR`.
The `*-update` modules have no color of their own and follow `sys-update` through the exported `FORCE_COLOR` or `NO_COLOR`.

## Rejected approaches

- A sourced library in a dedicated stow package: no precedent, a fatal missing file at startup, a bootstrap in every script (see the first section).
- Rolling the block out to the other scripts that print to a person (`sys-orphans`, `snap-orphans`, `win-cleanup`, `win-config`, `gnome-config`, `llama-session`, `transcribe`, `word-render`, and `todo-sync`): the cost above for a gain of readability on short output, dropped by the user on 2026-12-23.
- Leaving `sys-update`'s own block as it was: it tested stdout only and used a 256-color grey; it took the canonical block.
- Generating the block into each script from a template: a build step for about a dozen lines, the kind of mechanism `PLAN-OVERKILL.md` exists to prune.

## Open points

- The parity test lists its holders in `HOLDERS`: a third script that takes the block adds itself there. No test fails on a block outside the list, since `todo-sync`'s own definitions would fail it for good.
- The seven variables of the pilot are `C_BOLD`, `C_OK`, `C_FAIL`, `C_WARN`, `C_HINT`, `C_DIM`, `C_RESET`; the block sits in `main()` after the option loop, under `# shellcheck disable=SC2034` (the pilot now uses bold, ok, hint, dim and reset, `usage()` included), and every holder inherits that directive.
- Bright black in GNOME Terminal: not checked visually, the GNOME dconf was not read.
- `--no-color` is not accepted as an alias of `--color=never` (decided with the user on 2026-12-23, pilot suite pins it): the `cli` skill's "accepted as an alias" stays optional.
- The weakest assumption: the holders stay few and the block stays short. If a script beyond the two needs color, it joins `HOLDERS`; at about five holders, or if the block grows, migrate to a sourced file, which the list of `HOLDERS` makes mechanical.
