# DESIGN-UNSLOP-UI-SCRIPTS.md

Design note on the three scripts of `claude/.claude/skills/unslop-ui/scripts/` (`snapshot.mjs`, `story.mjs`, `story-path.mjs`), written on 2026-12-24 when `/unslop-comments` removed their comments.
The fork mechanism, the licence and the upstream follow-up are in `DESIGN-AGENT-SKILLS.md`; this note holds the reasons the code cannot carry.
The scripts have no test suite (upstream's `test/` was not copied), so each reason below is pinned by nothing but this note.
An upstream change to these files is merged by hand, and keeps every invariant listed here.

## `story-path.mjs`: what the story server must not do

- A malformed escape in a request URL, like the `%of` of an unescaped `50%off.png`, makes `decodeURIComponent` throw a `URIError`.
  An exception uncaught inside the `http` request handler ends the Node process, which takes the whole render down.
  `decodeStoryPath` returns `null` instead and the handler answers 400.
- `target.startsWith(root)` is not a containment test.
  A sibling directory whose name starts with the root's (`/a/site` against `/a/site-private`) passes it, and so does a symlink inside the root that points outside.
  `resolveStoryFile` compares the real paths of both sides with `relative()`.
- A directory is not a file to serve, the root included: `readFileSync` on one throws `EISDIR` inside the handler, so `resolveStoryFile` returns `null` for it.
- A file `resolveStoryFile` returns can still fail to open (mode 000, a file of another user): `readFileSync` throws `EACCES` inside the handler, which ends the process like the `%of` case.
  The handler catches it, prints `cannot read <path>: <code>` on stderr and answers 500.
- `.mjs` and `.json` carry their real types in `contentType`.
  MDN states that a module script served with a non-JavaScript `Content-Type` is not run, and that a JSON module imported with `with { type: "json" }` fails unless the response has a JSON MIME type.
  Images, fonts and video load whatever type the response declares.

## `snapshot.mjs`: reading local stylesheets

- Linked CSS of a local input is read from disk, never fetched by the page, and only from the directory of the input the caller chose.
  A link resolving outside that directory, through `..` or through a symlink, or to a file that is not `.css`, is skipped.
- A sheet whose text could not be read, or that the rules above skipped, keeps its `<link>` in the snapshot with its absolute href, so its styles are not dropped without a trace.
  Skipping stops the read from disk, never the link: the `else` branch of the in-page loop adds the sheet to `unreadable` before it moves on.
- On Windows, a drive letter (`C:\`) matches the URL-scheme pattern, so `windowsDrivePath` is tested before that pattern.

Measured on 2026-12-24 with `playwright-core` 1.66.1 driving Chromium 159.0.8154.112, the three behaviours the scripts rely on (the pages of Playwright, MDN and the Fetch standard read that day did not state them):

- `page.goto` on a bare file path fails with `Protocol error (Page.navigate): Cannot navigate to invalid URL`, so a local input becomes a `file://` URL through `pathToFileURL`.
- A page loaded from a `file://` URL cannot `fetch` a `file://` URL (`TypeError: Failed to fetch`), and reading `cssRules` of its own linked local sheet throws `SecurityError`, so the CSS of a local input is read from disk.
- Reading `cssRules` of a cross-origin sheet served without CORS headers throws `SecurityError`, and `fetch` of it fails the same way as above, so such a sheet can end up with no readable text and keeps its `<link>`.

## `story.mjs`: the injected runtime

- Text in an Arabic or other joining script is animated per word, not per letter: a script whose letters join breaks apart when split into one span each.
  `letters()` tests the Unicode ranges of those scripts.
- Under `--play` the stage is scaled down with a CSS `transform` to fit the window.
  `spacing()` reads `window.parent.document.body.offsetWidth`, the layout width, which a transform leaves alone, where a bounding rectangle or the window width would give the scaled one.

## Walkthrough of 2026-12-27 (reviewer `posit-dev:critical-code-reviewer` on Sonnet, 17 points: 2 accepted, 1 rejected, 14 noted), fixes not committed when written

The 17 points are the 14 of the reviewer's report (its item 11 holds four) and three of the first session's measures it did not raise: the grapheme split of `letters()`, `meta()` reading a comment, the content-type table with Range.
The reviewer was not given the measures.
Cross-model: L1 on 12 points (Agent opus, 11 valid, 1 failed `unparseable` because its prompt lacked the output contract), L2 on 3 (`openai/gpt-6.1-sol`, generations verified 3/3, 0.010573 USD).
Playwright is not installed here, so the in-page callback of `snapshot.mjs` was extracted and run under snap Chromium 159.0.8154.112 with `--headless=new --dump-dom`, and the handler of `story.mjs` was extracted and run under Node, both on copies or fixtures.
No test suite was added.

- Point 1, accepted (`snapshot.mjs`, the first session's F2 and the reviewer's Required Changes): a local sheet skipped by the rules above lost its `<link>` along with its styles, and the script printed `saved`.
  Measured in Chromium before the fix: `linkHrefs: []`, `hasMainRule: false`, `hasLocalRule: true` for a page linking `../css/main.css` and an in-directory `local.css`.
  After: `linkHrefs` holds the absolute `file://` href of `main.css`, `hasLocalRule: true`.
  The fix adds the sheet to `unreadable` before the `continue`.
  A deliberate deviation from upstream, found after the commit: its source at `7b01aa91a3f0` says "Only read linked CSS inside the directory of the local input chosen by the caller" and "Keep links to permitted sheets whose styles could not be inlined", comments this fork removed, so dropping the link of a sheet outside that directory is upstream's explicit choice.
  Decision (user, 2026-12-27): keep the fix, a copy with no styles that prints `saved` being a visible defect, and carry it through the upstream merge.
  Lesson: on a fork whose comments were removed, read the commented upstream source (`gh api repos/heydamir/unslop/contents/<path>?ref=<fork commit>`) before adjudicating a finding on its behaviour.
- Point 13, accepted (`story.mjs`, F1, the reviewer's Strong Suggestions): a mode 000 file of the served folder ended the process.
  Measured on a replica of the handler: exit 1 with `EACCES` on the first request.
  After the fix, on the real handler block extracted from `story.mjs`: 500 for the locked file with `cannot read <path>: EACCES` on stderr, 200 for a regular file, exit 0.
  A silent 500 would turn a loud failure into a missing asset, which is why the message is printed.
- Point 2, noted, decision (user): a story file that is itself a symlink resolves to `null` (measured on a copy, the same file in its own folder resolves), so the iframe answers 404 and nothing checks it.
  Kept as noted: the skill writes a regular `unslop-story/story.html`, and step 8 of its `SKILL.md` has the render checked on extracted frames.
  The exit-0 half is unmeasured (no Playwright): a full Chrome may show its own error page and fail in `install()`.
  Reopen if a story file is ever a symlink; the remedy is `realpathSync(dirname(file))` for the root and a check of the iframe's response.
- Point 3, noted: an unknown flag is skipped and its value becomes the label, but the `saved <out> as <label>` line prints it.
- Point 4, noted: the `executablePath` fallback is the mechanism that lets the scripts drive a system browser, and it does not fire here (no `CHROME_PATH`, neither `/usr/bin` path).
  The 2026-12-24 measures name `playwright-core` 1.66.1 and Chromium 159.0.8154.112, the snap's version, so they most likely went through that override; not verified.
- Point 5, noted: `--play` exits 0 after a printed setup error.
- Point 6, noted: `data-slop` is concatenated into `innerHTML`; the L1 found the claim overstated, a lone `&` or a `<` followed by a space renders literally, and the label is written by the story's author.
- Point 7, noted: `.story-frames` is a fixed folder, but the skill renders once per call and in series, and the next run removes a leftover.
  Fixed upstream since (`560f4c7`, a per-render directory from `mkdtempSync`), which the merge brings.
- Point 8, noted, decision (user), the first session's F4: the empty `catch {}` of `browserKit()` reports a Playwright that throws on import as not installed (measured by the first session).
  No realistic trigger, and the fix touches two copies with an error-code test; reopen on a real import failure.
- Point 9, noted: `#section` links are absolutized, which nobody clicks in a snapshot used for captures.
- Point 10, noted, decision (user), the first session's F3: `letters()` splits by code point.
  Measured in Chromium 159, widths in px as plain / per code point / per grapheme (`Intl.Segmenter`): Devanagari 60.1 / 117 / 60.1, ZWJ family 39.9 / 119.8 / 39.9; Thai, Hebrew with niqqud, NFD accents and Latin unchanged in all three.
  Noted under the stop rule for heuristic code (a real case with no occurrence in the corpus), the fix being a segmenter in place of `[...part]`; reopen when a story animates Indic or ZWJ text.
  Fixed upstream since (`3d99cb9`, a new `story-letters.mjs` splitting by grapheme with `Intl.Segmenter`), which the merge brings.
- Point 11, noted: `meta()` reads a commented-out `<meta name="unslop-steps">` first (measured on a string only, no occurrence).
  Upstream's `252d9e6` reads quoted attribute values but still scans the raw text, so this stays open after the merge.
- Point 12, rejected: `.gif`, `.ttf` and `.webm` served as `application/octet-stream` all load in Chromium 159 (GIF `naturalWidth` 1, font loaded, video `readyState` 4), which is what the section on `story-path.mjs` states.
  Range is never needed, the runtime seeks no video.
  L1 failed (`unparseable`, its content agreed), L2 invalid.
- Point 14, noted: the in-page `fetch` has no timeout; the same URLs were just loaded by the page under the 30 s of `goto`, not reproduced.
- Point 15, noted: `waitUntil: "networkidle"` has no fallback; a fallback would trade a loud timeout for a snapshot taken before the page settles, not reproduced (no Playwright).
- Point 16, noted: `@import` after another rule is ignored once the sheets are concatenated (measured in Chromium: an `@import` first applies, one after a rule does not), with no occurrence and a non-trivial fix.
- Point 17, noted: every `<source>` is removed; hoisting `picture > source` alone would not be enough, since only `a[href]` is made absolute.
