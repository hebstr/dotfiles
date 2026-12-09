# DESIGN-TRANSCRIPTION.md

Design note for turning meeting recordings (`.3gpp.3ga`, Android voice recorder) into text on `ju-TP`, and for the dictation tool that sits beside that need.
Decided 2026-09-29, the tool written 2026-10-04.
This note is gitignored, unlike the notes of this `.claude/` that the repository tracks since 2026-11-07, so no push carries it and it exists only on the machines Syncthing reaches.
`project_transcription_local_cpu` holds the decisions themselves, the measured throughputs and the Handy settings, and points here for the rest: what is left here is the reasoning behind each, the rejected ways and the measurements nothing else carries.

The starting proposal was OpenWhispr on `ju-TP` with inference delegated to `ju-TP2`'s GPU, mirroring `DESIGN-GPU-REMOTE.md`.
It was rejected.
What follows records why, so the house reflex is not reproposed.

## Handy alone covers dictation, and OpenWhispr is not installed

Decision: dictation stays on Handy, and nothing was installed for it beyond its models in the Hugging Face cache and the `handy` stow package carrying its settings.

The two tools are substitutable for dictation rather than complementary.
Handy is push-to-talk into the focused field and nothing else: its README documents no file import, no remote ASR endpoint and no diarization.
OpenWhispr does all three on top of dictation, which is the only thing that could make them complementary, and the tool decided below covers all three without it.

## The dictation settings, decided 2026-10-02

`_meta/notes/system/dotfiles-bootstrap.md` § "Per-package caveats" points here for the reasoning behind the model, the language and the two shortcuts, and carries the rule that the versioned copy of `settings_store.json` is edited with Handy closed.

`selected_language` must name French explicitly, never `auto`.
Canary advertises `supports_language_detection: false`, and `effective_language` in Handy's `src-tauri/src/managers/model.rs` resolves an `auto` intent on a model without detection to English ("we never hand the engine auto").
The onboarding default therefore fed French speech to an English-forced decoder, and also suppressed the French filler list, since `gated_filler_words_for_language` gates removal by output language and maps `fr` to `euh` alone while `en` maps to `um`, `ah`, `eh`, `ha`.

The model in force is `parakeet-ultra` at Q8_0, confirmed by the user 2026-12-01 with no reason recorded.
It replaced `cohere-transcribe-03-2026` at Q5_K_M, chosen on 2026-10-02 on accuracy first among the families that decode here at all, a third model family accepted as the price.
The axes of that choice were the accuracy and speed scores of the catalog embedded in the binary (`handy --list-models --json`), the languages a row covers, and the GGUF `transcribe.cpp` engine, which registers two compute devices here (`Vulkan0`, the Iris Xe, and the `alderlake` CPU backend) where the ONNX engine of the legacy build registers none.
`granite-speech-4.1-2b-nar` lost the tie at equal accuracy and equal size on 0.37 of speed against 0.63 and five languages against fourteen.
**The fallback, should it ever regress, is `whisper-large-v3-turbo` Q8_0**, whisper being the family observed to decode here; `parakeet`, the family now selected, is also that of upstream `#2187`, an intermittent fault with no established root cause (closed as stale).

`shortcut_activation` is `hold_or_toggle` rather than `push_to_talk`: a prompt dictated in one go outlasts a held key, which was the complaint that opened the subject.
Plain dictation sits on `ctrl+shift+space` and the inert post-processing action moved to `ctrl+alt+space`, because the two had collided on the first binding and Handy then registered neither (`could not register 'transcribe': Shortcut 'ctrl+shift+space' is already in use`), leaving dictation with no shortcut at all.
`Shortcuts initialized successfully` at the next restart says the binding was registered and nothing about it ever firing: see the Wayland section below.
Two combinations are out of reach whatever happens: GNOME holds `Alt+space` for the window menu and `Super+space` for the input source, and a binding is rejected outright unless its modifiers come first and it carries a single main key.

## GNOME Wayland cannot carry Handy's shortcut, and the session moves to Xorg

Decision of 2026-10-02, accepted by the user the same day: `ju-TP` logs into the Xorg session for dictation to work at all, rather than building the Wayland path.
The cause, the Wayland route that lost, the lever, the trap that made a first attempt fail silently, the checks that say which session is running and the `gdm3` conffile risk are all in `project_transcription_local_cpu`.

