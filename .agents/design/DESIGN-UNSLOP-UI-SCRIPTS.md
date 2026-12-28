# DESIGN-UNSLOP-UI-SCRIPTS.md

Design note on the scripts of `claude/.claude/skills/unslop-ui/scripts/` (`snapshot.mjs`, `story.mjs`, `story-path.mjs`, and `story-letters.mjs` since the merge of 2026-12-27), written on 2026-12-24 when `/unslop-comments` removed their comments.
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
- Stylesheet links are read as `link.href` and every relative value resolves from `document.baseURI`, so a `<base href>` moves the page's links, its sheets and its inline `url()` together.
  The keys of `fileStyles` (`resource.href`) must stay equal to `sheet.href` of the in-page loop: a skipped sheet is kept because it is absent from `fileStyles`.
- An asset shared by several references is fetched once, keyed on its URL without the fragment, and each SVG fragment (`sprite.svg#a`, `sprite.svg#b`) is restored on its own copy of the data URL.
- CSS `url()` takes double-quoted, single-quoted and bare values with spaces inside the parentheses, in any letter case, in a sheet and in a `style` attribute alike; `data:` and fragment-only values are left alone.
- The copy is written as UTF-8, so the page's own `meta charset` and `http-equiv="content-type"` are removed from it and one `<meta charset="utf-8">` is prepended: a page declaring windows-1252 or Shift_JIS would otherwise have every non-ASCII character misread when the copy is opened (`café` read back as `cafÃ©`, measured in Chromium 159).

Measured on 2026-12-24 with `playwright-core` 1.66.1 driving Chromium 159.0.8154.112, the three behaviours the scripts rely on (the pages of Playwright, MDN and the Fetch standard read that day did not state them):

- `page.goto` on a bare file path fails with `Protocol error (Page.navigate): Cannot navigate to invalid URL`, so a local input becomes a `file://` URL through `pathToFileURL`.
- A page loaded from a `file://` URL cannot `fetch` a `file://` URL (`TypeError: Failed to fetch`), and reading `cssRules` of its own linked local sheet throws `SecurityError`, so the CSS of a local input is read from disk.
- Reading `cssRules` of a cross-origin sheet served without CORS headers throws `SecurityError`, and `fetch` of it fails the same way as above, so such a sheet can end up with no readable text and keeps its `<link>`.

Two behaviours added by the walkthrough of 2026-12-28, each measured that day:

- A page answering an error status (403, 404, a bot challenge) is still saved, and the script warns on stderr: `goto` does not throw on a status, and a saved error page behind a `saved` line is the silent failure point 1 of the 2026-12-27 walkthrough refused.
  The warning does not stop the save; a `file:` input has no response and prints nothing.
- With `--dark` or `--light` the injected `<style>` ends with `:root { color-scheme: <scheme> !important; }`.
  The `prefers-color-scheme` rewrite alone leaves a page on `color-scheme: light dark` with `light-dark()` colours following the viewer's theme: measured 2026-12-28 in Chromium, a saved copy made with `--dark` rendered white in a light viewer before the pin and black in both viewers after it, a `--light` copy white in both, and a plain `@media (prefers-color-scheme: dark)` page unchanged.

## `story.mjs`: the injected runtime

- Text in an Arabic or other joining script is animated per word, not per letter: a script whose letters join breaks apart when split into one span each.
  `letterPieces` in `story-letters.mjs` tests the Unicode ranges of those scripts and returns the word whole.
- Every other word is split into grapheme clusters with `Intl.Segmenter`, never into code points: a Devanagari, Bengali or Tamil vowel sign or virama, a Thai vowel or tone mark, an accent typed as a combining mark, an emoji with a skin tone or a ZWJ sequence is one letter on screen, and a mark split from its letter renders on a dotted circle.
- `letterPieces` is serialised into the page with `${letterPieces}`, so it must use nothing from outside its own body, and it cannot import or carry a comment the page would run.
- Each render owns its frames: `frames` is a `mkdtempSync` folder under `os.tmpdir()`, created in the non-play branch just before the first screenshot, so two renders sharing a story directory never remove each other's frames.
  The `catch` removes it only if it exists, and the final `finally` removes it after ffmpeg, success or not.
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
  Fixed upstream (`560f4c7`, a per-render directory from `mkdtempSync`) and closed by the merge of 2026-12-27.
