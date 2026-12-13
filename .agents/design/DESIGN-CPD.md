# DESIGN-CPD.md

Design note for running opencode against a local `llama-server` on the CHU workstation `cpd000001` (alias `cpd`), decided 2026-09-24 through `/design` and approved by the user the same day.
The setup is independent of `ju-TP` and `ju-TP2`: no network path exists between them and `cpd`.
What runs there is described by `_meta/notes/agents/opencode-cpd-setup.md`, built 2026-11-04 and tracked so that a clone of the repository carries it to the machine.
This note asserts no live state: it keeps the rejected alternatives, the WHY behind the choices, the measurements and the hypotheses that were wrong.

## What `cpd` is, as the `eds-avc` logs record it

The facts come from the `llama-server` logs of `eds-avc` (`pred/logs/`, files dated 2026-07-03) and from the user's `lscpu` and `nvitop` screenshots of 2026-09-24.

```
| Fact | Value |
|---|---|
| GPUs | 3 x Quadro RTX 6000; 24576 MiB each per nvidia-smi in the recon log of 2026-11-04, against the 24022 MiB usable figure of the eds-avc logs. Turing (`CUDA : ARCHS = 750`), driver 595.84 and CUDA 13.2, all three from the nvitop screenshot of 2026-09-24 and from no log, so unreconfirmed since |
| CPU, RAM | 2 sockets of Xeon Silver 4110, 32 threads, 2 NUMA nodes, AVX2 and AVX512; about 92 GiB, swap 58 % used at capture |
| Account | `edjulien`, not `julien`: every path of the procedure goes through `~` or `$HOME` |
| llama-server | build b9286 (committed 2026-05-22), built from source under /data2/llama_cpp_bin and called by name by eds-avc |
| Model cache | `LLAMA_CACHE=/data2/llama.cpp`, Hugging Face layout (`models--<org>--<repo>/snapshots/<hash>/`), filled by `llama-server --hf-repo` |
| Models already served there | Qwen3.5-27B and Qwen3.6-27B in Q4_K_M, among others (`pred/avc_pred_output.sh`) |
| Target model | `unsloth/Qwen3.8-27B-GGUF`, already in the cache on 2026-09-24 per the user; its Q4 files are `Q4_0`, `Q4_1`, `UD-IQ4_XS`, `UD-Q4_K_S`, `UD-Q4_K_M` (16464440224 bytes) and `UD-Q4_K_XL`, with no unprefixed `Q4_K_M` (Hub API, 2026-09-24) |
| Its architecture | GGUF `qwen35`, 64 layers of which 16 full attention, 4 KV heads of dimension 256 (`config.json` of `unsloth/Qwen3.8-27B`), so 64 KiB of f16 KV cache per token, 6 GiB at 98304 |
| Users | several accounts; `edjulien` was the only opencode user on 2026-11-04 |
```

The logs showed CUDA0 anywhere between 1598 and 23634 MiB free, other users holding the rest, which is why `eds-avc` passes `LLAMA_TENSOR_SPLIT=0,1,1`.
The `nvitop` capture of 2026-09-24 shows 168 MiB used per card, with an `eds-avc` `llama-server` just starting under `edjulien`, so the cards are shared with those runs.

VRAM of the `UD-Q4_K_M` model, 2026-11-04: 20062 MiB on card 0 at a 65536-token context, and 24458 MiB over three cards at 98304 in the user's own run, the trial log reading 24414 MiB for that same shape.

## One `llama-server` runs as a system service and sleeps when idle

**Narrowed as built.**
No system user was created, `edjulien` being the only opencode user, so the account and its permissions had no consumer; a foreground script then replaced the unit, for the reasons in the as-built note's `Decisions`.
What follows is the shape of the deferred multi-user work.

Decision of 2026-09-24: a single `llama-server` under systemd as a dedicated system user, bound to `127.0.0.1` on a fixed port, the model given as `-hf <repo>:<quant> --offline` with `LLAMA_CACHE=/data2/llama.cpp`, and `--sleep-idle-seconds` so that the weights and KV cache leave the GPUs when idle and come back on the next request.

