# Dotfiles layout and bootstrap

Personal stow-managed configuration.
This note holds the repository layout, the stow package conventions and the rationale each package carries, so a fresh machine can be rebuilt from the clone alone.
The ordered fresh-install sequence, with the steps this note leaves out (moving the stock `~/.bashrc`, `~/.profile` and `~/.bash_logout` aside, installing Node before any `npm`, apt packages, Syncthing, the toolchain), is `_meta/notes/system/wsl-init-tuto.md`, written for WSL but machine-agnostic in everything but its package selection.
The repository has no root `README.md`, decided on 2026-09-30 (`4ef11de`): a personal configuration repository has no reader to land on it, and its reproducibility half moved here.
No thin README was kept either, and the public landing page showing none is accepted.

## Structure

```
agents/ air/ bash/ bash-cpd/ bin-gate/ bin-system/ bin-tools/ bin-update/ claude/ css/ firefox/ gh/ git/ handy/ obsidian/ opencode/ panache/ positron/ positron-cpd/ prek/ R/ Rstudio/ ruff/ ssh/ streamlink-twitch-gui/ syncthing/ zotero/   # config stow packages
prek.toml                  # pre-commit hooks
_meta/
├── backup/              # backup script + systemd timer/service + excludes
├── cpd/                 # read-only recon probe and trial helpers for the cpd000001 GPU host, with their logs
├── etc/                 # root-side files (sshd and sysctl drop-ins of ju-TP, CAKE shaper unit) mirroring their `/etc` path, installed by hand with `sudo install`, never stowed
├── hooks/               # `launch`, the entry the remote prek hook repo runs
├── notes/               # internal docs
├── profiles/            # exportable app profiles + reusable config templates
└── tests/               # bats suites, one subfolder per tested package, run with `bats -r`
    ├── bin-gate/        # the `bin-gate` scripts, plus `hook-launch` for `_meta/hooks/launch`
    ├── bin-system/
    ├── bin-tools/
    ├── bin-update/
    ├── claude/          # hooks, skill scripts, statusline
    ├── git/             # clean filters and diff driver
    └── opencode/        # the plugin
```

Packages follow stow conventions: each top-level dir maps its tree relative to `~` (`bash/.bashrc` → `~/.bashrc`, `bin-tools/.local/bin/` → `~/.local/bin/`).
The four `bin-*` packages share that target, split by theme (`bin-packages-setup.md`).

## Bootstrap

```sh
sudo apt install -y stow
git clone https://github.com/hebstr/dotfiles.git ~/dotfiles
cd ~/dotfiles
stow -R --no-folding --ignore='\.ruff_cache' -t ~ air bash bin-gate bin-system bin-tools bin-update firefox gh git handy obsidian opencode panache positron prek R Rstudio ruff ssh streamlink-twitch-gui syncthing zotero
mkdir -p ~/.claude/skills
stow -R --ignore='\.ruff_cache' -t ~ claude
stow -R -t ~ agents css
npm config set prefix "$HOME/.npm-global"
npm --prefix css/.local/share/css-gate ci
```

That line is the main machine's package set.
On a machine where Positron, Firefox, Obsidian, RStudio, Zotero, Handy or the Twitch GUI (`streamlink-twitch-gui`) is absent or lives on the Windows side, drop the matching package: the tutorial's section 5 table gives the per-package decision.
`bash-cpd` is stowed only on the CHU workstation `cpd000001`, after `bash`: it carries the shell files as they stand on that machine, and because two packages cannot claim one target, `bash` is unstowed there first.
Never `--adopt`, which copies the local file into the package over the synced version.

`--no-folding` is the default here, deliberately.
Stow folds an arborescence whose target directory does not exist into a single symlink to the repo, so on a fresh machine everything a program later writes there lands in `~/dotfiles` and in Syncthing: Claude Code sessions and `.credentials.json` under `~/.claude`, the `gh` token, editor state under `~/.config/Positron`, the whole notes vault through `~/notes`, SSH keys generated in `~/.ssh`, the Firefox profile (`places.sqlite`, `cookies.sqlite`, the cache) through `~/.mozilla`.
`--no-folding` creates real directories and links the leaf files only.
Three packages stay folded: `claude`, for the reason given with the skills below, `agents`, because `~/.agents` must remain a single link for the skills installer to write into the repo, and `css`, whose `~/.local/bin` links resolve through `~/.local/share/css-gate/node_modules`: folded, that directory follows whatever `npm ci` and `sys-update css-toolchain` install in the repo, where `--no-folding` would link each file one by one and miss those an update adds.
On a machine that does not sync every Syncthing folder, add `--ignore='<folder>'` for each missing one, or stow creates empty directories just to hold their `.stignore`.

