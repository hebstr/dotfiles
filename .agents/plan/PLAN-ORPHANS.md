# PLAN-ORPHANS.md

Design note and implementation plan for the blind spots of `sys-cleanup`, surfaced by the 2026-09-13 machine scan that followed the Jupyter vestige removal (trace: `_meta/notes/system/jupyter-vestiges-cleanup.md`).

**Status (2026-09-13, widened the same day to residues from every source, third-party programs included; the decision held). Steps 1 to 8 and 10 are done, each in its own section below, which is the one copy of what it decided; step 9 is open and its conditions are in "Blockers".**

## Decision: three destinations, chosen by recurrence and decidability

- **Recurring and mechanically decidable** (a false positive costs a re-download or a regeneration at worst): a `sys-cleanup` module.
- **Dangling references with a decidable criterion whose removal needs a judgement**: a read-only detector on the `snap-orphans` model, report only (step 8).
- **One-shot residue** (left once by a past install or removal, not regrowing): reclaimed by hand, each item with the user's approval, as `PLAN-UPDATER-HYGIENE.md` did for the existing backups. No module for a transient need.

Two classes stay out of every mechanism, on purpose:

- **Web-engine caches of installed apps** (Chromium browser, Positron `Cache_Data`, Proton Mail, Obsidian, Discord, Whatsie, Zotero, Tidal, Caprine): Chromium's HTTP cache bounds its own size and regrows after a wipe, and a wipe is only safe with the app closed, which a daily unattended run cannot guarantee. Deleting them buys a transient number, not a lasting state.
- **Vestiges of uninstalled apps in `~/.config`, `~/.cache`, `~/.local/share`**: mapping a directory name to its owning program is a heuristic (`nuclear` installs `nuclear-music-player`, GSConnect rewrites empty browser dirs daily), so it is not mechanically decidable. They are few and small (Proton Mail Bridge aside) and go to the one-shot list.

## Why `sys-cleanup` saw none of it

Every one of its 14 modules at the time of the scan is a known cache path or a package manager's own GC command, and none asks whether something still resolves.
Four classes escape that model by construction:

