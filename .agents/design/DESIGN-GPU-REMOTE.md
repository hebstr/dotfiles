# DESIGN-GPU-REMOTE.md

Design note for running an agentic coding loop on `ju-TP`, which has no usable GPU, against inference served by `ju-TP2`, decided 2026-09-20. This note is gitignored; how to rebuild the setup from the repository is `_meta/notes/agents/opencode-harness-setup.md` and the "Local coding agent" section of `_meta/notes/system/dotfiles-bootstrap.md`.

The numbering of "Steps, criterion first" is frozen: four files outside this note cite a step by its ordinal (`DESIGN-OPENCODE-HARNESS.md` "steps 7 to 11", `_meta/notes/agents/opencode-harness-setup.md` step 10, `_meta/notes/llm/llama-cuda-install-ju-tp2.md` steps 1, 2 and 3, `_meta/notes/llm/llama-update-deploy-ju-tp2.md` step 6). An executed step therefore keeps its number and reduces to one line rather than disappearing, and a later pass must not renumber.

## The agent stays on `ju-TP` and only inference crosses to `ju-TP2`

Decision: opencode runs on `ju-TP`; `llama-server` from a CUDA build runs on `ju-TP2` bound to loopback; opencode reaches it through an SSH local forward over the port 2222 that `DESIGN-SSH.md` already opened. Only `llama-server` needs the GPU, and opencode speaks HTTP to an OpenAI-compatible endpoint, so the boundary falls between the agent and the model rather than between the user and the machine.

What settles it beyond throughput is where the edited files live. `~/dotfiles` and `~/.claude` are Syncthing `sendonly` on `ju-TP` and `receiveonly` on `ju-TP2`, so an agent editing on `ju-TP2` writes into trees that never reach git and are silently replaced (memory `project_ju_tp2_receiveonly`). Keeping the agent on `ju-TP` keeps the writer where it already is.

## The measurements the decision rests on, taken 2026-09-20

Read from `ju-TP` over `ssh ju-TP2`, the GPU through `/usr/lib/wsl/lib/nvidia-smi`.

```
| Fact | Value |
|---|---|
| GPU | NVIDIA RTX A3000 12GB Laptop GPU, compute capability 8.6 |
| VRAM | 11520 MiB total, 11262 MiB free with the Windows desktop up |
| Driver | 596.52, announcing CUDA 13.2 |
| CUDA passthrough | `/usr/lib/wsl/lib` populated, `ld.wsl.conf` points at it, `ldconfig -p` resolves `libcuda.so` |
| WSL side | 24 threads, 15 GiB of RAM, 925 GiB free on `/`, `tar`, `unzip`, `curl`, `git`, node 24.21 present |
| Windows host | Core i7-12850HX, 16 cores, 31.7 GiB of RAM, 515 GiB free on `C:` |
```

## The CUDA 12.8 artifact, not the 13.3 one

`llama.cpp` publishes prebuilt Ubuntu CUDA binaries for both branches, each with a `cudart-llama-…` archive carrying the runtime, so no CUDA toolkit is installed. The driver announces CUDA 13.2, which is below the 13.3 build. Minor-version compatibility inside CUDA 13 would probably carry it, and a 12.8 binary runs on that driver with no argument at all, so the conservative artifact wins a choice that buys nothing either way.

## Models come from `hf`, and `llama-server` is given a path

Decision: `huggingface-hub` is installed on `ju-TP2` alone as a uv tool, `hf download` writing to a local path and having no remote target, and `llama-server` receives the resulting path through `--model`. Its own `--hf-repo` downloader is not used.

Fetching on `ju-TP` and pushing the file across would carry the same 6.74 GB twice, and is slower at the source: measured 2026-09-20 on the same 20 MB range of the same file, 2.06 MB/s from `ju-TP2` against 1.56 MB/s from `ju-TP`, about 55 minutes against 72 for the 6.74 GB of the 9B target, the gap most likely being the WARP tunnel that `ju-TP` runs `Always On`. Disk points the same way, 925 GiB free in the WSL filesystem against 343 GiB on `ju-TP`. Mobile data does not arbitrate, both machines being clients of the same hotspot, and is recorded here so the argument is not rebuilt.

