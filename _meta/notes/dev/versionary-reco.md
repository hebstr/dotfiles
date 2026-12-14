# versionary: adopt it to release quarto-hebstr-doc

2026-12-14. Decision asked: can versionary run the release of `quarto-hebstr-doc` end to end, and what does adopting it cost?

## Restating the question

The user's intuition: jolars' versionary could be very useful, in particular for repositories like `quarto-hebstr-doc`.
Already decided by the user on 2026-12-14, and not reopened here: versionary computes the version, creates the tag and writes the changelog as the tool intends, its generated changelog included, in place of the hand-curated `CHANGELOG.md`.

- Can versionary read and write this repository's version, which lives in `_extensions/hebstr-doc/_extension.yml`?
- Can it keep the `vX.Y.Z` tag that `quarto add hebstr/quarto-hebstr-doc@<tag>` pins on?
- Can it take over from v1.14.0 and from the existing `CHANGELOG.md`?
- What does it change in the repository's workflows, commit discipline and `AGENTS.md` « Release and git »?

Done means each question answered from the source of the published version, and the costs listed so a `/design` can be opened on them.
Out of scope: the changelog decision above, writing the configuration, editing `AGENTS.md`, `release.yml` or `CHANGELOG.md`.

## The tool

`jolars/versionary`, read on 2026-12-14 at tag v1.11.1: a release tool in TypeScript (Node 20+), MIT, created 2026-04-14, pushed 2026-12-14, not archived, 6 stars.
One human contributor (jolars, 378 commits) against dependabot, renovate and github-actions; 0 milestones; 2 open items, a release PR and renovate's dashboard; planning in a tracked `TODO.md`.
That is the composite arity failed on (`arity-trial.md`); the exposure differs, see « Usage warning ».
npm `versionary` 1.11.1, `latest` dist-tag, binary `versionary`; it runs as `npx versionary <command>` or as the GitHub Action `jolars/versionary@v1`.
Releases v1.10.0 (2026-11-03), v1.11.0 (2026-11-13), v1.11.1 (2026-12-01).

## Protocol

Reading only, against the source at v1.11.1 (`src/strategy/simple.ts`, `src/release/changelog.ts`, `src/release/release-as.ts`, `src/release/artifact-rules.ts`, `src/git/commits.ts`, `src/release/state.ts`) and its `docs/`.
Corpus: this repository at `b75dee5`: `_extension.yml`, `CHANGELOG.md`, `.github/workflows/`, the 30 commits since v1.14.0, the 19 `chore(release)` commits and the release history.
No trial was run; the one proposed below opens the adoption.

## Results

### Version source: covered by `simple` plus a regex rule

`simple` reads the whole trimmed file as the version (`readVersion` in `src/strategy/simple.ts`), so `_extension.yml` cannot be its `version-file`: adoption adds a root `version.txt` holding `1.14.0`.
`_extension.yml` is then kept in step by `packages["."]["extra-files"]`.
The `yaml` rule type parses and re-serialises the whole file (`YAML.parse` then `YAML.stringify` in `artifact-rules.ts`), which rewrites the 129-line manifest's formatting.
The `regex` rule substitutes the capture group only and must match exactly once by default: pattern `^version: (\d+\.\d+\.\d+)$` on `_extensions/hebstr-doc/_extension.yml`, the only file carrying `1.14.0` outside the notes and the changelog.

### Tag format and floor: kept

Tags are `v<version>` at the root (`versionPrefix` in `renderReleaseNotesSection`), and with no `.versionary-manifest.json` nor `bootstrap-sha` the commit floor is `git describe --tags --abbrev=0 --match 'v[0-9]*'` (`getLatestReleaseTag`), so it picks up at v1.14.0 with no bootstrap.
The first run writes `.versionary-manifest.json` at the root.

### Changelog takeover: works, with two one-off edits

The section heading is `## [X.Y.Z](<repo>/compare/vA...vX.Y.Z) (YYYY-MM-DD)`, its sections `Breaking changes`, `Features`, `Bug Fixes`, `Performance Improvements`, `Reverts`; a scoped entry reads `- **scope:** description` followed by the linked short SHA.
`chore`, `docs`, `test`, `ci`, `refactor`, `build` and `style` produce no bump and no entry unless marked breaking.
A non-version `##` heading at the top (`## Unreleased`) is folded into the next release as highlights placed above the generated sections (`extractUnreleasedNotes`).
Today that block holds curated `### Breaking Changes`, `### New Features`, `### Bug Fixes` and `### Refactoring` sub-headings, so the first release would print both the curated and the generated sections: the block must be emptied, or cut to a prose highlight, before the first run.
`prependChangelog` strips a leading `# Changelog` and inserts the new section right after it, so the intro paragraph (« All notable changes… ») would end up under the newest release: it must go.
Older `## 1.14.0 (2026-11-18)` sections stay untouched.

