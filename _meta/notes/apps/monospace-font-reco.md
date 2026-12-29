# Monospace font: replace Fira Code with OpenMono or Maple Mono?

2026-12-29.
Decision asked: do OpenMono (`anomalyco/openmono`) or Maple Mono (`subframe7536/maple-font`) beat the installed Fira Code for the user's terminal and editors?
Both came from two lines of the user's `TODO.md` ("test fonte monospace", "test maple-font mono").

## Decision

**Fira Code stays everywhere**, confirmed by the user on 2026-12-29.
Nothing was installed, no profile or script changed.

- OpenMono: rejected for now, too young and too dependent on its Nerd variant for terminal use.
- Maple Mono: the only candidate worth a trial, in Positron's editor only, and only if the missing italic or the math coverage starts to matter.

## Measured on 2026-12-29

Regular files compared: Fira Code 6.002 (`/usr/share/fonts/truetype/firacode/`, apt `fonts-firacode`), OpenMono 1.002 (release `v1.002`, `OpenMono-1.002.zip`), Maple Mono release `v7.9` (`MapleMono-TTF.zip`, SHA-256 matched the published `.sha256`).

```
                         Fira Code 6.002   OpenMono 1.002     Maple Mono v7.9
files in the family      6, no italic      90 (9 wt x 5 wd    16 (8 wt x italic)
                                            x italic)
cell width               0.615 em          0.600 em           0.600 em
default line height      1.23              1.25               1.32
x-height / cap-height    0.54 / 0.71       0.52 / 0.69        0.55 / 0.73
TrueType hinting (fpgm)  yes               no                 no (AutoHint = separate zip)
sequences ligated, of    95                60                 85
111 tested (calt+liga)
Regular file size        283 kB            1.2 MB             259 kB
Math operators U+22xx    72/256            256/256            45/256
Arrows U+21xx            25/112            112/112            46/112
Braille U+28xx           0/256             0/256              256/256
Powerline U+E0A0-E0B3    7/20              0/20               7/20
French letters, Greek,
box drawing, blocks      complete          complete           complete
```

- Provenance.
  OpenMono: repository created 2026-11-17, three releases (v1.000 on 2026-11-21 to v1.002 on 2026-12-11), 1253 stars, built on Iosevka (README and font `name` table), OFL 1.1.
  Maple Mono: since 2022-04-08, 30503 stars, `V8.0 Beta.4` out on 2026-11-22, OFL 1.1.
  Fira Code: since 2014, 82261 stars.
- OpenMono's README says to use `OpenMono Nerd` in a terminal.
  Its `dlig` feature adds 24 more of the tested sequences (`<<`, `>>`, `--`, `++`, `##`, `__`, `.=`, `|=`), off by default.
- Ligature differences that matter for R, Python and Quarto: all three ligate `|>`, `<-`, `->`, `=>`, `<=`, `>=`, `==`, `!=`, `::`, `:::`, `%||%`.
  None changes `#|`.
  Fira Code alone ligates `www`, `**`, `>>`, `<$>`, `?=`, `^=`.
  OpenMono lacks `&&`, `++`, `--`, `<<`, `0xFF`, `##`, `__` without `dlig`.
  Fira Code and Maple Mono both turn `0xFF` into `0×FF`.
- Italics: Fira Code has none (Chromium synthesised an oblique in the capture).
  OpenMono and Maple Mono ship true italics, Maple's cursive.
- Maple Mono variants listed on the `v7.9` release: `NL` (no ligatures), `NF` and `NF-CN` (Nerd Font), `TTF-AutoHint`, `Variable`, `Woff2`, `Normal`.
- Capture: `.agents/screenshots/fonts-compare-firacode-openmono-maple.png` (git-ignored), R, Python, JS, French text and box drawing at 2.5x, Fira Code on top, then OpenMono, then Maple Mono.

## Where Fira Code is wired

Changing the font touches four profiles, one installer and its suite:

- `_meta/profiles/hebstr-positron.code-profile` and `_meta/profiles/hebstr-vscode.code-profile` (`editor.fontFamily`, `editor.fontLigatures`, `terminal.integrated.fontFamily`, size 12, `editor.lineHeight` 1.5 in both),
- `_meta/profiles/gnome/terminal.dconf` (`font='Fira Code 9'`, `use-system-font=false`; GNOME Terminal has no line-height setting),
- `_meta/profiles/wsl-terminal-ubuntu.json` (Windows Terminal, `"face": "Fira Code"`),
- `bin-update/.local/bin/fira-code-install` and `_meta/tests/bin-update/fira-code-install.bats`.
  Neither candidate comes from apt, so each would need its own install path.

## Not measured

Rendering at 9 to 12 pt in GNOME Terminal, Positron and Windows Terminal (hinting, anti-aliasing), which headless Chromium does not reproduce.
The unhinted `Regular` of both candidates is the open question there.
No cursor-cell, glyph-fallback or Nerd/Powerline prompt test was run.

## Revisit trigger

Any of:

- the user misses italics in the editor theme, or math glyphs (`≤ ∈ ∑`) falling back to another font in a report,
- OpenMono reaches a version past 1.x with a track record of releases, or `OpenMono Nerd` is judged on a terminal prompt,
- Fira Code stops being packaged (`fonts-firacode` gone from the Ubuntu release in use).

## How to run the trial

1. Maple Mono in Positron only: download `MapleMono-TTF.zip` (or `MapleMono-TTF-AutoHint.zip` if the rendering looks soft) from the `v7.9` release or its successor, check the `.sha256`, copy the `Regular`, `Bold`, `Italic` and `BoldItalic` files into `~/.local/share/fonts/`, `fc-cache -f`, set `editor.fontFamily` to `'Maple Mono'` in the user's own profile.
   `editor.lineHeight` is already 1.5 there, so Maple's 1.32 default does not matter in the editor; it would in GNOME Terminal, which has no line-height setting.
2. Revert: delete the copied files, `fc-cache -f`, restore the setting.
3. To redo the file-level comparison: `fontTools` through `uv run --no-project --with fonttools python -I` for metrics and `cmap` coverage, `uharfbuzz` for ligatures (shape each sequence with `calt`/`liga` on and off, count those whose glyph list changes).
4. To redo the capture, three traps cost time here.
   Snap Chromium cannot read the session scratchpad, so the page and the TTFs go in the project's git-ignored `.agents/screenshots/`.
   A `<pre>` does not inherit `font-family` (the user-agent sheet sets `monospace`), so set `font-family: inherit` on it, or all three columns render in the fallback font and look identical.
   Use a throwaway `--user-data-dir`.