## Agent skills

Agent skills are split across two packages on purpose.
`agents/.agents/skills/` holds what the `skills` CLI installs from upstream and what its `.skill-lock.json` tracks, and nothing there is hand-edited: an update replaces a skill directory whole.
`claude/.claude/skills/` holds the skills written here, and Claude Code reads only that one, through a symlink per skill.
Stow such a skill with plain `stow claude`, never `--no-folding`, which would link each file and leave a symlinked `SKILL.md` instead of the symlinked skill directory Claude Code supports.
The whole `claude` package is therefore stowed plain, once `~/.claude/skills` exists as a real directory: `~/.claude` stays real, so the sessions and `.credentials.json` Claude Code writes there never reach the repo, `~/.claude/skills` stays real, so a skill installed from elsewhere is never written into the repo, and `hooks`, `memory` and `rules` fold into one link each, which is the intended layout.
With `--no-folding`, a restow unlinks every skill directory and relinks its files one by one.

## Per-package caveats

`firefox` carries a single `user.js` under a randomly generated profile directory (`z24d9fn6.default-release`).
That profile name is specific to one machine: elsewhere, rename the directory inside the package to match the local profile, otherwise the link lands where Firefox never reads and the setting vanishes with no error.
The link is safe because Firefox reads `user.js` and never writes it; `_meta/notes/network/dns-dnsforge-firefox.md` holds the measurement and the `user.js` traps.
`bash-cpd` is machine-specific by name: stowing it anywhere but `cpd000001` links files where nothing reads them, and on `cpd000001` it must be stowed after unstowing `bash`, since both packages claim the same targets.
`positron-cpd` is machine-specific by name: on `cpd000001` Positron runs as a remote server, so its settings live in `.positron-server/data/Machine/settings.json`, which the package links; stowing it anywhere else lands where nothing reads.
The shared `positron` package still carries `ju-TP`'s profile settings under `.config/Positron/User/profiles/-eb36ac2/`; on `cpd000001` that directory holds a Syncthing mirror of the same file, which Positron never reads there.
`zotero` follows the same shape and carries the same caveat, with a single `user.js` under `.zotero/zotero/pucr7b5d.default/`.
It holds the settings chosen by hand and nothing Zotero records as state, and it leaves out the sync user name.
Zotero rewrites `prefs.js` by replacement, which would break a link to it, and applies `user.js` over it at every start: a setting changed in Zotero's own interface reverts on restart unless `user.js` changes with it.

`handy` carries a single `settings_store.json` under `.local/share/com.pais.handy/`, and inverts the `firefox` and `zotero` caveat: Handy owns the file and rewrites it at every change made in its interface, so the repository records what the interface holds rather than the reverse.
The link survives because `tauri-plugin-store` 2.4.2 saves with `fs::write` on the store path, truncating in place instead of replacing the file, and because the loader merges a partial store over the defaults, so a trimmed copy cannot fail the load.
Editing the versioned copy therefore requires Handy closed, its in-memory cache otherwise overwrites the edit at the next save.
Portable mode is no alternative: it keys on a `portable` marker beside the executable, which here means writing into `/usr/bin`.
Its siblings under `com.pais.handy/` (`models/`, `recordings/`, `logs/`, `history.db`, `localstorage/`) are app state and stay out of the package, which `--no-folding` guarantees.
The dictation settings it holds, and why each one, are in the memory `project_transcription_local_cpu`, with the reasoning behind the model, the language and the two shortcuts in `.agents/design/DESIGN-TRANSCRIPTION.md`.

`ssh` holds `.ssh/config` only, never a key, and that file stays `644`: `ssh` rejects a config others can write, and tolerates a group-writable one only because Ubuntu's build accepts a private user group.
Setting up the servers and keys behind its LAN aliases, on both machines, is section 12 of `_meta/notes/system/wsl-init-tuto.md`, with the recovery table under its "Pièges".
Its two GitHub aliases are not covered there: `alisp59` and `hebstr` read `~/.ssh/alisp59` and `~/.ssh/hebstr`, which live outside the dotfiles by design, so a reinstall or a lost key recreates one with `ssh-keygen -t ed25519 -f ~/.ssh/<alias>`, registers it with `gh ssh-key add ~/.ssh/<alias>.pub` under the matching account, and checks it with `ssh -T <alias>`.
Each alias is registered on the GitHub account of the same name, which is what `ssh -T` answers (`Hi alisp59!`, `Hi hebstr!`, checked 2026-10-12); without the key, both fail with `Permission denied (publickey)`.

