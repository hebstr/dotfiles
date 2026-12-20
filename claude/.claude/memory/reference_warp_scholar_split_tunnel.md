---
name: reference_warp_scholar_split_tunnel
description: "Google Scholar, Posit Connect Cloud's API, adum.fr (429) and Université de Lille (silent drop) refuse the Cloudflare WARP exit; the fix is a WARP excluded host plus a Firefox TRR exclusion, since WARP opens the hole only on its own DNS lookups, or an excluded route when the site owns its IP range; a google.com/sorry page on YouTube or Search is a flagged exit address, changed by a WARP reconnect"
metadata:
  type: reference
---

On ju-TP, `scholar.google.com` returns the 403 "We're sorry... automated queries" page through the always-on WARP tunnel, in every browser and for every query, while `www.google.com/search` returns 200 by the same exit (measured 2026-10-24). Tunnel down, Scholar returns 200 by the mobile uplink address. The block is Scholar's own policy against the Cloudflare ranges, so no user agent, cookie or query shape works around it.

Command names below are those of client 2022.8.936. Since the upgrade to 2026.9.3927.0 (2026-12-20, `~/dotfiles/_meta/notes/network/warp-client-upgrade.md`): `warp-cli tunnel host add <host>`, `warp-cli tunnel ip add-range <cidr>`, `warp-cli tunnel host list`.

The fix has two halves, and either one alone leaves Firefox broken:

- `warp-cli --accept-tos add-excluded-host scholar.google.com`, persisted in `/var/lib/cloudflare-warp/settings.json`. It excludes the IPs **WARP's own resolver** returned, so it follows Google's rotation without upkeep, and it covers curl, R, Python and Chromium, which all use the system resolver.
- `network.trr.excluded-domains` in the stow-managed `user.js`, because Firefox runs `network.trr.mode` 3 against `clean.dnsforge.de` and gets different Google edge IPs, which stay in the tunnel. Measured: `142.251.14.99` (dnsforge answer) gave 403 while `142.250.110.103` (WARP answer) gave 200 at the same moment.

`scholar.l.google.com` publishes no AAAA, so there is no IPv6 path to exclude. `add-excluded-route` on Google's CIDRs works whatever the resolver but takes the whole Google edge out of the tunnel, and was rejected for that.

**Same class on Posit Connect Cloud (2026-11-13)**: Posit Publisher failed at `publish` with an HTML `403 Forbidden` (`server: awselb/2.0`, 118 bytes, not JSON). `api.connect.posit.cloud` and `login.posit.cloud` returned that page to an unauthenticated curl through WARP while `connect.posit.cloud` returned 200, so the edge refused the host, not the token or the bundle. `warp-cli --accept-tos add-excluded-host api.connect.posit.cloud` fixed the deploy and the other two hosts were not needed. An earlier deploy had passed through the same tunnel, so the refusal is intermittent. For any 403 with an `awselb` or nginx body, probe the host bare first, then exclude it. `curl --interface wlp0s20f3` does not bypass WARP here (it times out), so the direct path cannot be tested without changing WARP. Project record: `1940d83:DESIGN-DOCX.md` of eds-prise's notes bundle (read per its `AGENTS.md`, section « Notes »), section "The 403 was the WARP tunnel, 2026-11-13".

**Same class on adum.fr (2026-12-15)**: a `429` "trop de requêtes, votre adresse IP a été bloquée" page is ADUM's per-IP rate limit counting every WARP user on the shared exit, not this machine's traffic. Excluded `adum.fr` and `www.adum.fr`. The first fix skipped the Firefox TRR half on the reasoning that dnsforge returns the same single IP, and broke the next day (2026-12-16): `warp-svc` opens an excluded host's route only when its own resolver answers a lookup for the name (journal line `Excluded host adum.fr => <ip>`), and none was reopened across a morning of reconnections. Firefox on DoH never triggers it, so **every host exclusion meant for Firefox needs the `network.trr.excluded-domains` entry too**, same IPs or not. Check with `journalctl -u warp-svc | rg 'Excluded host'` and `ip route get <ip>`. Current exclusion list: `warp-cli --accept-tos settings`.

**Université de Lille (2026-12-17)**: a third symptom, a silent drop: TCP handshake and ping succeed, then no byte comes back (TLS or plain HTTP), MSS 536 included, so not MTU. Fixed with `warp-cli --accept-tos add-excluded-route 194.254.129.0/24` (all univ-lille names live there). When the target range belongs to the site alone, a route exclusion beats a host one: no WARP lookup needed, no Firefox TRR entry.

**YouTube and Google Search (2026-12-20)**: a `google.com/sorry/` "unusual traffic" page on `/watch` and `/search` is a flag on the current exit address, not on the range. Fixed without any exclusion by `warp-cli --accept-tos disconnect` then `connect`, which draws another exit; `/search` over IPv4 stayed refused on the new one. Excluding `www.youtube.com` alone would split the page from its `*.googlevideo.com` streams (effect untested).

Detail and measurements in `~/dotfiles/_meta/notes/network/warp-state.md` § "Google flags one WARP exit: YouTube and Search", § "Google Scholar refuse la sortie WARP" and § "ADUM rate-limits the WARP exit" and § "Université de Lille drops the WARP exit", and `dns-dnsforge-firefox.md` § "Domaines rendus au résolveur système". Related: [[reference_warp_hotspot_bufferbloat]].
