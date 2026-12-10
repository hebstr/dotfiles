# Silence random HTML ids in git diffs

`gt` draws a fresh table identifier on every render, and `htmlwidgets` a fresh widget one, so the HTML written to `output/` differs from one run to the next with no data change, while the PNG and SVG come back to the same sha1.
A diff bearing on those files alone signals nothing, and it drowns the real changes: on the md-nesrine report, 934 of 940 diff lines were the identifier.

The remedy is a `clean` filter declared in `.gitattributes` and driven by a config entry, which normalizes the identifier on its way into the index.
No `smudge`: the working tree keeps what `gt` writes, so the rendered page is untouched and the browser still sees a unique id per table.

Applied in eds-prise (2026-09-02) and md-nesrine (2026-09-02), under the name `gtid` then `outid`.
Since 2026-09-12 it is named `html-id`, it covers `reactable` as well as `gt`, and its driver ships in the `git` stow package, so `stow git` is the whole setup on a new machine.

## The identifiers and their forms

`gt` emits ten lowercase letters and uses them twice, on the wrapping div and on every CSS selector scoping that table's style block:

```html
<div id="xjrgvihqto" style="padding-left:0px;...">
  <style>#xjrgvihqto table { ... }
#xjrgvihqto thead, #xjrgvihqto tbody, ... { ... }
```

`htmlwidgets` emits `htmlwidget-` followed by twenty hexadecimal characters and uses it three times, on the container div and on the two `data-for` attributes:

```html
<div class="reactable html-widget" id="htmlwidget-48b3cdc65c5f381848a6" ...></div>
<script type="application/json" data-for="htmlwidget-48b3cdc65c5f381848a6">...
<script type="application/htmlwidget-sizing" data-for="htmlwidget-48b3cdc65c5f381848a6">...
```

## Step 1: declare the attribute

`.gitattributes`, tracked, at the repo root:

```
output/**/*.html filter=html-id
*_rapport-stat.html filter=html-id
```

`_meta/profiles/gitattributes` carries the first line as a template.
The second covers a Quarto document embedding its tables, and mirrors the glob `_quarto.yml` already uses so a re-dating of the report does not break it.
Scope the patterns: an extension's HTML or a vendored asset has no business going through the filter.

This half stays versioned with each project deliberately.
A global attributes file would apply the filter to every repository on the machine, third-party clones included, and rewrite their identifiers on `git add` with no warning.

## Step 2: the driver

It ships in the `git` stow package, so a stowed machine already has it and a fresh clone needs nothing: `git/.gitconfig` names the program, which lives beside it as a Perl script.

```
[filter "html-id"]
	clean = ~/.config/git/clean-html-id
```

Edit `git/.config/git/clean-html-id` directly.
Until 2026-09-22 the program was inline in the config value, where gitconfig escaping of `\Q`, `\E` and the quotes made it unreadable and a hand edit was where it broke; the script produced byte-identical output on 255 rendered HTML files when it replaced the inline value.
A new script reaches `~/.config/git/` only once `stow --no-folding git` is rerun on the machine; until then the command is missing, git warns and stores the raw file.

The program collects the identifiers from the `gt` div and the `htmlwidget-` token alone, numbers each family in document order, `gt1` and `wdg1` upward, then rewrites every occurrence.
Numbering rather than collapsing onto a single token is what keeps the deliverable valid: the md-nesrine report holds fifteen `gt` tables in one file, and a shared id would make each style block apply to all fifteen at once.
Anchoring the collection on the div spares any other ten-letter identifier in the page, which is not hypothetical: that report carries `<section id="discussion">`, ten lowercase letters, untouched because it is never collected.

A `sed` one-liner did the job until 2026-09-12, collapsing instead of numbering.
Replacing it cost eds-prise 904 lines of pure renaming across twelve outputs, hidden from `git status` by git's stat cache until a render touched the files, and visible to `git add`, which re-reads and re-filters.

Numbering follows document order, so inserting a table upstream shifts the ones below it and produces a one-off churn.

A third rule, added 2026-10-03, numbers the `reactable` `dataKey`, `dk1` upward, a 32-hex digest of the widget's inputs (`digest::digest(list(data, cols))`, closures included) that moves between renders while the visible HTML stays identical.
It is anchored on `"dataKey":"`, 32 hex and the closing quote, because the reactable script text also holds the bare word `dataKey`.
Adding it re-filters every widget blob already committed, so the first `git add --renormalize` after the change stages them all once.

