# opencode harness on ju-TP against Qwen3.5 9B on ju-TP2

*2026-09-21T15:11:45Z by Showboat 0.6.1*
<!-- showboat-id: 0d0d568d-ec9e-4b4b-bb0d-964238ec741c -->

How to rebuild, from this repository, the local coding agent set up on 2026-09-21: opencode runs on `ju-TP`, inference runs on `ju-TP2`'s GPU through an SSH forward, and opencode reads the Claude Code profile (`~/.claude`) through a harness.
The title and that topology are the 2026-09-21 state: since 2026-11-04 the harness serves the `cpd000001` setup instead (`_meta/notes/agents/opencode-cpd-setup.md`), and the user suspended the `ju-TP2` route on 2026-11-05 until further notice, so everything below holds except which endpoint the configuration names. The why, the measurements and the rejected ways live in two design notes, `.agents/design/DESIGN-GPU-REMOTE.md` and `.agents/design/DESIGN-OPENCODE-HARNESS.md`. `.agents/design/DESIGN-GPU-REMOTE.md` is gitignored, so it exists only on the machines Syncthing reaches, and a fresh clone does not carry it.

What the setup is made of, all tracked:

- `bin-tools/.local/bin/llama-session`: brings up one inference session, starting `llama-server` on `ju-TP2` if none runs, forwarding its port to `127.0.0.1:8080`, tearing both down on exit. Defaults to `unsloth/Qwen3.5-9B-GGUF`, file `Qwen3.5-9B-UD-Q5_K_XL.gguf`, context 98304, and downloads the model with `hf` when absent.
- `bin-update/.local/bin/llama-update`: installs the llama.cpp CUDA build on `ju-TP2`.
- `opencode/.config/opencode/opencode.json`: the `ju-tp2` provider and the 9B with its `limit`, joined on 2026-11-04 by the `cpd` provider and its 27B, which `model` has named since, `instructions` loading each project's `.claude/CLAUDE.md` and `.claude/memory/MEMORY.md` (found by walking up to the git root), `skills.paths` pointing at `~/.claude/skills` and, since 2026-11-08, at the `audit` and `workflow` directories of the `hebstr/skills` clone, which is what serves those seven skills on `cpd`; the link farm `~/.local/share/opencode-claude-skills` left the list that same day, so the third-party plugin skills of the Claude Code cache are no longer exposed here, `watcher.ignore` keeping the file watcher off render and virtualenv trees (added 2026-11-05), and `permissions`, an ordered array of `{action, resource, effect}` since the native conversion of 2026-11-11 (`shell` on ask outside a read-and-gate allowlist, the git write verbs denied except `add`, `commit`, `rm` and `mv`, which ask, `edit` denying the two Claude Code profile roots since 2026-11-11, `external_directory` open on `~/.claude`, on `/tmp` and on the skills clone path, `skill` denying the MCP-bound and claude.ai skills and gating the user-invoked ones).
- `opencode/.config/opencode/AGENTS.md`: the behavioral rules of `CLAUDE.md` that any agent can apply, including reading a project's `.claude/PLAN.md` at session start, and pointers into `~/.claude/rules/`. Its presence stops opencode from loading `~/.claude/CLAUDE.md` whole.
- `opencode/.config/opencode/plugins/claude-hooks.ts`: refuses any `edit` or `write` resolving under `~/.claude` or `~/dotfiles/claude/.claude`, runs the Claude Code hooks `prose-lint-pretool.sh`, `unslop-comments-pretool.sh` and `format-on-edit.sh` around the others (refusing an `edit` of an existing `.md`, `.qmd` or `.Rmd` whose `oldString` is not verbatim, which the pre-hook could not replay), and strips the global profile from the system prompt when opencode runs inside `~/dotfiles/claude`, where the `instructions` walk finds the profile's stow source.
Ported to the V2 plugin API on 2026-11-11 (`ctx.tool.hook`, `ctx.session.hook`, a default export, the `path` argument), which also narrowed that strip: V2 no longer climbs to `~` from a directory outside a git repository, which V1 did.
The refusal is no longer the plugin's alone either, the `edit` deny entries of `opencode.json` taking the two profile roots since the same day, which is the layer that also covers the `patch` tool.
Decisions and measurements in `.agents/design/DESIGN-OPENCODE-HARNESS.md` § "The harness migrates to opencode V2, decided 2026-11-11" and the sections that follow it.
- `bin-tools/.local/bin/opencode-skills-sync`: links every skill of the enabled Claude Code plugins into `~/.local/share/opencode-claude-skills/`; `claude-plugins-update` reruns it, so `sys-update claude-plugins` keeps it current for the updates it makes itself.