One copy of the tool, where the models are: the `hf` that `ju-TP` carried from the 2026-05 smoke test was removed on 2026-09-20. A reset of the WSL filesystem takes the `ju-TP2` cache with it, and the recovery is the download again, not a second copy kept for insurance.

What condemns `--hf-repo` is that it is a second downloader with a second cache, controlled by `LLAMA_CACHE` and invisible to `hf cache list`. Both machines share one metered hotspot, so two caches mean a 6.74 GB file pulled twice the day either side is used. `hf` also carries what a built-in downloader does not: `--include` to take one quantization out of a repository publishing a dozen, `hf cache list` / `prune` / `rm` to see and reclaim, and `hf auth login` for the day a repository is gated.

The cache stays at `~/.cache/huggingface` inside the WSL filesystem, where 925 GiB are free, and never under `/mnt/c`, which is reached through drvfs.

## The model is Qwen3.5, a 4B to smoke-test the chain and a 9B to run it

Decision of 2026-09-21, sizes read from the Hugging Face API that day, all repositories published by `unsloth`.

**Qwen 3.8 is out of reach on this machine**, which matters because the work opened on the word `qwen3.8`, first read as "Qwen3 8B" (`DESIGN-CADRER.md`). The generation exists and its smallest GGUF is the 27B dense at 15.33 GiB in `UD-Q4_K_M`, above the 11.2 GiB of free VRAM. A dense model tolerates offload badly, every token crossing all of its weights, so the gap is not bridgeable by host RAM.

**Target: `unsloth/Qwen3.5-9B-GGUF`, file `Qwen3.5-9B-UD-Q5_K_XL.gguf`, 6.28 GiB.** It is the only candidate that fits entirely in VRAM at an honest quantization, everything larger in the current generation entering at `IQ2` or below, which is the band where structured generation degrades first and tool calls are all opencode needs. Its card documents tool calling and 262144 tokens of native context. `Q6_K` at 6.95 GiB is the fallback for anyone preferring the standard ladder over unsloth's dynamic quants.

**Smoke test: `unsloth/Qwen3.5-4B-GGUF`, file `Qwen3.5-4B-UD-Q4_K_XL.gguf`, 2.71 GiB, about 22 minutes at the measured rate.** The criterion is not the smallest model but the smallest one whose tool calling stays credible: below it, a failed tool call no longer indicts the chain, and the test loses its purpose. It shares family and chat template with the target, so the provider configuration, the jinja handling and the tool-call parsing validated here survive the swap. `Qwen3.5-0.8B` in `Q6_K`, 0.60 GiB and about 5 minutes, answers the GPU question of step 1 alone and needs no competence from the model, which is worth it when the CUDA build is the doubtful part.

Sampling settings from the model card, for precise coding in thinking mode: `temperature=0.6, top_p=0.95, top_k=20, min_p=0.0, presence_penalty=0.0`. In instruct mode: `0.7, 0.8, 20`. Never below 0.5: the card of a 9B coding fine-tune of this model reports deterministic looping in multi-turn agent use.

The `-MTP` twin is usable but not chosen. llama.cpp merged multi-token prediction in PR #22673 on 2026-05-16, and `unsloth/Qwen3.5-9B-MTP-GGUF` ships `UD-Q5_K_XL` at 6.40 GiB, driven by `--spec-type draft-mtp`. What it speeds up is generation, while the cost that dominates here is prefill of opencode's 24k-token prompt, so it waits until the plain 9B has been measured.

### The choice survives a second search, 2026-09-21

Rerun before the download, two research agents covering model cards and community practice, file sizes read from the Hugging Face API and issue states from `gh api` the same day. The 9B stays.

