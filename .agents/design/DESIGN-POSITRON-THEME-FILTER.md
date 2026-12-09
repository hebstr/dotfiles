# DESIGN-POSITRON-THEME-FILTER.md

Design note for silencing the Positron color theme in git, decided 2026-09-22. The user alternates between `Tomorrow Night` and `Material Night Purple`, and each switch rewrites `workbench.colorTheme` in the tracked profile file `positron/.config/Positron/User/profiles/-eb36ac2/settings.json`.

## A clean filter pins the theme to Tomorrow Night in what git stores

Decision: a `[filter "positron-theme"]` in `git/.gitconfig` whose `clean` command pins `workbench.colorTheme`, attached to the profile glob by the root `.gitattributes`.

Git compares the cleaned content with the index, so a theme switch yields no hunk in `git diff` and nothing to commit, while every other edit of the file stays visible and commits as usual. No `smudge` is defined: the working copy keeps whatever theme Positron wrote.

`git status` still reports `M` after a switch to a theme whose name has a different length. The index records the working-tree size at staging time, and git treats a size mismatch as modified without running the filter. Measured 2026-09-22 after the switch to Purple: index size 20049, working tree 20047, `git diff` empty, `git status` showing `M`. Staging the file again records the new size and clears it, since the staged blob is identical to HEAD. Editors that diff raw bytes (the Positron SCM panel) show the theme hunk for as long as the `M` stands.

Accepted as is on 2026-09-22: after a switch, the "+" on the file in the Positron SCM panel restages it and the entry disappears. Automating that restage (a watcher running `git add` when `git diff` is empty) was ruled out as a resident process writing to the index to erase a two-byte size mismatch.

Precedent: `[filter "html-id"]` in `git/.gitconfig`, a global stowed filter attached per repository through `.gitattributes` (`_meta/notes/dev/git-html-id-filter.md`).

## The limits accepted with it

- A git operation that writes the file back to disk (`git restore`, a pull touching the file, the `rebase.autoStash` set in `git/.gitconfig`) resets the working copy to `Tomorrow Night`, since git holds it as clean.
- Changing the default theme on purpose means editing the filter, not the settings file.
- It holds only where `git/.gitconfig` is stowed. Git ignores an undefined filter without a word, so a clone lacking it brings the noise back without breaking anything.
- `ju-TP2` receives the file through Syncthing, not git, and is unaffected either way.

## Ways ruled out

- **A `textconv` diff driver** (the `[diff "out-textconv"]` shape): it hides the hunk from `git diff`, but `git status` still reports `M` and `git add .` still commits the switch.
- **`git update-index --skip-worktree`**: it silences the whole file, including the settings the user does want tracked (the `[lua]` and `[sql]` blocks landed there).
- **Moving the theme into an untracked settings layer**: Positron user settings have no include mechanism, `Machine/settings.json` applies only to remote sessions, and `workbench.preferredDarkColorTheme` / `preferredLightColorTheme` alternate a light and a dark theme, where both themes here are dark.

## Both clean filters move into scripts beside `out-textconv.py`

Decided and implemented 2026-09-22, for readability: gitconfig escaping (`\"`, `\\`) made both inline `clean` values unreadable, and `_meta/notes/dev/git-html-id-filter.md` already warns that hand-editing the `html-id` value is where it breaks.

`clean-positron-theme` is `#!/bin/sh`, which is its whole gate: `shellcheck` matches it through the shebang (verified 2026-10-14), and it has no bats file where `clean-html-id` does.

Ruled out: shell wrappers around `perl -e` and `sed` keep `clean-html-id`'s Perl program as a quoted string inside another file, so the quoting survives and `shellcheck` sees only the wrapper; splitting the values over lines with gitconfig `\` continuations keeps every escape and adds more.

## The filter declares no `required`

Settled 2026-09-22. `required = true` would sit in `git/.gitconfig` beside the filter, so a machine without that file lacks both and stays silent anyway: it cannot catch the one failure worth catching. It would only catch a failing `sed`, and a `required` filter without a `smudge` is believed to fail on checkout (not verified). Same shape as `html-id`, which declares none either.
