---
paths:
  - "**/prek.toml"
---

# prek configuration

prek's documentation index for agents is `https://prek.j178.dev/llms.txt`: read it before using a key or a subcommand from memory.

## The `commit-msg` stage of the scaffold

In `~/dotfiles/_meta/profiles/prek.toml`, `default_install_hook_types` and `default_stages` serve the `conventional-pre-commit` block: a project keeps the three or prunes the three together.

- `prek install` lays down only the shims listed in `default_install_hook_types`, whose default is `["pre-commit"]`: a `commit-msg` hook declared without `commit-msg` in that list never fires, and nothing reports it.
- `default_stages` is the fallback for a hook that declares no stages, in the config or in its upstream manifest, and without the key that fallback is every stage. A hook of that kind whose `files` and `types` filters do not exclude `.git/COMMIT_EDITMSG` then runs a second time at `commit-msg`: `check-merge-conflict` against `.git/COMMIT_EDITMSG`, which its `types: [text]` does not filter out, and `gitleaks` as a redundant rescan of the staged diff, since it takes no filenames.

## `conventional-pre-commit`

It checks the header, and the blank line before a body when there is one. It prompts for nothing and checks no length.
Merge and `fixup!` commits pass unless `--strict`.
In `args`, an option and its value are two items (`["--scopes", "api"]`): up to `v4.5.0`, `"--scopes api"` in one item is read as a commit type, so no scope rule applies and only `feat` and `fix` stay accepted (upstream issue 129).

## Hooks that need a project config

Before seeding `pyrefly-check` or the SQLFluff pair into a project, read `rules/python.md` or `rules/sql.md`: each needs a config the project declares.
