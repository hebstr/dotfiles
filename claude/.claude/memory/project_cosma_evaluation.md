---
name: project-cosma-evaluation
description: "graphlab-fr/cosma (Markdown graph viewer) rejected 2026-12-07 for the eds-prise bibliography: no linked reading notes here"
metadata:
  type: project
---

`graphlab-fr/cosma` 2.6.1 was rejected on 2026-12-07, with the `eds-prise` bibliography as use case.
It graphs `.md` records (or CSV tables) only: no `.qmd`, and a CSL-JSON library alone gives no node.
Detail in `~/dotfiles/_meta/notes/docs/cosma-reco.md`.

Revisit trigger: a directory of `.md` reading notes with `id: <citekey>`, linked by `[[...]]`, that the user wants published as one standalone HTML file.

**Why:** the machine held no such corpus (Zotero 1 note, 0 annotations; Obsidian vault without wikilinks), so there was nothing to graph.

**How to apply:** do not re-run the pass for the bibliography alone; Obsidian's graph covers browsing notes.
