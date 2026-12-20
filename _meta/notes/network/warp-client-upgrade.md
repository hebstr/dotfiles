# Upgrade of the WARP client from 2022.8.936 to 2026.9.3927.0

*2026-12-20*

The installed client dated from 2022 and no apt repository carried it, so `sys-update apt` never moved it.
Cloudflare's repository is now configured, and the `apt` module keeps the client current.
The steps need `sudo` and are not replayable, hence the tilde fences.

## Backup

`dpkg-repack` fails on this package, whose files are registered under `/bin`: the `.deb` was rebuilt with `dpkg-deb --build` from the files `dpkg-query -L` lists.
That package and a root-only copy of `/var/lib/cloudflare-warp` (`reg.json` holds the registration key) were kept until the reboot check passed, then deleted by the user on 2026-12-20.
No way back to 2022.8.936 remains: Cloudflare's repository serves only the current version.

## Repository and install

The key's fingerprint was checked as `C068A2B5771775193CBE1F2F6E2DD2174FA1C3BA` before use.
The old client was disconnected first, so that it put the `/etc/resolv.conf` stub link back.

~~~text
$ sudo gpg --yes --dearmor --output /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg pubkey.gpg
$ cat /etc/apt/sources.list.d/cloudflare-client.list
deb [signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ noble main
$ warp-cli --accept-tos disconnect
$ sudo apt-get install cloudflare-warp
~~~

The source names `noble`: the migration to 26.04 changes it to `resolute`, a suite the repository already serves.

## The tunnel did not come up: stale key

The registration and the exclusions survived, but every connection failed with `Failed to perform happy eyeballs`, and name resolution failed during the attempts.
The `warp-svc` journal gives the cause: `InvalidPublicKeyLength(32)`.
Cloudflare had moved the registration to MASQUE while the key was still the WireGuard one of 2022.
Forcing WireGuard does not help, the client logs `Falling back to registration protocol`.

~~~text
$ warp-cli tunnel protocol reset
$ warp-cli tunnel rotate-keys        # new key, same registration
$ warp-cli mode warp
$ warp-cli connect
~~~

`warp-cli mode doh` then `connect` gives the network back, without the tunnel, while such a failure is investigated.

## Checked afterwards

- `warp=on` over IPv4 and IPv6, protocol MASQUE, interface still named `CloudflareWARP`, `warp-cake.service` active with its qdisc, before and after a reconnection.
- The 7 excluded hosts and `ent.univ-lille.fr` answer through `wlp0s20f3`, before and after a reconnection.
- Names resolve with the tunnel down.
- After a reboot the same day: connected on its own in MASQUE, `/etc/resolv.conf` still the stub link, shaper active, excluded sites outside the tunnel.
- The shaper holds under MASQUE (one run, on battery): RTT to `1.1.1.1` 41.7 ms avg / 52.5 ms max at rest, 37.3 ms avg / 50.5 ms max during a 4 MB upload at 537 kB/s, 0 % loss.
