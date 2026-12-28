# DESIGN-ANDROID-LINUX.md

Design note for a Linux shell and filesystem on the Android phone `ju-DG`, reached over SSH from `ju-TP`, decided 2026-12-28.
The tool choice (Termux from F-Droid, `proot-distro`, `sshd` in the Termux layer) is settled by `.agents/reco/RECO-ANDROID-LINUX.md`, which holds the Android 12 findings this design rests on: read it first.
This file is tracked in a public repository: it never holds an address, a serial number, a package list, a key fingerprint or an account name.
Nothing is installed or configured on the phone as of this note, and the phone model and Android version are as the user stated them, never read from the device.

## The phone is a two-layer host: `sshd` in Termux started by hand, a Debian or Ubuntu guest beside it

Decision: four choices, each below with its reason and what it rejects.

- A. `sshd -D` runs in a foreground Termux session started by a gesture on the phone, never at boot, behind a measurement ladder that touches Android last.
- B. Two layers with separate homes: Termux holds `sshd` and its keys and stays almost bare, the guest has its own regular-user `$HOME`, and `proot-distro login` runs with `--isolated`.
- C. The dotfiles reach the guest by `git clone` of the public repository and `stow`, the precedent of `_meta/notes/system/dotfiles-bootstrap.md`.
- D. `ju-TP` addresses the phone through its own default gateway, valid while the phone is the hotspot.

Why a note: the decision constrains later sessions (the ladder order, the isolation default, the absence of a boot hook), and anyone who missed the conversation would propose `Termux:Boot`, `--shared-home` or a `.local` name again.

## Axis A: a gesture starts `sshd`, and the ladder stops as soon as a rung is enough

Mechanism: Termux's sshd runs in the foreground of a dedicated session (`sshd -D`, the mitigation of the termux-packages wiki page "Termux-execution-environment", which holds only if the killer is disabled).
A rung is taken only when the one before it measured a failure, and every adb command is the user's to authorize, as in `.agents/plan/PLAN-PHONE.md`.

1. Baseline with no change to Android: Termux in use, screen on and screen off, how long a session lives.
2. Termux exempted from battery optimization in Android's settings, and `appops` read for Termux (`PLAN-PHONE.md` restricted `RUN_ANY_IN_BACKGROUND` on several applications; Termux must not be among them).
3. A wake lock acquired from Termux. Weak evidence: Termux issue #5150 reports kills despite one (Android 15).
4. `max_phantom_processes` raised over adb with the command of Termux issue #2366, then read back with `device_config get` after a reboot and a few minutes later.
5. Only if the value reverts: Google Play services decides it. Absent, nothing resets the value and rung 5 is moot. Present, re-apply by hand once; `device_config set_sync_disabled_for_tests persistent` is weighed only at the second reversion, by the user, because it freezes the device's flag sync until re-enabled and the RescueParty and rollback side effect rests on a summary of the maintainer's reference doc, not a verbatim read.

What happens when a long-running shell is killed anyway:

- Nothing long-lived depends on a process. State lives in files of the guest, which persist. `tmux` absorbs a dropped connection; whether it survives a kill of the Termux app is unmeasured, so nothing relies on it.
- Diagnosis from `ju-TP`: a refused connection means the phone answers and `sshd` is gone; a timeout means the phone sleeps, left the network, or the gateway is not the phone.
- Recovery is one gesture: open Termux and start `sshd -D` again. No automatic restart exists.
- The design does not promise to survive sustained CPU load, since the CPU-based kill cannot be disabled on Android 12 proper (RECO, consensus line). Such jobs belong on `ju-TP` or `ju-TP2`.
- Stop rule: if the ladder does not hold a session, record the measurement and fall back to Complete Linux Installer, the cheap second try of the recommendation. No further mechanism is stacked.

Rejected:

- **`Termux:Boot` with `termux-services` (runit).** One more application, a detached daemon (the wiki says detached daemons are likelier to be killed), and a termux-services issue reports `sv-enable sshd` dying overnight. It would also leave `sshd` up on every network the phone joins without a human present.
- **No Android change at all.** Kept as rung 1 only: whether it suffices is unmeasured, so it cannot stand as the decision.

## Axis B: `sshd` and its keys never share a home with the dotfiles

Mechanism: the guest is a regular-user Debian or Ubuntu with its own home, so the bootstrap's `$HOME` assumptions hold.
`ju-TP` gets `Host ju-DG` (the Termux layer, the recovery path) and `Host ju-DG-linux` (a `RemoteCommand` into the guest), so a broken guest never cuts access to the layer that can repair it.

`--isolated` is the default of every `proot-distro login`, for two measured reasons from its README ("Host bindings (Termux, default mode)"):

- Without it the guest binds `/sdcard`, where every Syncthing folder of the fleet lives: a `rm` in the guest would propagate to the other machines.
- Without it the guest binds the Termux app's whole data directory, so the guest could rewrite Termux's `authorized_keys` and host keys.

