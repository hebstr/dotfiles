# RECO-ANDROID-LINUX: a terminal and a Linux filesystem on ju-DG, without root

Researched 2026-12-28 with `/workflow:reco`.
Phone as stated by the user (not read from the device): DOOGEE `DOOGEE-S89-EEA`, Android 12.
This file is tracked in a public repository: it holds no serial number, package list or account name.
Out of scope here, owed to a later chantier: syncing the Linux home with the fleet (`ju-DG`'s hand-copied `.stignore`).
The implementation design (SSH from `ju-TP`, dotfiles on the phone) is `.agents/design/DESIGN-ANDROID-LINUX.md`, decided 2026-12-28.

## My take

Written before any agent ran, from training data alone.
Termux (F-Droid build) with `proot-distro` is the best fit: maintained, a persistent home, `/sdcard` through `termux-setup-storage`, a native `sshd`.
Android's native Linux terminal needs recent Android and virtualization hardware, so it should be excluded on an Android 12 DOOGEE.
Acode is an editor and should not compete with a distribution installer.
The Android 12 risk expected: the phantom process killer, to be confirmed or dropped by the research.

## Tradeoffs

- Termux + proot-distro has the most documentation, and the most documented failure modes.
  Its own README warns "Termux may be unstable on Android 12+".
  Its last tagged app release is 19 months old (`v0.118.3`, 2025-05-22) while the repository still takes commits (last push 2026-12-19).
- Complete Linux Installer is one app with a foreground service, a CPU wakelock, a one-tap OpenSSH server and 8 distributions, but with `sshd` running inside proot and almost no field evidence (no independent comparison with Termux found, no report on Android 12).
  Open bugs on 2026-12-28 include `sudo` not working (#87) and host files not listable (#89), bodies not read.
- Acode does ship a real Alpine terminal (proot), so the premise "it is only an editor" is partly wrong, but it offers Alpine only (`apk`, musl), no choice of distribution, and nothing found on running an `sshd`.
- Android 12 background limit: all three proot candidates share it.
  It is the 32-process "phantom process" trim, system-wide, plus a kill on excessive CPU.
  On Android 12 proper only the 32 limit can be raised, over adb; the CPU kill cannot be disabled.
  Whether the raised limit holds on the DOOGEE ROM is unsourced.
- The native Linux terminal is not a candidate: Android 15 QPR1 or later, on devices where the vendor enabled AVF (Pixels listed).

## What the official documentation says

Native terminal (excluded):

- Android 15 release notes: "Starting with Android 15 QPR1, you can try the experimental Linux terminal app that's available on select devices", listing Pixel 7 and later, "where the Android Virtualization Framework (AVF) is enabled". https://developer.android.com/about/versions/15/release-notes
- AOSP: "The Linux development environment is available on select devices and runs in a non protected virtual machine." and "AVF is supported only on ARM64 devices." https://source.android.com/docs/core/virtualization/usecases and https://source.android.com/docs/core/virtualization
- No DOOGEE statement found either way; exclusion rests on Android 12 plus the above.

Android 12 background limits:

- Google's own Android 12 behavior-changes page for all apps has no mention of phantom processes or a child-process limit (page read in full, 2026-12-28). https://developer.android.com/about/versions/12/behavior-changes-all
- The Termux README documents it: "NOTICE: Termux may be unstable on Android 12+." and "Android OS will kill any (phantom) processes greater than 32 (limit is for all apps combined)", also "kill any processes using excessive CPU", and "An option to disable the killing should be available in Android 12L or 13". https://raw.githubusercontent.com/termux/termux-app/master/README.md
- Android 12 command, verbatim in a Termux maintainer's comment: `adb shell "/system/bin/device_config put activity_manager max_phantom_processes 2147483647"`.
  His caveat: "this will only help prevent trimming, processes using excessive CPU will still get killed."
  Persistence: "The setting seemed to survive on reboot but after a while got set back to default 32" (another commenter), with `device_config set_sync_disabled_for_tests persistent` as the counter-command.
  https://github.com/termux/termux-app/issues/2366 (opened 2021-10-29)
- The maintainer's reference doc gives the default 32 and the 12L beta 3 switch.
  The command text and the "no setting disables the CPU kill on Android 12" sentence were seen only in a model summary of that page, not verbatim; the Play services attribution of the config reset likewise.
  https://github.com/agnostic-apollo/Android-Docs/blob/master/en/docs/apps/processes/phantom-cached-and-empty-processes.md
- Daemons: "These daemons have a higher chance of getting killed since there are no longer attached to the app process"; running `sshd -D` in the foreground helps "assuming phantom process killer has been disabled". https://github.com/termux/termux-packages/wiki/Termux-execution-environment
- `/sdcard` is mounted `noexec` (same wiki): files there cannot be executed by path.

Candidates:

- Termux: F-Droid and GitHub builds are the supported ones, Android 7 or later; the Play build is "under development and has missing functionality and bugs" (README above).
  `proot-distro` v5.12.0 released 2026-12-21, last push 2026-12-24 (`gh api`). https://github.com/termux/proot-distro
  Its README: rootfs under `$TERMUX__PREFIX/var/lib/proot-distro/`, `backup` and `restore` as TAR archives, `/sdcard` and `/storage/emulated/0` among the default bindings (`--isolated` skips them), `--shared-home` binds the Termux home.
  Limitations (from a summary, not verbatim): ptrace-based, no real root, no namespaces.
  The Termux wiki (`termux-setup-storage`, remote access, wake lock) was unreadable behind bot protection: those points are not sourced from the wiki.
- Complete Linux Installer: PRoot, "without requiring root permissions"; Ubuntu 26.04, Debian 13, Fedora 45, Alpine, Arch ARM, Kali, Void, Trisquel.
  "Automatic mounting of Android storage (`/sdcard`)", "OpenSSH Server", ".tar.gz container backup export/import", and "Android Foreground Service with CPU WakeLock keeping ... SSH sessions ... alive when the app is minimized".
  Its own limit notice: "Android's Phantom Process Killer or aggressive OEM battery optimization can terminate PRoot/VNC processes in the background", with battery-optimization exemption as the only remedy given.
  F-Droid: 1.11.0 added 2026-12-23, Android 7.0 or newer, no anti-features; GitHub release 2026-12-17; 11 open issues on the issues page.
  https://github.com/devwithzachary/LinuxOnAndroid and https://f-droid.org/packages/com.devwithzachary.completelinuxinstaller/
- Acode: "full Linux terminal environment using proot with Alpine Linux", "Only Alpine Linux packages are supported", internal storage needs All Files Access and "Only works on Android 10+", "runs as a foreground service", Backup and Restore in Terminal Settings.
  F-Droid 1.13.11 (2026-12-23), GitHub release v1.13.12 (2026-12-27), minimum Android given inconsistently (8.0 in the version block, 7.0 in the body).
  https://docs.acode.app/user-guide/terminal and https://f-droid.org/packages/com.foxdebug.acode/

Hardware:

- One spec database (stale release field, disclaimer on accuracy): MediaTek MT6779 Helio P90, 2x Cortex-A75 and 6x Cortex-A55, 8 GB RAM, 128 GB plus microSDXC, Android 12. https://devicebeast.com/index.php/phones/s89
- arm64 is inferred from the core names, not stated; all four candidates ship arm64-v8a builds.

## What the community recommends

- Consensus (4 independent pages: Termux issue #2366, the maintainer's doc, Andronix docs, ivonblog): Android 12 trims phantom processes beyond 32; on 12 proper the `max_phantom_processes` command is the workaround, the 12L/13 `settings` flag does not apply; the CPU kill stays.
  Divergence on persistence: one source says it survives a reboot, another says it reverted later; the sync-disable command is the documented remedy, with a side effect on RescueParty and rollback until sync is re-enabled (maintainer's doc, from a summary).
- `sshd` in Termux: a termux-services issue reports `sv-enable sshd` dying overnight, with `sshd -D` in a dedicated foreground session as the workaround; another comment says `sshd` must be restarted after switching network.
  A homelab write-up combines `termux-wake-lock`, Termux:Boot and the adb limit raise.
  Both pages were read by the community agent only, not re-fetched: https://www.github.com/termux/termux-services/issues/22 and https://terrich-hash.github.io/homelab/servers/termux-optimizations
- `termux-wake-lock` and battery exemption alone do not prevent the kills: Termux issue #5150 (Android 15) reports kills despite a wake lock.
- No Reddit thread was reachable, so "Reddit consensus" is not established.
- No independent comparison of Complete Linux Installer or Acode against Termux exists in what was found; the Acode-vs-Termux page is the vendor's own.
- Nothing found on the DOOGEE S89 ROM (Play services present or not, vendor battery killer).
  One single-user report of a different Doogee model on Android 10 killing background apps: plausible risk, unmeasured.
- Rootfs sizes for Debian, Ubuntu or Alpine: no figure found.

Contradiction between agents, resolved: one agent called Complete Linux Installer "young"; the repository dates from 2020-12-27, so that was dropped.

## Final recommendation

Install Termux from F-Droid and use `proot-distro` for the Debian or Ubuntu userland, running `sshd` in the Termux layer rather than in proot.
Justification: it is the only candidate with a maintained terminal outside proot, a documented `sshd` path and a documented Android 12 workaround, and the other proot candidates carry the same Android 12 exposure without the field evidence; confidence medium, because no source tests any of this on the DOOGEE ROM and the Android 12 CPU-based kill cannot be disabled.
Complete Linux Installer is the cheap second try if Termux's two-layer setup proves too heavy (one app, wakelock built in); Acode and the native terminal are out.

## Checks that need the device (nothing run yet)

- Free storage, since the 2026-12-20 cleanup partly refilled: `adb shell df` (`PLAN-PHONE.md`, section "Residual": USB debugging was still on at closure with its authorizations revoked, `adb devices` reading `unauthorized`, and the user was to turn it off; re-authorize the cable, or re-enable it if it was turned off).
- Real ABI: `adb shell getprop ro.product.cpu.abi`.
- Whether the ROM ships Google Play services (it decides whether `device_config` is reset after boot), and whether `max_phantom_processes` holds across a reboot and a few minutes after it.
- Whether the DOOGEE ROM kills background apps beyond stock Android (vendor battery setting).