## GPU host, `ju-TP2`

Two traces cover it and are not repeated here: `_meta/notes/llm/llama-cuda-install-ju-tp2.md` (the CUDA build, and the proof that the GPU is used) and `_meta/notes/llm/llama-update-deploy-ju-tp2.md` (`llama-update`, then the `stow` of `bin` there, a package since split: `_meta/notes/system/bin-packages-setup.md`). The `hf` CLI comes from `uv tool install huggingface-hub`, a manual step on a fresh machine (`dotfiles-bootstrap.md`, "Per-package caveats"). No model needs fetching by hand: `llama-session` downloads its default on first start, about 6.3 GiB.

## Agent host, `ju-TP`

Recorded after the fact on 2026-09-21: opencode was installed earlier that day, `bin` (since split) and `opencode` stowed and the link farm first built later the same day, none of it traced when run. These steps change state, so they sit in tilde fences with the state they left, and `verify` never replays them.

Install opencode. Until 2026-11-11 this was `npm install -g opencode-ai` under the user npm prefix (`dotfiles-bootstrap.md`, "Bootstrap", sets it), which `sys-update npm` then kept current, and the step recorded `opencode-ai@1.18.31`.
V2 ships as a binary from its own installer instead, so the package was removed with `npm uninstall -g opencode-ai` that day and `~/.npm-global/lib` is now empty:

~~~bash
curl -fsSL https://opencode.ai/v2/install | bash -s -- --no-modify-path
~~~

~~~text
opencode v2.2.7
~~~

The installer puts the binary in `$HOME/.opencode/bin` and, without `--no-modify-path`, edits a shell rc file to add that directory to the `PATH`.
The flag is deliberate here: the rc files are stow symlinks into this repository, so the `PATH` entry is a reviewed change to `bash/.profile` instead, placed before the `$HOME/.local/bin` block so that `~/.opencode/bin` lands ahead of `~/.npm-global/bin`.
No update module covers opencode since the package left npm; `opencode upgrade` is the binary's own route and wiring it into `sys-update` is still open.

Link the scripts and the configuration. All three packages are part of the `stow` line of `dotfiles-bootstrap.md`; on a machine already stowed, only the files added since need linking:

~~~bash
cd ~/dotfiles && stow --no-folding bin-tools bin-update opencode
~~~

~~~text
opencode.json -> ../../dotfiles/opencode/.config/opencode/opencode.json
AGENTS.md -> ../../dotfiles/opencode/.config/opencode/AGENTS.md
plugins/claude-hooks.ts -> ../../../dotfiles/opencode/.config/opencode/plugins/claude-hooks.ts
~/.local/bin/opencode-skills-sync -> ../../dotfiles/bin-tools/.local/bin/opencode-skills-sync
~~~