The `npm ci` step is required: the `css` package ships pinned `package.json` + `package-lock.json` but its `node_modules/` is gitignored, so `~/.local/bin/{stylelint,prettier}` dangle until it runs, and `symlinks-check` fails.
Thereafter `sys-update css-toolchain` keeps that toolchain current.

The npm prefix step is required too: without it the global prefix is `/usr`, whose `npm` and `corepack` belong to the NodeSource `nodejs` deb, and `sys-update npm` fails with `EACCES` as soon as npm publishes a release newer than the deb's.
With `~/.npm-global`, `npm update -g` only sees packages installed there, and apt keeps `npm` itself current.
`npm config set` writes a machine-local `~/.npmrc`, deliberately not a stow package since `npm login` stores tokens in that file; `bash/.profile` puts `~/.npm-global/bin` on the `PATH`.

The uv tools have no equivalent step, and the bootstrap above does not install them: `sys-update uv-tools` upgrades what is already present and installs nothing.
`pyrefly` (the Python gate's type checker, also run by this repo's own commit hook), `sqlfluff[rs]` (the SQL gate), `showboat`, `ggsql-jupyter`, `yt-dlp`, `streamlink` (the Twitch frontend, `twitch-frontend-setup.md`) and, on a machine that serves local models, `huggingface-hub` each need a manual `uv tool install` on a fresh machine.
The uv-managed Python interpreters behave the same way: `sys-update uv-python` moves them to the latest patch of each installed branch, then prunes the patches that upgrade supersedes (`rules/install.md` § "Covered is not current"), so a fresh machine needs `uv python install` first.

