---
name: user_profile
description: Environment details and accounts not covered in CLAUDE.md, and the progress record of the user's network-diagnostics learning read by `/learn`
metadata:
  type: user
---

- GitHub account: hebstr
- Claude Code runs on a Max subscription: do not weigh token cost when assessing a tool or a method (stated 2026-11-29). The plan's usage limits and wall time still count.
- Has multiple active R packages (edstr, hebstr)
- Data engineer / data scientist at CHU de Lille, on real-world-evidence / pharmaco-epidemiology work in a hospital EDS (Entrepôt de Données de Santé) context; works at the intersection of health data engineering and biostatistics
- Asks short questions and expects the assistant to infer the full context; comfortable with technical depth when needed
- Actively improving agentic methodology; self-identifies difficulty formulating intent precisely: frame guidance concretely, favor examples over abstractions
- Machines:
  - `ju-TP`: the daily driver, Ubuntu 24.04, no usable GPU for inference.
  - `ju-TP2`: Ubuntu under WSL2, reachable as `ssh ju-TP2`, with a CUDA-capable GPU; anything needing a GPU runs there (`~/dotfiles/.agents/design/DESIGN-GPU-REMOTE.md`). See [[project_ju_tp2_receiveonly]] before writing anything there.
  - `ju-GO`: a Windows 11 PC, with no SSH access as of 2026-12-20 (`~/dotfiles/.agents/plan/PLAN-SSH-JU-GO.md`).
  - `cpd000001` (alias `cpd`): the CHU workstation, 3 Quadro RTX 6000, shared with other users, no network path from `ju-TP` or `ju-TP2`, so the public dotfiles repository is the only route to it. opencode runs there against a local `llama-server` since 2026-11-04, for the single account `edjulien`, on two cards since 2026-11-06 (GPUs 1 and 2, `--split-mode tensor`): the as-built record is `_meta/notes/agents/opencode-cpd-setup.md`, the design rationale and the rejected alternatives are in `~/dotfiles/.agents/design/DESIGN-CPD.md`, and the multi-user variant is deferred in the first.
- Network:
  - No home router: connectivity is a personal mobile plan through a relay, so router-level configuration is out of reach and bandwidth is a real cost.
  - Cloudflare WARP owns system DNS, so any system-wide resolver change means dropping WARP (`~/dotfiles/_meta/notes/network/warp-state.md`).
  - Firefox does DoH with `network.trr.mode=3`, never 2: in mode 2 a filtering resolver's block falls back to system DNS and filters nothing (`~/dotfiles/_meta/notes/network/dns-dnsforge-firefox.md`).

## Learning network diagnostics (since 2026-12-21)

A novice in networking, the user wants to understand the fundamentals and diagnose alone. This section is the progress record the `/learn` skill reads at a session's start and updates at its close ([[project_closed_tool_evaluations]], section on `/learn`).

- Method agreed 2026-12-21: one layer per session (DNS, then routing and private addresses, ports and TCP, HTTP and proxies, tunnels with WARP as the live example), always on a real failure, the user running the commands with `!`.
- Covered on 2026-12-21: URL anatomy; the first failing layer is the one to dig; `getent` vs `dig`; `dig @server`; `NXDOMAIN` (the server answers: name unknown to it) vs `SERVFAIL` (the server answers: could not build an answer) vs `timed out` (nobody answered); comparing by changing one element. The user first read both statuses as a network outage, then derived the second-server comparison after one scaffolding step.
- Next: open with a retrieval check on that distinction, then the routing layer.
- Open case: `http://kairos.ipl.local/webquartz/ux/login` fails on ju-TP at the DNS layer (`getent` exit 2, relay DNS `NXDOMAIN`, WARP path `SERVFAIL`); `ipl.local` is a private zone. Unanswered: which workstation and network the user meant, and where the page is supposed to work. Two Linux traps to cover if they reach the internal network: `mdns4_minimal [NOTFOUND=return]` in `/etc/nsswitch.conf` and Firefox's DoH (above), see [[reference_warp_scholar_split_tunnel]].
