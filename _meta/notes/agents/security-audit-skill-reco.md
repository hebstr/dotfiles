# security-audit-skill: install it, and run it on site-alisp?

2026-11-29. Decision asked: should `cloudflare/security-audit-skill` enter this setup, with the site-alisp repository as the use case? The user's words: "https://github.com/cloudflare/security-audit-skill/tree/main avec ce repo en cas d'usage".

## Restating the question

1. Is a full run on site-alisp, a static Quarto site, worth its cost?
2. Should the skill be installed at user scope?
3. What in its method is worth keeping without it?

Done means a verdict with a revisit trigger and a revert path. Out of scope: auditing the site, and judging the skill on targets this machine does not have.

## The tool

Read on 2026-11-29 at `main` commit `c1c8a8c`. MIT, an agent skill of 20 files: a six-phase audit run by parallel sub-agents, two zero-dependency Node validators, and a JSON schema for findings. About 183 KB of Markdown under `skills/`.

Created 2026-06-18, 3 non-bot contributors, no release, no milestone, 79,899 stars for 276 watchers. Last merge 2026-09-10, last commit 2026-09-14. 56 open issues and 89 open pull requests against 5 merged. Issue #171 (2026-11-27) announces a hard fork, XuanJian, on the ground that nobody lands fixes; the fork was not evaluated.

## Protocol

Reading only: no trial was proposed, nothing was installed or run, so what the skill would find on site-alisp is unmeasured. Corpus read on the site: the site's own executable and configuration files (the Lua shortcode, the Netlify ignore script, `netlify.toml`, the two `admin/` files, the embed page, `package.json`), 336 lines, plus one vendored Lua extension of 300 lines (its 22 KB minified script, served to visitors, not counted). Comparator: a single-agent review, the neutral arm of the only published comparison found.

The skill has two modes. A full audit runs on an explicit audit request. A guidance mode serves security questions and focused reviews with the relevant parts of the skill, with no phases, budget floor or output directory. The costs and measurements below are those of the full audit; guidance mode is unmeasured.

## Results

### Reach: runnable here, with no confirmable finding as configured

