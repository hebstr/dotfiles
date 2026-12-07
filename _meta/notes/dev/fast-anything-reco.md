# fast-anything: install it to speed up slow R code?

2026-11-29. Decision asked: does fast-anything (`EL4CTEO/fast-anything`) reliably speed up a slow R script or package of this machine? The user's words for the question: "Un code R lent".

## Restating the question

1. Does its R backend reach the R code written here?
2. Where it reaches, does its "same behaviour" proof hold for R?
3. What in its method is worth keeping without the tool?

Done means a verdict with a revisit trigger and a revert path. Out of scope: the eleven other languages and the Android ranking.

The reach question of `/poc` step 2 carried the verdict: the reach found cannot be used. Sources were read for steps 3 and 4 too, no trial was proposed, and nothing was installed, run or measured.

## The tool

Read on 2026-11-29 at tag `v0.9.1`. A Rust CLI (MIT) that profiles an app, records real calls to a hot function, has a coding agent port it to Rust, replays the recordings against the port, then appends a shim to the original source file that swaps the port in.

Repository created 2026-11-21: eight days old, 21 releases, no milestone, 2 open issues, 15 non-bot contributor accounts of which the top two hold 194 of 254 contributions, 4794 stars for 9 watchers. crates.io serves 0.9.1, npm `latest` served 0.9.0. Install: `cargo install fast-anything` or `npm i -g @el4cteo/fast-anything`.

