---
name: reference_btop_manual_install
description: btop 1.4.8 hand-installed from the release tarball (2026-12-06), outside every update routine; no GPU box and no CPU watts, both accepted
metadata:
  type: reference
---

btop 1.4.8 sits in `/usr/local/bin/btop`, installed by the user from `btop-x86_64-unknown-linux-musl.tar.gz` (`make install`, then `chown -R root:root` on the binary and `/usr/local/share/btop`, then `setcap cap_perfmon=+ep`).
`cp -p` in the Makefile keeps the extracted files' owner, so the `chown` and a fresh `setcap` (chown clears the capability) are part of every reinstall.

It belongs to none of the four routines in [[reference_tool_update_routines]]: the release ships no `btop-installer.sh` (so not `devtools-update`), it is neither a crate nor a uv tool, and `apt` does not own it (the repo candidate is 1.3.0, never installed).
Updating means repeating the download, sha256 check against the GitHub `digest` of the asset, extract, install, chown, setcap.

Measured 2026-12-06 on the Ubuntu 24.04 laptop (Intel Iris Xe, no NVIDIA or AMD):
- **No GPU box**: the release binaries are built `GPU_SUPPORT=false`, Intel included. Showing it needs a source build with `g++-14` (24.04 ships gcc 13) and `lowdown`.
- **No CPU watts**: btop reads `/sys/class/powercap/intel-rapl:0/energy_uj` as a plain file, root-only `0400`; `cap_perfmon` does not bypass file modes. Ubuntu restricts it on purpose (PLATYPUS).

**Why:** the user accepted both gaps ("ok") after the recommendation to keep the install as is and not loosen `energy_uj`.
**How to apply:** do not propose a source build for the GPU box, a `chmod` on `energy_uj`, or a `sys-update` module for btop unless the user raises a new need; the battery already reports system watts.