- Point 8, noted, decision (user), the first session's F4: the empty `catch {}` of `browserKit()` reports a Playwright that throws on import as not installed (measured by the first session).
  No realistic trigger, and the fix touches two copies with an error-code test; reopen on a real import failure.
- Point 9, noted: `#section` links are absolutized, which nobody clicks in a snapshot used for captures.
- Point 10, noted, decision (user), the first session's F3: `letters()` splits by code point.
  Measured in Chromium 159, widths in px as plain / per code point / per grapheme (`Intl.Segmenter`): Devanagari 60.1 / 117 / 60.1, ZWJ family 39.9 / 119.8 / 39.9; Thai, Hebrew with niqqud, NFD accents and Latin unchanged in all three.
  Noted under the stop rule for heuristic code (a real case with no occurrence in the corpus), the fix being a segmenter in place of `[...part]`.
  Fixed upstream (`3d99cb9`, a new `story-letters.mjs` splitting by grapheme with `Intl.Segmenter`) and closed by the merge of 2026-12-27.
- Point 11, noted: `meta()` reads a commented-out `<meta name="unslop-steps">` first (measured on a string only, no occurrence).
  Upstream's `252d9e6` reads quoted attribute values but still scans the raw text, so this stays open after the merge.
- Point 12, rejected: `.gif`, `.ttf` and `.webm` served as `application/octet-stream` all load in Chromium 159 (GIF `naturalWidth` 1, font loaded, video `readyState` 4), which is what the section on `story-path.mjs` states.
  Range is never needed, the runtime seeks no video.
  L1 failed (`unparseable`, its content agreed), L2 invalid.
- Point 14, noted: the in-page `fetch` has no timeout; the same URLs were just loaded by the page under the 30 s of `goto`, not reproduced.
- Point 15, noted: `waitUntil: "networkidle"` has no fallback; a fallback would trade a loud timeout for a snapshot taken before the page settles, not reproduced (no Playwright).
- Point 16, noted: `@import` after another rule is ignored once the sheets are concatenated (measured in Chromium: an `@import` first applies, one after a rule does not), with no occurrence and a non-trivial fix.
- Point 17, noted: every `<source>` is removed; hoisting `picture > source` alone would not be enough, since only `a[href]` is made absolute.

## Walkthrough of 2026-12-28 on `snapshot.mjs` (reviewer `posit-dev:critical-code-reviewer` on Sonnet, 14 points: 2 accepted, 1 rejected, 11 noted), fixes not committed when written

Cross-model: L1 on 8 points (Agent opus, 7 valid, 1 invalid), L2 on 2 (`openai/gpt-6.1-sol`, both valid).
Playwright was not installed here; `playwright-core` 1.66.1 was installed in a throwaway directory outside the repository and drove snap Chromium (`executablePath: /snap/bin/chromium`, `--no-sandbox`, `TMPDIR` under `$HOME`), the real script running on fixtures from the git-ignored `.agents/screenshots/walk-probe/`.
The 8 L1 prompts carried the reviewer's claim and the code only; the measures below were taken by the main session beside them.

- Points 2 and 12, accepted: the two fixes listed under `snapshot.mjs` above, the error-status warning (point 2) and the `color-scheme` pin (point 12).
  The idle half of point 2 stays point 15 of the previous walkthrough: a `load` fallback would trade a loud timeout for a snapshot taken before the page settles.