Why: a shared server's lifecycle cannot belong to any one user's account.
`--sleep-idle-seconds` exists at tag `b9286` (`tools/server/README.md`, section "Sleeping on Idle", read through `gh api` on 2026-09-24: "the model and its associated memory (including the KV cache) are unloaded"), and it removes the objection that condemned a systemd unit on `ju-TP2` in `DESIGN-GPU-REMOTE.md`, section "One command on `ju-TP` owns both ends of a session, as a script in `bin`", where the unit would have held 4.3 GiB of VRAM permanently.
That earlier decision stands for `ju-TP2`: a single user, an SSH-split topology and no sleep mode considered.
Referent: `_meta/cpd000001/backup/.config/systemd/user/backup-cpd000001.service`.

What it trades: a server that wakes while other users have filled the GPUs fails to reload, and opencode then receives an error.
A process administered through `systemctl`, restarted on failure and logged to the journal is what that buys.

Weakest assumption, **confirmed 2026-11-04** by `_meta/cpd000001/probes/cpd-trial-20261104-155909.log`: sleep does free VRAM under CUDA, `is_sleeping` going `true` after 75 s without a request, then 7602, 7814 and 8998 MiB once the next request wakes the model.
The log holds no loaded reading taken before that sleep, so the conclusion rests on the sleeping and post-wake states; `trial-check.sh` was fixed on 2026-11-05 to take the missing reading.
A sleeping server keeps its CUDA context, 188 MiB per card against a 1 MiB floor before any launch.
`-hf … --offline` also resolves the cached model, `model_path` coming back as the snapshot path under `/data2/llama.cpp`.
The sleep and the cache resolution were measured under `edjulien` rather than a service user, the one part still open.

Rejected:

- **An adapted `llama-session` in local mode**, the first user starting the server and the next ones reusing it. The process belongs to whoever started it: when that user leaves or interrupts it the others lose the server, and nobody else can stop or restart it. The sleep mode already gives the one thing it offered, VRAM released when unused.
- **`llama-session` or a bare `llama-server` held in a `tmux` session**, the user's first idea. It is the same ownership as above, with no restart after a crash or a reboot and logs only in the pane's scrollback. It stays the right way to try a launch command in the foreground.
- **One server per user.** N copies of about 16 GiB of weights on three shared cards, and port collisions.
- **Router mode** (`--models-preset`), which serves several models on demand: nothing asks for a second model. It sits on top of the same service the day one is wanted.

## No script of `bin` is adapted for `cpd`, and since 2026-11-04 none is run there either

```
| Script | Fate on cpd | Why |
|---|---|---|
| llama-update | not used | no build is installed on cpd and /opt/llama is never created |
| llama-session | not used, unsafe there | its core is the SSH split, the forward and the remote orphan, all absent when agent and server share a host; `pgrep -x` / `pkill -x llama-server` are scoped by neither user nor port, so on a shared machine it would reuse another user's server or kill the user's own eds-avc run; it resolves models through `hf download`, not `--hf-repo` |
| opencode-skills-sync | not used | reads ~/.claude/plugins/installed_plugins.json, and Claude Code is never installed on cpd |
| prose-lint | used unchanged, never run by hand | called by prose-lint-pretool.sh, which plugins/claude-hooks.ts runs on every .md/.qmd edit |
```

What carries over from `llama-session` is its flag set, `--jinja --alias --ctx-size --parallel -ngl`, and its health wait; its `--reasoning-budget 0` does not (see "Parameters").

## llama.cpp is updated to b11065 beside b9286, through `llama-update`

**Superseded 2026-11-04 and kept as record**, the heading included: no build was installed on `cpd`.
It is the escape hatch if the `/data2` binary, which another user owns, is rebuilt or removed.

