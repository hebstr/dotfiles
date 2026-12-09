# Hardening of ju-TP, 2026-12-06

Outcome of a read-only security audit of `ju-TP` (Ubuntu 24.04.5, laptop on a phone hotspot), followed by the fixes below.
Everything here lives outside stow (`/etc`, group files, a user unit link) and needs `sudo`, so each step is recorded as a tilde fence and is not meant to be replayed blindly.

## Layout

The two drop-ins are versioned in `_meta/etc/`, mirroring their target path, and installed with `sudo install`, never linked.
A config read by root must not be a symlink to a file the user account can write: a compromised `julien` could otherwise rewrite `AllowUsers` or the sysctl values with root's authority.
Same convention as the warp-cake unit under `_meta/etc/` and `ssh-lan-server.md`.

## 1. sshd drop-in

`10-key-only.conf` (see `ssh-lan-server.md`) already sets key-only, no root login and `AllowUsers julien`.
`20-hardening.conf` adds `X11Forwarding no`, `MaxAuthTries 3` and `LoginGraceTime 20`.
The main `sshd_config` sets `X11Forwarding yes`, and the first value read wins: the `Include` at the top of the file loads the drop-ins first, so the `no` applies.

~~~text
sudo install -m 644 -o root -g root ~/dotfiles/_meta/etc/ssh/sshd_config.d/20-hardening.conf /etc/ssh/sshd_config.d/20-hardening.conf
sudo install -d -m 0755 /run/sshd
sudo sshd -t
sudo sshd -T | rg -i '^(x11forwarding|maxauthtries|logingracetime|passwordauthentication|permitrootlogin|allowusers) '
~~~

Observed: `x11forwarding no`, `maxauthtries 3`, `logingracetime 20`, `passwordauthentication no`, `permitrootlogin no`, `allowusers julien`.
`ssh.socket` runs with `Accept=no`: once `ssh.service` has started it rereads `sshd_config.d` only on `sudo systemctl try-reload-or-restart ssh.service`.
It had not started since boot on 2026-12-06, so the new file was read at the first connection.
`sshd -t` needs `/run/sshd`, absent until a first connection has started the service.

## 2. sysctl drop-in

Nine keys: no ICMP redirects accepted or sent, `log_martians`, `kexec_load_disabled`, `ldisc_autoload` off.
`accept_ra` stays at 1: setting it to 0 would drop IPv6 on wifi.
`kernel.kexec_load_disabled=1` stays until the next reboot once set.

~~~text
sudo install -m 644 -o root -g root ~/dotfiles/_meta/etc/sysctl.d/99-hardening.conf /etc/sysctl.d/99-hardening.conf
sudo sysctl --system
~~~

It loads after the existing `10-kernel-hardening.conf` without conflict.
After applying: github.com answered 200, the gateway answered ping, WARP stayed `Connected`, Syncthing and GSConnect connections held.

## 3. ufw

`ufw` was inactive (`ENABLED=no` in `/etc/ufw/ufw.conf`) although the unit is enabled: the unit only loads rules at boot.
The two SSH rules from 2026-09-19 were already stored in `user.rules`.
The rules are scoped to `wlp0s20f3` and the three private ranges, because the hotspot has handed out `172.30.227.0/24` and `10.45.248.0/24`.
`ssh.socket` keeps its own `IPAddressAllow` filter (`10-lan-only.conf`), which stays compatible.

~~~text
sudo ufw limit in on wlp0s20f3 from 10.0.0.0/8 to any port 22 proto tcp
sudo ufw limit in on wlp0s20f3 from 192.168.0.0/16 to any port 22 proto tcp
sudo ufw limit in on wlp0s20f3 from 172.16.0.0/12 to any port 22 proto tcp
for n in 10.0.0.0/8 192.168.0.0/16 172.16.0.0/12; do
  sudo ufw allow in on wlp0s20f3 from $n to any port 1716 proto tcp
  sudo ufw allow in on wlp0s20f3 from $n to any port 1716 proto udp
  sudo ufw allow in on wlp0s20f3 from $n to any port 22000 proto tcp
  sudo ufw allow in on wlp0s20f3 from $n to any port 22000 proto udp
  sudo ufw allow in on wlp0s20f3 from $n to any port 21027 proto udp
done
sudo ufw --force enable
sudo ufw status numbered
~~~

Observed: 18 rules, default deny incoming and allow outgoing, `Logging: on (low)`.
Ports: 22 (sshd), 1716 (GSConnect), 22000 and 21027 (Syncthing).
`before.rules` already accepts DHCP, ICMP and mDNS multicast (`224.0.0.251:5353`).
`user6.rules` holds no rule: IPv6 inbound is closed, and the `UFW BLOCK` lines from `fe80::` to port 21027 are IPv6 local discovery, harmless because Syncthing connects over IPv4.
`ufw` is rule state, not a config to copy: `user.rules` is not versioned, this section is the replay.

## 4. lxd group

`julien` belonged to `lxd` (root-equivalent) while LXD was not installed, neither deb nor snap.

~~~text
sudo gpasswd -d julien lxd
~~~