Build the plugin-skill link farm once. `claude-plugins-update` reruns it after the updates it makes, but on a fresh machine the farm does not exist until this first run, and opencode sees none of its skills while `skills.paths` does not name it, as since 2026-11-08. A plugin changed outside `claude-plugins-update` (Claude Code's auto-update, `/plugin enable`, `disable` or `update`) leaves the farm stale until the next `sys-update` or a manual run, a gap tracked in `.agents/plan/PLAN-DEFERRED.md`:

~~~bash
opencode-skills-sync
~~~

~~~text
Linked 73 plugin skill(s) into /home/julien/.local/share/opencode-claude-skills
~~~

opencode creates `~/.config/opencode/package.json`, its `node_modules` and a `.gitignore` itself on first start, to load plugins: nothing to do there.

## A session

Needs the remote host up, so not replayed:

~~~bash
llama-session          # terminal 1: holds the session, Ctrl-C tears it down
opencode               # terminal 2, from the project directory
~~~

A command outside the `shell` allowlist asks for approval in the TUI, as does one carrying a redirection, a single trailing `2>/dev/null` on `ls`, `rg`, `cat` or `grep` and `2>&1` on `ls` or `rg` excepted; under `opencode run` such a request is rejected. The live checks of 2026-09-21 on the 9B (budget, skill filtering, plugin, permissions) are recorded in `.agents/design/DESIGN-GPU-REMOTE.md` step 10 and `.agents/design/DESIGN-OPENCODE-HARNESS.md`.

## Checks

These read only what characterises the setup, never versions, counts of plugin skills or timestamps, so they keep passing until the setup itself breaks.

```bash
for f in opencode.json AGENTS.md plugins/claude-hooks.ts; do readlink -e ~/.config/opencode/$f; done; readlink -e ~/.local/bin/opencode-skills-sync ~/.local/bin/llama-session
```

```output
/home/julien/dotfiles/opencode/.config/opencode/opencode.json
/home/julien/dotfiles/opencode/.config/opencode/AGENTS.md
/home/julien/dotfiles/opencode/.config/opencode/plugins/claude-hooks.ts
/home/julien/dotfiles/bin-tools/.local/bin/opencode-skills-sync
/home/julien/dotfiles/bin-tools/.local/bin/llama-session
```

```bash
opencode-skills-sync >/dev/null && test -d ~/.local/share/opencode-claude-skills/r-lib/cli && echo "link farm built"
```

```output
link farm built
```

```bash
f=$(mktemp); (cd /tmp && opencode debug skill >"$f" 2>/dev/null); jq -r "[.[] | select(.name == \"cli\" or .name == \"design\" or .name == \"ooo\") | .name] | sort | join(\" \")" "$f"; rm -f "$f"
```

```output
design
```

`opencode debug skill` is gone from V2 2.2.7, whose `debug` subcommands are `agents`, `config`, `heap-dump` and `paths`, so this check no longer runs and the output above is the V1 reading this note recorded.
The V2 route, used on 2026-12-07 and not replayed here, is `opencode service start`, then `opencode api get /api/skill` polled until discovery completes (its first answers are empty), then `opencode service stop`.

```bash
(cd /tmp && opencode debug agents --standalone 2>/dev/null) | jq -c '[.. | objects | select(.action == "shell")] as $s | [$s[0].resource, $s[0].effect, $s[-1].resource, $s[-1].effect]'
```

```output
["*","ask","*git mv*","ask"]
```

```bash
jq -c '{model, instructions, permissions: ([.permissions[].action] | unique), skills}' opencode/.config/opencode/opencode.json
```

```output
{"model":"cpd/qwen3.8-27b","instructions":[".claude/CLAUDE.md",".claude/memory/MEMORY.md"],"permissions":["edit","external_directory","shell","skill"],"skills":{"paths":["~/.claude/skills","~/.local/share/opencode/skills/audit","~/.local/share/opencode/skills/workflow"]}}
```

`model` names `cpd`, not `ju-TP2`, since 2026-11-04 (`71ff1ec`, `d7b04c8`): the setup built on `cpd` is the one that runs, and the user stated on 2026-11-05 that opencode will not be used against `ju-TP2` until further notice.
So everything this trace describes still holds except the inference endpoint it points at, and `llama-session`, which forwards port 8080 while the active provider names 8090, is not part of a session until that changes.
The `ju-tp2` provider stays declared and unused with its own 98304 limit, so the day it comes back only `model` changes; rationale in `.agents/design/DESIGN-CPD.md`, "The user's harness comes from a clone of the public dotfiles".

```bash
bats _meta/tests/bin-tools/opencode-skills-sync.bats _meta/tests/opencode/claude-hooks-plugin.bats _meta/tests/bin-tools/llama-session.bats _meta/tests/bin-update/claude-plugins-update.bats >/dev/null && echo "suites pass"
```

```output
suites pass
```

What each check proves, in order: the configuration and scripts resolve into this repository; the link farm builds and holds a known plugin skill, `opencode-skills-sync` still maintaining it although `skills.paths` stopped naming it on 2026-11-08; opencode discovers `design` from `~/.claude/skills` (named `cadrer` until 2026-09-24) and nothing else of the three probed, `cli` and `ooo` having gone with the farm entry, which is what the selection records rather than a defect; the `shell` rules open and close on `ask`; the configuration names the active model and keeps the other provider declared, loads each project's `.claude/` files, carries `edit` entries that deny the two profile roots (live under V2, inert under V1, see `.agents/design/DESIGN-OPENCODE-HARNESS.md` § "V2 enforces an `edit` deny on an absolute path, so the profile guard moves into the configuration, 2026-11-11") and points `skills.paths` at `~/.claude/skills` and at the two group directories of the skills clone, the farm having left the list; the four bats suites behind the setup pass, the plugin's covering the profile guard, the hooks and the removal of the global profile outside git.