Decision of the user on 2026-09-24, after reading the setup that `boxabirds/awesome-local-ai` publishes for this very model (`combinations/qwen/3.8/27b/ubuntu/24GB/llamacpp-opencode/config.sh`, read through `gh api` that day): it sets `MIN_LLAMA_COMMIT_DATE="2026-08-13"`, the GGUF's publication date, and runs b10452, while b9286 was committed on 2026-05-22.
The architecture is known to b9286; what an older build may fail on is the Qwen3.8 chat template, which, per that config, "RAISES on anything else" than its accepted reasoning efforts.

- **Build b11065** (committed 2026-09-20), the one `ju-TP2` ran then, its CUDA 12.8 x64 archives checked present on its release. It carries `--reasoning-effort`, `--reasoning`, `--sleep-idle-seconds`, `--offline` and `--no-mmproj` (`tools/server/README.md` at that tag); b9286 lacks `--reasoning-effort` and would need `--chat-template-kwargs`.
- **Turing is covered in PTX only.** The release job passes no `CMAKE_CUDA_ARCHITECTURES` (`.github/workflows/release.yml`, job `ubuntu-cuda`), so the default list of `ggml/src/ggml-cuda/CMakeLists.txt` applies, which carries `75-virtual` and no `75-real`. The driver JIT-compiles on first start and caches the result in `~/.nv/ComputeCache`, 1 GiB by default and 4 GiB at most (NVIDIA CUDA programming guide, "Environment Variables", read 2026-09-24); the unit was to set `CUDA_CACHE_MAXSIZE=4294967296`, and the foreground trial to run with the service user's `HOME` so that the cache it builds is the one the service reuses.
- **Installed by `llama-update` unchanged**, as root, with `LLAMA_OPT_ROOT=/opt/llama`, `LLAMA_BIN_DIR=/opt/llama/bin` and `LLAMA_STAGE=/var/cache/llama-install`, and an explicit tag so that `gh` is not needed. That keeps the CUDA gate before the switch, the previous build kept and the one-command rollback. Those variables exist in the script for its test suite and its usage text names only `LLAMA_CUDA`: they are an undocumented surface.
- **`eds-avc` stays on b9286.** `LLAMA_BIN_DIR` points off the PATH, so the name `llama-server` keeps resolving to b9286. Switching an ongoing model comparison to another inference engine is an analysis decision, left to the user.

Rejected: a source build for sm_75, which `/usr/local` or an admin would own and which `llama-update` cannot roll back; the manual `curl` and `tar` of the two archives, which loses the gate and the rollback for no gain; `LLAMA_BIN_DIR=/usr/local/bin`, which would move `eds-avc` onto b11065 behind its back.

Untested: the first-start JIT time on Turing, and whether `llama-update` run through `sudo env` behaves as under the user account; running it against scratch paths from `ju-TP` was refused on 2026-09-24, so its overrides are checked by reading the script only.

## The source build of `/data2` replaces the b11065 install, 2026-11-04

Decision of the user, which overturns the section above: `cpd` keeps the llama.cpp it already has, at `/data2/llama_cpp_bin/llama.cpp/build/bin/llama-server`, and no build is installed beside it.
So `llama-update` is not run there, and its three overrides `LLAMA_OPT_ROOT`, `LLAMA_BIN_DIR` and `LLAMA_STAGE` stay a test-suite surface, which cancels the amendment `DESIGN-GPU-REMOTE.md` records for them.
The decision was taken believing that build recent, which it is not; the trial of the next section upheld it on measurement.
The case for b11065 had been option support, not the architecture.

`_meta/cpd000001/probes/recon.sh` answered in one pass whether that build accepts the options the parameters rest on, and the other open points: round trips between `ju-TP` and `cpd` are the expensive part, so the probe is tracked and reaches `cpd` by `git pull`.
It tells an option that is absent from one that is undetermined, because a source build missing a shared library would otherwise read as a build too old to carry the options.

The recon log showed no `llama-server` running under any user, so nothing had claimed that lifecycle.
The only resident inference service was `ollama`, under its own unit on port 11434, which no decision here involves.