- **Its context cost is small.** `config.json` gives 32 layers, one in four with full attention (`full_attention_interval: 4`), 4 KV heads of dimension 256, the other layers being Gated DeltaNet with a fixed state. So 8 × 4 × 256 × 2 (K and V) × 2 bytes = 32 KiB per token in f16, 2 GiB at 65536 tokens, which puts weights and cache at about 8.3 GiB before compute buffers. The weakest assumption of "The harness is sized on the 9B, which is fetched before the harness is built" very probably holds, and 65536 becomes the context to aim for rather than 40960 (settled at 98304 once measured, step 9).
- **The one challenger in the same envelope is `unsloth/gemma-4-12B-it-qat-GGUF`, `gemma-4-12B-it-qat-UD-Q4_K_XL.gguf`, 6.25 GiB**, dense with sliding-window attention, card documenting native function calling, llama.cpp carrying a dedicated Gemma 4 tool-call parser. It is worth an A/B once the 9B has been measured, with its KV cache kept in f16, community measurements finding Gemma 4 far more sensitive than Qwen to KV quantization.
- **`Qwen3.6-35B-A3B` replaces `Qwen3-Coder-30B-A3B` as the MoE held in reserve**, and stays in reserve. It has the best agentic figures of the set (SWE-bench Verified 73.4 on its card), but the whole model enters VRAM only at `UD-IQ2_M`, 10.73 GiB, the band this section excludes, and `UD-Q4_K_XL` weighs 20.82 GiB, a heavy download on this plan whose offload community guides size for 32 GB of host RAM against the 15 GiB WSL sees. Reported prefill under expert offload on a 12 GB card, around 400 tok/s, would also make every cold 24k-token prompt cost about a minute.
- **Everything else newer is out of range**: Nemotron 3.5 Lightning 30B-A3B starts at 17.6 GiB, gpt-oss-20b at 11.27 GiB in its native MXFP4, and no small dense Qwen 3.6, 3.7 or 3.8 exists.

Three open llama.cpp issues bear on how the 9B is served, all checked open on 2026-09-21. #20837: with thinking enabled, the Qwen3.5 9B emits tool calls in XML inside the thinking block and stops, reproduced on this very unsloth GGUF, which gives `--reasoning-budget 0` a second reason. #27367: HTTP 500 when a system message appears mid-conversation under strict Qwen templates. #21831: hybrid and SWA models force a full prompt re-processing on later requests, measured since in `reference_llama_server_gpu_serving`, which makes every token the harness injects a cost paid again on each reset, on both the 9B and Gemma 4.

## The harness is sized on the 9B, which is fetched before the harness is built

Decision of 2026-09-21, reached through `/cadrer` on the user's proposal and validated the same day: the harness opening the Claude Code profile to opencode is built and validated against the 9B, never against the 4B.

Why: the harness is a budget problem before it is an access problem, so how much can be injected up front rather than read on demand depends on the largest `--ctx-size` the served model admits. A harness calibrated on the 4B would be calibrated twice, and a 4B that fails to open a file it is pointed to says nothing about the 9B, this note having already confined the 4B to proving the chain.

Rejected: building the harness on the 4B first and swapping afterwards, for the double calibration and the uninformative validation above. Doing nothing does not compete, no existing mechanism providing the harness.

Steps 7 to 11 carry the order. Below the weakest assumption, that the 9B admits at least 40960 tokens of context within the free VRAM with its 6.28 GiB of weights, a smaller quantization or a lighter opencode baseline would have come before any harness. The harness design itself is `.agents/design/DESIGN-OPENCODE-HARNESS.md`.

## The tunnel reuses port 2222 instead of opening a second hole

`llama-server` listens on `127.0.0.1` and opencode reaches it through `ssh -N -L <port>:127.0.0.1:<port> ju-TP2`.

Referent: `DESIGN-SSH.md` § "`sshd` on `ju-TP` answers private addresses only, filtered on `ssh.socket`", where this repository already arbitrated once for one filtered door against one door per service. A forward adds no listener on the hotspot, needs no second Hyper-V rule, and inherits the key-only authentication of the link.

Trade: the runtime gains a moving part, since the forward has to be standing before opencode calls. That is the one point where the retained way is less robust than a LAN listener.

## Steps, criterion first

All eleven ran on 2026-09-21 and are done.

