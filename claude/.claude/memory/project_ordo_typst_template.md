---
name: Personal prescription template (pro-ordo)
description: "~/admin/pro-ordo: Typst prescription letterhead, layout in lib/src.typ, content in TOML data files (no Quarto since 2026-12-15); design record in .agents/design/DESIGN-ORDO.md, local git repo with no remote since 2026-12-15, open item is the paper print check"
metadata:
  type: project
---

Started 2026-08-20 as a single `ordo.qmd`; migrated 2026-12-15 to `data/ordo.typ` (entry, compiled through the root `ordo.sh` wrapper) + `lib/src.typ` (layout) + `data/*.toml` (prescriber, and the blank `vierge.toml` as the default data file since the user replaced the specimen `exemple.toml` the same day), real prescriptions in an ignored `data/local/`. Local git repo since 2026-12-15, no remote; the nominative `data/exemples/` is ignored.

The full design record is `~/admin/pro-ordo/.agents/design/DESIGN-ORDO.md`, commands included. Read it before touching the project.

Points that cost time to establish and should not be re-derived:

- Data comes from TOML read by Typst's native `toml()`, never Quarto front matter: see [[reference_quarto_meta_shortcode_typst]]. A missing content key fails the compile, except the prescriber's optional `email`, `finess` and `rpps` (user's choice, 2026-12-15).
- Font is Libertinus Serif (2026-12-15), compiled into the Typst binary, so no `--font-path`. Optima was dropped: a missing family only warns at exit 0, and installing it system-wide was judged too heavy by the user.
- The strikeout bar and the today-date default described in the 2026-08-20 design were already absent from the 2026-10-14 `ordo.qmd`; treat that as the user's change, do not restore unasked.
- The project is a local sandbox (user, 2026-09-22), with no git remote (user, 2026-12-15). The nominative `exemple.toml` was purged from the whole history on 2026-12-15 (filter-repo-rs, reflog expired, gc).

Open: the paper print check (legibility of dosages, pharmacy stamp room, gap under the signature) is the user's step.