## The `/data2` build is b9286 and lacks only `--reasoning-effort`, 2026-11-04

Measured by `recon.sh`: the binary answers `version: 9286 (99d4026b1)`, built 2026-08-14, and belongs to another user (mode 775, inside a `/data2/llama_cpp_bin` that same user owns).
It is therefore the very build `eds-avc` calls.

Of the six options the parameters rested on, five are present in the raw help: `--reasoning`, `--sleep-idle-seconds`, `--no-mmproj`, `--jinja` and `--offline`.
The one absence is `--reasoning-effort`; `--offline`, attributed to b11065 above, exists at b9286 too.

The `required options` block of the recon log of 2026-11-04 (no longer tracked) is wrong, and the raw help dumped below it is the authority: it reports `--offline`, `--hf-repo`, `--ctx-size`, `-hf`, `-ngl` and `-m` as not found, the probe having piped the help into `grep -q` under `pipefail` (since fixed to a here-string; the shape is in `feedback_shell_grep_pipefail`).
No log from `cpd` shows the corrected verdict.

**The trial settles the choice in favour of b9286.**
`_meta/cpd000001/probes/trial-check.sh` showed that the model loads, the chat template is accepted, `--reasoning off` and the non-thinking sampler reach the server, tool calls work and the idle sleep returns the VRAM.
The template concern that justified a recent build did not materialise, so keeping b9286 costs only the thinking A/B on the as-built note's `Deferred` list.
One objection stands and no measurement answers it: a rebuild or a deletion by the binary's owner breaks the server with no notice, and the escape hatch is the b11065 route above.

## opencode is the upstream binary, its provider declared once in `/etc/opencode`