1. Install the CUDA build on `ju-TP2`, the criterion being a non-zero VRAM allocation under `nvidia-smi` while a model is loaded, never the absence of an error: `_meta/notes/llm/llama-cuda-install-ju-tp2.md`. **Criterion met under step 3.**
2. `uv tool install huggingface-hub` on `ju-TP2`, then fetch the smoke-test GGUF with `hf download`. The tool was already there, installed 2026-09-13 and read as absent by a `command -v` over the link (`DESIGN-SSH.md`).
3. Serve it and confirm the OpenAI-compatible surface answers, tool calls included, `--jinja` being enabled by default. Numbers and the launch findings it earned in the trace note.
4. Install opencode on `ju-TP` and declare the provider in a new stow package `opencode`, the provider being local and carrying no key; a remote provider with an API key would have to stay outside the repository, as `~/.npmrc` already does. The npm install of that day was replaced on 2026-11-11 (`_meta/notes/agents/opencode-harness-setup.md`).
5. Run the success criterion: from `ju-TP`, opencode completes one tool-calling turn against the remote model, with the file it edits sitting in a `ju-TP` working tree. Met.
6. Write `llama-update` with its bats suite, stow `bin` on `ju-TP2`, migrate the `b11065` tree, and repoint the two install notes, as decided in "`llama-update` runs on the GPU host, one tree per build behind a stable link". Trace in `_meta/notes/llm/llama-update-deploy-ju-tp2.md`.
7. Fetch `unsloth/Qwen3.5-9B-GGUF`, file `Qwen3.5-9B-UD-Q5_K_XL.gguf`, with `hf download` from a WSL terminal on `ju-TP2`, and check its size against the one the Hub publishes: 6743680224 bytes, identical.
8. While it downloads, write the harness layers that do not depend on the model, as decided in "The harness is sized on the 9B, which is fetched before the harness is built". State in `DESIGN-OPENCODE-HARNESS.md` §§ "What the first implementation settled, 2026-09-21", "`AGENTS.md` keeps what any agent can apply, 2026-09-21" and "The hooks plugin translates the payload and reports back to the model, 2026-09-21".
9. Serve the 9B through `llama-session` (`LLAMA_MODEL_REPO` / `LLAMA_MODEL_FILE`) and measure the largest `--ctx-size` that loads with the weights in VRAM, `nvidia-smi` read at each size, 65536 being the target (see "The choice survives a second search, 2026-09-21"); then move the defaults of `llama-session` and the model id in `opencode.json` to the 9B.
   Each size served through `llama-session` with the 9B overrides, `n_ctx` read from `/props` so that a context silently shrunk to fit would show, VRAM read while loaded, 64 MiB used before any start:

   ```
   | --ctx-size | n_ctx | VRAM used of 11520 MiB |
   |---|---|---|
   | 40960 | 40960 | 7427 MiB |
   | 65536 | 65536 | 8219 MiB |
   | 98304 | 98304 | 9275 MiB |
   | 131072 | 131072 | 10331 MiB, with "common_fit_params: failed to fit params to free device memory: n_gpu_layers already set by user to 99, abort" |
   ```

   The slope is 32.2 KiB per token, the 32 KiB computed from `config.json` in "The choice survives a second search, 2026-09-21". 131072 loads, but llama.cpp's own fit check calls it over budget with 1.2 GiB left to a Windows desktop whose VRAM use varies, so the ceiling is 98304. The weakest assumption of "The harness is sized on the 9B, which is fetched before the harness is built" holds with room to spare.
   Decision of the user the same day: 98304 is the default rather than the 65536 aimed at before measuring. It buys fewer compactions, which a small model handles badly, for VRAM nothing else uses, prefill paying only for what a request actually sends.
10. Size the injected part of the harness on that ceiling. The fixed part of a request is 18410 tokens, not the ~34k estimated: the 23800 measured on the 4B included `~/.claude/CLAUDE.md`, loaded then by opencode's fallback since no `AGENTS.md` existed, so opencode's own baseline is about 10k. That leaves about 80k tokens of work below the ceiling, so nothing needs pruning. Prefill ran at about 1550 tok/s (12 s for a cold 18k prompt), generation at 29 to 34 tok/s. The breakdown, a project `.claude/CLAUDE.md`'s own weight and the harness findings of that run are in `DESIGN-OPENCODE-HARNESS.md` §§ "The first live run on the 9B, 2026-09-21", "A project's `.claude/` is loaded like Claude Code loads it, 2026-09-21" and "`bash` asks unless a command is on a read-and-gate allowlist, 2026-09-21".
11. Validate end to end, then remove the 4B with `hf cache rm`. End-to-end validation is step 10's live runs; the cache holds the 9B alone.