- Point 1, noted: `scrollBy` and `scrollTo` default to `behavior: "auto"`, which follows a page's `scroll-behavior: smooth`.
  Measured on a 9,010 px page: 480 px per 150 ms step against 810 px without it, 18 steps against 11, the bottom still reached; the 30-step loop covers about 14,400 px under smooth scrolling against the 20,000 px cap otherwise.
  The mid-scroll screenshot did not reproduce: `.live.png` showed the top of the page with and without `scroll-behavior: smooth`.
  Both models called the claim valid, as a mechanism; reopen on a smooth-scrolling page over 14,000 px with lazy content, the remedy being `behavior: "instant"` at the three call sites.
- Point 4, rejected: `localhost:3000` reaches `goto` unchanged and Playwright completes it to `http://localhost:3000`.
  Measured: `goto("localhost:8766/cs.html")` answered 200; L1 invalid.
- Points 6 and 7, noted, measured and valid under L1: a source page without a doctype is saved in standards mode (a table cell holding a 50 px image measured 52 px in quirks mode and 56 px in the copy), and a `rel="alternate stylesheet"` sheet is inlined as active (the copy painted red where the live page did not).
  Neither has an occurrence among the pages the skill audits.
- Points 3 and 5, noted: the unknown-flag case is point 3 and the empty `catch {}` of `browserKit()` point 8 of the previous walkthrough, the user's decision standing.
- Point 8, noted: `out.HTML` yields `out.HTML.live.png`, and the skill always passes `original.html`.
- Points 9 to 11, noted, no occurrence: the `@import` after a rule, and the string-form `@import "x.css"` left relative, are point 16; the `<source>`, `<video>` and `#` anchor losses are points 17 and 9; a sheet kept as a `<link>` stays in place while the inlined ones move into one `<style>` at the end of the head, so cascade order can invert when the kept sheet came between two inlined ones (unmeasured), and a `<use href>` to an external sprite keeps its relative URL (unmeasured); a local input leaves its images as `file:` URLs, which still resolve on the same machine.
- Points 13 and 14, noted: `.live.png` is the first viewport, the size the copy is compared at, and the losses of shadow DOM, `adoptedStyleSheets`, canvas, iframes and inner scroll containers are not stated in the skill.

## Walkthrough of 2026-12-28 on `story.mjs` (reviewer `posit-dev:critical-code-reviewer` on Sonnet, 8 points: 7 noted, 1 rejected), no fix applied

All eight are Suggestions, so the author's defense and the cross-model L1 did not run, and no L2 trigger fired.
Playwright is not installed here, so the two measures below ran on standalone pages in snap Chromium 159 with a throwaway profile, served by a local Node server from the scratchpad; the rest was read from the code.
The reviewer was not given the earlier points: points 4, 5 and 8 below repeat decisions already taken.

- Point 1, noted: `spacing()` builds its pairs once, at `show()`, and skips a gap of 2 px or less, so a stack cramped at step 0 whose gap opens in the step gets no ruler.
  Read from the code, not run, and the line is upstream's (`7b01aa91a3f0`, same condition).
  No story of the skill has a start gap that small; reopen on one, the remedy being to create the nodes for every pair and let the existing `value < 4` toggle hide the small ones.
- Point 2, noted: `parseFloat` of a computed `border-radius: 50%` reads 50, so the `r` tag of a `data-radius` element with a percentage radius is wrong whenever the `min(..., width / 2, height / 2)` clamp does not hide it.
  The skill puts `data-radius` on buttons and cards, and its own warning asks for pill radii in pixels.
- Point 3, noted, measured: `data-out` forces `display: inline-block` and `overflow: hidden` on the element at `install()`, before step 1, which changes step 0 when the element sits inline in a text line.
  A paragraph with a padded inline badge measured 28 px as inline, 34 px as `inline-block` and 41 px as `inline-block` with `overflow: hidden` (the baseline of a clipped inline-block is its bottom margin edge).
  The reviewer's remedy, moving `overflow: hidden` into the `html.sN [data-out]` rule, removes 7 of the 13 px and leaves the 6 from the display switch, which `max-height` needs on an inline element.
  A flex or grid item is blockified and is not touched; reopen on a story whose `data-out` span is inline.
  The reviewer's other sub-claim, `max-height` taken from the border box starting the collapse late on a `content-box` element, is a timing offset of (padding + border) / height of the transition, not measured.
