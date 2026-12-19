# bsky-sh-cli install (on trial)

*2026-12-19T14:19:46Z by Showboat 0.6.1*
<!-- showboat-id: 0481647a-4d69-4b54-ade7-737cc664820b -->

Installed 2026-12-19 on trial, to let agents read the followed accounts' posts and the user's own bookmarks on Bluesky.
It lives outside `sys-update`.
`--skip-config-path` keeps the installer from appending a `PATH` line to `~/.bashrc`, which is a stow link into this repository, and `--skip-rcfile-copy` leaves out an rc file that holds only comments.
The tool is therefore called by its full path.

The install itself is not replayed by `verify`:

~~~text
curl -sfL https://github.com/bills-appworks/bsky-sh-cli/archive/refs/tags/v0.21.1.tar.gz -o src.tgz
tar -xzf src.tgz --strip-components=1
sh install.sh --install-dir ~/.local/bsky_sh_cli --skip-config-path --skip-rcfile-copy --skip-confirm
Installation complete.
~~~

Every read needs a login, public content included (`ERROR: session is not found` otherwise).
`~/.bsky_sh_cli/` holds the session tokens once logged in: treat it as a secret and never print its files.
Removal: log out, revoke the app password in the Bluesky settings, then delete `~/.local/bsky_sh_cli` and `~/.bsky_sh_cli`.

The installed version:

```bash
~/.local/bsky_sh_cli/bin/bsky --version
```

```output
bsky (bsky-sh-cli) 0.21.1
```

Logged-in reads tested 2026-12-19, all with exit 0 in 1 to 2 seconds: `timeline`, `social --follows`, `author-feed --handle <handle>` and `bookmark --list`, each with `--output-json`.
Paging through bookmarks with `--next` was tested the same day.
Run the calls one after the other: the paging cursors live in the single session file.
Other accounts' bookmarks are private, and the API serves only the logged-in account's.
The `bluesky` skill uses the tool; its design is in `.agents/design/DESIGN-BLUESKY.md`.