What the smoke test earned, and the reason it exists: a server started at the llama.cpp default of 8192 rejects every opencode request, opencode retries, its compaction agent fails the same way, and the loop ran 101 steps without ever reaching the file, nothing in that failure coming from the chain or from the model's competence. That is the kind of sizing constraint a 2.71 GiB smoke test is meant to surface rather than a 6.28 GiB target. The flags it settled live in `llama-session`, `--reasoning-budget 0` among them, Qwen3.5 thinking by default.

## One command on `ju-TP` owns both ends of a session, as a script in `bin`

Decision of 2026-09-21, which closes an open point until then: `llama-server` does not stay up, a session owns it. Written the same day as `bin-tools/.local/bin/llama-session`, whose surface and behaviour are established by its `--help`, by `_meta/tests/bin-tools/llama-session.bats` and by the prose copy in `_meta/notes/system/environment-archive.md`, a suite per script being the convention of the `bin-*` packages.

Referent: this repository holds no precedent for a session orchestrator, `bin` carrying updaters alone, so the cascade drops to the neighbouring project. `eds-avc`'s `pred/lib/server.py` supplies the shapes: `wait_ready`, which polls `/health` and separately checks that the process has not exited, `stop_server`, which sends `SIGTERM` then kills after a timeout, and the environment-variable overrides of `pred/lib/config.py`, whose `LLAMA_CTX_PER_SEQ` expresses context per sequence rather than as a total. The language changes and the shapes do not: that code is Python because it is a brick of a Python pipeline, while this task is process and connection orchestration and nothing else here is Python.

What the decision rests on, measured 2026-09-21. A single `ssh -L 8080:127.0.0.1:8080 ju-TP2 '<llama-server …>'` does carry both the forward and the server, `/health` answering through it. Killing that `ssh` closes the local port and **leaves the remote server running**, an orphan holding 4.3 GiB of VRAM, since no `SIGHUP` reaches a remote command that has no controlling terminal. Whether `ssh -t` fixes that is unmeasured and stays a bounded negative: the probe ran with no TTY of its own, so `ssh` answered `Pseudo-terminal will not be allocated` and refused the very mechanism under test.

The fragile assumption: it holds while the SSH link survives a whole opencode session. The link failed twice in two days, and on such a failure the local trap never runs on the remote side and the orphan returns. Detecting an already-running server is therefore the condition of recovery rather than a convenience.

Rejected:

- **Keeping the single `ssh -L` line and recording it here**, an alias at most. It maintains nothing, and it detects nothing: no reuse of a warm server, no answer when the port stays silent, and the orphan above on every disconnect.
- **A user systemd unit on `ju-TP2`**, `systemd=true` being on. It holds 4.3 GiB of VRAM permanently to save a three-second load, needs `enable-linger`, and would live on a machine whose trees are Syncthing receive-only, so outside version control.
- **A script on `ju-TP2` called over SSH.** It puts the logic where the server is, at the cost of a file on that same receive-only machine, lost to a WSL reset and drifting from the dotfiles.

Two defects surfaced from writing it, both shell rather than design and neither held anywhere else: `shellharden` rewrites `for _ in $(seq 1 15)` into a quoted single-iteration loop, which `shellcheck` then reports as `SC2066`; and a `trap` on `EXIT INT TERM` runs its handler twice on a signal, so the teardown message printed twice before the handlers were split into `exit 130` and `exit 143` beside a single `EXIT`.

A remote path needs no tilde and no `$HOME`: `ssh <host> '<cmd>'` runs in the remote home, so `.local/opt/llama.cpp/llama-server` resolves there and passes `shellcheck` where a quoted `~` raises `SC2088` and a single-quoted `$HOME` raises `SC2016`.

Open, and not settled by default: whether the script should also wake WSL, which belongs to `DESIGN-SSH.md` and its reopened keep-alive point, and whether a second model served on a second port is ever wanted, which the environment-variable surface allows but nothing has asked for.

## `llama-update` runs on the GPU host, one tree per build behind a stable link

