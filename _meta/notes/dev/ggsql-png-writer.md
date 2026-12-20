# ggsql: the PNG writer

*2026-12-16T16:06:09Z by Showboat 0.6.1*
<!-- showboat-id: 52cf764f-1ac5-4d0b-aa30-a6ea7af7bcf9 -->

ggsql-cli 0.6.0 from crates.io ships without the raster writers (png, jpeg, tiff, webp), which are cargo features off by default. The png feature is added so that a query renders straight to PNG beside its SVG, as hebstr's easy_out() does for a figure. GGSQL_SKIP_GENERATE=1 stops the build regenerating its parser, which would demand tree-sitter-cli (rules/install.md). cargo install-update -a re-reads the features recorded in ~/.cargo/.crates2.json (cargo-update 22.1.7, src/ops/config.rs), so the sys-update cargo module keeps png on later updates.

```bash
GGSQL_SKIP_GENERATE=1 cargo install ggsql-cli --version 0.6.0 --locked --force --features png 2>&1 | tail -2; jq -r '.installs | to_entries[] | select(.key | startswith("ggsql-cli")) | .value.features | join(",")' ~/.cargo/.crates2.json
```

```output
   Replacing /home/julien/.cargo/bin/ggsql
    Replaced package `ggsql-cli v0.6.0` with `ggsql-cli v0.6.0` (executable `ggsql`)
png
```

2026-12-16, same day: the CLI is uninstalled. The R package ggsql (CRAN 0.5.2, bundling the 0.5.2 engine) now drives the work, and a 0.6.0 CLI beside it splits the syntax (0.6.0 renamed LABEL to TITLE and rejects LABEL), so the two cannot share query files. The R package renders PNG through rsvg, with no GPU and no custom build.

```bash
cargo uninstall ggsql-cli 2>&1; command -v ggsql || echo "ggsql: not on PATH"; jq -r '.installs | keys[] | select(startswith("ggsql"))' ~/.cargo/.crates2.json | wc -l
```

```output
    Removing /home/julien/.cargo/bin/ggsql
ggsql: not on PATH
0
```

The Jupyter side goes too: ggsql-jupyter 0.6.0 (uv tool) would keep the 0.6.0 syntax alive in notebooks. A .qmd needs no kernel: any document with an R chunk renders through knitr, where the R package registers its own ggsql engine (measured with ggsql-jupyter off the PATH). Jupyter itself is not installed, so the kernel spec is a bare directory holding kernel.json.

```bash
uv tool uninstall ggsql-jupyter 2>&1; rm -r ~/.local/share/jupyter/kernels/ggsql; command -v ggsql-jupyter || echo "ggsql-jupyter: not on PATH"; ls ~/.local/share/jupyter/kernels
```

```output
Uninstalled 1 executable: ggsql-jupyter
ggsql-jupyter: not on PATH
```

2026-12-19: the kernel is back, on purpose, with `uv tool install ggsql-jupyter` (0.6.0). The one the Positron extension bundles needs glibc 2.43 and does not start on 24.04, where the PyPI build does. The CLI stays uninstalled.
