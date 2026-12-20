---
name: pak installs system requirements through sudo
description: pak::pak() runs sudo apt-get and vendor scripts for system requirements when sudo is cached; it reinstalled apt pandoc on 2026-12-16
metadata:
  type: reference
---

`pak::pak()` installs a package's system requirements itself, through `sudo sh -c apt-get ...` and even vendor install scripts, whenever it judges sudo usable without a password.
Its `sysreqs` setting (option `pkg.sysreqs`, env var `PKG_SYSREQS`) defaults to `TRUE` for root or for "password-less sudo" (`?pak::"pak-config"`); a sudo timestamp still valid at the time of the call appears to count as that.

Incident, 2026-12-16: `pak::pak("ggsql")` from a Claude session in `R-hebstr` ran the rustup install script as root and `apt-get -y install pandoc`, which put apt pandoc 3.1.3 back in `/usr/bin` beside quarto's 3.10 (`/usr/local/bin/pandoc`), breaking the one-pandoc rule of `rules/r.md`. R kept picking 3.10, the highest version winning, so nothing visibly broke. The user purged `pandoc` and `pandoc-data` the same day, leaving `/usr/local/bin/pandoc` alone on the PATH, and `/root/.cargo` and `/root/.rustup` (created 20:08 that day, `--no-modify-path`, so no root profile edit) were deleted.

**How to apply:** before a `pak::pak()` from an agent session, set `options(pkg.sysreqs = FALSE)` (or `PKG_SYSREQS=false`) so the requirements are printed rather than installed, and hand the printed system commands to the user. After any pak install, check `dpkg -l pandoc` and `which -a pandoc`.
