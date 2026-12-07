# Lua toolchain install: StyLua + lua-language-server

Installed on 2026-07-20, condensed on 2026-12-06 from a replayed trace to the layout and the one upstream oddity.
Since then `bin-update/.local/bin/lua-toolchain-update` (the `lua-toolchain` module of `sys-update`) installs and updates both tools and always tracks the latest release: the versions pinned in the original trace (StyLua v2.5.2, lua-language-server 3.18.2) were for reproducing that one install, not a policy.

Installs the two binaries backing the Lua lint/format gate (`rules/lua.md`).
StyLua is a single prebuilt binary; lua-language-server ships as a runtime tree with a launcher script.
Both come from upstream GitHub releases (apt lags), linux x86_64/x64, into `~/.local/bin` (already on the PATH).

## Layout

- `stylua` is the self-contained binary at `~/.local/bin/stylua` (zip asset `stylua-linux-x86_64.zip`, installed with mode 0755).
- `lua-language-server` is a runtime tree under `~/.local/share/lua-language-server/` (asset `lua-language-server-<ver>-linux-x64.tar.gz` extracted there), with a launcher symlink `~/.local/bin/lua-language-server` to its `bin/lua-language-server`.

## Upstream oddity

LuaLS self-reports `3.18.2-dev` for the `3.18.2` release tag: that is the upstream build string of the release, not a nightly.
A version check that parses the self-reported string has to tolerate the `-dev` suffix (`installed_semver` in `lua-toolchain-update` does).

Next: wire `.luarc.json` + vendored LuaCATS stubs in quarto-hebstr-doc (PLAN-LUA step 2).