**The grab is not dead under Wayland, which matters for what a test proves.** On 2026-10-02, still under Wayland, `handy.log` held four `tauri global-shortcut event` lines for `transcribe` within seven seconds, with the pipeline running end to end behind them, the focused window not recorded.
So a press reaching Handy depends on the focus context rather than on the session type, and silence in the log is evidence about that press alone.
Insertion was the wall that carried the Xorg decision.

Beyond the parts `project_transcription_local_cpu` names, the Wayland route costs a udev rule for `/dev/uinput` (`root:root 0600` with no rule at all on 2026-10-02) and the `ydotool` daemon at session start, with upstream bugs open on GNOME Wayland on that date.

**Cheaper than that route by half, if Xorg ever becomes untenable:** `handy --help` documents `--toggle-transcription`, `--toggle-post-process` and `--cancel` as "sent to running instance", so a GNOME custom keyboard shortcut running `handy --toggle-transcription` drives dictation through the compositor's own binding and drops both `handy_keys` and the `input` group from that route.
It buys nothing on insertion, which is what the Xorg decision actually rests on, and it gives toggle only, never hold.

## whisper.cpp has no Linux CUDA binary, which is why the GPU path is faster-whisper

The refusal to cross to `ju-TP2` that this section used to carry fell on 2026-10-03, the user accepting the SSH hop when it buys output.
Two of its three arguments went with it, the one-off volume and the OpenWhispr self-hosted shape.

One still binds. **There is no prebuilt whisper.cpp CUDA binary for Linux**, the Ubuntu release job configuring without `GGML_CUDA` and every CUDA asset of the release being a Windows one, and `DESIGN-GPU-REMOTE.md` § "The CUDA 12.8 artifact, not the 13.3 one" already recorded that no CUDA toolkit is installed on `ju-TP2`, only the `cudart` shipped beside the llama.cpp build.
A whisper.cpp GPU path there therefore means installing the toolkit and compiling, where CTranslate2 reads the GPU through that same llama.cpp tree with no wheel and no toolkit.

**The link stays the wrong thing to hang dictation on**, which is the one place the refusal still holds as written: `DESIGN-GPU-REMOTE.md` § "Open points" records the SSH link failing twice in two days, and dictation is interactive on audio lasting seconds, so a remote hop buys nothing and inherits that failure.

## What the batch reads, and why it installs nothing

What settles the stack against the alternatives is that it installs nothing on the system.
Probed on 2026-09-29 in the scratchpad, `uv run --with av`: PyAV, which `faster-whisper` already depends on, exposes the `amrnb`, `amrwb`, `libopencore_amrnb` and `libopencore_amrwb` decoders and the `3gp`, `3g2` and `mov,mp4,m4a,3gp,3g2,mj2` demuxers.
The `.3gpp.3ga` files are therefore read directly, with no conversion step and no system ffmpeg, which `ju-TP` does not have.
That probe was about the container and no input actually carries an AMR suffix: `feedback_review_severity_shell_installers` dismisses a review finding about the tool's suffix list on both of those readings, so the decoder list and the codec reading below are held here for that citation.

The weakest assumption of the decision was that accuracy would survive narrowband audio, and **it was falsified on 2026-09-29, in the reassuring direction**: the `.3gpp.3ga` extension suggested AMR-NB 8 kHz from an Android voice recorder, and both recordings read through PyAV are AAC mono at 48 kHz, 128 kb/s.
Whisper resamples to 16 kHz, so the input is above what the model needs and the ceiling is set by room acoustics rather than by the codec.
The batch is those two files alone, `eds-prise/docs/_archive/transcript/audio.3gpp.3ga` at 44.4 minutes and `eds-epimad/docs/transcript/2026-03-23_eds-epimad.3gpp.3ga` at 47.2, 91.6 in all, nothing else under `~/Documents/des/eds/` matching an audio extension.

## The reco, 2026-10-03: one model on both hosts, diarization on CPU

`/workflow:reco` ran on 2026-10-03 and settles the model, the diarization stack, the topology and the pins.
One configuration per host, and the model is the same on both.