Decision of 2026-09-21, written the same day as `bin-update/.local/bin/llama-update` (deployment on `ju-TP2` tracked under step 6). A bash script `llama-update` in the `bin-update` stow package installs a given llama.cpp CUDA build on the machine that runs it, which in practice is `ju-TP2`, either from its own WSL terminal or as `ssh ju-TP2 .local/bin/llama-update [<tag>]` from `ju-TP`.
An amendment of 2026-09-24 extending the script to `cpd000001` was withdrawn on 2026-11-04: `ju-TP2` is the only caller, and `LLAMA_OPT_ROOT`, `LLAMA_BIN_DIR` and `LLAMA_STAGE` stay a test-suite surface, free to be renamed (`DESIGN-CPD.md`, "The source build of `/data2` replaces the b11065 install, 2026-11-04").

What it does is established by the script, its `--help` and its bats suite `_meta/tests/bin-update/llama-update.bats`, with a versioned prose copy in `_meta/notes/system/environment-archive.md`. The one thing none of them states: retention costs about 1.1 GiB per kept build, the active one and its predecessor.

Referent: `libreoffice-update` for the layout, whose `detect_installed`, `sync_bin_link` and `purge_old_branches` already keep versioned trees side by side behind one unversioned link and purge the superseded one after a successful install; `PLAN-TOOL-UPDATERS.md` § "The shared skeleton" for the rest, the staged artifact being executed before the live path is touched, and `lua-toolchain-update`'s `update_luals` for a user-local tree under `~/.local` with no sudo.

This does not contradict the rejection of "A script on `ju-TP2` called over SSH" under "One command on `ju-TP` owns both ends of a session, as a script in `bin`". That objection was a file living on the receive-only machine alone, outside version control. `llama-update` lives in the dotfiles, reaches `ju-TP2` through Syncthing, and is linked by stow there. A new script of the package is not linked by itself, though: its first use needs `stow --no-folding bin-update` run on `ju-TP2`, which writes into `~/.local/bin` and not into the synced tree.

What it trades: one more script and its suite against a rollback in one command and an update that no longer depends on the SSH link holding through a 728 MiB download.

The fragile assumption: it holds while upstream keeps publishing a `v*` release carrying `nightly-tag.txt`, and archives named `llama-<tag>-bin-ubuntu-cuda-12.8-x64.tar.gz` and `cudart-llama-<tag>-bin-ubuntu-cuda-12.8-x64.tar.gz` beside each `b*` build. The `v*` scheme is recent and is what broke the update procedure of the retired CPU install (`llama-server-install.md`, folded into `llama-cuda-install-ju-tp2.md` on 2026-12-06), whose `releases/latest --jq '.tag_name'` returned `v0.4.1` on 2026-09-21, a release with no binary. If the scheme moves, the default tag fails and an explicit tag still works, so the script must fail loudly there rather than guess.

### What the first live install showed, 2026-09-21

The first run without a tag broke the second half of that assumption on day one: `b10964`, the stable build then, ships no Ubuntu CUDA archive at all, and that is no accident of one build, since among the 99 `b*` releases then listed on the first API page, 25 lacked one or both CUDA 12.8 x64 archives, the whole run from `b10929` to `b10964` included. Hence the CUDA fallback and the `curl -I` preflight on both archives, which distinguishes a 404 from an unreachable host. Run and output in `_meta/notes/llm/llama-update-deploy-ju-tp2.md`, which also holds the `b10969` regression the switch gate cannot see.

Decision of 2026-09-21 on what that exposed: the stable-anchored default was older than the build installed that day, so a bare `llama-update` was a downgrade, and to a build that drops a setting the opencode chain relies on. **Without a tag, `llama-update` never goes below the active build**, pinned by the case "without a tag a default older than the active build leaves it in place". The default thus only ever moves forward, still anchored on upstream's stable build, and passes `b11065` with the next `v*` release whose build ships the CUDA archives.

Rejected for that point: leaving it as is, which made the safest-looking call the riskiest; anchoring on the latest CUDA build, which reverses "never the latest daily build" on no new evidence; and a behavioural check after install (load a model, test `--reasoning-budget`), the only guard that would have caught `b10969`, but one that ties an installer to a model, the `hf` cache and gigabytes of VRAM. That check belongs to a session: after an update that is kept, bring one up with `llama-session` and send one request before relying on it.

The fragile assumption this adds: build numbers grow with time, so comparing `bNNNNN` as integers orders builds. It holds so far; if upstream renumbers, the default already fails loudly on the tag format.