R support is a single issue and its PR (#57, #58). The README results table publishes no R figure. CI runs the R pipeline end to end on a toy fuzzy-dedupe example with a hand-written reference port (`reference/port.rs` copied over `port.rs`), so no agent-written R port is tested there.

## Decision

1. **Reach: one function, and not usably. Rejected for this machine.**

The contract, read in `src/r/bridge.R`, `src/r/runner.R` and `src/r.rs`:

- Arguments and results are limited to atomic vectors and lists. `.fa_json` rejects any object with an attribute other than `names`: data frames, tibbles, factors, dates, matrices.
- Only top-level definitions in `.R` files under the project folder, run through `Rscript app.R`. No `.qmd`, no `-e`, no `--vanilla`.
- `...`, I/O, randomness (`sample`, `runif`, `rnorm`, `set.seed`), `<<-`, `assign` and call inspection (`missing`, `match.arg`, `on.exit`) block a function.

The corpus (`R-edstr`, `R-hebstr`, `md-nesrine`, `crpv-ciclo`, `crpv-hyperprogression`, the `umb-*` projects, `ipl-sca`) was read statically. Its explicit `for`, `while` and `repeat` loops outside tests and vendored scripts walk file names, a call tree, a directory tree, a grob tree, a Word document body, a list of Word heading styles and three Unicode planes: none is numeric computation.

The one recorded performance work is `R-edstr/.claude/PERF.md`, three closed campaigns. Its closing profile (2026-07-25, AC, 7883 documents, about 38.5 s) is flat, no stage above a quarter, and `PLAN.md` puts perf work of any kind out of scope. One lever is left unbuilt there (a `re2` swap in the Match token stage, ceiling 8.5 %, no Rust involved), plus parallelism over documents, untried.

**The one fitting function is `.re2_fold`** (`extract_helpers_re2.R`): top-level, deterministic, character vector in, character vector or plain list out, and its two passes total about 20 % of that profile. `scan` would likely rank it as portable. It is rejected there on three grounds, any one of which rules out adoption:

- `edstr` is a package, and `enable` leaves the library in `.fast/lib`, built with `target-cpu=native`, outside it; where the library is missing the shim silently falls back to the R function.
- Its arguments are clinical text, which the tool records and hands to the agent.
- `PERF.md`, "Engine decision: fold + re2, Rust rejected", already turned Rust down for the matching engine to avoid a toolchain dependency, and perf is out of scope.

A port would also have to reproduce ICU `Latin-ASCII` exactly. No trial was proposed.

2. **Proof: weaker for R than the README says.** See the usage warning. It did not carry the verdict.

3. **Concepts: one transplanted**, the A/A control of `fast_bench` (each round runs the original twice, and a change counts only outside that noise band), added to the memory `feedback_benchmark_power_state`. Two more stay here as practice for a hand-made R port: record real calls and keep every fifth one hidden from whoever writes the port, and compare with `identical()` before relaxing to a tolerance.

### Revisit trigger

Either of:

- a profile (`profvis`, `Rprof`, or a Python profiler) of an R or Python script of the user's, outside a package and on data that may leave the machine, showing most of its runtime in a hand-written deterministic function whose arguments and result are plain data (for Python, NumPy arrays included), and that no built-in or compiled-package function already does;
- upstream `.fa_json` accepting data frames, factors or matrices, or `enable` building a port into an installable R package.

On the first, try vectorisation or an existing compiled package, then a hand-written `Rcpp` or `cpp11` port (both installed), before reopening this.

### Revert path

Nothing was installed. If a trial ever runs: `fast-anything disable <id>` first (the shim is in the source file), then `rm -rf <project>/.fast`, then `cargo uninstall fast-anything` or `npm uninstall -g @el4cteo/fast-anything`, and for the plugin `/plugin uninstall fast-anything@fast-anything` plus `/plugin marketplace remove fast-anything`.

### Usage warning

Anyone reopening this reads these first.

- **Real data reaches the model.** `TASK.md` quotes recorded calls, and `recordings.jsonl`, which holds the calls not held out (up to 500 are recorded), sits in the folder where the agent runs with `Read` allowed. On clinical code this sends patient data to the agent's provider. `.fast/.gitignore` excludes `*.jsonl` and `*.rds` from git only.
- **`--agent claude` is a broad grant.** It spawns `claude -p --permission-mode acceptEdits` with `Read`, `Edit` and `Write` unscoped and `cargo build`, `cargo test` pre-approved (both execute build scripts), after removing `CLAUDECODE` from the environment. "Only edit files in this folder" is a sentence in `TASK.md`, not a restriction.
- **R edge cases are narrower than announced.** The README lists NaN, ±infinity, -0.0 and bigger inputs. `edges()` in `runner.R` tries 0, 1, -1 and NA for a double, `variants()` and `small()` only shrink inputs.
- **Error behaviour on edge inputs is untested.** `try_case` drops any generated input on which the original raises, so a port that returns a value there passes. A recorded error is only checked as raised or not.
- **Equality is loose.** `.fa_same` equates integer and double, treats `character(0)`, `numeric(0)` and `NULL` alike, and allows a 1e-9 relative tolerance.
- **`scan` can announce as portable what cannot be recorded.** Package calls are not blockers, so a data-frame function passes the static check and its calls are then skipped.
- **`rv` projects are not excluded.** `SKIP_DIRS` names `renv` and `packrat`, not `rv`, so `scan` also reads `.R` files under `rv/`.
- **Speedups mix two effects.** The README states that generated ports are multithreaded. This pass reads the example originals as single-threaded and naive: the R one hand-writes a Levenshtein distance that `utils::adist` provides.

Harness surface, for completeness: the plugin ships a skill, a `/fast` command and an MCP server of eight tools, no hook. It would write `enabledPlugins` and `extraKnownMarketplaces` in the Stow-managed `settings.json`. The CLI alone writes under `<project>/.fast/` and into the ported source file.

## What stays uncovered

- This pass profiled nothing. The `edstr` shares come from `PERF.md` and predate its 2026-07-27 `longest_match` change; outside `edstr`, a slow spot may exist that static reading does not show.
- Whether a Rust `.re2_fold` would be faster is untested. The bridge encodes arguments to JSON in R (`.fa_str`) and reads the reply with `eval(parse())`, which on tens of megabytes of text may cost more than the fold.
- R code that lives only on the hospital servers was not read.

## Other cases, same day

2026-11-29, after the R verdict, on the user's question about the other uses. Read statically, nothing profiled.

### Python: wider reach, no local workload

The contract (`enc` and the blocker list in `src/python/runner.py`, the launcher rules in `src/python.rs`) takes scalars, strings, bytes, lists, tuples, dicts, sets, dataclasses, NamedTuples and numeric NumPy arrays up to 1 MiB each. pandas and polars frames are unsupported. Instance methods, nested, async and generator functions, I/O, randomness and global writes are blocked. It launches `python script.py` or `python -m`, also through `uv run`; `streamlit run` is refused.

In the local projects the heavy work visible by reading is a request to a model server (`infer_one` in `pred/lib/inference.py` of `eds-avc`, I/O, with the time spent in the server), dataframe work in polars or pandas, and `httpx` or `pdftext` calls in `litrev`. No timer or tracking note searched records a CPU-bound Python slowness. The Python scripts of dotfiles were not examined.

A search for per-row Python over dataframes, the one shape that would fit inside pandas or polars code, found nothing to port: `map_elements(progress)` in `crpv-hyperprogression` spends its time in the model call, the Excel export loops take openpyxl objects, `code_badges` in `eds-prise` takes a DataFrame, and `cs_badges` and the number formatting in `apply` are too small to gain.

The `streamlit run` refusal concerns the profiling launcher only. `enable` appends the swap to the module itself (`shim` in `src/python.rs`), so a `lib/` function profiled from a plain `python` script is also replaced in the app that imports it, on the machine where the library was built. Elsewhere the import fails and the Python function stays, silently.

### Other languages: nothing to apply it to

The own JavaScript and TypeScript found is a VS Code extension (`collab-comments`), the `pele` render scripts of `R-hebstr`, the opencode plugin `claude-hooks.ts` of dotfiles, and front-end, build or lint files: no app launched by `node` with a recorded slowness. No own Ruby, Java, Kotlin, Go, PHP, C, C++ or C# was found, hence no Android app to rank either. Shell, Lua and Rust are not supported languages.

### A fork to close the gaps: declined

The user proposed a fork under `~/Documents/packages/` to implement what the tool lacks. Declined on 2026-11-29: no local code would consume the result.

- Upstream moves fast (255 commits between 2026-11-21 and v0.9.1) and takes contributions (93 of the 98 closed pull requests from others merged), and a fork carries every language for an R backend of about 56 KB out of 1.36 MB of sources.
- The R verification gaps are small upstream pull requests. Data frames and packaging are the large part, and `rextendr` already serves Rust inside an R package.
- The data and permission concerns need no fork: `--agent` takes any command that reads the prompt on stdin, split on whitespace, so a wrapper script can set a local model and narrower rights.

It reopens on the first revisit trigger above, or on the user wanting to learn Rust or contribute for its own sake, in which case an upstream pull request comes before any fork.

### Keeping it at hand: no

Eight days old with 21 releases: what would be installed today would be stale on the day a trigger fires, and installing then is one command.