[`prek`](https://github.com/j178/prek) runs the hooks (`prek install`, `prek run -a`).

## The deployment is checked at every commit

`bin-gate/.local/bin/symlinks-check`, a prek hook on every commit, holds both halves of one invariant: a link under `$HOME` that points into `~/dotfiles` and resolves nowhere, and a file of a deployed package that no link reaches.
`_meta/tests/bin-gate/symlinks-check.bats` pins the fourteen cases.

The second half was added on 2026-11-08, after three files reached the repository without ever reaching a target: `opencode/.config/opencode/tui.json` committed on 2026-11-05 as "minimal stowed tui.json", `opencode/.opencode/bin/opencode-serve` and `claude/.claude/skills/handoff/` both on 2026-11-08, the last leaving a skill the `Skill` tool answered `Unknown skill` for in every session.
The commit advances, `stow` does not follow, and nothing said so: no `sys-update` module names `stow`.

**Whether a package is expected on this machine is derived, never listed.** A package counts as deployed when one of its own files resolves, through a link, back into the package, which is what keeps `bash-cpd` and `positron-cpd` from being demanded on `ju-TP` and the absent desktop applications from being demanded on a machine that has none. A package no link resolves into is skipped in silence, so the first file of a brand new package is the one case the hook cannot catch: that is the bootstrap case, and the `stow` line above covers it.

Four more decisions.
`stow -n -v` is the authority on what is missing, and only its `LINK:` lines count; a path `git check-ignore` matches is dropped, since stow reads no `.gitignore` and would otherwise link a `__pycache__` that the repository ignores.
Every package is checked rather than the ones a commit touches, which also catches a miss an earlier commit left: it costs about 0.8 s on top of the 1.7 s the first half already took (measured 2026-11-08, warm cache), against a per-commit budget that `pass_filenames` would have held to one package.
A regular file where a link belongs makes `stow -n` print a conflict rather than a `LINK:`, so the hook stays silent on it: `rules/install.md` has that case ask the user before anything is removed, and no hook decides it.
The simulation runs `stow -n -v` bare, where the `stow` line above carries `--ignore='\.ruff_cache'` and, on a machine that does not sync every Syncthing folder, an `--ignore` per missing one: the cache half is closed by the root `.gitignore`, which the `check-ignore` filter reads, and the Syncthing half is left open, so on such a machine the hook reports the un-synced folders as `MISSING` and its `fix:` line omits the `--ignore` that keeps `stow` from creating them.
Carrying the exclusions in `~/.stow-global-ignore` would close it for the simulation and the real deployment at once, and was declined on 2026-11-10: that file is machine-local and replaces stow's built-in list rather than adding to it, against an over-report measured in a fixture and with no occurrence on `ju-TP`, where both folders exist.

## Local coding agent

The real use of opencode is on `cpd000001` alone, stated by the user on 2026-11-08; the main machine keeps the install as the bench where the harness is written and measured, which is where the measurements of `DESIGN-OPENCODE-HARNESS.md` were taken.
On that bench opencode runs against a Qwen3.5 9B served by `llama-server` on the GPU machine, through an SSH forward, and reads the Claude Code profile through a harness (`opencode/.config/opencode/`: `opencode.json`, `AGENTS.md`, `plugins/claude-hooks.ts`), each project's `.claude/CLAUDE.md` and `.claude/memory/MEMORY.md` included.
On the GPU machine, install the CUDA build with `llama-update` and the `hf` CLI with `uv tool install huggingface-hub`; `llama-session` downloads the model the first time it runs.
On the main machine, beyond the `stow` line above:

```sh
curl -fsSL https://opencode.ai/v2/install | bash -s -- --no-modify-path
opencode-skills-sync
```

The installer takes `--no-modify-path` because the shell rc files are stow symlinks into this repository: `bash/.profile` carries the `~/.opencode/bin` entry itself, stowed with the rest, so nothing else puts opencode on the `PATH`.
It replaced `npm install -g opencode-ai` on 2026-11-11, when V2 made the npm package obsolete.
The second command links the skills of the enabled Claude Code plugins into `~/.local/share/opencode-claude-skills`, which `skills.paths` has not named since 2026-11-08: opencode sees those skills only once the entry is back.
`sys-update claude-plugins` reruns it after the updates it makes; a plugin changed any other way (Claude Code's own auto-update, `/plugin enable`, `disable` or `update`) needs a manual `opencode-skills-sync`, or the links keep the old set until the next `sys-update`.
To exercise the bench, run `llama-session` in one terminal and `opencode` in another.
`_meta/notes/agents/opencode-harness-setup.md` holds the full procedure and the checks that `showboat verify` replays.
The CHU workstation `cpd000001` is set up separately, by hand, from `_meta/notes/agents/opencode-cpd-setup.md`: a shared `llama-server` under systemd, opencode in `/usr/local/bin` for every user, and the harness without the Claude Code plugins; `llama-update` is not run there, `cpd000001` keeping its own llama.cpp build (`.agents/design/DESIGN-CPD.md`).

## Git content filter and diff driver

The `git` package ships a `clean` filter named `html-id` and a `textconv` diff driver named `out-textconv`, so `stow git` is the whole setup and a fresh machine needs no extra step.
Each program is a script in `git/.config/git/` (`clean-html-id`, `clean-positron-theme`, `clean-skill-lock`, `out-textconv.py`) that `git/.gitconfig` calls by path, so a script added to the package reaches a machine only once `stow --no-folding git` is rerun there.
The filter renumbers the random ids `gt` puts on its tables and `reactable` on its widgets, `gt1` and `htmlwidget-wdg1` upward in order of appearance, and numbers the `reactable` `dataKey` `dk1` upward, so a re-rendered HTML output diffs on content alone (`_meta/notes/dev/git-html-id-filter.md`).
The driver renders a `.docx`, `.xlsx`, `.pptx` or `.png` as stable text for `git diff`, hiding the metadata every render regenerates; it reads only and never rewrites a stored byte (`_meta/notes/dev/git-out-textconv.md`).
A second `clean` filter, `positron-theme`, serves this repository alone: it stores `workbench.colorTheme` in the Positron profile settings as `Tomorrow Night` whatever theme is active, so switching themes never reaches a commit or `git diff`.
`git status` still lists the file after a switch to a theme name of another length, since git reads a size change as a modification without running the filter; staging the file clears it.
Another `clean` filter, `skill-lock`, also serves this repository alone: it stores the `commit`, `skillFolderHash` and `updatedAt` fields of `agents/.agents/.skill-lock.json` as fixed values, so a weekly skill sync never reaches a commit or `git diff`.
A machine without the stowed filter ignores the attribute silently and stores the real values (`.agents/design/DESIGN-AGENT-SKILLS.md` § "The weekly sync of a skill's data and lock stays out of git").

A driver is inert until a repository asks for it, and that half stays versioned with each project: one attribute line per pattern in its own `.gitattributes`, of which `_meta/profiles/gitattributes` is the template.
Declaring the filter in a global attributes file instead would apply it to every repository on the machine, third-party clones included, where it would rewrite ids on `git add` with no warning.

`git check-attr filter diff -- <file>` and `git config --get filter.html-id.clean` settle whether a diff is real.
