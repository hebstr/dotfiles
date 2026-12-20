# PLAN-PHONE: clean the Android phone ju-DG over adb

Opened 2026-12-20, closed the same day but for one action on the phone, left to the user ("Residual").
This file is tracked in a public repository: it never holds the phone's package list, serial number, file names or account names.
The journal of every change, with its undo command where one exists, is `~/.local/share/ju-DG/journal.tsv` on `ju-TP`, outside the repository and outside every Syncthing folder.

## Residual

The user turns USB debugging off in the phone's developer options.
It was still on at closure, its authorizations already revoked: `adb devices` read `unauthorized` with the cable in.
Settled when `adb devices` lists nothing with the phone plugged in.

## Outcome

About 11 GB freed, the sum of three `df` readings of 2026-12-20: 9.4 GB by `pm trim-caches`, which the applications partly refill, 0.9 by emptying `.stversions`, 0.9 by uninstalling three applications.
The phone was rebooted after the disabling and restricting: those settings held, and the user did the functional checks.

## Decisions

- USB, not wireless: `ju-TP` usually reaches the network through the hotspot of `ju-DG` itself, while wireless debugging expects both devices on the same wifi.
  Whether Android offers it while acting as the hotspot is untested.
- The Ubuntu archive's adb, 34.0.4 (`_meta/notes/apps/adb-setup.md`).
- `pm disable-user --user 0 <package>` before `pm uninstall --user 0 <package>` for a preinstalled application: disabling keeps its data.
  Uninstalling for user 0 leaves the APK on the read-only system partition, so it frees almost nothing.
  `pm install-existing --user 0 <package>` restores it, tested on one package.
- No `pm clear` as a cache cleaner: it deletes all the data of the application.
- An application opened rarely stays if it costs nothing in the background (user).
  Measured over 15.6 h on battery, the little-used ones totalled about 0.1 % of the drain, so the few that stayed resident were restricted with `appops` `RUN_ANY_IN_BACKGROUND` rather than removed.

## Syncthing on the phone

- The synced folders were out of scope (user), except their `.stversions`, emptied on the user's explicit ruling.
  They are the phone's Syncthing trash can: files deleted or replaced on the other machines land there whole, so they can hold a last copy.
- The pictures held twice on the phone come from the shared `~/Images` path, tracked in `PLAN-DEFERRED.md` (row on `images/photos` and `images/screenshots`).

## Out of scope

Root, bootloader unlocking, a custom ROM, a factory reset.

## Reading the phone's own records

- The native crash reports dated at each boot are old ones: Android imports its stored tombstones into the dropbox again at every start, so the same set returns in the same order.
- `dumpsys diskstats` keeps a stale cache total after a trim: read the gain from `df`.