- Point 4, noted: Ctrl-C during a render leaves `unslop-frames-*` in `/tmp`, the case recorded under "Open" below as accepted with point 7 of 2026-12-27.
- Point 5, noted: `--play` exits 0 after a printed error, point 5 of 2026-12-27.
- Point 6, noted, measured: the stage and `story.html` are served as `text/html` without a charset, so a `story.html` with no `<meta charset>` is decoded as windows-1252 (`café ✨` read back as `cafÃ© âœ¨`).
  The stage page carries its own `meta charset`, and a story built from a `snapshot.mjs` copy gets one prepended; `SKILL.md` does not ask for one in a story written from code.
  No story seen lacks it; reopen on one, the remedy being `text/html; charset=utf-8` in `contentType` and in the stage response.
- Point 7, rejected: the top-level `frame` (the `unslop-frame` array) and the `frame` inside the `try` (the Playwright iframe) are block-scoped apart and the array is not read after its validation.
  Style only, under the personal calibration on shadowing that scope resolves unambiguously.
- Point 8, noted: an unknown flag is dropped without a message, point 3 of 2026-12-27.

## Merge of 2026-12-27: upstream's 14 commits came in by hand, gated by a comment-stripped diff

Decision (user, 2026-12-27): merge every upstream hunk since `7b01aa91a3f0` (`main` at `86c7e48a902b`, `ahead_by` 14) into the four scripts by hand, hunk by hunk, with Edit.
Upstream's comments are not brought in, `story-letters.mjs` included, and upstream's `test/` is not copied.
Done the same day, in the order below, with no hunk skipped.

Outcome, measured after the merge:

- The gate below printed exactly the two hunks of `452185f` (one added line in `snapshot.mjs`, +10/-1 in `story.mjs`), nothing for `story-path.mjs` and `story-letters.mjs`; `node --check` passed on the four scripts; no `//` line is left in any of them.
- Probes (two scripts in the scratchpad, not kept, with the fixtures in the git-ignored `.agents/screenshots/merge-probe/`, snap Chromium 159.0.8154.112 with a throwaway profile, the real code extracted from the scripts): 24 checks on `story-path.mjs` and the request handler of `story.mjs` (Node, an extracted handler on a real server), 24 on `snapshot.mjs` (file route, `<base>`, http route, a windows-1252 page), 7 on the letters through the real runtime; all passed.
- The same probes against the scripts of `HEAD` failed exactly where upstream fixes something (charset, quoted and upper-case `url()`, `<base>`, SVG fragments, grapheme clusters) and passed on the invariants the fork keeps, so they discriminate.
- Not exercised: the new `frames` folder end to end and the `spacing()` invariant.
  Playwright is not installed here, and both hunks are byte-identical to upstream's apart from comments (the gate), so they are covered by reading, not by a run.
- The `story.mjs` section grew from two bullets to five: the letters invariant split in two (joining scripts whole, grapheme clusters otherwise), and the serialisation constraint of `letterPieces` and the per-render frames folder were added; `spacing()` stayed.
  The `snapshot.mjs` section grew from three bullets to seven.
- Pitfalls of the probes, for a next merge: `String.replace` with a string replacement reads `$&` and `` $` `` in an injected script (use a function); the runtime needs `window.__stage = { conf: {...} }` outside the story's iframe; a `.css` fixture is rewritten by the format hook (colours only, a spaced `url( "x" )` survives); a fixture declaring windows-1252 must be written as latin1 bytes, and an injected script must be ASCII-escaped to survive that.

Why this holds: no upstream hunk overlaps the two changes of `452185f`, the compare touches no file but the four scripts and four tests, and a mechanical gate exists.
Measured on 2026-12-27 at the fork commit: stripping the full-line `//` comments of upstream's three files at `7b01aa91a3f0` (`rg -v '^\s*//'`) and diffing them against the fork's gives exactly the two changes of `452185f` (one added line in `snapshot.mjs`, +10/-1 in `story.mjs`) and nothing for `story-path.mjs`.
After the merge, the same command on upstream `main`, fetched into a scratch directory outside the repository, must print those same hunks and nothing else; any other line is a hunk missed or a comment that is not a full-line `//`, read by hand.
A later merge reuses this gate.