Both Perl drivers of the montage are gated by the prek hook `perl-syntax` (`perl -c`) and by their bats suites, and by nothing else: `perltidy` and `perlcritic` are not installed and no `rules/perl.md` exists.
The condition `environment-archive.md` set on 2026-09-22 for writing one, a second Perl file in the tree, was met on 2026-10-24 and declined the same day: the two drivers total 38 lines, regex substitutions over a slurped file and nothing else, so a rules file would prescribe two absent tools for a footprint the hook and the suites already cover.
What reopens it is a Perl file that is not a one-regex git filter, or `perltidy` and `perlcritic` installed for another reason.

## Step 3: renormalize the index

```bash
git add --renormalize -- '*.html'
git add .gitattributes
```

The normalization is itself a content change, so the tracked HTML land in the index modified and wait for a commit; the churn stops after it.
Restrict the pathspec: a bare `git add --renormalize .` also stages whatever else is modified.
The second command matters as much as the first, `.gitattributes` being untracked until then and therefore absent from a clone.

## Verification

```bash
git config --get filter.html-id.clean       # exact stored value
git check-attr filter -- <file>...          # mapping, including a file meant to stay out
git diff --numstat -- '*.html'              # after the commit: real changes only
```

To measure the gain before committing, pass both sides through the filter by hand and diff them:

```bash
f=<tracked-html>
CLEAN=$(git config --get filter.html-id.clean)
git show "HEAD:$f" | sh -c "$CLEAN" > /tmp/a.html
sh -c "$CLEAN" < "$f" > /tmp/b.html
diff /tmp/a.html /tmp/b.html
```

On md-nesrine this took the report from 940 diff lines to 6 (two prose edits, their echo in the code annex, the `sessioninfo` date) and each of the 15 `output/` tables from 55 to 0.
Idempotence is worth one check as well, two passes over the same file yielding the same sha1.

## Ways to lose it in silence

- A `gt` or `htmlwidgets` upgrade changing the identifier length, or the shape of the div the program anchors on. `_meta/tests/git/clean-html-id.bats` pins the forms described above, so it catches an edit of the script that breaks them, never an upstream change: its fixtures are written by hand, and only a fresh render run through the filter shows that the forms still hold.
- A machine where the `git` package is not stowed: git then stores the raw file without warning. That was the standing failure until the driver moved into the package on 2026-09-12, and it is what closed it.

## Built elsewhere on this montage: the comment store's document hash

A second `clean` filter, `comment-hash`, follows the three steps above since 2026-10-24, in eds-prise only: a perl driver in `~/.config/git/`, a `filter.comment-hash.clean` entry in `~/.gitconfig`, and `.comments/collab-comments.json filter=comment-hash` in the project's own `.gitattributes`, anchored on that one file rather than on a glob.
It replaces the `documentHash` of every comment with sixty-four zeros. The `collab-comments` extension rewrites that field on every keystroke in the reviewed document, through `onDidChangeTextDocument` and a 500 ms debounced save, so the store churns with no comment activity: 18 hunks and 25/138 lines on the day's diff, against 5 hunks and 7/120 once normalized.
The field is a cache token, not anchor data, which is what makes the placeholder harmless: the extension trusts the stored range only when the hash matches, and otherwise re-anchors on `selectedText` plus the surrounding context, which returns `exact` on an unchanged document.
Same no-`smudge` consequence as the prototype below: only a clone or a `checkout` surfaces the placeholder, and there it costs one recompute when the file is next opened.
Reasoning, measurements and the rejected alternatives are in that project's `.claude/DESIGN-SOCLE.md`, section "Git clean filters", and in the memory `reference_git_html_id_filter`; the dated measurements of the former `CLAUDE.md` section read by `git -C .claude show 9ffab41:CLAUDE.md` in that project.
`_meta/tests/git/clean-comment-hash.bats` pins the one form its regex matches, sixty-four lowercase hex after the key: the substitution and its constant, idempotence, a multi-entry store whose differing hashes collapse to the same value, the surrounding fields surviving the substitution, and the forms left alone (uppercase, sixty-three or sixty-five characters, a `sha256:` prefix).
It carries two fixture shapes, and the pair is what pins both widths of the regex's `\s*`.
`_store` emits compact JSON, `"documentHash":"…"`, which is the zero-width case; `_pretty_store` emits the shape the live store actually has, one key per line at a two-space indent with a space after the colon, and its key order and key set are derived from that file rather than from the compact fixture.
"a pretty-printed store in the live shape is normalized byte for byte" is the test over the second, and it compares files rather than `$output`, so the trailing newline is inside the assertion.
It is the only byte-exact guard over a store that carries the key: "every key other than the document hash keeps its value" normalises both sides through `jq -S` before comparing, so it establishes that every other key keeps its value and says nothing about the bytes, the reindenting driver above passing it (measured 2026-10-24).
Measured 2026-10-24, which is why both shapes are kept: with the compact fixtures alone, a driver that drops `\s*` from its regex passes the whole suite and leaves all eighteen hashes of the live store unzeroed, and a driver that reindents its output passes it too; the pretty test fails on both, while the compact tests are what still kill the complementary `\s*`→`\s+` mutant.
Like the sibling suite it catches an edit of the script that breaks those forms, never a change of digest upstream, and it runs under the `bats-tests` hook, which already fires on `git/.config/git/`.
That upstream half is checked by running the filter over the live store, which the hand-written fixtures cannot do: on 2026-10-24 its eighteen entries all carried a sixty-four lowercase hex digest, all eighteen came out zeroed, every other byte held (17,872 in and out) and a second pass changed nothing.

