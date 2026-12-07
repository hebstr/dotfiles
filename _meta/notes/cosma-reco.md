# cosma: should it enter this setup

2026-12-07. Decision asked: should `graphlab-fr/cosma` enter this setup, with the bibliography of `eds-prise` as the use case?

## Restating the question

The request, in the user's words: "https://github.com/graphlab-fr/cosma avec la biblio du projet en cas d'usage. zotero est ouvert si besoin".
No expected output was named, so the question is read as two:

- can cosma turn the project's bibliography, as it exists, into a graph that says something?
- does this machine hold a corpus of linked notes that cosma would serve, bibliography or not?

Done means a verdict with a revisit trigger.
Out of scope: judging cosma as a general wiki publisher for a corpus this machine does not hold.

## The tool

`graphlab-fr/cosma`, read on 2026-12-07 at version 2.6.1 (npm `@graphlab-fr/cosma`, released 2026-03-17, last push the same day, default branch `develop`).
Created 2021-08, not archived, dual GPL 3.0 and CeCILL 2.1, 193 stars and 25 open issues when read, no milestone, two substantial contributors (`Myllaume`, `infologie`), development funded by two French universities per the README.
Needs Node.js 22 or later; the machine had 24.23.0.
It reads Markdown files (or CSV node and link tables) and exports one HTML file, the cosmoscope, with an interactive graph and index cards.

## Decision

Rejected for this use case, stopped at the mapping step: the gap is the absence of linked reading notes on this machine, and nothing was measured against the tool.

What was read in the source:

- `findMarkdownFilesRecursively` keeps the `.md` extension only, so no `.qmd` is read.
- In directory mode, a reference node is built by `recordFromCiteItem` from a citation found in a record, and only with `--citeproc` and `references_as_nodes: true`. A CSL-JSON library alone yields no node. A file whose `id` is a citation key is an ordinary record, so stubs for every entry would give isolated nodes.
- Edges come from `[[wikilinks]]` and `@citekeys` written in records. Nothing derives a reference-to-reference edge from the library (no citation network, no co-authorship).
- `readRecordFile` rejects a file without YAML front matter.
- `configContraints` passes a file record's `id` through `slugify`, which drops `_`, while a citation keeps the raw key. For a key holding `_` (8 of `bib.json` on 2026-12-07, the `has<year>_*` ones), a note and its citation would give two nodes (read in the source, not run).
- Citation processing needs three files: CSL-JSON, a CSL style and a CSL locale XML. The project has the first two (`docs/bib/`); no locale XML was seen there.

What the machine held, measured on 2026-12-07:

- `docs/bib/bib.json`: CSL-JSON keyed by citation key, the input format cosma documents. Measured on 2026-12-07: 61 entries, 42 of them cited in `docs/csi/docs_csi.qmd`.
- No `.md` reading note in the project: on 2026-12-07 the `@`-prefixed citations of `bib.json` keys in `.md` files were all in `.claude/` design notes, and no top-level `.claude/*.md` opened on front matter.
- Zotero, read on 2026-12-07: 1 note and 0 annotations across the database (`itemNotes`, `itemAnnotations`).
- Obsidian was installed, with its `graph` and `backlink` core plugins on; on 2026-12-07 the `~/notes` vault held 18 notes, no wikilink and no project citation key.
- The one linked `.md` corpus found is the Claude memory store: 162 files, 135 holding `[[...]]`, none with an `id:` or `title:` line, measured on 2026-12-07. The record schema requires both, so cosma would reject them as they are; they are not reading notes and are outside this question.

The strongest form of the bibliography case was counted without building it, on 2026-12-07: `docs_csi.qmd` split into one record per heading down to depth 3 gave 10 citing sections, 42 references and 60 edges, 30 references hanging from a single section and 12 bridging several.
That is the report's own citation placement drawn as a mostly star-shaped graph, it needs a converter from `.qmd` to records that does not exist, and the unsplit file would be one node with every cited reference as a leaf.

The CSV input would display any network computed here from `bib.json`, in which case cosma supplies the viewer only and the analysis is still to write.

Harness collision: none seen, the repository tree and manifest carry no MCP server, hook or plugin.
Install footprint had it entered: a global npm package under `~/.npm-global`, a copy of each export kept by default (`history: true`, in `./history/` beside a local config), error reports in a `cosma-cli` log directory, and a user data directory for global projects.

Revisit trigger: a directory of `.md` reading notes exists whose front matter `id` is the citation key and which link to each other by `[[...]]`, and the user wants it published as one standalone HTML file.
Obsidian's graph covers browsing such a directory; cosma's addition would be that shareable export, with citations rendered and references as nodes.
Upstream `.qmd` support alone would not overturn this verdict.

No concept to transplant: the reading changed no practice or file here.

Revert path: nothing to revert, no package was installed or downloaded.

## What stays uncovered

- cosma was never run: rendering quality, graph readability and behaviour on this `bib.json` are unread.
- No other bibliography mapping tool was compared, and nothing here says whether a citation network of the whole library would be useful.
