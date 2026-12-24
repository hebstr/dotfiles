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
- `.mjs` and `.json` carry their real types in `contentType`.
  MDN states that a module script served with a non-JavaScript `Content-Type` is not run, and that a JSON module imported with `with { type: "json" }` fails unless the response has a JSON MIME type.
  Images, fonts and video load whatever type the response declares.

## `snapshot.mjs`: reading local stylesheets

- Linked CSS of a local input is read from disk, never fetched by the page, and only from the directory of the input the caller chose.
  A link resolving outside that directory, through `..` or through a symlink, or to a file that is not `.css`, is skipped.
- A sheet whose text could not be read keeps its `<link>` in the snapshot, so its styles are not dropped without a trace.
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
