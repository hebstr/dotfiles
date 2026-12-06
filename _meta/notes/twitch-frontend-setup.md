# Twitch desktop frontend setup, 2026-12-06

*2026-12-06T20:22:44Z by Showboat 0.6.1*
<!-- showboat-id: 1707aaa4-4ef8-453b-9692-d08132bb910c -->

Setup chosen on 2026-12-05 (Streamlink Twitch GUI, Streamlink, mpv, Chatterino) and confirmed by the user on 2026-12-06. Streamlink comes from uv, not apt, which the Streamlink install page marks as not recommended for Ubuntu. The `sudo` and GUI-launch steps are tilde fences with their observed output, never replayed by `verify`.

## 1. mpv and libfuse2t64 (apt)

~~~text
sudo -A apt install -y mpv libfuse2t64
mpv --version | head -1
apt-cache policy libfuse2t64 | head -3
~~~

Observed: `mpv 0.37.0`, `libfuse2t64` installed 2.9.9-8.1build1. apt also installed its `yt-dlp` 2024.04.09, which mpv only Recommends; the uv `yt-dlp` in `~/.local/bin` comes first on the PATH (see step 2).

## 2. Streamlink (uv tool)

Replayable proof; the install itself is not, since a re-run prints "already installed".

~~~text
uv tool install streamlink
~~~

Observed: `streamlink==8.6.3` and its dependencies, one executable.

```bash
uv tool list | rg -A1 "^streamlink"; streamlink --version; command -v streamlink yt-dlp
```

```output
streamlink v8.6.3
- streamlink
streamlink 8.6.3
/home/julien/.local/bin/streamlink
/home/julien/.local/bin/yt-dlp
```

## 3. Chatterino 2.5.5 (.deb)

The `.deb` is downloaded into an empty directory, then installed from the local file. No apt source, so no updates.

~~~text
gh release download v2.5.5 -R Chatterino/chatterino2 -p Chatterino-Ubuntu-24.04.deb
sudo -A apt install -y ./Chatterino-Ubuntu-24.04.deb
~~~

```bash
command -v chatterino; dpkg -s chatterino | rg "^(Status|Version)"
```

```output
/usr/bin/chatterino
Status: install ok installed
Version: 2.5.5
```

## 4. Streamlink Twitch GUI 2.5.3 (AppImage)

Downloaded into an empty directory, then installed into `~/.local/opt/streamlink-twitch-gui/`, a directory created for it: the repo has no AppImage precedent.

~~~text
gh release download v2.5.3 -R streamlink/streamlink-twitch-gui -p streamlink-twitch-gui-v2.5.3-x86_64.AppImage
install -d ~/.local/opt/streamlink-twitch-gui
install -m 755 streamlink-twitch-gui-v2.5.3-x86_64.AppImage ~/.local/opt/streamlink-twitch-gui/
~~~

```bash
test -x ~/.local/opt/streamlink-twitch-gui/streamlink-twitch-gui-v2.5.3-x86_64.AppImage && echo executable
```

```output
executable
```

First launch, from a terminal, to test the user namespace restriction (`kernel.apparmor_restrict_unprivileged_userns=1`). Not replayed: it opens a window.

~~~text
timeout 20 ~/.local/opt/streamlink-twitch-gui/streamlink-twitch-gui-v2.5.3-x86_64.AppImage 2>&1 | head -30
~~~

Observed: the process ran the full 20 s until `timeout` stopped it (exit 124). Three Chromium stderr lines (CBCM not enabled, an ELF `tag not found`, no AIA net fetcher) and no sandbox or namespace error. Whether `libfuse2t64` was needed was not tested, since it was installed beforehand. No process remained afterwards.

## 5. Menu launcher for the GUI

The AppImage ships no menu entry, so one was written by hand and, once checked, moved into the stow package `streamlink-twitch-gui` (`stow --no-folding -t ~ streamlink-twitch-gui`; `~/.local/share/applications` stays a real directory with one link per file). The package carries the `.desktop` and the two icons only: the GUI's settings sit in the Chromium profile `~/.config/streamlink-twitch-gui/` (`Default/Local Storage/leveldb`, next to the Twitch `access_token`), and Chatterino's `Settings/` holds default hotkeys and a window layout, so neither is versioned. The `.desktop` content is the AppImage's own `streamlink-twitch-gui.desktop`, extracted with `--appimage-extract`, with an absolute `Exec`, `Terminal=false`, and `Categories=Network;` alone: `desktop-file-validate` flagged `AudioVideo;Network;` as two main categories. The 48 and 256 px icons, extracted the same way, sit in `~/.local/share/icons/hicolor/`.

~~~text
~/.local/share/applications/streamlink-twitch-gui.desktop
  Name=Streamlink Twitch GUI
  Categories=Network;
  Exec=/home/julien/.local/opt/streamlink-twitch-gui/streamlink-twitch-gui-v2.5.3-x86_64.AppImage
  Icon=streamlink-twitch-gui
  Terminal=false
~~~

Observed: `desktop-file-validate` clean. Launch from the menu confirmed working by the user on 2026-12-06.
`Exec` names the AppImage version: replacing the AppImage by another version means editing that line.

## Outside `sys-update`

Covered: mpv (`apt`) and Streamlink (`uv-tools`). Outside every module: the Chatterino `.deb` (a local file, no apt source, so no updates), the AppImage (2.5.3 is maintenance only upstream, a bump is a manual download), and its launcher with the icons of step 5.

## Left to the user

Twitch login in the GUI, mpv as the player, Chatterino as the chat application. Done means: followed channels listed after login, one live stream playing in mpv, its chat opening in Chatterino. If the GUI does not find `~/.local/bin/streamlink`, set the path in its settings. The Chatterino preset looks for `chatterino`, which is `/usr/bin/chatterino`. The ad-skipping option stays off. Playback is anonymous: no `auth-token`.