### Bump policy: breaking means major, the repository has done otherwise

Past 1.0, `!` or a `BREAKING CHANGE` footer bumps the major (`docs/guide/versioning.md`).
This repository shipped breaking changes in minors (1.2.0, 1.3.0, 1.5.0, 1.6.0, 1.7.0), and the current `## Unreleased` breaking entry (Quarto 1.10.19 required) rides on `chore(deps): update embedded code-window to 1.11.0` (`659abea`), with no `!`.
As it stands, versionary would plan 1.15.0 and the breaking entry would vanish; marked breaking (`versionary correct 659abea --message "chore(deps)!: …"`), it plans 2.0.0.
A `Release-As: X.Y.Z` footer forces a version and is refused only when not greater than the current one (`resolveReleaseAsOverride`), so a minor under a breaking window is reachable by hand; that the plan honours it over a computed major is read from the source, not run.

### Commit input: two kinds of noise reach the changelog

Of the 30 commits since v1.14.0, 9 are releasable: 1 `feat`, 8 `fix`.
`fix(tests): stop rendering the DOCX probes with --quiet` would print as a consumer bug fix.
`fix(code-window): harden the adaptations to 1.11.0` fixes an unreleased change, which the curated rules folded into its feature; the tool's remedy is `versionary exclude <sha>`, written into `versionary.jsonc`.

### Release publication: one workflow replaces `release.yml`

In `review-mode: "pr"` (the default), a job on push to `main` opens or updates a `versionary/release` PR; merging it lets the next run tag and create the GitHub Release.
That keeps the release in the user's hands (the merge) and out of the agents', who still never tag.
`direct` mode releases on every releasable push, which does not fit a repository where fixes accumulate until the user cuts a release.
`release.yml` goes: its `awk` looks for `## <version> (` and the new heading starts `## [`, so a tag push it saw would fail.
With the built-in `GITHUB_TOKEN` the tag push triggers no other workflow, so `release.yml` would not even run; with a PAT it would.
The repository reports `can_approve_pull_request_reviews: false` (`actions/permissions/workflow`); GitHub's single setting « Allow GitHub Actions to create and approve pull requests » also gates PR creation, so it must be enabled or a PAT given (the gating is from GitHub's settings, not re-read in its documentation on this date).
`softprops/action-gh-release`'s `generate_release_notes: true` addendum is dropped.
`AGENTS.md` pins workflow actions by SHA and moves them as a block after reading release notes; `jolars/versionary@v1` is a moving major tag, so it is pinned by SHA with the Action's `versionary-version` input set.

### Harness collision: none

Versionary runs in GitHub Actions and writes nothing under `~/.claude`; the local trial goes through `npx`, whose package cache lives in `~/.npm/_npx/`.
Node v24.24.0 at `/usr/bin/node`, read on 2026-12-14.

## Decision

- Version source: yes, `simple` with a root `version.txt` and a `regex` extra-file rule on `_extension.yml`.
- Tag: yes, `vX.Y.Z` unchanged, the distribution through `quarto add …@<tag>` intact.
- Takeover: yes from the v1.14.0 tag, after two one-off edits to `CHANGELOG.md` (empty `## Unreleased` or cut it to prose, drop the intro paragraph).
- Cost: a `versionary.jsonc`, `version.txt`, `.versionary-manifest.json`, a release workflow replacing `release.yml`, the Actions PR setting or a PAT, and a rewrite of `AGENTS.md` « Release and git »: no hand bump, no changelog editing rules, the release is a PR merge.
- Settled by the `/design` of 2026-12-14, then superseded the same day by the user: the numbering restarts at 0.1.0 (0.x bumps the minor on a breaking commit), through `bootstrap-sha` and a `Release-As: 0.1.0` footer on the takeover commit, and the 1.x tags are deleted (`quarto-hebstr-doc/.agents/design/DESIGN-RELEASE.md`).
- Verdict: adopt, through a `/design` chantier logged in the repository's `.agents/plan/PLAN.md`.

Revisit trigger: a release where versionary's output needs hand repair after merge (a missing breaking entry, a wrong bump, a rewritten `_extension.yml`), or the upstream archived or publishing no release in the six months after v1.11.1 (2027-06-01), either of which reopens the fallback in « Usage warning ».

