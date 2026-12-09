# Repair of the DNS file WARP restores on disconnect

*2026-12-09T01:19:37Z by Showboat 0.6.1*
<!-- showboat-id: 090c6f0c-860a-4a78-9735-ae16d55c32ce -->

On 2026-12-09, `warp-cli disconnect` left the machine without name resolution: WARP had saved its own generated `/etc/resolv.conf` as the file to restore.
The fix puts the `systemd-resolved` stub link back while the tunnel is down, so that the next connect saves the link.

Run with WARP client 2022.8.936.
`systemd-resolved` had to be restarted before the link resolved.

~~~text
$ sudo cp -a /etc/resolv.conf /etc/resolv.conf.before-repair-2026-12-09
$ warp-cli --accept-tos disconnect
$ getent ahostsv4 example.com        # fails, resolv.conf still holds 127.0.2.2
$ sudo ln -sfn ../run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
$ sudo systemctl restart systemd-resolved
$ getent ahostsv4 example.com        # resolves
$ warp-cli --accept-tos connect      # resolv.conf is WARP's file again, resolves
$ warp-cli --accept-tos disconnect   # resolv.conf is the link again, resolves
$ warp-cli --accept-tos connect
~~~

The journal of `warp-svc` shows the change between the two disconnects:

~~~text
01:15:44Z Reverting DNS settings old_dns=OverwriteResolv(...)
01:15:59Z Reverting DNS settings old_dns=RestoreSymlink("../run/systemd...
~~~

The previous file is kept as `/etc/resolv.conf.before-repair-2026-12-09`.
It holds the WARP content, so restoring it brings the defect back.
