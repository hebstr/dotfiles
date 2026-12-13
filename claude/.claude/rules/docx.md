---
paths:
  - "**/*.docx"
---

# DOCX verification

On-demand reference for inspecting a `.docx`, whether it came out of Pandoc, Quarto or a Word user.
Nothing here governs authoring a docx; the Quarto render gate in `rules/quarto.md` still owns the `.qmd` that produced it.
The measurements behind each rule are in `~/dotfiles/_meta/notes/docs/docx-verification.md`.

## Toolchain

```
| Tool | Role | Source |
|---|---|---|
| `officer` | Read a docx from R into a data frame: styles, runs, links, direct formatting | R package, `docx_summary()` and `styles_info()` |
| `unzip` + `rg` | Read `word/document.xml`, `word/styles.xml`, `word/settings.xml` directly; the only route to anything resolved through style inheritance | coreutils, ripgrep |
| `libreoffice` | Headless conversion to PDF, the only rendering engine on this machine | `/usr/local/bin/libreoffice` |
| `pdftoppm` | PDF page to PNG, to hand a page to the native `Read` tool | poppler-utils |
| `pandoc` | Reads docx; with `-f docx+styles` it surfaces style names as `custom-style` attributes | `/usr/local/bin/pandoc`, a link to quarto's bundled binary |
| `python3` | Walk `word/document.xml` to assert the OOXML content model Word enforces and no renderer tests | stdlib, `zipfile` + `xml.etree.ElementTree` |
```

Online recipes call `soffice`, which is not on the PATH here: call `libreoffice`, never an `/opt` path, which moves on every branch change.
`officer` is not a layout engine and renders nothing; it reads structure.

## Routing

1. **Start with the mechanical assertion.** `officer::docx_summary(x, detailed = TRUE)` returns one row per run with its paragraph and character styles, `align`, links, bookmarks and direct formatting. A citation hyperlink comes back as `character_stylename` plus `link_to_bookmark` holding the anchor, which settles a `link-citations` question with no rendering at all.
2. **Anything inherited from a named style needs the XML.** `docx_summary()` reports direct paragraph formatting only, so `align` is `NA` on a paragraph justified by its style rather than by its own `w:jc`. Read `word/styles.xml` for those, and remember that Pandoc resolves a style by its `w:name`, never by its `w:styleId`: comparing identifiers is how a French template reads as covering nothing.
3. **Rasterize only for what the data cannot show**, page layout, spacing, a caption's position, a colour actually landing. `P=$(mktemp -d); trap 'rm -rf "$P"' EXIT; libreoffice --headless -env:UserInstallation="file://$P" --convert-to pdf --outdir <dir> <file>.docx`, then `pdftoppm -r 110 -png -f <first> -l <last> <file>.pdf <prefix>`, then the native `Read` tool on the PNG, kept in the project's captures folder (`rules/chromium.md`, "Where verification captures go"). Always go through the PDF: `--convert-to png` is reported to rasterize only the first page.
4. **Never turn a LibreOffice render into a claim about Word.** The gap falls on justification and line breaking (below).
5. **A docx assembled by anything other than Word owes a structural pass before handover**, which no render performs: LibreOffice converts and rasterizes documents Word refuses to open outright. See "Structural validity" below for the check.

The profile in step 3 has to be fresh per invocation: concurrent invocations sharing one, hardcoded or default, fail silently.

## Measured defects