Node v24.22.3 and parallel sub-agents are present. The skill executes target code only inside an OS sandbox (no network, empty environment, read-only target, resource limits) and a `confirmed` record requires a locally observed result (`VALIDATION-AND-REPORTING.md`). `/usr/bin/bwrap` is installed, but `settings.json` has no `sandbox` key and the skill ships no wrapper. Without one no lead can end `confirmed`: whatever the source does not refute stays `needs_validation`, including a defect fully provable from source (upstream #160).

### Fit with the target: the boundaries it hunts are mostly absent from the source

The repository holds no server code and no authentication of its own; its CMS signs in through a third-party OAuth proxy deployed outside the repository. The decisive controls of a static site are hosted settings, which the skill forbids probing and records as `needs_validation`. Its companion classes that do apply (supply chain, client side) state that a mutable dependency is not a finding by itself, nor a missing framing header on read-only content.

### Cost of a full audit: seven agents at the floor

`SKILL.md` budget gate and `RECONNAISSANCE.md`: the `quick` profile needs four reconnaissance agents, at least one hunter, one final critic and one verifier per candidate. The default `standard` profile adds a second critic and a second verifier per candidate.

### Measured value: no recall gain over a single agent, on the only comparison found

Upstream #20 and its record (`TheColliery/.github`, `benchmarks/CoalBoard/SECURITY-AUDIT-2026-09-16.md`), run at `c1c8a8c`, `quick` profile, same model tier, one seeded multi-tenant web service, 15 seeded defects, n = 3. The author builds a competing tool, a third arm left out below (recall 0.867 at 7.66 USD); the single-agent control is the neutral arm. Not reproduced here.

```
median over 3 rounds     skill (quick)   single agent
recall                   0.467           0.467
precision (strict)       0.900           1.000
cost (USD)               29.95           2.06
wall time (s)            2392            412
```

Both arms missed every locale-specific and non-English-contract seed. The skill's median recall on ordinary defect classes was 1.0, as was the single agent's. The target is the skill's favourable ground, with real trust boundaries; extrapolating to a static site is an inference.

### Headline claim: published without data

The README states that a single run found roughly half of what repeated runs found. The linked Cloudflare blog post ("Build your own vulnerability harness") gives the figure for its initial ~450-line skill run on a single repository, citing "coverage metrics", with no run count, bug count or data.

### Harness collision: light but permanent

No hook, no MCP server, no `settings.json` write. A 359-character description loaded in every session, whose triggers ("security questions, focused reviews") overlap the built-in `/security-review` and `posit-dev:critical-code-reviewer`. Install through the `skills` CLI would vendor the 20 files under the tracked `agents/.agents/skills/` and add a lock entry (`~/dotfiles/.agents/design/DESIGN-AGENT-SKILLS.md`, "A single target agent makes the CLI copy instead of symlink"). Telemetry of the CLI is on by default (`DISABLE_TELEMETRY=1`). A full audit writes to a new `~/security-audit-skill/` directory.

## Decision

1. Run on site-alisp: no. The surface is a few hundred lines with its decisive controls outside the source, against a floor of seven agents.
2. Install at user scope: no. For a full audit, the one comparison found shows no recall gain for about 14.5 times the cost. Guidance mode is unmeasured, its triggers overlap reviewers already installed, and upstream has merged nothing since 2026-09-10.
3. Method: keep the concepts below, with no rule or code change. No consumer asks for one, and review calibration already lives in the `feedback_review_severity_*` memories.

Concepts:

- A security finding names the lower-trust principal, the input, the intended control, the boundary crossed, the resource affected and the observed result. A missing best practice with none of these is a hardening note.
- Three verdicts: confirmed; needs validation, naming the exact missing fact and carrying no severity; rejected.
- A review states what it did not examine. A scoped pass never implies the rest is fine.
- Dependency advisories need a live advisory source: source reading does not cover them.

Revisit trigger: code of the user's own, run on a server, starts accepting input from lower-trust users (a third-party proxy deployed for the CMS does not count), and either upstream `main` resumes merging with a source-only confirmation path (#160), or a published comparison shows the skill's recall above a single-agent control.

Revert path: nothing was installed. Were the skill installed later: `npx skills remove --global security-audit` (upstream CLI docs, not run here), then `rm -rf ~/security-audit-skill`.

## Re-assessed 2026-11-29: token cost is not a criterion

The user runs Claude Code on a Max subscription and does not count token cost. This removes price from the grounds of Decision 1 and 2. Both verdicts hold on what remains: Decision 1 on the small surface with its decisive controls outside the source, the seven-agent floor now weighing as quota and time only; Decision 2 on the points below, the unmeasured guidance mode and the stalled upstream.

- Usage stays capped: five-hour and weekly limits, shared with claude.ai (Claude help center, "What is the Max plan?"), drawn on by every subagent request (Claude Code documentation, costs page).
- Same median recall as a single agent, lower precision.
- Repeating does not rescue it. The benchmark record lists 7 seeds the skill missed in all three rounds and 4 the single agent missed in all three: the union of three rounds is 8 of 15 against 11 of 15.
- Median wall time 2392 s against 412 s.

A one-off `quick` run from a scratch clone, without install, now costs quota and time only. It is a fair way to judge the skill, and not the recommended way to audit the site.

## Trial: accepted 2026-11-29, run the same day, criterion met

The user proposed using the skill as the reviewer of `audit:walkthrough` on site-alisp, from a clone at `c1c8a8c`, without install. This reopens Decision 1 for that form only: the comparison above measures the full `quick` audit, not a single reviewer in guidance mode, and the walkthrough adds an independent source-level check of each finding, not the sandboxed observation the skill asks for. The install verdict is unchanged. The sections above that call guidance mode, or what the skill would find on site-alisp, unmeasured predate this run: only the comparison with another reviewer remains unmeasured.

Success criterion: at least one real finding beyond those already known before the trial. Met: the skill reported findings beyond them that held after the walkthrough's verification.

- Guidance mode, one agent, no sub-agent, no audit artifact: 150 s wall time, about 109k subagent tokens, 14 tool calls, 9 findings, none rejected in the walkthrough. A first launch the same day was cut off during the first finding; these figures are those of the second.
- The walkthrough's own checks supplied facts the report left open, and several proposed remedies were corrected or replaced before being applied.
- The reviewer file is `skills/security-audit/SKILL.md`.
- No other reviewer ran on the same files, so the trial does not show that the skill finds more than a single installed reviewer would.
- Nothing was installed, `~/security-audit-skill/` was not created, and the clone is gone from `/tmp`.

## What stays uncovered

- No full audit of site-alisp was run: the trial was a guidance-mode review of 8 files.
- Hosted configuration of a static site, the CMS OAuth proxy included: no source-first audit of the repository covers it.
- Guidance mode against a single reviewer on the same files: not compared.
- No dependency-advisory scanner is installed (`osv-scanner`, `trivy` absent).
- The XuanJian fork.
