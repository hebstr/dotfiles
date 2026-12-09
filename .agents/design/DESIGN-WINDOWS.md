# Windows cleanup and configuration extend the existing tools

Decided 2026-09-18, the chantier built and committed 2026-09-19 (`75b9787`, `1342993`, `014dc57`).
`PLAN-DEFERRED.md` cites "point 3" and "step 2" of the two numbered lists below, so neither is renumbered: an executed item keeps its ordinal and reduces to one line.

## The decision

Windows disk cleanup is `win-cleanup`, a standalone script, and `sys-cleanup` is not touched.
The first arbitration reached the opposite conclusion and the user overruled it the same day, which makes the duplicated measurement and reporting machinery an accepted cost rather than the disqualifier it had been.
Nothing signals the second site when the first changes, which is the standing cost: about 120 lines are copied rather than imported, chiefly `bytes_of`, `format_bytes`, `record` and the argument parser, while the removal helpers have since diverged (`purge`, `purge_contents` and `purge_older_than` here against `run_or_dry` in `sys-cleanup`).

Windows configuration is `win-config`, copying the shape of `gnome-config`, which stores settings as data rather than as code: the registry is the same key-value store under another name, so its three verbs transpose onto `reg.exe`.
The tool owns reproducibility and the user owns the choices: the user configures Windows through its own interface, and the three verbs only capture that result, compare against it and reinstate it after a reinstall.

Three parameters were settled with the user the same day, before the design was arbitrated:

```
| Parameter | Decision | What it excludes |
|---|---|---|
| Elevation | Modules declare whether they need admin, on the model of `sys-cleanup`'s `SUDO_MODULES`; one UAC prompt per run | A scheduled task running as SYSTEM, and a strictly unelevated tool |
| Configuration scope | Reversible settings only: telemetry, startup entries, Explorer suggestions, indexing, Explorer display | Services, scheduled tasks, and removal of preinstalled UWP applications |
| Entry point | bash, from WSL | A native PowerShell module |
```

The admin modules queue their commands into one elevated batch, and a marker file written by that batch is what reports it back, an elevated process returning no output to the originating pipe.
Two reasons `win-cleanup` acts on, carried over from its code on 2026-12-09 and not re-measured since: `purge` ignores a failed `rm` because Windows holds a cache file open while its owner runs, so a locked entry is expected rather than a module failure; and `process_running` matches the image name in `tasklist.exe` output, never its "no task is running" message, because that output is localized.

What each half leaves out, and why the code cannot say so.
Steam's `downloading` is left alone: it holds the partial data of paused or queued updates, several gigabytes at times, which survives closing Steam, and emptying it restarts those downloads from zero.
Steam's `depotcache` is left alone too: dropping its manifests only forces a re-download at the next integrity check, for about ten megabytes (carried over from the code on 2026-12-09, not re-measured).
The telemetry level is out of scope: it lives under HKLM, while every domain `win-config` carries sits under HKCU, so reaching it would put elevation back into a tool that otherwise never needs it.
Two HKCU roots that every debloating guide names were checked and dropped because this installation does not carry them, `HKCU\Software\Microsoft\Siuf\Rules` and `HKCU\...\Explorer\Serialize`.

## What this machine's `/mnt/c` imposes

Measured 2026-09-18 on `ju-TP2`, Windows 11, PowerShell 5.1.26100.9444, where `%LOCALAPPDATA%` is `C:\Users\julien\AppData\Local`.

`/mnt/c` is mounted `9p` as `drvfs` with no `metadata` option, which has three consequences for anything written there: `chmod 600` reports back as `rwxrwxrwx`, the filesystem is case-insensitive, and an `inotify` watch is accepted while no event is ever delivered, including for a write made from WSL itself.
Small-file throughput is roughly 100 times slower than ext4.
`_meta/notes/system/wsl-init-tuto.md` carries the Syncthing consequences of that insensitivity and of the undelivered events in their weaker form, no event from a Windows application, where the measure here found none even from WSL.

