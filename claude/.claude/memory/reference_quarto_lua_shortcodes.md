---
name: "Quarto Lua shortcodes: kwargs are never nil, and the filesystem API that works"
description: Missing shortcode attributes arrive as empty Inlines (truthy), so presence tests silently discard fallbacks; Pandoc parses YAML metadata scalars as inline Markdown and silently mutilates Lua patterns; YAML 1.1 booleans reach Lua and crash pandoc.Plain; io.open on a named pipe hangs the render; an unregistered shortcode is re-emitted as literal text, so restricting one to a format belongs in an is_format guard rather than in per-format registration; an embedded extension's shortcode loads only when the parent references it, by name (parent formats only) or by path (every format); lua-language-server reports param-type-mismatch on a metadata value a runtime guard already narrowed, which ---@return and ---@cast annotations settle; a layout option reaches a pre-quarto filter on the Div unless Quarto promoted the layout container to a FloatRefTarget, which the authoring form does not predict; plus the verified Pandoc filesystem/metadata primitives usable inside a Quarto shortcode
metadata:
  type: reference
---

**A missing shortcode attribute is not `nil`.** In a Quarto shortcode `function(args, kwargs, meta)`, reading a key that the author never wrote returns an empty `Inlines` table: `type` is `table`, `== nil` is false, `#value` is 0, and `pandoc.utils.stringify` gives `""`. Verified on Quarto 1.9.38.

**Why:** The table is truthy in Lua, so the natural precedence idiom silently breaks. `kwargs["exclude"] and split(kwargs["exclude"]) or from_config()` always takes the first branch and yields an empty result, discarding the fallback with no error. Encountered while making `{{< filetree >}}` read its options from a YAML sidecar with per-call attribute overrides: the sidecar's `exclude` and `highlight` were silently ignored, and the only symptom was a tree containing entries that should have been filtered.

**How to apply:** Never branch on the presence of a `kwargs` key. Normalize first, then test the normalized value:

```lua
local function kw(kwargs, name, default)
  local v = kwargs[name]
  if v == nil then return default end
  local s = pandoc.utils.stringify(v)
  if s == "" then return default end
  return s
end
```

Then `local override = kw(kwargs, "exclude", nil); if override then ... else ... end`. The same trap applies to any code treating an absent attribute as falsy, including `if kwargs.foo then`.

**Filesystem and metadata primitives available inside a shortcode**, all verified by render on Quarto 1.9.38, no external package or shelled-out CLI:

- `pandoc.system.list_directory(path)` lists a directory, relative to the project directory (`pandoc.system.get_working_directory` confirms it is the project root, not a temp dir).
- There is no `is_directory`, and no stat call anywhere in `pandoc.system` / `pandoc.path` / plain Lua. The file kind must be read off the *error message* of `pcall(pandoc.system.list_directory, p)`, which does separate the cases (measured on Linux, identical strings on pandoc 3.1.3 and 3.10): success = directory ; `inappropriate type (Not a directory)` = anything that is not a directory, **including a regular file in mode `000` and a named pipe** ; `permission denied` = listing refused ; `does not exist` = absent. Match those substrings, not the parenthetical suffix (that one comes from `strerror` and could localize ; the `IOErrorType` enum itself is hardcoded English in GHC `base`, verified invariant under `LC_ALL=C` and `fr_FR.UTF-8`, untested on Windows/macOS).
- **`permission denied` does not mean "directory".** Under a parent in mode `r--` (listable but not searchable), a regular file, a real subdirectory and an absent path all report `permission denied`, because resolving the child needs `x` on the parent. Treat that answer as "kind unknown" and say so in the warning ; asserting "directory" renders ordinary files as empty folders.
- **Never use `io.open` as an existence test on a path discovered by walking a tree.** Opening a named pipe with no writer blocks forever, with no timeout and no error: the render hangs rather than fails. This killed a probe process during the `filetree.lua` review. Restrict `io.open` to author-controlled config paths.
- Metadata keys containing slashes survive intact (`"config/tbl_helpers.R": "..."` reaches the shortcode as that exact key), so a path-keyed map in YAML is viable.
- A YAML sidecar can be read without a YAML parser: `pandoc.read("---\n" .. text .. "\n---\n", "markdown").meta`. This avoids project-level `metadata-files` config, which needs a `_quarto.yml`. **Only use it for values meant to be prose.** See the corruption trap below.

**Pandoc parses YAML metadata scalars as inline Markdown, which silently mutilates config values.** Every scalar read through a metadata block (the sidecar trick above, a `_quarto.yml` key, or a `.qmd` front matter key) goes through the inline reader before `pandoc.utils.stringify` flattens it. YAML quoting does not prevent it. Verified on Quarto 1.9.38:

| Value written | Value received |
|---|---|
| `__pycache__` | `pycache` |
| `_src_` | `src` |
| `^_%w+_$` | `^%w+$` |
| `%.html$\|_files$` | `%.html\|_files` |
| `%.html$` | unchanged |

**Why it is dangerous:** paired `_`, `*`, `$`, `^` and `[x](y)` are all Markdown syntax and all common in Lua patterns, regexes, and glob-ish config. There is no error path: the mangled pattern still compiles and `string.find` still runs, so a filter silently matches the wrong entries. The `.yml` on disk still reads correctly, so the only place a human would look shows nothing wrong. Disabling extensions does not save you: `tex_math_dollars` is switchable, emphasis, strong and superscript are not.

**How to apply:** split the config surface in two. Values that are prose (descriptions, captions, labels) go through `pandoc.read` and keep their inline Markdown, which is the feature. Values that are code (patterns, paths, flags, numbers) must be read from the raw file text, by scanning lines for the handful of keys involved rather than by parsing YAML properly. A ~35-line scanner covering `key: value` and `key:` + `- item` is enough for a sidecar you control. Corollary: never offer a front matter fallback for a config surface holding patterns, since the `.qmd` front matter goes through the same reader with no way to opt out. Applied in `quarto-hebstr-doc` `filters/filetree.lua` (`read_raw_config`) on 2026-07-20.
- A `MetaList` arrives as an array whose items are themselves `Inlines` (element `.t` is nil), while `MetaInlines` arrives as an array of `Inline` nodes (element `.t` is set). That distinction is how to tell a YAML list of strings from a single string; `stringify` on a `MetaList` concatenates the items with no separator, which is almost never what you want.
- **YAML 1.1 typing reaches Lua, and `%YAML 1.2` cannot switch it off.** An unquoted `no`/`yes`/`on`/`off`/`true`/`false` arrives as a Lua **boolean** and `~` as `""` ; numbers arrive as `Inlines`. `pandoc.Plain(<boolean>)` then raises `Inline, list of Inlines, or string expected, got boolean`, killing the render without naming the offending key. A `%YAML 1.2` directive is accepted without error and changes nothing (libyaml is only the scanner ; tag resolution happens in pandoc's Haskell layer and ignores the version), and 1.2 would still keep `true`/`false` and `null` anyway. Dispatch on `pandoc.utils.type` before handing any metadata value to a constructor.
- `pandoc.utils.stringify` flattens inline markup, so backticks in a metadata value are lost. To preserve them, keep the value as `Inlines` and write it with `pandoc.write(pandoc.Pandoc({pandoc.Plain(inlines)}), "html")`; `Plain` emits no wrapping `<p>`.
- **`lua-language-server --check` fails on any metadata value a runtime guard has already narrowed.** The stubs type `doc.meta.<key>` as the whole `pandoc.MetaValue` union (the `alias` chain in `/opt/quarto/share/lua-types/pandoc/meta.lua`), so `ipairs(members)` and `member[field]` each report `param-type-mismatch` on the `boolean` arm, and LuaLS does not narrow on a `pandoc.utils.type(x) ~= "table"` test. Declare the reader's `---@return pandoc.MetaList|nil` and follow each runtime guard with the matching `---@cast x pandoc.MetaList` / `---@cast x pandoc.MetaMap`; they are tool-read lines, so the no-comments rule leaves them. Measured 2026-10-23 on LuaLS 3.19.2 against the Quarto 1.10.19 stubs, writing `_lua/bureau-cards.lua` in site-alisp.

**An unregistered shortcode is re-emitted as literal text, never dropped.** When no handler resolves a `{{< name … >}}` call, Quarto rebuilds the source string from the parsed pieces and puts it back in the document (`/opt/quarto/share/filters/main.lua`, the `handler == nil` branch inside `shortcodes_filter`, read on Quarto 1.10.18).

**Why it matters:** `contributes.formats.<format>.shortcodes` is a real key, resolved exactly like `formats.<format>.filters` (`/opt/quarto/bin/quarto.js`, `formatMeta.shortcodes = (formatMeta.shortcodes || []).flatMap(...)`), so scoping a shortcode to one format looks like the declarative way to make it format-specific. It is a trap: the formats that lose the handler print the raw `{{< … >}}` call into the PDF or the Word file instead of rendering nothing.

**How to apply:** keep the registration at the top level of `contributes:` and put the format decision inside the handler, as an `is_format` guard returning `{}`. Put the guard at the head of the handler, ahead of any file read or `quarto.doc.add_html_dependency` call, so the work is bounded rather than the result hidden. Applied in `quarto-hebstr-doc` `filters/add-code-files.lua` on 2026-09-10, verified on a real Typst render (no listing, no literal call, surrounding prose intact); `filters/filetree.lua` carries the same guard to pick a degraded branch instead of an empty one.

**A literal `{{< … >}}` quoted in a document is expanded wherever it sits, and only the triple-brace form escapes it.** Measured 2026-11-07 on Quarto 1.11.9 over the three forms that look protective: inline backticks, a plain fence and a ```` ```markdown ```` fence all run the handler, and only `{{{< name args >}}}` reaches the page as text.

**Why it matters:** prose documenting a shortcode is safe only while nothing renders it. Moving a `README.md` or a `CHANGELOG.md` into a rendered `.qmd` turns every call it quotes into a live one, and `{{< include ../CHANGELOG.md >}}` of such a file kills the render on the quoted call's own error (`script shortcode: a path is required`, measured on quarto-hebstr-doc, whose README quotes five calls and whose changelog quotes eight, none escaped).

**How to apply:** escape every quoted call as `{{{< … >}}}` when its prose moves into a rendered document, and never price a fence or a backtick as protection.

**An embedded extension's own `contributes:` is never read: the parent must reference its shortcode.** Quarto discovers `_extensions/<name>` and `_extensions/<owner>/<name>` and never descends into an extension's own `_extensions/` (`readExtensions` in `/opt/quarto/bin/quarto.js`, Quarto 1.10.18). Deliberate since Quarto 1.4, per mcanouil on quarto-cli #11768 (2025-01-08, open as a documentation issue). Two routes, both verified by scratch renders on 2026-09-27:
- by name, `contributes: formats: common: shortcodes: [owner/name]` in the parent (`formats:`, the singular `format:` of the docs example being read only when `formats` is absent): the shortcode resolves under the parent's formats only, and a call under any other format prints literally (the trap above);
- by path, the parent's top-level `contributes: shortcodes: [_extensions/owner/name/name.lua]` (`resolveShortcodePath` joins it to the parent's directory): the shortcode resolves under every format, `format: html` included.
Measured while weighing the extraction of quarto-hebstr-doc's shortcodes into standalone extensions.

**`is_format("html:js")` differs from `is_format("html")` by EPUB alone.** `/opt/quarto/share/pandoc/datadir/_format.lua` defines the first as `isHtmlOutput() and not isEpubOutput()`, where `isHtmlOutput()` covers `html`, `html4`, `html5`, `epub`, `epub2`, `epub3` plus the HTML slide formats (`revealjs`, `slidy`, `s5`, `dzslides`, `slideous`). It is not a measured JavaScript-capability test, and `revealjs` passes both. Prefer `html:js` whenever the output depends on scripts: it names the dependency, and it costs nothing in an extension where no EPUB format is reachable.

**A layout option reaches a `pre-quarto` filter on the Div, unless Quarto promoted the layout container to a float.** `layout`, `layout-ncol`, `layout-nrow`, `layout-align` and `layout-valign` are read off a Div attribute by Quarto's own `attr_has_layout_attributes` (`/opt/quarto/share/filters/main.lua`, which keys on the first three alone), so a filter stripping them at `pre-quarto` suppresses the layout table. What decides whether such a filter sees them is not the authoring form: measured 2026-10-25 on Quarto 1.10.19 with a probe dumping both node kinds, a bare `::: {layout-ncol=2}`, an unlabelled chunk and a labelled chunk with no subcaption all arrive as a Div carrying the key (classes `[]`, `[cell]`, `[cell]`), while `::: {#fig-grid layout-ncol=2}` and a labelled chunk with `fig-subcap` arrive as a `FloatRefTarget` carrying it, with no Div holding it at all. Reaching those two needs a `FloatRefTarget` handler at the same stage. The believable-but-wrong version of this, that the chunk form is the one out of reach, was written into `quarto-hebstr-doc` on an earlier two-shape probe and cost a later walkthrough two findings: probe every authoring shape before documenting such a boundary. `layout-align` and `layout-valign` are read only on an Image, on a layout cell and in the LaTeX path.

Related: [[feedback_verify_quarto_theming]] for the SCSS side of the same extension work. That theme's custom adaptive-figure Lua filter was dropped in favor of Quarto's native `renderings` (quarto-hebstr-doc `README.md`).