## Settled elsewhere: the same churn on the OOXML artifacts

Diagnosed on md-nesrine 2026-09-02, and settled on 2026-09-12 by a `textconv` diff driver rather than by the clean filter this section prototypes.
The diagnosis below still holds; the remedy is `out-textconv`, documented in `git-out-textconv.md`.
Once the HTML are filtered, these files are the only remaining false signal after a render.

`.docx`, `.xlsx` and `.pptx` are ZIP archives, and a render rewrites them with no content change.
Comparing the tracked version against the rendered one, member by member, gives a single culprit each time:

```
| File   | Members | Differ | Cause                                       |
| ------ | ------- | ------ | ------------------------------------------- |
| .pptx  | 31      | 1      | dcterms:modified, plus the header mtimes    |
| .xlsx  | 8       | 1      | dcterms:created and modified, plus mtimes   |
```

Everything else is identical byte for byte, `ppt/slides/slide1.xml` and its 70 974 octets included.
The second source is the modification date the ZIP records in its headers for each generated member, which moves even when the payload does not.

The visible scope understates the real one.
On md-nesrine only the `.pptx` and the `.xlsx` show as modified, because `export_docx()` had not run since the last commit, but the 13 `output/tbl-*/*.docx` carry the same `dcterms:modified` and will churn together on its next run.

`sed` cannot reach inside a compressed member, so the remedy is a script rather than a one-liner.
Prototype, measured on the three formats: same sha1 from two renders of the same content, idempotent, ZIP integrity preserved, every member but `core.xml` round-tripping unchanged, member order kept.

```python
import re, sys, zipfile
from io import BytesIO

EPOCH = (1980, 1, 1, 0, 0, 0)
STAMP = re.compile(rb"(<dcterms:(?:created|modified)[^>]*>)[^<]*(</dcterms:)")

src = zipfile.ZipFile(BytesIO(sys.stdin.buffer.read()))
buf = BytesIO()
with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as dst:
    for item in src.infolist():
        data = src.read(item.filename)
        if item.filename == "docProps/core.xml":
            data = STAMP.sub(rb"\g<1>1980-01-01T00:00:00Z\g<2>", data)
        out = zipfile.ZipInfo(item.filename, EPOCH)
        out.compress_type = item.compress_type
        out.external_attr = item.external_attr
        dst.writestr(out, data)
sys.stdout.buffer.write(buf.getvalue())
```

That shape was never given, and the two reservations below are what dropped it.
The archive handed over is one no `officer` or `openxlsx2` run produced, even with every member intact, and `dcterms:created` of a `.docx` holds `2017-02-28` from the `officer` template, which the normalization flattens to the epoch along with the rest.
With no `smudge` the working copy keeps its real date, so only a clone or a `checkout` surfaces the flattened one.
Neither reaches a `textconv` driver, which rewrites nothing and only feeds `git diff`, so that is the route taken.

**Reversed on 2026-10-24**, the user having asked for the restore to be automated: the clean filter is back as `out-meta`, and the two reservations above are answered rather than dismissed.
The first is answered by measurement, 109 of 109 tracked binaries of three projects collapsing to the same bytes across a re-render.
The second is answered by pinning each stamp to a fixed valid value instead of emptying it, which keeps the declared types the first prototype broke; the `2017-02-28` creation date of the `officer` template still flattens, and loses nothing about the document it dates.
The decision, the division of labour with the diff driver and the pass on the real Word, run and accepted on 2026-10-25, are in `git-out-textconv.md`, section "A clean filter keeps the noise out of the index"; what that pass leaves open is each project's attribute lines and the questions only a licensed Word answers.

The point left unverified here is answered, and the answer is yes: `officer` varies more than `core.xml`.
`word/fontTable.xml` and the four `word/fonts/font*.odttf` move on every write, `officer::docx_embed_font()` drawing a fresh `w:fontKey` GUID that ODTTF obfuscation XORs into the first 32 bytes of each subset.
Measured 2026-09-12 on the eleven `output/tbl-*/*.docx` of md-nesrine: exactly 32 bytes differ per face, the payload identical, and `word/document.xml` byte-identical, so `rsid` values do not move.