**The model is `large-v3-turbo` everywhere, and the GPU buys no ASR quality.** CRIM's benchmark on CommissionsQC (arXiv 2508.21193), 24 models on spontaneous Québec French from public inquiry hearings with reverberation, 262K words, basic normalization, RTX 2080 Ti at batch 1: 8.2 % WER for `whisper-large-v3-turbo` against 8.4 for `whisper-large-v3`, 9.2 for `w3-large-v3-fr-d16`, 10.1 for `whisper-large-v3-french` and 26.0 for `canary-1b-flash`.
Two families are therefore disqualified rather than merely unchosen, and are not to be re-proposed.
The French fine-tunes: the paper states "We observe that French fine-tuned versions whisper-large-v3-french and w3-large-v3-fr-d16 actually perform worse than their original multilingual versions", which also voids the 1.6 GiB `ctranslate2/` conversion shipped inside `bofenghuang/whisper-large-v3-french-distil-dec16`.
And canary, at over three times the WER of `large-v3`, already dead on `ju-TP` for an unrelated reason.
The same paper voids FLEURS and Common Voice as predictors for this audio ("the worst performing model on CV is whisper-large-v3, which is the best performing model on CommissionsQC"), which is what makes the vendor figures of Parakeet TDT 0.6B v3 and Canary weak evidence here.
The expectation to hold is Marie et al.
(arXiv 2603.00086) on French spontaneous clinical speech, "word error rates often exceeding 30%", not the 8 % above.

**The GPU ASR path costs no new CUDA bytes**, `ctranslate2` reaching the GPU through the `libcublas.so.12` of the llama.cpp tree that `llama-update` already poses, with no CUDA toolkit and without the 581 MB `nvidia-cublas-cu12` wheel the `faster-whisper` README prescribes.
That README is stale on a second point, verified on the wheel itself: `libctranslate2.so.4.8.2` references only `libcublas.so.12` and `libcuda.so.1`, no cuDNN at all.

**Diarization is `pyannote.audio` 4.x with `speaker-diarization-community-1`, on CPU, in a process of its own.** CPU rather than GPU for three reasons: `torch`'s default PyPI wheel declares `nvidia-cudnn-cu13` plus three more `cu13` packages, over 2 GB on a metered plan and a second CUDA generation beside the CUDA 12 that CTranslate2 needs; pyannote issue #1963, open since 2025-12-07, measures a 9.54 GB VRAM peak on a 72-minute file under 4.0.3 against 1.59 GB under 3.3.2, and that is a GPU allocation; and the choice costs time rather than quality, the model and its DER being identical either way.
A separate process is what keeps the diarization peak from ever coinciding with the ASR model.

**The topology is `ssh` execution of the payload, not an HTTP server.** No maintained server offers both an ASR measured on spontaneous French and an imposed speaker count.
`NVIDIA/NeMo-Speech.cpp` ships the one prebuilt Linux CUDA binary needing only a driver, Turing-class and newer, and its `nemo-speech serve` exposes `/v1/audio/transcriptions` and `/v1/audio/diarizations`, so it would mirror `llama-update` and `llama-session` exactly: it loses on `docs/api.md` giving `max_speaker_count` as "ignored \| deprecated compatibility field", and on its Parakeet and Nemotron models having no spontaneous-French measurement, the diarizer's own card reporting no French evaluation at all.
`whisper-asr-webservice` does accept `min_speakers` and `max_speakers`, and needs Docker, absent from `ju-TP2` again on 2026-10-03.

**Two facts the design must carry, read 2026-10-03.** The model repository was renamed: `mobiuslabsgmbh/faster-whisper-large-v3-turbo` answers HTTP 307 to `dropbox-dash/faster-whisper-large-v3-turbo`, not gated and MIT either way, so the old id still resolves and the existing cache entry is untouched, but the tool names the current id rather than depending on a redirect.
And one gated repository is enough, `speaker-diarization-community-1`, because it is self-contained: its `config.yaml`, read on `ju-TP2` once access was granted, names `$model/segmentation`, `$model/embedding` and `$model/plda`, weights of its own repository, so it pulls neither `pyannote/segmentation-3.0` nor `wespeaker-voxceleb-resnet34-LM`.
Both of those carry their own `gated: auto` and matter only to the legacy 3.1 pipeline or to the ONNX route.
That same config names `VBxClustering` rather than the agglomerative clustering of 3.1, and sets `segmentation_batch_size: 32` with `embedding_batch_size: 32`, the second being the lever pyannote issue #1963 implicates in its spike.