The running session keeps the group in its token until the next graphical login.

## 5. Syncthing

`syncthing.service` was installed but not enabled on `ju-TP`, so no sync ran after a boot.

~~~text
systemctl --user enable --now syncthing
~~~

Observed after the firewall rules: `ju-DG` connected as `tcp-client` to `10.45.248.137:22000`.

Reverted on 2026-12-07: the user does not want Syncthing started at login on `ju-TP`, and starts it by hand with `systemctl --user start syncthing`.
Every folder carries `rescanIntervalS=10` (default 3600), and on 2026-12-07 the daemon had averaged 87 % of one core since boot with the fans at full speed on mains power.
The user keeps the 10 s interval: leave it.

~~~text
systemctl --user disable syncthing
~~~

Observed: `is-enabled` reads `disabled`.

## 6. Superfluous services

No printer is configured (`lpstat` reads `No destinations added`), so `cups-browsed` discovers nothing.
`ModemManager` drove an Intel MBIM WWAN card (`8086:7560`) in state `failed`, with no SIM in use: the connection goes through the phone's wifi hotspot.
`disable` also removes the `dbus-org.freedesktop.ModemManager1.service` alias, which is what lets D-Bus start it on demand, so it does not come back by itself.

~~~text
sudo systemctl disable --now cups-browsed ModemManager
~~~

Observed: both `disabled` and `inactive`, `NetworkManager` and `cups` still active, github.com answered 200.
Undo: `sudo systemctl enable --now cups-browsed` for a network printer with automatic discovery, `sudo systemctl enable --now ModemManager` for a SIM in the WWAN card.
The `cups` snap runs its own copy of that daemon, and `openvpn.service` was a no-op: `ExecStart=/bin/true`, `/etc/openvpn/client` and `server` empty, no VPN connection in NetworkManager, which uses its own plugin.
Disabling it only stops it from auto-starting a legacy `/etc/openvpn/*.conf` dropped there later: its generator reads that path alone, and `openvpn-client@` and `openvpn-server@` units are independent of it.

~~~text
sudo snap stop --disable cups.cups-browsed
sudo systemctl disable --now openvpn
~~~

Observed: `snap services cups` reads `cups.cups-browsed disabled inactive` and `cups.cupsd enabled active`, `openvpn` is `disabled` and `inactive`, github.com answered 200.
Undo: `sudo snap start --enable cups.cups-browsed`, `sudo systemctl enable --now openvpn`.
`cloud-init` is left alone: `/etc/cloud/cloud-init.disabled` already exists (`cloud-init status --long` reads `boot_status_code: disabled-by-marker-file`), so its four enabled services and its hotplug socket do nothing (all `inactive`).

PPTP is broken cryptographically and no PPTP connection existed in NetworkManager, so its packages are removed (not purged, the `apt-get -s` simulation first):

~~~text
sudo apt-get remove -y network-manager-pptp network-manager-pptp-gnome pptp-linux
~~~

Observed: `dpkg -l` leaves `rc pptp-linux` (configuration files only), NetworkManager active, github.com answered 200.
OpenVPN stays usable without `openvpn.service`: `network-manager-openvpn` is installed, `nmcli connection import type openvpn file <file.ovpn>` then `nmcli connection up`, or `sudo systemctl enable --now openvpn-client@<name>` for a `/etc/openvpn/client/<name>.conf`.
A second VPN competes with WARP for the default route (`Mode: Warp`, table `65743`): untested, exclude the VPN server with `warp-cli add-excluded-host` or `add-excluded-route`, or `warp-cli disconnect` while it is up (which can leave names unresolved: `../network/warp-state.md`, "Diagnostic").
WireGuard is in the kernel (6.8) and NetworkManager 1.46 creates its connections; only `wireguard-tools` (the `wg` command) is not installed.

## Verified and not verified

Verified: DNS, outbound HTTPS, WARP, the GSConnect connection, the Syncthing connection to `ju-DG`, no `UFW BLOCK` outside IPv6 link-local in the 5 minutes after enabling.
Not verified: a new inbound connection initiated by the phone (GSConnect or Syncthing), an SSH login from `ju-TP2` after the drop-in, `ju-TP2` and `ju-GO` Syncthing links (not on the network at the time).

## Open

- Disk is not encrypted (plain ext4 on `nvme0n1p2`), Secure Boot is off and GRUB has no password. To settle at the 26.04 reinstall.
- Still enabled and unneeded: `apport` and `kerneloops` (crash reports), and a deb plus a snap CUPS running side by side.
- Third-party files: six world-writable files under `/usr/lib/proton-mail/resources/` (shipped that way by the package), orphan UIDs under `/usr/lib/node_modules/{ovsx,@vscode/vsce}/.../keytar` and `/usr/lib/jvm`.
- No `/tmp` or `/home` mount options (`nodev,nosuid,noexec`), no `auditd` or integrity checker.
- Passphrase on the four private SSH keys not checked.
- Root-only checks not run: `aa-status`, `sudoers` content, `passwd -S root`, `nft list ruleset`.