- **LibreOffice diverges from Word precisely on justification.** Word's line breaking is undocumented, so a justified paragraph can wrap different words on different lines between the two. Gross breakage is visible in the render, a line-break judgement is not transferable.
- **LibreOffice can inject characters that are not in the document.** Read an unexplained glyph in a rasterized page as a conversion artefact until the XML confirms it.
- **Pandoc emits a `w:pStyle` whether or not the reference doc defines the style.** The reference dangles, the renderer falls back to `Normal`, and nothing errors. `officer` reports such a paragraph with a `NA` style name, which is the signal to look for.
- **Pandoc writes the syntax highlighting styles itself**, `Source Code` and 31 `*Tok` character styles, from the highlighting theme rather than from the reference doc. Finding them in an output proves nothing about the template.
- **A table of contents rasterizes empty**, because headless conversion does not run Word's field update. Read a heading with nothing under it as a field waiting for Word, not as a missing table of contents.
- **Quarto emits a second `w:pPr` inside paragraphs it restyles**, one per figure and table caption, from its own filters. LibreOffice renders through it and Word opens it; do not chase it as a local defect.
- **Both readers return a reply as a standalone comment.** Word keeps threading in `word/commentsExtended.xml`: each reply's `w15:paraIdParent` points at the `w14:paraId` of the last paragraph of the comment it answers. `officer::docx_comments()` and `pandoc --track-changes=all` both drop the parent. Thread through `commentsExtended.xml`, which the `/review-comments` skill's `scripts/skeleton.py` does.
- **A reviewer's tracked text edits come out of two conversions of the one file**, `--track-changes=reject` against `--track-changes=accept`, blind to a formatting-only revision and to an untracked overwrite. Carrying them into the source is the `/review-edits` skill.
- **A reviewer's reference number belongs to the render they read.** A numeric citation style numbers references at render time, by order of first citation, so a "reference 8" in a comment resolves on the bibliography of the reviewed docx, never by counting citations in the source, which any later edit can reorder.

A caption sitting alone at the foot of a page is usually pagination, not a lost figure: an inline image taller than the remaining space moves whole to the next page. Confirm on the following page before reporting anything.

## Structural validity, which a render never tests

Word enforces parts of the OOXML content model that LibreOffice ignores, and it enforces them by refusing to open the file rather than by degrading it, with a dialog that points at nothing. A document that converts and rasterizes cleanly here can therefore be unopenable for its only reader.

The rule met in practice is that **the last block-level element of a `w:tc` must be a `w:p`**, `w:tbl` and `w:sdt` not counting, range markers such as `w:bookmarkEnd` being transparent to it. Word reports the breach as "an ambiguous cell mapping was encountered", in French "un mappage de cellule ambigu a été rencontré", and names the missing element: "`<p>` elements are required before each `</tc>`". The check costs one pass over `word/document.xml`:

```python
import zipfile, xml.etree.ElementTree as ET

W = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"
r = ET.fromstring(zipfile.ZipFile(path).read("word/document.xml"))
bad = [
    tc
    for tc in r.iter(W + "tc")
    if (k := [c.tag for c in tc if c.tag in (W + "p", W + "tbl")]) and k[-1] != W + "p"
]
print(len(bad), "cell(s) not ending on w:p")
```

The shape that produces it is a table nested as the last thing in a cell: Quarto wraps every cross-referenced float in a one-cell table, and a `flextable` or a `gt` table arrives from knitr as a raw `{=openxml}` block ending on `</w:tbl>`. The fix belongs to whatever emits the raw block, an empty paragraph appended to its text; a Pandoc `Para` carrying no inline is dropped before the writer sees it, so it cannot be inserted at AST level.

## What nothing on this machine settles

Fidelity to Word itself: no installed tool renders a docx the way Word does, and the divergence is documented, active and version-dependent.
The real Word runs on `ju-TP2`, and `word-render --capture <file>.docx` photographs its window page by page, so the line breaking, justification, pagination and updated fields read from those captures are Word's own.
It leaves open the print rendering (that Word is unlicensed, so every write path blocks, PDF export included), any text layer, and duplicate-page detection past about fifty pages: read those captures by eye.
A capture needs `ju-TP2` reachable and unlocked. Without one, say plainly before a docx template or output is declared finished that a Word pass is owed, rather than presenting a LibreOffice render as the check.

## References

- Quarto Word templates: https://quarto.org/docs/output-formats/ms-word-templates.html
- LibreOffice command line parameters: https://help.libreoffice.org/latest/en-US/text/shared/guide/start_parameters.html
- `officer::docx_summary()`: https://davidgohel.github.io/officer/reference/docx_summary.html