`reg.exe export` succeeds from WSL to a user-writable Windows path and fails on `C:\` without elevation, which is why the transfer file sits under `%LOCALAPPDATA%\Temp` rather than beside the profiles.

Disk state at the time: 445.7 GB used and 507.2 GB free on `C:`, the only volume, 316.25 GB of it `steamapps\common` (Red Dead Redemption 2 at 119.47 GB leading).
The reclaimable total was about 8.7 GiB, 1.7 % of the free space, so recurrence and hygiene drive this work rather than disk pressure.
One target held 7.0 GiB of that 8.7, `%LOCALAPPDATA%\NVIDIA\DXCache`, and `%LOCALAPPDATA%\Temp` 1030.5 MiB; the six others were each under 200 MiB.
`hiberfil.sys`, `pagefile.sys` and `swapfile.sys` exist and their size is unreadable without elevation.

## The paths that were opened and closed

**Windows modules inside `sys-cleanup`.** Argued for first, on the precedent of `update_positron` in `sys-update`, which ships to machines that must never get the application and reports `skipped` there.
Closed by the user: `sys-cleanup` is shared with a machine that has no Windows side and no use for the modules, and editing it from here would put the change in the path of every incoming update to that file.

**A bash orchestrator pushing a PowerShell payload over stdin.** Closed by measurement.
The payload was justified by the cost of measuring sizes across `/mnt/c`, and the targets turn out to hold 41, 374, 230 and 3 files, so `bytes_of` serves them in under half a second.

**Building nothing for the cleanup half.** A real candidate, given 8.7 GiB against 507 GB free and a shader cache the driver rebuilds on its own.
Closed because the extension costs about ten modules on top of machinery that already exists, which is cheap enough for a recurring hygiene gain.

**A curated list of applied settings for the configuration half.** Closed by `gnome-config`, which solves the same problem in this repository without an opinion list to maintain and without per-setting undo documentation.
It stays graftable later as one more domain.

**A `win-orphans` counterpart to `sys-orphans`.** Deferred rather than closed.
The premise is thin: one dead reference found on 2026-09-18, a `D:\SteamLibrary` entry in `libraryfolders.vdf` pointing at a volume that no longer exists.
Reopen it if the configuration work surfaces more.

## What stays open

**Where the Firefox `user.js` belongs.** The hardened `user.js` is stowed for Linux Firefox at `firefox/.mozilla/firefox/z24d9fn6.default-release/user.js`; the Windows profile `2ipjdvvh.default-release` has none, so Windows Firefox runs unhardened.
It fits neither half: it is a file rather than a cache or a registry key, `stow` cannot target it because `/mnt/c` drops permissions, and the profile directory name is specific to this installation exactly as its Linux counterpart is.
Three treatments stand without one being obviously better: a copy step inside a `win-config` module, a dedicated script on the `fira-code-install` model, or a single manual placement.

**How much the component store actually reclaims.** The elevation path is proven and the yield is not: the first real elevated run, `win-cleanup windows-temp` on 2026-09-18, reported `OK` and freed nothing, `C:\Windows\Temp` having measured 0 already.
`Dism.exe /Online /Cleanup-Image /StartComponentCleanup` takes minutes and interrupts badly, which is why it was left out of that run.

**Hibernation and fast startup.** `hiberfil.sys` exists and `powercfg /h off` would reclaim it, at the cost of disabling both hibernation and fast startup.
That is a configuration decision, not cleanup, and it was not taken.

**Whether a permanent lock would ever show in the report.** A running Firefox or Steam is caught by the process check, and the NVIDIA cache is the lock that holds: four `.nvph` files survive every pass with `Permission denied`, kept open by a running service, and `purge` swallows that by design, so a permanent lock would read as a successful pass.

**Non-ASCII registry values.** The round trip was verified end to end on 2026-09-18 against `HKCU\...\AdvertisingInfo`, flipping the live value and watching `diff` then `restore`, but a value carrying accents was never part of that check and remains the untested corner.

**`reg.exe`'s own error output under WSL.** Its text and encoding were never verified against the real binary, `ju-TP2` being unreachable over ssh the evening of 2026-09-19; the suite covers the relay against a stub only.

**The `restore` backup cannot be re-imported as is**, being filtered UTF-8 with LF endings: noted rather than fixed on 2026-09-19, since `restore` never deletes and a rollback would stay partial anyway.

## Import on `ju-TP`, 2026-09-19

Five defects found before the first commit; 1, 2, 4 and 5 were fixed the same day, test first for 2 and 5, and point 3 stays open.

1. Both scripts were mode 644, so the `~/.local/bin` stow links on `ju-TP2` would have pointed at files that cannot run directly. Fixed to 755.
2. `win-config` leaked one transfer directory per export, its `WIN_TMP` cache set inside a command substitution and so lost with the subshell before the `EXIT` trap could see it. The bats suite hid the leak, its teardown removing the fake `%LOCALAPPDATA%` the directories sat in.
3. The curation filters do not cover the churn actually dumped. In `content-delivery.reg`, everything after its first fifteen lines sits under `CreativeEventCache`, `CreativeEvents`, `Health` and `Renderers`, none matched by `Subscriptions|SuggestedApps`. `search.reg` carries rotating values on the root key itself (`SnrBundleVersion`, `BingFlightAssignments`, `WebView2Version`, `CortanaStateLastRun`), which `drop_keys` cannot reach since it drops whole blocks. `desktop.reg` carries `TranscodedImageCache` and a `PerMonitorSettings` key naming the monitor. So `diff` will report drift within days, and `restore` writes stale server payloads back.
4. `shfmt` spaced the unquoted `ADMIN_BEFORE[windows-temp]` into `ADMIN_BEFORE[windows - temp]`, fixed by quoting the keys; re-measured on shfmt 3.8.0 and homed in `rules/shell.md` § "Useful shfmt flags" on 2026-10-14.
5. The two `restore` bats tests wrote real `/tmp/win-config-backup-*` files that nothing removed; the backup now honours `${TMPDIR:-/tmp}`, which the tests point at a throwaway directory.

Sequencing agreed 2026-09-19 for what remains:

1. Done. `dump --stdout` keeps `ju-TP` the single writer, a `dump` on `ju-TP2` writing into a receive-only tree (`project_ju_tp2_receiveonly`).
   Two constraints the work left behind. A script meant for remote use names itself by its full path and cannot rely on `WSL_DISTRO_NAME` (`DESIGN-SSH.md` holds what an ssh session does provide); exporting it is harmful when wrong, since under a wrong distribution name interop refuses to start `powershell.exe` (`Invalid argument`, exit 1) and the script can only read that as `skipped (no %LOCALAPPDATA%)` on every module needing it.
   A dead drvfs link presents as the interop binaries being absent, and the `9p` mount can die in one terminal's mount namespace while an ssh session in another still reads `C:` fine.
2. Rebuild the filters (point 3) from two real dumps taken a few days apart, their difference being the noise. The untracked profiles dumped on 2026-09-18 serve as the first, so one more `--stdout` dump a few days on is enough; keep them until then: probably `CreativeEventCache`, `CreativeEvents`, `Health` and `Renderers` for `content-delivery`, and a value-level filter for the root key of `search`. Write that round to a separate directory, since either form of the redirection in `usage` would overwrite the profiles serving as the first. Still present and still the baseline, re-counted 2026-10-12: nine untracked `.reg` files under `_meta/profiles/windows/`, all dated 2026-09-18 14:34 and invisible to a search that skips ignored paths (`feedback_rg_misses_gitignored_trackers`).
3. Commit in two steps, the scripts and tests first and the `.reg` profiles only once re-dumped through the new filters. The second step is what remains: `4f69f56` gitignores the nine 2026-09-18 profiles through `**/*.reg`, a temporary rule decided 2026-09-19 to hold them until the next dump round, to be lifted in the same change that commits the re-dumped ones.