- dangling references (launchers whose module is gone, kernelspecs, venvs, `/etc/alternatives`, dpkg registrations with no files, systemd links): small, invisible to `du`, and no GC command owns them
- caches whose native GC is narrower than its name: `uv cache prune` removes dangling entries only (its `--help`: "Prune dangling cache entries"), never entries no venv uses; `pak::cache_clean()` leaves `_metadata`; `flatpak uninstall --unused` keeps any runtime an installed app names in `sdk=` (upstream `find_used_refs()`, flatpak 1.14.6; Ubuntu's ESM patches not checked)
- residue from usages that postdate the script: the module list is closed
- third-party programs outside the tool inventory `sys-update` maintains: nothing enumerates them, so nothing asks what they leave behind

This reverses the "caches: nothing to build" scope line of `PLAN-UPDATER-HYGIENE.md`, which asserted `uv cache prune` covered `~/.cache/uv` without checking what prune removes.

## Measured state, 2026-09-13

First scan, run directly; second scan, four read-only agents by facet (Claude software, editors and dev tools, desktop apps, system). Rows marked `re-verified` were measured again in the main session; the rest are agent-reported.

### Recurring, mechanical: `sys-cleanup` modules

```
| Item | Size | Criterion | Source |
|---|---|---|---|
| ~/snap/chromium/common/chromium-headless/scoped_dir* | 26.8 GiB, 1141 dirs since 2026-08-18 | no chromium process running | re-verified |
| ~/.cache/uv/archive-v0, entries no venv links | 11.1 GiB of 14 GiB | no file of the entry has link count > 1 | re-verified |
| ~/.local/share/flatpak/repo/objects not linked into a checkout | 2.18 GiB, 746 objects, for one 2.8 MB app | moved to one-shot by step 4: reclaimed by hand, no module | re-verified |
| ~/.cache/R/pkgcache/_metadata | 1.5 GiB | superseded pkgs-*.rds, i.e. all but pak::meta_summary()'s current_db (step 5) | re-verified |
| ~/.config/Positron/User/globalStorage/ms-python.python/pycache | 1002 MiB total, mirrors of gone ~/Documents/pro and ~/python among them | mirrored source dir no longer exists | total and gone sources re-verified, per-dir split agent-reported |
| ~/.local/share/AnkiProgramFiles/cache (a uv cache) | 564 MiB | dropped by step 3: 0 reclaimable entries, all 38 linked | re-verified |
| ~/.config/Positron/User/workspaceStorage entries whose folder is gone | 155 entries, 493 MiB | file:// folder missing | re-verified |
| ~/.npm/_npx + _cacache | 161 + 175 MiB | dropped by step 7: _npx removed by hand, _cacache kept, no module | re-verified |
```

### Dangling references: detector

```
| Item | Size | Source |
|---|---|---|
| venvs whose interpreter is gone (6 on cpython-3.13.9, 1 under plugins/cache/litrev) | 1.8 GiB | re-verified |
| Claude Code plugin cache: 53 version dirs carrying `.orphaned_at` (ouroboros 0.51.17 to 0.54.2, old hashes of three marketplaces) | 300 MiB | re-verified; native sweep exists, its deletion age unknown |
| VS Code extension anthropic.claude-code-2.1.269, superseded by 2.1.270 and absent from the global registry | 221 MiB | re-verified (profile registry agent-checked) |
| jdk-21 deb: status ii, 477 of 478 files missing, ~30 dangling /etc/alternatives | small | re-verified |
| dangling systemd links: snapd.aa-prompt-listener.service, user gnome-keyring.service | 0 | agent-reported |
| ~/.claude/projects dirs and ~/.claude.json `projects` keys for paths that no longer exist (9 dirs, 45 of 68 keys) | 296 KiB | agent-reported |
```

### One-shot, by hand with approval

```
| Item | Size | Needs sudo | Source |
|---|---|---|---|
| /usr/lib/jvm/default-java: a real Oracle JDK 21.0.2 tree (uid 10668) where default-jre-headless ships a symlink | 332 MiB | yes | re-verified |
| org.freedesktop.Sdk 25.08 (system): kept by --unused because tidal-hifi and Caprine declare it in sdk=; apps need runtime= only | 1.7 GiB | yes | sdk= re-verified; removal not tested |
| /var/lib/snapd/seed/snaps: installer seed of 2022 (firefox_1635, core20_1587, gnome-3-38-2004_112 not installed) | 811 MiB | yes | re-verified; safety of removal unverified |
| ~/.local/share/protonmail/bridge-v3: Proton Mail Bridge not installed, local mail store dated 2024-01-13 | 429 MiB | no | agent-reported |
| ~/.duckdb cli/1.5.2 and old extension dirs; ~/.local/share/R/duckdb v1.3.2 and v1.4.4 | ~115 + 167 MiB | no | agent-reported |
| VS Code CachedExtensionVSIXs partial downloads and CachedData of 5 old builds | ~92 + 64 MiB | no | agent-reported |
| ~/.config/Positron/logs, old location (2025-07/08) | 15 MiB | no | agent-reported |
| R 4.6.0 superseded by 4.6.1, no rproject.toml pins it | 107 MiB | yes | re-verified |
| small system leftovers: /lib/modules/6.8.0-106-generic, timeshift logs and config after purge, vboxusers group, empty /etc/thunderbird and /etc/libreoffice/registry, cran-r.list and protonvpn repo with no installed package | < 2 MiB | yes | agent-reported |
| small home leftovers of uninstalled apps: font-manager, kdeconnect, kactivitymanagerd, compiz, easytag, ProtonVPN cache, Alien Isolation crash dumps, ~/.claude.json.tmp.*, stale Claude Desktop temp files | ~30 MiB | no | agent-reported |
```

### Checked, not residue

Dead shebangs in `~/.local/bin`, `~/.cargo/bin`, `/usr/local/bin`; kernelspecs; `~/snap` and `~/.var/app` dirs without an installed app; `rc` packages; `.desktop`, autostart and systemd units with a missing executable; orphan Firefox profiles; snap revision dirs and snapshots; GNOME extensions; `/tmp`; `/var/backups`.
R 4.5 is not installed on 2026-12-07 and its 2.1 GiB user library was deleted that day (user's call): `rag-test` and `umb-radar` still declare 4.5, each with its own `rv` library.
In use or deliberately kept: Docker Desktop (dormant, installed, the user's call), `lua-language-server.bak-*` (retained by design), handy's single selected model, `~/.cache/tracker3` (tracker-miner-fs 3.7 is live on 24.04), `~/.ipython` (written by Positron's Python console on start), cargo registry (automatic GC on by default), Claude Code transcripts (`cleanupPeriodDays: 7` in `claude/.claude/settings.json` works on them).
Out of the residue question but large: ollama, unused, removed by the user 2026-09-20 with its unit, its user and its group (`/usr/local/lib/ollama` 4.3 GiB, `/usr/share/ollama` 9.4 GiB); `~/.ollama/history` (264 B) is all that survives.

## Pass of 2026-09-24: installed programs with no recent use

Unused installed programs follow the one-shot destination of the decision above: inventoried read-only, decided item by item by the user, removed by hand. No mechanism, since "unused" is a usage judgement.

**Decisions (user, 2026-09-24):**

- purge QGIS with its repository, and delete `~/Documents/sandbox/qgis-test`, its only `qgisprocess` consumer.
- Go was never installed; `sys-cleanup` loses its `go` module (`clean_go`) and its `r-renv` module (`clean_r_renv`): nothing recreates either cache, the `lorenzwalthert/precommit` hooks that ran under renv being out of the `_meta/profiles/prek.toml` scaffold (`claude/.claude/rules/r.md`, section "Pre-commit hook (prek)").
- kept: the `renv/` exclusions in the `.stignore` files, `_meta/cpd000001/backup/.config/backup/excludes.txt`, the Positron profile settings and `tracker.dconf`, because five archived projects under `~/archive/pro-eds/` still hold `renv/` and `renv.lock`.

Atime evidence is weak: `/` is `relatime` and several mass touches (1208 files of `/usr/bin` on 2026-06-30 12:43, every `.desktop` on 2026-09-23 22:53) erase it, so "last use" comes from the app's own data dir where possible.

Purged by the user and confirmed absent 2026-09-25:

- Docker entire, its source and key included, reversing the 2026-09-13 "kept, the user's call"; apt-fast with its PPA.
- rstudio; the `Rstudio` stow package is kept.
- whatsie, WhatsApp going through the web client; Discord, qpdfview, arf, `~/.local/bin/cleanup`, a few snaps and small media and packaging tools.
- the Extension Manager flatpak: GNOME Shell 46 checks extension updates daily by itself, `gnome-browser-connector` installs from extensions.gnome.org and `gnome-shell-extension-prefs` configures.
- rust-docs, unread since install and `cargo doc` linking std to doc.rust-lang.org; the `default` rustup profile brings it back on a toolchain reinstall.
- the root npm global `yaml-lint`, which clears the `/usr/local/bin/yamllint` blocker of the YAML gate (`project_closed_tool_evaluations`), and `electron`; `ovsx` and `@vscode/vsce` stay under `/usr` for VS Code and Positron extension publishing.
- editor extensions: Docker, Containers, Dev Containers, the Jupyter set, pyright and Pylance from `hebstr-vscode`, and the Default-profile-only ones of Positron. The CLI traps are in `reference_positron_extension_registries`.

Kept, each for the reason that would otherwise see it re-proposed: Handy, wrongly taken for unused (`dpkg.log` shows 0.9.7 installed the same day, the process running right after); GIMP, FBReader and Tidal Hi-Fi, with `gnome-42-2204` which FBReader still uses; vlc, neovim, pavucontrol, espanso-wayland, direnv, htop; arity (`_meta/notes/dev/arity-trial.md`), yt-dlp and the `~/.cargo/bin/rls` proxy; `libdvdnav4` and `libdvdread8t64`, which VLC's and gstreamer's plugins depend on.

Two side findings, outside the removal question. First, the `r-skills` plugin's language server runs `R -e languageserver::run()` under the default R 4.6.1 while `languageserver` and `lintr` are installed only in the 4.5 library, so Claude Code gets no R diagnostics (the plugin's own harness fails on `languageserver Package`, `lintr Package` and `LSP Startup`); Positron is unaffected, its R diagnostics coming from Ark and the jarl extension. The gap reopens at each R minor upgrade, whose user library starts empty.
**Decision (user, 2026-09-25): both stay uninstalled under R 4.6 and the finding is closed.** Rejected: installing them with `pak` under the default R. The `*.R | *.r` branch of `format-on-edit.sh` already runs `air format` then `jarl check` after every Claude edit, and air rejects a file that does not parse (exit 255, "Failed to parse due to syntax errors"), so the plugin's server would add only lintr rules beyond jarl's default set and LSP navigation. Ark's LSP is Positron-only per its README; `jarl server` and `air language-server` exist, the latter for formatting.
Second, `~/.npm/_cacache` is 1.6 GiB, against 175 MiB when step 7 kept it on 2026-09-13. The growth is opencode's: 830 MiB on 2026-09-21 alone, two 57 MiB platform tarballs plus packuments of 17 to 27 MiB per release, and `sys-update`'s `npm` module installs every release. `npm cache verify` (npm 11.19.0, run 2026-09-25) garbage-collected 108 unreferenced files in 1.2 s and took `du -sm` from 1586 to 682, but it reclaims replaced content only: superseded tarballs such as `opencode-ai-1.18.31.tgz` stay indexed, leaving the index at 667 MiB, 491 of them opencode. `npm cache ls` lists the keys and `npm cache clean <key>` removes one, so a per-key sweep is possible.
**Decision (user, 2026-09-25): an `npm` module in `sys-cleanup` running `npm cache verify` daily, reversing step 7's "no module" now that growth is of the order of a GiB a month; `css-toolchain-update` installs only outdated packages, so the cache it would reuse is small.** Superseded version tarballs are left out; `_npx` stays out. Rejected: a daily `npm cache clean --force` (re-downloads everything for the tarball share only), a per-key sweep of superseded tarballs (a "superseded" criterion to write and test for about 0.5 GiB a month).
Re-measured and closed 2026-12-08 (user), no sweep: `_cacache` is 1817 MiB, 997 of it tarballs other than the latest cached one per package name (an upper bound), 956 of those opencode's. Of the tarballs still indexed, 780 MiB date from October and 31 MiB from November, and opencode is no longer a global npm package.

## A live step asserts a checkable state, and no run journal records one

Decided 2026-10-17 under `/design`, from a framing brief the user cut into a fresh conversation: it lived in the named buffer `PROMPT-SYSCLEANUP.md`, which this section consumes and which was deleted once consumed.

**Step 9's defect was its wording, and `sys-cleanup` keeps no journal.** "The first real `sys-cleanup chromium-headless` run" asserts that a command will be typed, which no session can check; "zero `scoped_dir*` remain under `~/snap/chromium/common/chromium-headless/`" is the same step's real condition, one command away.
The remedy is a line in `rules/claude-files.md` § "Content" and no change to `sys-cleanup`, to `_meta/tests/sys-cleanup.bats` or to `win-cleanup`.

The journal loses on its readers rather than on its cost, each candidate reader checked 2026-10-16.
A plan step asking "did it run" gets the proxy (a command was typed) where it needs the state (nothing is left), and a journal would not have made step 9 true, only readable by a session that went looking.
The `commit` verifier re-deriving a freed figure is served by the dated-measurement practice this plan already applies to the 2026-09-13 table row, a figure whose own act destroyed its evidence being re-derivable from nothing.
"When was this last reclaimed" is answered by the user, who runs the tool by hand each morning (§ "Open questions", resolved 2026-09-25).

Two arguments of the brief do not survive measurement.
Unbounded growth is not the objection: `~/.local/state/claude-code/instructions.log`, the live unrotated append-only log on this machine, held 418 655 bytes for 2739 lines on 2026-10-16 since 2026-09-26 while firing once per hook, so a 17-line daily summary lands near 0.3 MB a year.
Whether `--dry-run` writes is moot until something builds the journal, where it must write nothing.

Rejected:

- **A journal at `record()`**, TSV under `${XDG_STATE_HOME:-$HOME/.local/state}/sys-cleanup/`. It would be the first state-writing script in `bin/.local/bin/`, which held zero matches for `XDG_STATE_HOME|.local/state` on 2026-10-16, the convention living in the hooks `inject-rules.sh` and `instructions-log.sh` instead; it costs cases in a 113-case suite under a test-first practice; and it leaves `win-cleanup`'s own copy of `record()` either diverged further or copied a third time.
- **A shared state helper for `sys-cleanup`, `sys-update`, `sys-orphans` and `win-cleanup`.** It reopens the arbitration the user settled on 2026-09-18, recorded in `DESIGN-WINDOWS.md` § "The decision", which accepted about 120 duplicated lines as the cost of keeping the two tools standalone.
- **Nothing at all.** It leaves the wording that produced the failure named nowhere in the rules, where the routing test of `rules/claude-files.md` § "Where a new instruction goes" sends it to a `paths:` rule: a deterministic check is out, deciding whether a condition is checkable being a judgement on natural language.

Reopening trigger for the journal: anything that schedules `sys-cleanup`.
A timer removes the user's own memory of the morning run, which is what makes "when did it last run" answerable today, and the `clean_rv` race deferred on 2026-09-25 rests on the same fact.

## Rejected paths

- **Everything in `sys-cleanup`, removal included.** It runs daily, unattended, with sudo; a broken archive venv (`crpv-ains` has no `uv.lock`), a mail store or a dpkg purge is a judgement that cannot run unattended.
- **Fix at the source only.** Covers chromium and nothing else: uv, pak, flatpak objects and the pycache mirror have no creating script to prune at creation, and dangling references stay invisible.
- **A module per web-engine cache.** Self-bounded, regrows, unsafe while the app runs; see the decision above.
- **An owner-guessing detector for app vestiges.** Not mechanically decidable; see the decision above.
- **Periodic manual scan.** It is the mechanism that produced the blind spot.

The `PLAN-UPDATER-HYGIENE.md` rule "prune at creation, not a `sys-cleanup` module" still holds: it applies when a script owns the residue, and none of the recurring items has one.

## Scope

Out of scope:

- the stale dpkg registration of `quarto 1.9.22`, which owns 2985 paths under `/opt/quarto` while `quarto-update` installs its own tarball there: `apt purge quarto` would delete the live install. A `quarto-update` finding, not a cleanup one.
- `cloudflare-warp` 2022.8.936: in use, stale, never updated. An updater question.
- web-engine caches and app-vestige detection, per the decision above.

## Steps

1. **Establish the chromium cause.** Done 2026-09-13, trials diffed against the `scoped_dir*` listing:

```
| Trial | Profile | End | New scoped_dir |
|---|---|---|---|
| A | implicit | clean exit | none |
| B | implicit | killed after 4 s | 1 (4.5 MiB) |
| C, D | fixed --user-data-dir | clean exit / killed | none |
| D2 then C2 | fixed, killed twice | stale Singleton* locks left, next capture still succeeds | none |
| E | fixed, shared with a running instance | second launch aborts, exit 21, "Failed to create a ProcessSingleton" | none |
| F, G | mktemp -d profile + EXIT trap | clean exit / killed | none, profile removed |
```

   Only a killed run on the implicit profile leaks, so the historical dirs are killed headless runs (timeouts, CDP sessions); size grows with lifetime (4.5 MiB at 4 s, ~146 MiB for longer runs). A fixed profile is rejected because concurrent sessions collide on it; the mktemp profile is the recipe, carried by `rules/chromium.md`.
   Consequence for step 2: a `trap`-less shell killed by the harness can still leave `claude-profile.*`, so the module sweeps that pattern alongside `scoped_dir*`.
2. **Module for `scoped_dir*`.** Done 2026-09-13 as `chromium-headless` in `sys-cleanup` (`clean_chromium_headless`).
   The planned `pgrep` guard was replaced by a per-profile criterion: remove a `chromium-headless/scoped_dir*` or `claude-profile.*` only when its `SingletonLock` symlink (`<host>-<pid>`) names a pid absent from `/proc`; keep it when the pid is alive or the lock is missing (a browser still starting). A global `pgrep` would have blocked the whole module whenever the user's own browser was open, and would not have protected a profile of a concurrent headless run any better.
   **The missing-lock arm makes a class of profile immortal, measured 2026-10-06 and left open.** Two `claude-profile.*` of 28 KiB each carried no `SingletonLock` at all, so the module kept them on every run while no live headless process existed: a run killed before the browser writes its lock leaves a directory the module can never sweep, and only a hand removal clears it. The cost is negligible by size and the arm is right about a browser still starting, so the remedy is not obvious and nothing is changed here: what would settle it is a second criterion, an age bound or a size bound under which a lockless profile is dead rather than starting. The two were removed by hand on 2026-10-06 with the user's approval. The class recurred: two more lockless `claude-profile.*` (28 and 76 KiB, directory mtime 2026-11-16) sat directly under `~/snap/chromium/common/` on 2026-12-08.
   The hostname `ju-TP` contains a dash, hence the `${lock##*-}` that reads the lock's pid.
3. **uv entry-level sweep.** Before `uv cache prune`, remove `archive-v0/<entry>` directories with no file of link count above 1.
   Measured 2026-09-13 before writing anything:
   - real `~/.cache/uv/archive-v0`: 783 entries, 541 with no linked file (11305 MiB), 242 with at least one, none with linked files only. Mixed entries are normal: uv copies rather than links the files it rewrites in a venv. A file-level sweep in the style of `clean_rv` would therefore strip files from 242 live entries, which is why the criterion is the whole entry.
   - scratch cache (`UV_CACHE_DIR` in the session scratchpad): after an uninstall, `uv cache prune` reports "No unused entries found" and keeps the unlinked entry. After the entry is deleted, prune still leaves its `wheels-v6/.../*.http` pointer, and `uv pip install` simply downloads again and recreates the entry; with `--offline` it fails ("requested data wasn't found in the cache"). Deleting an entry costs a download, never a broken cache, so no pointer cleanup is needed.
   - cached `uvx` environments also live in `archive-v0` (top-level `pyvenv.cfg`): 1 on disk, and it has linked files, so the criterion keeps it. A `pyvenv.cfg` guard is still worth one line and leaves those to `uv cache prune`.
   - 12 entry names start with `-`; the module addresses entries by absolute path, so no option-parsing hazard.
   - the Anki launcher cache has 0 reclaimable entries (38, all linked): its `--cache-dir` prune is dropped, nothing consumes it.
   **Decision (user, 2026-09-13): ignore the uv cache lock and keep entries younger than 24 h.** uv holds a shared `flock` on `~/.cache/uv/.lock` in every running uv process, and the MCP servers (`uvx ... ouroboros mcp serve`, `uv run ... litrev-mcp`) hold it for the life of each Claude Code session (4 holders seen via `lsof`; in the scratch cache an exclusive `flock -n` was refused while a `uv run` lived, and `uv cache prune` without `--force` waited). A lock-gated sweep would be skipped on almost every run. The race the lock guards is an entry extracted into `archive-v0` and not linked yet; a fresh entry's directory mtime is its extraction time (checked in the scratch cache), so an age floor covers it. Rejected: waiting for the lock (never runs), no age floor (an install caught mid-way can fail).
   Limit, recorded 2026-09-25 (`sys-cleanup` walkthrough): the age floor protects the sweep only. The `uv cache prune --force` that follows it runs outside the floor, and `--force` is "ignoring in-use checks" per its `--help`, so an entry extracted and not yet referenced by a concurrent install can still be removed by prune. `--force` stays, since without it prune waits on the lock the MCP servers hold.
   **Extended to prek's own uv cache the same day (user decision, 2026-09-13): the prek sweep only, the VS Code cache module deferred, duckdb extension dirs and Claude Code plugin versions out.** The follow-up review found `prek cache gc` leaving the same blind spot one level down (`feedback_verify_native_gc_semantics`), so `sweep_uv_archive` serves both caches, running after `prek cache gc` on the prek side so that the entries gc frees are reclaimed in the same run.
4. **Flatpak repo objects.** Measured 2026-09-13 (flatpak 1.14.6), on `man flatpak-repair` and on a `cp -a` copy of `~/.local/share/flatpak` driven through `FLATPAK_USER_DIR`:
   - repair is not prune-only. It also removes refs holding an invalid object and re-installs deployed refs missing from the repo, which pulls from the remote; those branches fire only on a corrupted repo, and on the healthy copy it pruned and nothing else, refs and deployed files identical by inode+path digest.
   - recurrence: file objects carry ostree's canonical mtime (1970), so the 2212 MiB backlog cannot be dated. The datable unlinked objects (metadata) grow by 0 to 7 MiB a month (2026-05 to 2026-09). The system repo holds 5275 unlinked objects for 98 MiB in total, and needs root.
   **Decision (user, 2026-09-13): no module; one `flatpak repair --user` by hand.** The recurring amount is a few MiB a month, and a daily unattended `repair` would, on the day the repo is corrupted, remove refs and re-install from the network, which is a repair decision rather than a cleanup. Rejected: `repair` in the `flatpak` module (that unattended repair), `ostree prune --refs-only` in the module (`ostree` is not installed, so one more apt package for a few MiB a month). The system repo is left alone.
   Done the same day on the real user installation: unlinked objects 746 (2232 MiB) to 60, `~/.local/share/flatpak` 2.3 GiB to 110 MiB, refs and deployed files unchanged.
5. **`r-cache` metadata.** Measured 2026-09-13 (pak 0.11.1):
   - `meta_clean(force = FALSE)` asks "Do you want to delete all package metadata (Y/n)" through `get_confirmation2`; only `force = TRUE` runs unattended. It deletes the whole metadata DB.
   - `~/.cache/R/pkgcache/_metadata` holds 17 `pkgs-<hash>.rds` snapshots (1430 MiB, 70 to 135 MiB each, 29 files written in the first 13 days of September) and 26 raw repo dirs of `PACKAGES.gz` (21 MiB). pak writes one snapshot per configuration hash (repos, R version, platform) and never removes the superseded ones, so the waste is recurring.
   - `pak::meta_summary()$current_db` names the snapshot of the calling session's configuration (71 MiB); the other 16 (1359 MiB) serve no current configuration of the default R. Regrowth of one snapshot from an empty cache: 94 s and 77 MiB.
   **Decision (user, 2026-09-13): B, delete every `pkgs-*.rds` other than `meta_summary()$current_db`, daily.** Frees ~1.36 GiB with no re-download for the default R; a pak call under another R version (rig 4.5.3) rebuilds its own snapshot. Rejected: A, a daily `meta_clean(force = TRUE)` (every day's first pak call pays ~94 s of re-download for 90 MiB more); C, a one-shot `meta_clean` (the snapshots keep accumulating, 29 files in 13 days). Holds while `sys-cleanup` runs the same `Rscript` and repos as the user's pak sessions, i.e. the default R 4.6 configured by `Rprofile.site`.
   In `clean_r_cache` the `current_db` query is read-only, so it runs under `--dry-run` too, and the raw `PACKAGES.gz` repo dirs are left alone. `[["current_db"]]` rather than `$current_db` keeps the R string free of a shell `$`, which shellcheck flags as SC2016 inside single quotes.
6. **Mirror-dir modules.** Positron pycache mirror (`clean_positron_pycache`) and workspaceStorage (`clean_workspace_storage`), both on "source path gone".
   Measured before writing:
   - the pycache mirror (1002 MiB) holds `.pyc` files only, no symlinks, so everything regenerates. 251 highest-level mirrors have a gone source (641 MiB): `~/Documents/pro`, `~/python`, scratchpad paths, uv archive entries deleted in step 3, stale `lib/python3.13` dirs of venvs rebuilt on 3.14. The other 361 MiB mirror sources that still exist.
   - 34 of the Positron workspaceStorage URIs are percent-encoded (UTF-8 accents such as `T%C3%A9l%C3%A9chargements`, and `%24`), so an undecoded test would flag live folders.
   One property the suite cannot state: the pycache module lists every mirror dir into an array before removing any, so nothing is deleted under a running `find`.
   Why a renamed or moved folder is no loss, measured 2026-09-25 (`sys-cleanup` walkthrough): a Positron storage ID is `md5(<decoded folder path><folder inode>)`, 38 of the 39 live `file://` entries matching, so a new path gets a new entry and the old one is never read again. The one real loss would be a folder on an unmounted volume, whose path and inode return on remount: `findmnt` shows no mount under `/home/julien`, `/media` or `/mnt`, and every `file://` entry sits under `/home/julien`.
7. **npm.** **Decision (user, 2026-09-13): no module.** Measured the same day: `~/.npm/_npx` held 4 one-off npx installs (161 MiB), growing only when a new tool goes through npx; `~/.npm/_cacache` (175 MiB) grew a few tens of MiB a month, fed mainly by the `npm install` of `css-toolchain-update`, which reads it back on its next update, so a daily wipe would force those installs to download again. Rejected: an npm module (maintenance and test surface out of proportion). `_npx` was removed by hand the same day; `_cacache` is kept.
   Reversed for `_cacache` on 2026-09-25 once opencode's releases grew it to 1.6 GiB: an `npm` module now runs `npm cache verify` daily, see the side findings of "Pass of 2026-09-24".
8. **Detector script.**
   **Decisions (user, 2026-09-13), refining the plan's opening decision:**
   - name `sys-orphans`, beside `sys-cleanup` / `sys-update` and after `snap-orphans`.
   - report only: each finding carries its path, size and the command that fixes it; no `--remove`. Rejected: an interactive `--remove`, which would need sudo for dpkg, systemd and alternatives, writes into Claude Code's plugin cache and deletes editor extensions, all for a handful of findings a month once the backlog is cleared.
   - no ignore list for now; a broken venv does not run, and a recurring false positive is the trigger to add one. Rejected: an ignore file with no consumer yet.
   - `sys-cleanup` calls the detector in a counting mode and ends with one line when it finds anything, so the daily run surfaces orphans; a detector left to be run by hand reproduces the blind spot. Rejected: standalone only. Condition: the counting mode must be fast, so the dpkg check reads `/var/lib/dpkg/info/*.list` (275 to 294 ms for 2664 packages) rather than looping `dpkg -L` (108 s).
   How the criteria were chosen (2026-09-13): `symlinks-check` only reports broken stow links into `~/dotfiles`, so no overlap. "A package has a missing file" flags 83 of 2664 packages, nearly all legitimate (firmware, removed conffiles, kernels), and "no non-directory path exists" wrongly flags metapackages that list only directories while missing `jdk-21`, whose `/usr/share/doc/jdk-21/copyright` survives; hence "lists at least one non-directory path outside `/usr/share/doc`, and none of those exists", which flags `jdk-21` alone. Editor extensions follow `reference_positron_extension_registries`, with Positron's `.obsolete` map of folders it is about to delete itself excluded. `~/.claude/projects` dir names encode paths lossily (`/` and `.` both become `-`), so the check reads the real paths keyed in `~/.claude.json` instead.
   Four reasons the script cannot carry: the uv-tool hint names the `uv-receipt.toml` because a reinstall by name drops recorded extras and `--with`, and `uv tool upgrade` refuses a tool whose environment is broken (uv `upgrade.rs`, issue #11534); the shebang check reads only the first 256 bytes, so a binary costs nothing; the alternatives fix is `update-alternatives --remove <name> <dead target>` and never `--remove-all`, which would also drop the group's live candidates; `held_by_live_session` compares a marker's `procStart` with `fields[19]` because that is field 22 of `/proc/<pid>/stat`, `starttime` (`man 5 proc_pid_stat`), once `pid (comm) ` is cut off, so a pid reused by another process does not hold a plugin version.
   First real report 2026-09-13, 2.8 s in `--count`: 134 findings, 98 of them Claude Code plugin versions and `~/.claude.json` project keys, which cost almost no disk: they keep the daily count high until cleared once, and are the first candidates if the hint proves noisy.
9. **One-shot reclaim, each with the user's approval.** The one-shot table, plus the broken venvs outside `plugins/cache`.
   **The chromium half is done on 2026-10-06**, on the user's approval: `~/snap/chromium/common` fell from about 3.3 GB to 205 MB, the step 1 test artefacts were already gone, and what was left was 47 `scoped_dir*` for 3.0 GiB plus the two lockless 28 KiB `claude-profile.*` of step 2. The 26.8 GiB of the table had gone earlier, by a `sys-cleanup` run nothing dates: there is no timer, no crontab and no caller of the tool in `bin/` or `bash/`, so it is run by hand and leaves no trace. That no-trace failure is decided in § "A live step asserts a checkable state, and no run journal records one": the wording of this step was the defect and the tool is not touched. The table row stays as the dated measurement of 2026-09-13.
   **This step stays open**, on the one-shot table and on the broken venvs outside `plugins/cache`, which is where § "Blockers" carries its condition.
10. **Post-change greps and adversarial review** (`/audit:walkthrough` with `posit-dev:critical-code-reviewer`, fresh conversation). Closed 2026-12-08: the review of the memories this work produced, never launched, is dropped (user).
   `sys-orphans` done 2026-09-13: 7 findings, all accepted, each fix test-first. Fixes: unparseable registries, `--remove` instead of `--remove-all`, uv tools once with `uv tool install --force`, plugin versions held by a live session, check abort warning, `env -u`/`-C`, report sizing and `du` crash. Suite 26/26. A bats re-read found two tests passing under a mutated script (abort asserted on a class running before the failing one, dead `.in_use` pid untested); both strengthened and shown to kill the mutants. One follow-up, which left `DEFERRED.md` for `feedback_review_severity_shell_installers`: dangling uv entry points in `~/.local/bin` are detected by nothing, noted rather than fixed, re-measured at zero occurrences on 2026-10-12 with the patch site pinned in `check_scripts`.
   `sys-cleanup` second walkthrough done 2026-09-25: 7 findings, 3 accepted, 1 deferred, 1 rejected, 2 noted. The three why-comments of `sweep_uv_archive`, `clean_rv` and `clean_chromium_headless` removed, their rationale already in steps 2 and 3 and the open questions here; the `uv cache prune --force` limit recorded under step 3 and the workspaceStorage ID measurement under step 6; a bats case "non-dry-run snap removes only disabled revisions", which fails on a mutant of the real loop, suite 107/107. Deferred to `DEFERRED.md`: `clean_rv` can race a running `rv sync`.
   `_meta/tests/sys-cleanup.bats` walkthrough done 2026-09-25: 12 findings, 11 accepted, 1 deferred, the script untouched. Six bats cases added (claude-versions numeric ordering, a lock naming no numeric pid, a pycache gone source with spaces and accents, a workspace URI with a JSON escape, sass cache in dry-run and for real), four strengthened (apt summed across two partitions with `-B1` asserted, `pak::cache_clean()` asserted, argument order, the `sys-orphans` stub answering `--count` only), the sudo case moved to a middle position; each fails on a mutant of the targeted regression, suite 113/113. The twelfth finding, the test file's explanatory comments, was deferred and then closed won't-fix on 2026-10-12 by the `.bats` carve-out of `rules/code.md`, which makes the suite a legitimate holder of its own apt rationale (`/usr`, `/var` and `/boot` usually on one partition, counted once).

## Weakest assumption

The link-count criterion holds while every venv sits on the same filesystem as `~/.cache` and uv links rather than copies (`UV_LINK_MODE` unset, a single `nvme0n1p2` root, both verified 2026-09-13).
A project set to `link-mode = copy` makes its entries look unused; the cost is a re-download, not a broken venv.

## Open questions

- Resolved 2026-09-13, no bug: `clean_rv` does not strip live rv cache entries. rv 0.22.2 hardlinks every file of a package into a project library, so a cache entry is either wholly linked or wholly unlinked, never mixed like uv's (0 mixed over 929 package entries). Libraries holding copied files exist, each copy's cache twin being absent or a separate inode, and the one library file missing from an existing entry (`fansi` 1.0.7 `doc/sgr-in-rmd.typ`) is not sweep damage: the entry never held it.
  Assumption this rests on: rv keeps linking whole packages. If a future rv copies files it rewrites, the file-level `find -links 1 -delete` would start stripping live entries and should move to the entry-level shape of `clean_uv`.
- Resolved 2026-09-25, by the user: nothing schedules `sys-cleanup`, the user runs it by hand each morning. "Daily" throughout this note, and "daily, unattended" in § Rejected paths, mean that run, not a scheduler; a check the same day found no user crontab, no systemd timer (system or user) and no `/etc` cron or anacron entry naming it. The `clean_rv` race deferred that day rests on this, and becomes likelier if a scheduler is ever added.
- Claude Code removes a plugin version it marked `.orphaned_at` 14 days later, as long as `installed_plugins.json` records an install (https://code.claude.com/docs/en/plugins/loading.md, read 2026-12-08). This plan held that such a native sweep means the detector should not report them, and `sys-orphans` still did that day, 40 of them: dropping the class is undecided.

## Blockers

Step 9 is open on two conditions a command can check.
First, `sys-orphans` reports no entry under "venvs whose interpreter is gone": it reported five on 2026-10-17, `crpv-hyperprogression` (592 MiB), `crpv-ciclo` (640 MiB), `py-edscrib` (385 MiB), `transcribe` and `etude-marche` (104 KiB each), each carrying its own `rm -r` line and none sitting under `plugins/cache`.
Measured 2026-12-06: four remain (`crpv-ciclo` is no longer orphaned: rebuilt on 2026-10-18 onto cpython 3.14, its interpreter resolves), and the user left them in place the same day, their projects being dormant: this condition holds open until one of those projects wakes or the user drops it.
Second, every row of § "One-shot, by hand with approval" is reclaimed with the user or dropped.
Measured 2026-12-08, six rows are gone from disk: the `default-java` Oracle tree (the path resolves to `java-21-openjdk-amd64`), `protonmail/bridge-v3`, the duckdb row, `~/.config/Positron/logs`, R 4.6.0 and `org.freedesktop.Sdk 25.08`. Only the first has a dated trace, purged 2026-09-13 per `_meta/notes/dev/rjava-libjvm-fix.md`.