Order, by dependency:

- `story-path.mjs`: `.htm` in `types`.
- `story-letters.mjs` as a new file without comments, then `story.mjs`:
  - imports (`writeFileSync` out, `mkdtempSync` and `tmpdir` in, `letterPieces` from `./story-letters.mjs`);
  - `const letterPieces = ${letterPieces};` and its call in `letters()`;
  - the quoted-attribute `meta()`;
  - `frames` created per render by `mkdtempSync(join(tmpdir(), "unslop-frames-"))` inside the non-play branch, and the `if (frames)` guard in the `catch`.
- `snapshot.mjs`, seven hunks: `link.href`, `document.baseURI` (three places), SVG fragments in `inline()`, quoted `url(...)`, the case-insensitive `[style*='url(' i]`, and the charset meta.
  The charset hunk goes before the `stylesheetLinks` loop, the comment it followed being gone.

Measured on 2026-12-27 (Node 24.24.0, scratchpad, no browser):

- `${letterPieces}` serialises to `function letterPieces(word) {...}` with no `export`, and its Arabic regex keeps its `\u0600` escapes.
  The serialised runtime ran under `new Function` with Devanagari, Arabic and a ZWJ family as input.
  This holds only while the function uses nothing outside its own body.
- The new `meta()` regex reads `content="A > B, C"` whole where the old one stopped at `A `.
  An unterminated quote repeated 20,000 times took 0 ms and 200 KB with no closing `>` took 3 ms: no backtracking problem.
- `ffmpeg` is `/usr/bin/ffmpeg` (apt 6.1.1, not a snap), so it reads frames from `os.tmpdir()`; its `finally` still removes the folder when ffmpeg fails.

Invariants the merge must leave true, each re-checked by a probe on a copy: every bullet of the `story-path.mjs`, `snapshot.mjs` and `story.mjs` sections above, counted at the time of the merge rather than from a number written here.
The Arabic invariant moves with the code: `letterPieces` in `story-letters.mjs` returns the word whole for a joining script, and its comment, removed with the others, held this reason: a mark split from its letter renders on a dotted circle, so the pieces are grapheme clusters (`Intl.Segmenter`), not code points.
The in-page `snapshot.mjs` callback is probed extracted (anchor on `const html = await page.evaluate(async (`) in snap Chromium from `.agents/screenshots/` with a throwaway profile, and the probe covers, beyond the three bullets:

- `fileStyles` keys against `sheet.href` after `link.href`: `452185f` relies on a skipped sheet being absent from `fileStyles`;
- a `<base href>`, a path with a space and a non-ASCII character, an SVG fragment, a quoted CSS URL, a non-UTF-8 charset declaration.

Rejected:

- Taking upstream's files, stripping their comments and re-applying `452185f`: the brief forbids copying them over the fork's, and it needs a second `/unslop-comments` judgment pass where the gate above checks mechanically.
- Skipping a hunk (the charset one was the candidate): `diff` against upstream would then show a divergence nobody decided on.
- Doing nothing: points 7 and 10 stay noted without an occurrence, but the merge was requested and upstream is followed by hand (`DESIGN-AGENT-SKILLS.md`).

Open, none decided by default:

- The charset meta is prepended first, then `color-scheme` and `unslop-pass` are prepended before it, so it sits inside the 1,024-byte prescan only while the head start is short.
  Unmeasured; the merge keeps upstream's order.
- A SIGINT mid-render now leaves its folder in `/tmp` (cleaned by the OS) where the next run used to remove `.story-frames`.
  Accepted with point 7.
- The gate assumes upstream's comments are full-line `//`.
  If a later upstream commit adds an inline or block comment, the stripped diff shows noise, which is read by hand.
- Point 11 stays open after the merge: `252d9e6` reads quoted values but still scans the raw text.
