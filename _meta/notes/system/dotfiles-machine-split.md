# One stow package per divergence, never a machine registry

Decision taken on 2026-11-07, extending the Positron split to every file that diverges between `ju-TP` and `cpd`, `.bashrc` and `.blerc` first.
The Positron note it extended (`positron-stow-split-reco.md`) was folded in here on 2026-12-06: its two-package recommendation never happened, and what still binds is below.

## The decision

A file that differs between machines is carried by one stow package per machine, named after the application plus a suffix that names the machine or profile: `bash` and `bash-cpd`, `positron` and `positron-cpd`.
Each package is self-sufficient for its target path: `bash-cpd/.bashrc` stands alone, it does not assume `bash/` is stowed alongside.
The machine never gets a registry package: there is no `cpd/` package holding everything cpd-specific.

## Why

The repository precedent for a diverging configuration file is one package per divergence, not per host: `cpd/`, removed on 2026-11-08, carried a single server script, not a registry of diverging files.
`firefox` and `zotero` are tied to one machine each yet carry the application name, and `_meta/notes/system/dotfiles-bootstrap.md` lists them as ordinary packages in its structure block and bootstrap line.
The grouped layout (`positron/{hebstr,edjulien}/`) was measured and rejected: grouping under a shared directory forces moving the stow directory, breaks the repository's single `stow -t ~ <list>` invocation, and pollutes `$HOME` at the first reflex, since `stow -t ~ positron` would plan `MKDIR` for each subdirectory with exit 0.
A machine registry is the same trap one level up: `stow -t ~ cpd` from the root works once, but the moment a shared package and the registry both claim a path, or the habitual line names the wrong one, the failure is silent directories, not an error.

## Rejected

A single `cpd/` package holding every diverging file.
It fragments one coherent file across two packages that share a target: on `cpd`, `bash/.bashrc` and `cpd/.bashrc` both resolve to `~/.bashrc`, so either stow refuses or the shared package must drop the file, which defeats sharing the parts that do not diverge.
A shared package plus an unversioned local file (`~/.bashrc.local`) for the deltas.
It keeps one versioned file but takes the divergence out of git and out of Syncthing, against the repository's stated goal that a fresh machine be rebuilt from the clone alone.

## Settled

Settled on 2026-11-07 from a diff run on `cpd000001`: `.bashrc`, `.profile` and `.bash_logout` all diverge, so all three entered `bash-cpd/` in full; `.blerc` was absent on that machine and stayed out.
On 2026-11-08 ble.sh was configured on `cpd000001`: the LINE EDITOR block and the final `ble-attach` were grafted into `bash-cpd/.bashrc`, and `~/.blerc` was linked to `bash/.blerc` through a selective stow of the `bash` package (the three files already claimed by `bash-cpd` ignored via `--ignore` flags, since GNU Stow 2.3.1 reads no `.stow-ignore` file).
The split was built as one package per divergence with no shared-content trimming of `bash/`: `bash/` keeps the main machine's files untouched, and `bash-cpd/` carries the workstation's files as they stand, so a file edited on one machine reaches the other only through a deliberate copy.

## Grouped layout, as measured (2026-11-06)

Stow imposes no depth limit (a package with 25 nested levels stows cleanly); what is constrained is the first level, the first directory under the stow directory being the package name.
Grouping therefore needs `stow --no-folding -d positron -t ~ hebstr`, and the habitual `stow --no-folding -t ~ positron` then links the settings under `~/hebstr/...` with no error: two junk directories in `$HOME` and no active setting.
A `.stow` marker inside `positron/` does not prevent it (that marker protects a stow directory from another stow directory's operations), and `stow -D positron` answers `hebstr did not exist to be unstowed`.
A `.stowrc` carrying `--dir` and `--target` works only from that working directory, and the repository has no `.stowrc`.

## Positron: profile directory and drift guard

The Positron profile directory is an opaque per-machine identifier: on `ju-TP`, `~/.config/Positron/User/profiles/-eb36ac2/`, for the profile registered as `hebstr-positron` in `globalStorage/storage.json`.
It is not derivable from the profile name (VS Code's `stringHash` of `hebstr-positron` computes to `-8e49436`), so read it on the machine.
A profile deleted and recreated takes a new identifier and the link then lands where Positron never reads, the caveat `dotfiles-bootstrap.md` records for `firefox` and `zotero`.
On `cpd`, Positron runs as a remote server and its live settings are `~/.positron-server/data/Machine/settings.json`, which `positron-cpd` stows alone.
Of the 777 lines stowed for `ju-TP` on 2026-11-06, six keys are machine-specific: `pyrefly.lspPath`, `sqlfluff.executablePath`, `bashIde.shfmt.path`, `positron.r.customBinaries`, `positron.r.interpreters.default` and `workbench.externalBrowser`.
`ju-TP` stays the reference and that list is the whole drift guard: a `diff` of the two files should show nothing outside it, the `cpd` file being a copy with those keys resolved locally.
The root `.gitattributes` carries one `positron-theme` glob per package (`positron` and `positron-cpd`); the filter has no `smudge` half.

## When it is built

Done on 2026-11-07: `_meta/notes/system/dotfiles-bootstrap.md` gained `bash-cpd` in its structure block and its bootstrap line, a one-line stow order for the workstation, and a per-package caveat mirroring the `firefox` one: the package is machine-specific by name, so stowing it elsewhere links where nothing reads it.
