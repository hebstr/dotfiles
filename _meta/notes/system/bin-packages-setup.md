# bin/ split into themed stow packages

*2026-12-07T22:39:23Z by Showboat 0.6.1*
<!-- showboat-id: 2d1d747a-1a2c-4731-9000-7f95dcf0bb9e -->

On 2026-12-07 the single `bin` package became four: `bin-update` (installers and updaters), `bin-system` (maintenance and configuration of a machine), `bin-gate` (checks that hooks run) and `bin-tools` (work tools). The commands stay flat in `~/.local/bin`. Two constraints bound the split: `transcribe` and `word-render` read their payload beside themselves, and `_meta/hooks/launch` serves `prose-lint` and `metadata-only` to other repositories from one directory, so both stay in `bin-gate`. A nested `bin/<theme>/` layout was rejected: `symlinks-check` reads top-level directories as packages and would have skipped those links without a word.

A machine that had `bin` stowed needs only the command below once the files have reached it: stow 2.3.1 repoints the old links, with `bin/` already gone and no prior `stow -D` (checked in a throwaway home). Ignored caches left under `bin/` are removed by hand, as are their links in `~/.local/bin`: on `ju-TP` these were a `__pycache__` link and two dead links under `~/.local/bin/.ruff_cache/`, which `symlinks-check` reported. A repointing from a folded `~/.local` or `~/.local/bin` was checked the same way, so one command serves either layout.

`ju-TP2` and `cpd000001` are done when `find ~/.local/bin -lname '*dotfiles/bin/*'` prints nothing there. On 2026-12-07 `ju-TP2` did not resolve over ssh and neither machine had been restowed. On `cpd000001`, run `git status --ignored bin` before pulling: a file an installer wrote into `bin/.local/bin` through a folded link would keep the old directory alive. `symlinks-check` says nothing about a package none of whose files is linked, so a theme never stowed on a machine is not reported.

```bash
cd ~/dotfiles && stow --no-folding --ignore="\.ruff_cache" -t ~ bin-update bin-system bin-gate bin-tools
```

```output
```

```bash
find ~/.local/bin -maxdepth 1 -lname "*dotfiles/bin-*" -printf "%l\n" | cut -d/ -f4 | sort | uniq -c
```

```output
      6 bin-gate
      8 bin-system
      8 bin-tools
     19 bin-update
```
