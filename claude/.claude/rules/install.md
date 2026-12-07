---
paths:
  - "**/.claude/rules/install.md"
---

# Installing, updating and stowing tools

Injected by `inject-rules.sh`, which refuses an install, link or service command until this text has been delivered.
Record a change of system state as a showboat trace, reading `~/.claude/rules/showboat.md` before the first `showboat` command.
A version or the presence of a tool is read from the machine (`command -v`, `--version`), never from memory; the former inventory is archived in `~/dotfiles/_meta/notes/environment-archive.md`.

## One entry point: `sys-update`

- `sys-update` (in `bin/`) runs every updater as a module: `sys-update --list` is the authority for the set, `sys-update <module>` runs one, no argument runs all. Prefer the module over an ad-hoc install or upgrade, so the maintained path stays authoritative.
- A tool a package manager already tracks is covered through it: apt packages by `apt`, snaps (typst, chromium) by `snap`, cargo binaries by `cargo`, cargo-dist installers (ruff, air, jarl, uv, prek) by `devtools`, uv tools by `uv-tools`, uv interpreters by `uv-python`. A tool with a bespoke distribution has its own `<tool>-update` script wired as a module; one needing only its own update command is an inline module.
- The `positron`, `anki`, `libreoffice` and `zotero` modules skip unless the application is on the PATH, since their updaters install it when absent; a first install calls `<app>-update` directly. `stow bin` puts those updaters on every machine, WSL included, and WSL must never get the desktop applications, so that guard is what keeps a module from installing one there. Neither `uv-python` nor `uv-tools` installs anything absent: a fresh machine needs its `uv python install` and `uv tool install` by hand.
- `llama-update` is deliberately not a module: upstream builds land almost daily and an unattended one can break the `llama-server` opencode uses. It runs on `ju-TP2`.
- Positron extensions and Zotero plugins update inside their application, outside `sys-update`.
- With no controlling terminal (the `!` prefix, Claude's Bash tool, a hook, a headless run), `sudo` asks through `SUDO_ASKPASS`, which `bash/.profile` points at `bin/.local/bin/sudo-askpass` (a zenity dialog, refused without a display). `-A` selects it; without `-A`, sudo takes it only when `DISPLAY` is set and otherwise fails on `a terminal is required to read the password`. `sys-update` picks the form itself in `sudo_prime`, so it needs nothing from the caller; any other `sudo` run that way takes `-A` explicitly. Each tool call re-prompts, so batch the privileged steps into one `sudo -A bash -c '…'`. Never run the helper itself, which prints the password; test with `sudo -A -v`. Design in `_meta/notes/sudo-askpass-setup.md`.

## Covered is not current

- `apt-get update --error-on=any` fails on any unreachable repository, and apt then keeps that repository's previous index rather than emptying it, so the `full-upgrade` that follows stays safe and installs whatever the kept index already offers. The `apt` module therefore upgrades first and reports `FAIL (index refresh)` afterwards: the packages moved, their index did not.
- `uv python upgrade` repoints the minor-version symlink, so a venv built against the minor request follows the new patch, and one built against an explicit patch stays behind. A green `uv-python` proves nothing about a given venv: `<venv>/bin/python --version` is the only answer. Rebuilding against the minor request (`uv tool upgrade --all --python 3.14`, or a project's next `uv sync`) makes it follow from then on.
- `uv python upgrade` keeps the patch it replaces, by design: a venv built against an explicit patch still resolves it, and no uv command prunes the leftovers (`astral-sh/uv#15805`, open since 2025-09-12). The `uv-python` module therefore prunes after upgrading, in `prune_uv_python`: per minor-version symlink it keeps the patch directory the link resolves to (`-ef`, which no copy or stale name satisfies) and uninstalls the other patch directories of the same implementation, variant and platform. A line carrying no symlink is left whole, which is what keeps a free-threaded build and a hand-installed line from being taken for leftovers. The prune can only strand a venv pinned to an explicit patch, repaired by `uv python install <patch>`.
- The `cargo` module passes `GGSQL_SKIP_GENERATE=1`: without it, `cargo install ggsql-cli` (and `ggsql-jupyter`) regenerates its parser and demands a `tree-sitter-cli` that is not installed. Keep it until upstream changes the default.
- Global npm packages live under the user prefix `~/.npm-global`, set in a machine-local `~/.npmrc` that is never stowed; with the default `/usr` prefix, `npm update -g` hits the deb-owned `npm` and fails with `EACCES`. The same `~/.npmrc` carries `allow-scripts=opencode-ai`, vestigial since 2026-11-11: a package newly listed in npm's install-script advisory is reviewed and added there, on each machine, but `opencode-ai` itself was uninstalled when opencode V2 moved to its own binary installer, leaving the global prefix empty and that entry without an object. Node itself comes from the NodeSource apt repository.
- `delta` sits outside every module: the archive carries 0.16.5-5 and the installed 0.18.2 came from an upstream `.deb` (dpkg log, 2026-03-18), so `apt upgrade` never moves it and no hold records that. Upstream was 0.20.1 on 2026-10-22, and a bump is another `apt install ./git-delta_<tag>_amd64.deb`. It stays out of the module on purpose (2026-10-22), a downgrade to the `apt`-kept build gaining nothing on a diff renderer: a fresh machine takes `apt install -y git-delta`, whose 0.16.5 defines every key `git/.gitconfig` sets (`navigate`, `line-numbers`, `side-by-side`, `hyperlinks`), and a version gap between machines changes nothing stored.

## One tool, one binary

Several extensions bundle a copy of a CLI that `sys-update` maintains, and some put their copy first on the integrated terminal's PATH. The gate then runs a binary nothing updates, and the split shows only as the editor and the terminal disagreeing. Each is pinned to the managed binary:

```
| Tool | Extension setting | Resolves to | Kept current by |
|---|---|---|---|
| pyrefly | pyrefly.lspPath | ~/.local/bin/pyrefly | uv-tools |
| air | air.executableStrategy: "environment" | /usr/local/bin/air | devtools |
| panache | panache.executableStrategy: "environment" | ~/.cargo/bin/panache | cargo |
```

The same split can come from two installs of one tool. When a tool looks stale despite a green `sys-update`, run `command -v` on it before anything else. When deleting one binary of a pair, check what else shipped in its directory: a `uvx` resolves `uv` as its sibling, not through the PATH.
An updater is immune only when its version check reads its install target rather than a PATH lookup and the PATH resolves to that same target.

After removing software, `sys-orphans` (read-only) lists dangling references and their fixes; `sys-cleanup` deletes caches, so `--dry-run` first.

## Dotfiles and stow

- `~/dotfiles` holds stow packages (`agents`, `air`, `bin`, `bash`, `bash-cpd`, `claude`, `css`, `firefox`, `gh`, `git`, `handy`, `obsidian`, `opencode`, `panache`, `positron`, `positron-cpd`, `prek`, `R`, `Rstudio`, `ruff`, `ssh`, `streamlink-twitch-gui`, `syncthing`, `zotero`). This is the package set, not the directory listing: `_meta/` holds profiles, tests and notes and is never stowed. The `-cpd` packages are for `cpd000001` only, where `bash` is unstowed before `bash-cpd`.
- Always create links with `stow`, never `ln -s`. Place the file inside its package in the target-relative layout (`~/dotfiles/bin/.local/bin/foo.sh`), then `cd ~/dotfiles && stow --no-folding <package>`; plain `stow` for `agents` and `css`, which stay folded, and for `claude`, whose skills must each be one directory link, once `~/.claude/skills` exists as a real directory (`--ignore`s and why: `_meta/notes/dotfiles-bootstrap.md`).
- A stale symlink at the target is removed before stowing. A regular file at the target may hold edits not yet migrated into the package: ask the user before moving its content into the package or removing it, and never use `--adopt`.
- `handy` carries only `settings_store.json`, which the application rewrites through the link at every settings change (`tauri-plugin-store` saves with `fs::write`, in place): edit it with Handy closed, never let the versioned copy hold a post-processing API key, and never stow its siblings `models/`, `recordings/`, `logs/` or `history.db`.
- `firefox` and `zotero` are tied to one machine: each carries only `user.js`, under a randomly generated profile directory (`z24d9fn6.default-release`, `pucr7b5d.default`), so a reinstalled or reset profile takes a new name and the link lands where the application never reads. Never stow either profile directory itself, which holds `places.sqlite`, `cookies.sqlite`, the cache and, for Zotero, `logins.json` and `key4.db`.