**The hallucination filter has a published source, and none was built.** NVIDIA's Granary pipeline ships a frequency-ranked French phrase list, `dataset_configs/multilingual/granary/partials/common_phrases/fr.txt`, around 150 lines headed by `Sous-titrage Société Radio-Canada 150783` and `Merci 79917`, which are the exact phrases both this note's batch pass and Handy produced on silence.
Only its multi-word entries are usable as a blind filter, the tail being single words that are legitimate French in a meeting, so what is left is the hardcoded phrase list the build discipline defers to the user; the VAD at `min_silence_duration_ms` 1000 already suppressed the phantoms in the 2026-09-29 pass and no flag of the approved argument surface consumes a filter.

## The tool is one bash driver over one Python payload, approved 2026-10-03

Decision: `bin-tools/.local/bin/transcribe`, a bash driver, plus `bin-tools/.local/bin/transcribe-payload.py`, a PEP 723 script run through `uv run --locked --script`, with `_meta/tests/bin-tools/transcribe.bats` beside them; all three were written on 2026-10-04.
The driver owns the command line, the host choice, the staging of the audio and the teardown; the payload owns the ASR, the diarization and the merge, under the two subcommands `asr` and `diarize` that the driver calls in sequence.

Referent, reached at the first rung of the cascade: `llama-session` for the shell half, which supplies the environment-variable surface, the discrimination of an unreachable host from an absent service on ssh exit 255 that `unreachable_warning` carries, and the teardown on `trap cleanup EXIT`; `refs-lint.py` for a PEP 723 Python tool in `bin-gate/.local/bin/`; and `eds-avc/pred/avc_pred_output.sh` driving `avc_pred_output.py` for the launcher-over-payload split, which the user named.

Rejected: a single Python tool doing the SSH hop itself, which puts process and connection orchestration in Python where `llama-session` is the house precedent for exactly that, and takes the orchestration out of the bats gate that `prek.toml`'s `bats-tests` hook tends over `bin-tools/.local/bin/`.
Doing nothing did not compete: the prototype it would have kept, `eds-prise/docs/transcript/prise_transcribe.py`, gave no diarization, no GPU and no git safety net, `docs/transcript/` being gitignored there, and copying it per project multiplied all three.

### One locked environment carries both halves, against the reco's two PEP 723 blocks

