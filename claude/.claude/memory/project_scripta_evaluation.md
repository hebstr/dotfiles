---
name: project_scripta_evaluation
description: Scripta (rizzonicola/Scripta) trialled 2026-12-28 as an Obsidian replacement with its self-hosted sync: Android and server passed, the Linux client keeps no session; ticket not filed; what to rerun and the install and sync constraints measured
metadata:
  type: project
---

Scripta 1.3.3 (Flutter, local-first Markdown notes, optional sync through the separate `rizzonicola/Scripta-backend`) was trialled on 2026-12-28 as an Obsidian replacement. Verdict: paused, not adopted, and not rejected. The Linux client keeps no session on `ju-TP`; the tracked row, with the observed key sequence, is in `~/dotfiles/.agents/plan/PLAN-DEFERRED.md` (Scripta row, 2026-12-28).

**Why:** the user wanted to test sync between the Linux desktop and the Android phone `ju-DG`. Push, pull and a last-write-wins conflict passed between the Android client and the server through a Cloudflare quick tunnel; the Linux client never got past login. The ticket upstream is not filed ("on verra plus tard"), and the user will decide when.

**How to apply:** when Scripta comes up again, do not rebuild the test bed from scratch.

- Reading the keyring item for the retest (trigger and steps are in the deferred row): a Python `secretstorage` or `gi` Secret read of `io.github.scripta.Scripta/FlutterSecureStorage`, printing key names only, never values. Healthy means `scripta_session_v1` stays; the defect means only `scripta_server_url` is left after login.
- Install shape: the user chose the AppImage in `~/.local/bin` over the Flatpak for CLI launch, with manual updates, outside the routines of [[reference_tool_update_routines]]. Neither the Flatpak bundle (no remote, not on Flathub) nor the AppImage (no zsync, no update info) can update itself.
- Client facts: it refuses `http://` to any host but `localhost`, `127.0.0.1` and `::1` (`cleanServerUrl`), so a phone needs HTTPS (or `adb reverse` with a loopback URL, never tried: no device showed in `adb devices`). The Linux tarball ships without the executable bit. Notes live in SQLite, not in files, so it imports Markdown and is not an editor of a vault of `.md` files; the Flatpak mounts `$HOME` read-only.
- Server facts: no release binaries. It builds with Go 1.26.12 exactly, CGO and `gcc` (no Docker or Podman on `ju-TP`). Accounts are created from `/admin`, whose session cookie is `Secure`, so `curl` over plain HTTP must pass the cookie by hand. `--data-urlencode "x@file"` keeps the file's trailing newline and fails a password check; read it with `$(cat file)`. Behind a tunnel the server needs `TRUSTED_PROXIES=127.0.0.1` and `TRUSTED_CLIENT_IP_HEADER=cf-connecting-ip`, or every client shares one login rate limit.
- Sync semantics measured: last write wins per note, the older edit is lost with no merge and no warning. A tombstone reaches only a device whose cursor predates it; cursor 0 returns the active state.
- The phone app is still configured against a tunnel URL that no longer exists; it holds the test notes locally and is the user's to log out or clear.

The quick-tunnel measurements (WARP connected, `--allowed-mail` needing a browser) are in the Cloudflare quick tunnels row of the same deferred list.