Revert path: nothing was installed by this pass.
After an adoption: delete `versionary.jsonc`, `version.txt`, `.versionary-manifest.json` and the release job, restore `release.yml` and the « Release and git » section from git, and align the `CHANGELOG.md` heading shape with what `release.yml` extracts.
For the local trial: `rm -rf "$scratch"`, and the matching `~/.npm/_npx/<hash>` directory.

Updater: none on this machine; the CI pin moves with the workflows' actions block, per `AGENTS.md`.

### First step of the chantier: a contained trial the user runs

Run on 2026-12-14; results in « Re-measure of 2026-12-14 » below.

It exercises the plan and the rendered section on this repository's real history, the deciding form; the corpus is a scratch clone at the current `main`; nothing is pushed (push URL disabled), no file of the working tree is written.

```bash
scratch=$(mktemp -d) && git clone --quiet git@github.com:hebstr/quarto-hebstr-doc.git "$scratch/r" && cd "$scratch/r" \
  && git remote set-url --push origin no-push \
  && printf '1.14.0\n' >version.txt \
  && printf '%s\n' '{' '  "version": 1,' '  "release-type": "simple",' '  "packages": { ".": { "extra-files": [ { "type": "regex", "path": "_extensions/hebstr-doc/_extension.yml", "pattern": "^version: (\\d+\\.\\d+\\.\\d+)$" } ] } }' '}' >versionary.jsonc \
  && npx --yes versionary@1.11.1 verify && npx --yes versionary@1.11.1 plan && npx --yes versionary@1.11.1 changelog
```

Expected: `verify` OK, `plan` at 1.15.0 from 1 `feat` and 8 `fix`, the section listing them.
Then, in the same clone, `npx --yes versionary@1.11.1 correct 659abea --message "chore(deps)!: update embedded code-window to 1.11.0"` and `plan` again: 2.0.0 expected.

### Usage warning

The generated changelog reports what the commit types say, nothing else: a `chore` carrying a breaking requirement drops out silently, and a test-only `fix` reads as a consumer fix.
The bump is only as right as the commit typing done by the `commit` skill.
The forge composite is arity's (one maintainer, no milestones), but the exposure is smaller: versionary's outputs are a tag, a markdown section and a GitHub Release, so if it stops, the hand release of `AGENTS.md` at the adoption commit resumes with no migration.

## What stays uncovered

- The `regex` rule and the `Release-As` override are read from source, not run: the trial covers the first, the second needs an empty commit carrying the footer in the scratch clone.
- The release PR's merge style (merge commit, squash, rebase, all three enabled) against the release-commit detection (`chore(release): v…` subject or `Versionary-Release: true` footer) is not checked.
- `render.yml` runs on push to `main` only, so a release PR runs no check; nothing was measured about that.

## Re-measure of 2026-12-14: the trial, run by the user, corrects two readings

Two contained trials on a scratch clone at `b75dee5`, push URL disabled, no GitHub token in the environment, `npx --yes versionary@1.11.1`; the repository's design is in `quarto-hebstr-doc/.agents/design/DESIGN-RELEASE.md`.

- Confirmed: `verify` passes, `plan` gives 1.15.0, 2.0.0 after the `correct` on `659abea`.
- Confirmed: the `regex` rule changes only the `version:` line of `_extension.yml`.
  A `direct` run committed `chore(release): v2.0.0` with the `Versionary-Release: true` trailer, wrote `version.txt` and `.versionary-manifest.json`, then failed its push and created no tag.
- Confirmed, « Changelog takeover »: the `## Unreleased` heading becomes the release heading, its curated sub-sections stay above the generated ones (two « Bug Fixes », « Breaking Changes » beside « Breaking changes »), and the intro paragraph lands between the new section and `## 1.14.0`.
- Corrected, « Bump policy »: a `Release-As` footer on an empty commit is ignored without a warning; the window stayed at 30 commits and the plan at 2.0.0.
  Commits are listed with `git log <range> -- <pathspec>` (`src/git/commits.ts`), which drops a commit changing no file under the package path.
  On a commit that changes a file the footer wins over the computed major: 1.15.0, 31 commits.
- Corrected, « What stays uncovered »: `render.yml` also runs on `pull_request`.
  The release PR still runs no check under `GITHUB_TOKEN`, since GitHub starts no workflow for an event that token causes (GitHub's documented rule, not re-read on this date).
- Settled by reading, « What stays uncovered »: `isReleaseCommitMessage` (`src/release/commit.ts`) accepts a ` (#N)` suffix on the `chore(release): vX.Y.Z` subject, so a squash merge is recognised; a merge commit would rest on `hasReleaseStateChangeAtHead`, not read, and the design rules merge commits out.
- Read in the generated section: an entry prints the commit description only, so a breaking `chore(deps)` that does not name the requirement it raises publishes no requirement.