The reco called for two blocks, the ASR half on CUDA 12 and the diarization half on the CPU torch index.
One block does it, measured on 2026-10-03, and the two `uv` traps that hid a wrong-index wheel behind it are in `project_transcription_local_cpu`: what the lock is load-bearing for beyond them is that `uv run --locked --script` refuses before any download on a stale one (`error: The lockfile at uv.lock needs to be updated, but --locked was provided`, exit 1), which is also what guards the `av` pin against a silent drift past 19.
`master` carries the `av` 19 fix (PR #1495, merged 2026-09-30, guarding the keyword behind `int(av.__version__.split(".")[0]) < 19`) but no release does, so the way out when upstream ships is a git install rather than a loosened bound.
`whisperx` 3.8.6 declares `requires-python = ">=3.10,<3.14"` and is out of the design on that alone.

**pyannote 4 prescribes the in-memory route itself**, ffmpeg being absent from both hosts and `torchcodec` a dependency whose library does not load here: the warning raised on import names the way out verbatim, "use audio preloaded in-memory as a `{'waveform': (channel, time) torch.Tensor, 'sample_rate': int}` dictionary", and `core/io.py` reaches `AudioDecoder` only when no waveform is given.
PyAV supplies it, decoding ten minutes of the AAC container to a 16 kHz mono tensor in 0.6 s.

### `num_speakers` survives VBx exactly, and CPU diarization runs at 2.27 x realtime

CPU diarization throughput, which no source publishes and the design was blocked on, was measured on `ju-TP2`'s 24 CPU threads on 2026-10-03, on the `eds-prise` recording with `num_speakers=3`.
Ten minutes diarized in 264.5 s, 2.27 x realtime, and the whole 44.42-minute file in 1187.6 s over 911 turns, 2.24 x realtime, so `VBxClustering` adds no superlinear cost over a meeting-length file, which was the one reason to distrust a ten-minute probe.
CPU therefore holds, and the `cu13` wheels and the 9.54 GB VRAM peak of pyannote issue #1963 stay unpaid.
On the 91.6-minute batch, diarization alone costs about 41 minutes, which makes it the dominant cost as soon as the ASR moves to the GPU.

**Three speakers asked, three returned**, on both `speaker_diarization` and `exclusive_speaker_diarization`: the reco left open whether an exact count survives the `VBxClustering` that `community-1` names in its `config.yaml`, and it does, so `--speakers N` is a constraint rather than a hint.

### The argument surface names the host explicitly and refuses to fall back

`transcribe --help` carries the surface itself, and `TRANSCRIBE_REMOTE` follows `llama-session`'s `LLAMA_REMOTE`.
Two of its properties are decisions rather than code.
Given both `--speakers N` and `--diarize`, the count wins whatever the order, since `--diarize` only raises the flag `--speakers` already raised: the help text says so rather than the parser resolving it, an order-dependent `--diarize` that cleared the count being the worse of the two surprises.

**And the remote is the default, where an unreachable remote refuses rather than falling back.** A silent fallback changes the duration by an order of magnitude and can make the request impossible to satisfy at all, the Hugging Face token living on `ju-TP2` alone.

The refusal carries ssh's own last stderr line, because ssh answers 255 for every failure of its own: a host key that changed, a key the agent no longer holds and a host that is down all reach the same exit, and a verdict that names only the host sends the reader to `--local` when the remedy is `ssh-keygen -R`.
Only the first probe captures it; the later ones keep the collapsed verdict, which `a host lost at the library check is called unreachable, not short of a library` pins.
The advice that follows branches on diarization and then, on a diarization run, on whether this host carries the token, through `have_local_token`, the single predicate `check_local_token` tests too, so that it states a host state rather than a tool incapacity.
It still names no token: `a host lost at the token check is called unreachable, not short of a token` requires that a host lost while the token was being checked stay distinguishable from a token that is genuinely absent, and the word "token" in both messages is what would collapse them, which is why the token-carrying branch reads `pass --local to decode and label here` rather than naming what the other branch lacks.
Two ways out of that same wording, both refuted on 2026-10-12 and not to be re-proposed: naming the missing token in the advice, which collapses it with the token check's own refusal, and making `transcribe_local` refuse diarization outright, which removes working functionality and breaks `HF_TOKEN in the environment stands in for the token file`.
The suite pins both branches rather than inheriting the host's state, with the empty string spelled out as `HF_TOKEN=''`, because `shellcheck` SC1007 refuses a bare `HF_TOKEN=` before a command.

Defaults per host, measured decisions rather than guesses, which is what `feedback_review_severity_shell_installers` rests on in dismissing a finding about them: the remote decodes on `cuda` at `float16` and diarizes on its 24 CPU threads, `--local` decodes on `cpu` at `int8` over 12, those being the thread counts of the two machines.
The VAD values measured on 2026-09-29 carry over unchanged, `min_silence_duration_ms` at 1000, `speech_pad_ms` at 300 and `condition_on_previous_text` false.

The audio is staged into a `mktemp -d` on the remote, never into `~/dotfiles` or `~/.claude`, which Syncthing keeps receive-only there.
The payload is reached by its path inside the synced tree rather than through a stow link, since a new script of a `bin-*` package is not linked on `ju-TP2` by itself: `refs-lint.py` was absent from `~/.local/bin` there on 2026-10-03 while `llama-session` resolved.
A teardown the driver could not confirm prints the path instead of claiming success, as `unreachable_warning` does for an orphan server.

**The remote `asr` stage always carries `--force`, whatever the user passed**, added 2026-10-13.
Every recording is staged under its basename into the one scratch, so two homonyms from different directories, which the duplicate check lets through since their destinations differ, meet the outputs the first one left there and the payload's own pre-existing-output guard refuses the second, aborting the run under `set -e` after the first was decoded and fetched, on a message naming a `/tmp/transcribe.XXXXXX` path the user never chose and that the trap deletes a moment later.
That guard protects nothing on the remote: the scratch is a private `mktemp -d` the run just created, and what the user's own outputs are guarded by is `check_clashes` here, before anything is staged.
The local path keeps the guard, where the payload writes to the real destination.

Every recording and `--out-dir` is made absolute before any staging, because scp reads the first colon of an argument carrying no earlier slash as a host separator: a bare `reunion 14:30.3gpp` passed from its own directory dies on `hostname contains invalid characters` at exit 255, naming neither the file nor the cause, while the same file given with any directory component copies (measured 2026-10-10 on OpenSSH 9.6p1).
It goes through `realpath -s` rather than a `${PWD}/` prefix since 2026-10-13, which resolves no symlink, so a recording reached through one keeps its outputs beside the link rather than beside the target, while collapsing the `.` and `..` segments: the duplicate check compares the strings `<dir>/<stem>`, so `a/rec.3gpp` beside `a/./rec.3ga`, two recordings whose stems do collapse onto one target, read as two distinct targets under a prefix that normalizes nothing, pass the check and write over each other, in silence now that the remote `asr` stage carries `--force`.

`scp` globs a remote source even in its SFTP mode, and that costs the fetch nothing: OpenSSH 9.6's `scp.c` calls `sftp_glob` with `GLOB_NOCHECK|GLOB_MARK`, and `sink_sftp` stats the pattern rendered back unchanged when nothing matched, so a stem carrying `[`, `*` or `?` is still fetched literally (read 2026-10-13 on the `V_9_6_P1` tag, against a review finding that called the decode lost).
What would break is a sibling in the scratch that matches the pattern, which asks for two recordings of one run whose stems are `rec[1]` and `rec1`.

**The copy-back happens twice when diarization is asked, once after each stage.** The decode is the cheap half (1.1 min against 20.2 min on the 44.42-minute file) and the labelling is where a run fails or gets interrupted, so bringing the transcript back before the long stage is what keeps a failed labelling from costing the decode as well, and what makes the json's own rerun property reachable at all rather than only advertised.
The second copy overwrites the first over the same paths, the payload rewriting both files in place.

### The transcript keeps its `[MM:SS.d]` lines and gains a label

The turns are read from `exclusive_speaker_diarization`, the overlap-free field of pyannote 4's `DiarizeOutput`, so no segment is given two speakers.
A segment overlapping no turn keeps its line and loses its label, an unlabelled line being honest where a carried-over label would invent a speaker.
The companion `.json` is what lets `diarize` be rerun without decoding again.

### The refusals, each cheaper than the pass it prevents

Two recordings of one run that write the same outputs, named before anything is staged.
`--force` does not license that one: it authorizes overwriting what existed before the run, never clobbering an output the run itself just produced, which is why the duplicate check runs whether or not it was passed while the pre-existing-output check stays under it.
Two inputs reach it without any odd spelling, the payload stripping every trailing audio suffix (`reunion.3gpp` and `reunion.3ga` in one directory) and `--out-dir` collapsing homonyms from different directories.

A Hugging Face token absent from the chosen host, checked before any inference rather than after forty minutes of ASR, and nothing passes its value: `huggingface_hub` picks it up from `~/.cache/huggingface/token` or `HF_TOKEN` with no argument.

A speaker count the audio did not support is reported against what was asked rather than refused, since no pre-check can make that refusal cheap: the discrepancy is knowable only once the diarization has run, so a non-zero exit there would throw away the pass it had just paid for.
The payload prints it on stderr, records `speakers_asked` beside `speakers_found` in the json, and writes the transcript either way.

A transcript that does not describe the audio handed to `diarize`, added 2026-10-10.
The driver cannot produce that state, passing one audio to both stages and refusing homonyms before anything is staged, so the trigger is a hand-driven payload over two recordings whose stems collapse onto one target; what it prevents is a plausible and wrong labelled transcript written over both outputs.
The guard compares names only: the durations sit in the json too, and comparing them would need a tolerance constant nothing measures.
Like the absent-transcript refusal beside it, it sits behind the pyannote import and so stays out of reach of the bats suite.

**`libcublas.so.12` missing from `~/.local/opt/llama.cpp` before a GPU pass is the real coupling**: that path is the stable link to the installed build and carries `libcublas.so.12`, `libcublasLt.so.12` and `libcudart.so.12` posed by the archive `llama-update` installs, so transcription is a third consumer of that tree beside `llama-session`'s `REMOTE_BIN`, and a future archive whose contents change breaks transcription without touching text inference.

### Two measurements on the decode and the merge, 2026-10-10

**`decode_waveform` now flushes the resampler, and the tail it was losing is 1 ms.** `av.AudioResampler.resample` buffers, and its av 18.1.0 docstring documents the flush contract verbatim (`None` to flush), so a loop fed real frames only discarded whatever the filter graph still held.
Measured on a synthetic 48 kHz mono second under av 18.1.0: 15984 samples against the 16000 expected, the 16 missing recovered by `resample(None)`.
The loss is the resampler's internal buffer, so it is constant rather than proportional to the duration, and at one millisecond it could not move a majority-overlap winner on second-scale segments: what the flush buys is a logged `duration` that matches the file, not a different transcript.

**The VAD padding does not mis-assign speakers on the corpus, and the shrink proposed against it is worse.** `speech_pad_ms` at 300 means a whisper segment can carry 0.6 s beyond the speech it transcribes, and `assign_speakers` weighs that padded interval, so a short segment at a speaker change could in principle be handed to the neighbour holding the padding.
Measured on `~/Documents/des/eds/eds-prise/docs/_archive/transcript/audio-labelled.json` (775 segments, 883 turns): shrinking every segment by the pad on each side changes the winner on 17 segments, of which 6 change to no speaker at all because the shrunk interval falls entirely in silence, and the flips land mostly on long segments (5.67 s, 5.34 s, 5.21 s) with winner shares of 0.06 to 0.24, which is overlapping speech rather than a padding artefact.
Exactly one flip has the shape the mechanism predicts, a short segment moving to another speaker, and its winner share is 0.68.
Reopen this only on a label disagreement heard on a short segment, never on another pass of the same measurement.

### The suite stays in bats, the payload's pure path running under the bare interpreter

`_meta/tests/bin-tools/transcribe.bats` stubs `ssh` and `scp` on the dispatch-on-remote-command-text pattern of `llama-session.bats`, and the payload's pure path runs in the same suite under the bare interpreter with no environment to build, because the heavy imports stay inside the stage functions rather than at module level: loading the payload as a module is itself the assertion that they do.
That also keeps the whole thing inside the `bats-tests` hook of `prek.toml`, which already fires on any file under `bin-tools/.local/bin/`.

**The three-step merge became one payload function, `label_segments`, on 2026-10-10, because the test helpers were replicating it.** `run_diarize` cannot be called from the suite at all, needing pyannote and real audio, so the choice was never between the real function and a replica but between one pure function and the two to three replicas that were growing with the suite, none of which exercised the payload's own copy: a change of composition there left every `_render` test green.

**A stub hides a contract unless the assertion is anchored.** The greps pinning the default host, an option's value or the staged basename carry `( |$)`, or `-F` with its surrounding spaces, an unanchored `--threads 24` having let `--threads 240` through; `--out-dir` needs no anchor, its own test asserting the file lands in the directory.
`-o BatchMode=yes`, which turns an ssh prompt into a refusal, is counted against the line count of both logs, a bare `grep` finding it in the staging `scp` anyway.
`LD_LIBRARY_PATH` is asserted as one contiguous string, the `check_remote_cuda` probe line having satisfied two separate pieces on its own.
The `mktemp -d` reply of the ssh stub carries a CRLF, which puts the driver's `tr -d '\r'` under every remote test.

### What the writing settled, 2026-10-04

Two of the points the design left to the writing carry a reason the code cannot; the others sit with the mechanisms they govern, above.

**The payload owns the output naming and the driver asks it for the stem, through `--print-target` on `asr`.**
The driver needs that stem before anything is staged, since the clash check has to refuse before a forty-minute pass rather than after one, and a second copy of the audio-suffix list in bash would drift from the Python one.
The flag answers before any import, under the bare interpreter the driver takes from `python3.14`, `python3.13` or `python3`, so a remote-only run never builds the local environment just to print a filename.
The copy-back reuses the same answer, which makes a divergence fail loudly on a missing file rather than silently mis-aim.

**The diarization reports through pyannote's own `ProgressHook`, which over the ssh hop prints one line per pipeline step.**
Without it the pass sat silent for the whole 22 minutes between "loading" and the turn count, the ASR half reporting every 25 segments while the longer half reported nothing.
Measured on `ju-TP2` through a non-TTY `ssh` on 2026-10-04: `rich` sees no terminal (`sys.stderr.isatty()` false), emits no escape sequence at all, and prints only each step's completed line, so the hook buys checkpoints rather than a live bar, which is the whole of what a piped stderr can carry.
`SpeakerDiarization.apply` declares `hook: Callable | None` and `Pipeline.__call__` forwards it through `**kwargs`, so it passes through the call the payload already makes.

### What stays out

No HTTP server, settled by the reco.
No dictation, which Handy owns.
No model updater, the Hugging Face cache doing it.
No naming of speakers, only labels.
No watched directory and no batch queue.
No waking of WSL, which belongs to `DESIGN-SSH.md` and its reopened keep-alive point.

## Rejected ways

- **OpenWhispr's graphical audio import**, dragging the files in and letting its bundled whisper.cpp and bundled ffmpeg work (`LOCAL_WHISPER_SETUP.md`).
  It is the least-effort path for a one-off, and it costs an Electron application captured by no stow package or updater of this repository, a second dictation tool duplicating Handy, and a meeting feature its own documentation meters by plan ("Account & Billing", "Meeting hours on your plan", read 2026-09-29).
- **The whisper.cpp command line on `ju-TP`**, from the CPU tarball under `~/.local/opt` as `llama-update` lays builds out.
  It needs ffmpeg from apt to produce 16 kHz WAV, so two system installs where the retained way needs none, and it forecloses diarization, which would then require a second stack anyway.
- **Delegating to `ju-TP2`'s GPU in any of these three forms**: a source build of whisper.cpp behind `nvcc`, a faster-whisper server with the pip CUDA wheels, or the Windows cuBLAS binary driven through WSL interop.
  The hop itself was accepted on 2026-10-03, and it buys the GPU without any of them, for the reasons under "whisper.cpp has no Linux CUDA binary, which is why the GPU path is faster-whisper".
- **Doing nothing.** No existing mechanism here transcribes anything, and Handy cannot read a file.

## Open points, and the hypotheses the measurements killed

- **`paste_method: direct` cannot use fast text entry on X11, so every insertion is one XTEST call per character.** `enigo` logs `fast text entry is not possible on X11` on all seventeen insertions of the 2026-10-02 pass, then "Trying to enter individual letters now", and a 250-character sentence took 256 `xtest_fake_input` calls spanning two log seconds, so roughly 4 ms per character.
  A long dictated prompt therefore types itself in visibly rather than appearing at once, and a 1,000-character one costs about 4 s.
  Nothing was dropped, against upstream `#429` on a first character lost with Direct.
  The levers if it ever grates are `paste_method` and `reliable_paste`, untested here.
- Whether OpenWhispr's local audio import is free or metered was not established, and it only matters if the retained way fails.
- **The VAD, not model size, owns the segmentation, and the remedy proposed against it would not have worked.** The first pass split fast dialogue into half-second fragments ("c'est parce que", "c'est le nom de", "l'étude"), a readability defect rather than a transcription error since the words were right, and `min_silence_duration_ms` at 1000 with `speech_pad_ms` at 300 restored full sentences with punctuation on the same passage with no model change.
  Moving to `large-v3` was proposed and retracted: segmentation comes from the VAD and the timestamp logic, so a 3 GiB download and a threefold slowdown would have bought nothing, and `large-v3` is the right lever only for wrong words, which nothing observed here calls for.
- **The Iris Xe beating the `alderlake` CPU backend by 1.8 x falsifies the reasoning this note had recorded**, that a Vulkan device without matrix cores or integer dot product would lose to AVX-VNNI.
  Both passes ran on battery at 28 % under the `powersave` governor, which is why the ratio is the result and the absolute times are not.
- **No canary model decodes anything on this machine, whatever its catalog scores**, measured 2026-10-02 across two canary models and both compute devices.
  Two facts behind that constraint, so it is not reopened cheaply: upstream has no matching report, the nearest (`#2187`, 2026-10-02) being intermittent with no established root cause (closed as stale) where this is deterministic and reproduces on a synthetic file that never touched the microphone; and the three models of that investigation have left the Hugging Face cache, so reopening it means re-downloading.
- **`log_level: info` is the whole fix for the cleartext dictation transcripts rather than half of one**, on a count taken on the debug log before it was lost and therefore not re-derivable from disk: its 31 cleartext occurrences all sat on `[DEBUG]` lines, every result line outside DEBUG being already redacted.