Rejected:

- **Correcting the note and staying manual.** It costs nothing and keeps the defect that matters: the previous build is deleted before the new one is known to work, the install script refusing an existing tree, and the script itself stays in a tilde fence to copy out on every update.
- **`llama-update` on `ju-TP`, driving `ju-TP2` over SSH** like `llama-session`. The work would travel as a script body piped to `bash -s`, which a stubbed `ssh` sees as an opaque blob, so the suite would pin nothing, and every update would depend on the link that failed twice in two days.
- **The upstream Docker image `ghcr.io/ggml-org/llama.cpp:server-cuda`**, updated by `docker pull`. It needs Docker Engine and `nvidia-container-toolkit` under WSL, neither present (`/usr/bin/docker` absent on `ju-TP2`, 2026-09-21), and rewrites `llama-session` and its suite, to answer nothing the retained way leaves open.
- **A `sys-update` module.** Upstream cuts a build almost daily, a build can change a flag `llama-session` passes, and the only machine it concerns is not the one `sys-update` is usually run on, so an unattended daily build could break the opencode chain silently. An update is a deliberate act taken when a model or a fix calls for it.

## Rejected ways

- **`llama-server` listening on the LAN**, `--host 0.0.0.0` plus a second Hyper-V rule and `http://ju-TP2.local:<port>/v1`. Simpler at runtime, and it puts an unauthenticated service on a shared hotspot while contradicting the posture `DESIGN-SSH.md` adopted. `--api-key` exists but has to be wanted.
- **Everything on `ju-TP2`, driven over SSH**, which was the starting plan. It puts the edited tree on the receive-only machine, runs a TUI across the hotspot, and exposes inference to nothing else, so no other consumer on `ju-TP` could ever reach the GPU.
- **`llama-server --tools-runtime ssh:ju-TP`**, which moves the agent loop into the inference server and runs its built-in tools back on `ju-TP`. It answers the topology but abandons opencode, which is the thing being evaluated, and rests on flags upstream marks experimental.
- **Doing nothing, inference on `ju-TP`'s CPU.** An 8B on this laptop gives a few tokens per second, unusable for an agent loop. ollama was the standing local server and was removed on 2026-09-20 as unused (`PLAN-ORPHANS.md`).

## Open points

- The link is the weak point, twice in two days. On 2026-09-20 ICMP answered while TCP 2222 timed out, then it recovered without intervention; on 2026-09-21 the same signature interrupted step 1 mid-download. For that second outage the Hyper-V rule `WSL-SSH-2222` read as enabled and WSL had idled out, the keep-alive instance having died earlier for a reason still unknown (`DESIGN-SSH.md`, the "Keeping WSL alive" point). Anything built on this link inherits the failure, and a long transfer inherits it worst. `llama-update` bounds the damage, since run from a WSL terminal on `ju-TP2` it does not use the link at all.
- Whether a 9B drives opencode's tool calling well enough to be useful remains the real risk of the whole design. Step 10 gives first evidence only, on short tasks, in `DESIGN-OPENCODE-HARNESS.md` § "The first live run on the 9B, 2026-09-21", including the 9B reaching for the shell to get round a refusal, which the `bash` permission now stops. Nothing yet bears on multi-step work, long sessions or compaction, nor on the A/B against Gemma 4 12B set out in "The choice survives a second search, 2026-09-21". Counter-evidence on 2026-09-23: in three `opencode run` passes from a directory outside any git repo, the 9B never called the `skill` tool for a Zotero request, even one naming Zotero, reaching for `grep`, `find` or an invented `zotero` CLI instead; cause not established, candidates in `_meta/notes/agents/zotero-agent-access-reco.md`, section "Le test 5 sous opencode ne charge pas le skill (2026-09-23)". The user's first interactive trial, sequenced in `DESIGN-OPENCODE-HARNESS.md` § "Next, in the order agreed on 2026-09-21", and that A/B are suspended with the `ju-TP2` route, itself suspended on 2026-11-05 (ruled 2026-12-08).
- Nothing about the `ju-TP2` install will be captured by a stow package, so it exists only as a trace note written from `ju-TP`. The procedure moved into `llama-update` on 2026-09-21, which lives in `bin-update`; the installed trees themselves stay outside every package.