Deferred with the multi-user shape (the as-built note's `Deferred` list): the release binary in `/usr/local/bin`, so that other users need no Node, and an `/etc/opencode/opencode.json` holding the provider and `model` only, so that it imposes nothing else on them.
That managed directory is the highest in precedence (opencode.ai/docs/config, read 2026-09-24: "Configuration files are merged together, not replaced", later locations overriding "only for conflicting keys"), and the v2 page read 2026-11-04 keeps it so.
Other users would get opencode's default permissions, which let the shell run unasked, as stated on 2026-09-24, before V2.
The migration to V2 is in `DESIGN-OPENCODE-HARNESS.md` § "The harness migrates to opencode V2, decided 2026-11-11".

## The user's harness comes from a clone of the public dotfiles

Scope decided by the user on 2026-09-24: the most complete harness possible without what is specific to Claude Code, which will never be installed on `cpd`.

`hebstr/dotfiles` is public on GitHub (checked 2026-09-24), so `cpd` pulls a clone and stows it for the user's account alone; the packages and commands are in the as-built note, section "Reproduction".
`llama-session` and `sys-update` land on the PATH that way and are not to be run there.
The hook scripts the plugin calls parse their payload with `jq`, a dependency bare opencode does not have.

The seven skills of `hebstr/skills` reach opencode from a second clone, while the third-party plugin skills of the Claude Code cache stay out: `DESIGN-OPENCODE-HARNESS.md` § "The seven skills of `hebstr/skills` leave the farm for the clone, 2026-11-08".

**The packages are not forked per machine, measured 2026-11-04.**
The user asked whether an `opencode-ju` and an `opencode-cpd` should split, the `hf` against `--hf-repo` difference being the reason given; that difference lives in `llama-session`, so it bears on no file of the `opencode` package.
What is machine-specific there is a few keys of `opencode.json` (`model`, the provider, `skills.paths`), against an `instructions` list and a permission block that are not.
That block is the security surface and it moved twice after this note was written (`df43109`, `1d81e36`), which is where two copies would drift.
The `agents` package needs no fork either, opencode discovering `~/.agents/skills` natively rather than through `skills.paths`.
A `skills.paths` entry naming an absent directory costs nothing: `opencode debug skill` exited 0 with nothing on stderr (measured on `ju-TP`, V1).

**The machine-specific keys live in the tracked file.**
They were meant for `/etc/opencode` and were written into the shared file as built (`71ff1ec`, `d7b04c8`), which left `ju-TP` with a port and a model id that describe `cpd`.
The user stated on 2026-11-05 that opencode will not be used against `ju-TP2` until further notice, which removes the second consumer: one stowed file naming `cpd` describes the only setup that runs.
The `ju-tp2` provider stays declared and unused with its own limit, so that the day `ju-TP2` returns only `model` changes.
The managed route stays the answer the day two machines serve at once (the as-built note, "Where the machine-specific keys live").

## Parameters

The values that run are in `opencode-serve` and in the as-built note, section "Parameters and why".
This table keeps what neither says.

```
| Parameter | What binds |
|---|---|
| --parallel | 1, one user at a time and the others queued; two users were sized on 2026-09-24 at --parallel 2 --ctx-size 196608, 98304 per slot for 12 GiB of KV at the computed 64 KiB per token |
| --no-mmproj | the model is multimodal and -hf fetches its projector by default; opencode sends no images, and under --offline an uncached projector would fail the load |
| --reasoning-budget 0 | rejected 2026-09-24 for --reasoning off: that flag ends thinking mid-generation under the thinking template, while the author's config switches mode and sampler together, citing the model card's warning that the thinking preset "causes repetition on the non-thinking path" |
| sampler | opencode sends no temperature for a Qwen id (`temperature` in `packages/opencode/src/provider/transform.ts`, read 2026-09-24 on V1, not rechecked on V2), so the server's sampler applies |
| limit.output | 16384: the raise to 32768 decided 2026-09-24 was never applied to opencode.json; it is a one-key edit if an answer is ever truncated |
| MTP | not used: the author reaches ~92 tok/s against ~44 with `ggml-org/Qwen3.8-27B-GGUF`'s `mtp-Qwen3.8-27B-Q4_0.gguf` (1.6 GiB), unsloth's GGUF shipping no MTP head; deferred to after the chain is validated |
| --sleep-idle-seconds | 1800, against a cold load of about 40 s for a 27B in the eds-avc logs |
| host, port | 127.0.0.1 and no API key, local users only, on a port distinct from eds-avc's LLAMA_PORT |
```

## Open points

What still binds:

- **Whether a managed `/etc/opencode` file wins the merge against a stowed one**, never tested and not currently needed: it decides the multi-machine and multi-user shapes both, and `opencode debug config` answers it in one command. The fallback if it loses is a real `~/.config/opencode/opencode.json` on the machine concerned instead of a stow link.
- **Machine-specific rules text describes `ju-TP` and reaches `cpd` through the clone**: since `environment.md` and its tool inventory were deleted on 2026-09-26, it sits in `rules/install.md`, `rules/chromium.md` and `rules/python.md` ("Interpreters on this machine"), so a model reading them there gets `ju-TP`'s paths and pitfalls. Left as is; nothing on `cpd` tells it apart yet, and the harness now runs there, so a model does read them.
- **The clone is a consumer, never a place the repository is edited**: it stays current by `git pull --ff-only` there, which refuses rather than reconciles if anything diverged locally. `_meta/notes/system/backup-cpd000001-setup.md` copies files out of `edjulien@cpd000001:~/dotfiles`, so a local edit would also travel into the backup. The skills clone takes the same posture.
- **For the deferred multi-user shape only**: whether `--offline` needs write access to `/data2/llama.cpp`, which reading alone did not answer. Reading is settled, the cache being mode 777 with `other::rwx` and its snapshot files `-rw-rw-r--`, so no ACL is needed for a service user to load the model.
- **Whether llama.cpp stays the engine at all, reopened 2026-11-07** on a throughput motive. `_meta/notes/llm/cpd-inference-engine-reco.md` holds the verdict (llama.cpp stays, b9286 stays for now), the ordered action list and the revisit triggers; the warm prefill baseline it asks for has not been taken.