A bind is added later and by name when the Syncthing chantier needs one; the change is reversible.

Rejected:

- **`--shared-home`.** One home, but the Debian-oriented dotfiles overwrite Termux's configuration, whose paths live under `$PREFIX` and are not FHS, and the recovery layer stops being independent.
- **`sshd` inside the guest.** Settled against by the recommendation.

## Axis C: the dotfiles arrive by clone, so the phone cannot push and needs no Syncthing

Mechanism: `git clone` of the public repository over HTTPS in the guest home, then `stow` of a chosen package set, never `--adopt` (`dotfiles-bootstrap.md`).
The phone stores no credentials, so it cannot push by accident, and an update is a `git pull` on demand.
Cost: only committed state arrives.

The package set is an open point below. The starting reference is the table of section 5 of `_meta/notes/system/wsl-init-tuto.md` minus the graphical applications, beginning with `bash` and `git`; `ssh` only if a client key is created on the phone.

Rejected:

- **Binding the Syncthing `dotfiles` folder of `/sdcard`** (the `ju-TP2` precedent, receive-only). It needs a bind of `/sdcard`, which is `noexec`, and ties the phone to the hand-copied `.stignore` of `ju-DG` that `reference_syncthing_ghost_records.md` documents and the brief puts out of scope.
- **`rsync` pushed from `ju-TP`.** Carries uncommitted state, but depends on the internal layout of `proot-distro`'s rootfs directory.

## Axis D: while the phone is the hotspot, its address is `ju-TP`'s default gateway

Mechanism: a `ProxyCommand` in the `Host ju-DG` block of `ssh/.ssh/config` connects to the default gateway of `ju-TP` on the `sshd` port.
No address is written anywhere, and nothing runs on the phone for it.
`HostKeyAlias ju-DG` makes a wrong gateway fail loudly under `BatchMode`, the same alias idiom as `ju-TP2` in `DESIGN-SSH.md`.

Why not a name: no responder exists in the Termux package set. `avahi`, `nss-mdns`, `mdnsd` and `dnsmasq` returned 404 under `packages/` of `termux/termux-packages` on 2026-12-28, a weak proof of absence since it covers only the paths tried. An `avahi` inside the guest is unmeasured, and `proot` lacks reliable netlink.

Rejected:

- **A `.local` name as in `DESIGN-SSH.md`.** Kept as a probe to run once on the device before the idea is dropped for good.
- **Tailscale.** Rejected by `DESIGN-SSH.md`, and nothing here changes its cost.
- **A reverse tunnel from the phone.** It inverts the addressing problem and adds a persistent client exposed to the same kills.

## Where the phone differs from `DESIGN-SSH.md`

Verified 2026-12-28 in `termux/termux-packages`, package `openssh`:

- The default port is patched to 8022 (`servconf.c.patch`), not 22 or 2222.
- On Android the server uses the current user whatever name the client supplies (`auth.c.patch`, written against OpenSSH 9.5p1 while the package stood at 10.6p2 on 2026-12-28, so whether it still applies is unverified), so the `User` line of `Host ju-DG` carries no Android account name. Re-read on the device before relying on it.
- The package creates `etc/ssh/sshd_config.d`, referenced by an `Include`, so a key-only drop-in has the same shape as `10-key-only.conf` on `ju-TP`.
- No equivalent of the `ssh.socket` filter on private ranges exists, since Termux has no systemd. The pre-authentication surface is open on any network where `sshd` runs. It is bounded by the gesture start (no daemon at boot) and by key-only authentication, with password authentication never enabled, not even for a first key copy.
- The public key of `ju-TP` (`id_ed25519_lan`) is pasted into the Termux `authorized_keys` by hand. It is a public value, so any channel does.

## Open points

- Free storage, the real ABI, whether the ROM ships Google Play services, and whether `max_phantom_processes` holds across a reboot and minutes after it: all need the device, with the cable re-authorized (`PLAN-PHONE.md`, "Residual").
- Whether the DOOGEE ROM adds a vendor background killer: unmeasured.
- The Linux distribution, Debian or Ubuntu: not decided here; decided at the implementation with the free storage measured.
- The dotfiles package set on the phone.
- Addressing when `ju-TP` and the phone are both clients of another router: not designed. The gateway is then not the phone and its address has to be read on the phone.
- A `.local` probe from `ju-TP` against the phone on its own hotspot.
- Whether a `RemoteCommand` into the guest serves a non-interactive `ssh ju-DG-linux '<command>'` as well as an interactive session, and which `RequestTTY` it needs: unmeasured.
- Whether `tmux` in the guest survives a kill of the Termux app: unmeasured.
- Wireless adb while the phone is the hotspot: untested, as in `PLAN-PHONE.md`.
- Syncthing sync of the Linux home and the hand-copied `.stignore` of `ju-DG`: a later chantier, filed nowhere beyond the recommendation's out-of-scope line.
