# Syncthing folder setup

On a fresh machine:

1. `syncthing-update` (apt.syncthing.net, channel `stable-v2`; Ubuntu 24.04's own package is 1.27)
2. `systemctl --user start syncthing`, plus `systemctl --user enable syncthing` only on a machine meant to sync at every login (`ju-TP` is not one)
3. Connect devices via <http://127.0.0.1:8384> (exchange Device IDs)
4. Link the ignore files before sharing anything: `cd ~/dotfiles && stow --no-folding syncthing`
5. Add the folders below in the same GUI

A WSL instance differs: its GUI listens on `8385` and it accepts folders as Receive Only (`wsl-init-tuto.md`).

## Devices

  | Name           | Device ID                                                         |
  | -------------- | ----------------------------------------------------------------- |
  | ju-TP          | `C2N42ZX-ZXFDD6E-PGWCLMD-AKKP5B4-JYD6ZDH-FGO67QH-QOZQCXY-EKXDOAR` |
  | ju-TP2-ubuntu  | `MOFXAU5-INQSOQC-XZWJ7FD-SF52ZZX-ESHSLFK-NDNJLFR-WBJE6SR-P3ZW2AM` |
  | ju-TP2-windows | `XGY4J4R-BXKT6OO-ZBILGZ6-J2K5WI6-WAN4EOF-WM5A4NF-WYFTX4R-SOMZZAV` |
  | ju-GO          | `NAF4MBW-UYSO5BB-BRUW5UO-C7OWXRS-UBBVSUP-DTF24RN-7KZ2W3I-PCOCGQQ` |
  | ju-DG          | `56LDHWP-UGLKA3I-VKUSWJU-DFKK7PL-BTTXSRH-A2G5Q42-Y643IIW-RZW2BQV` |

## Existing folders

Types and versioning as configured on `ju-TP`.
Set each folder's rescan interval to 10 s (Syncthing's default is 3600), the user's choice.

| Folder ID | Path | Type | `.stignore` | Versioning |
|---|---|---|---|---|
| `claude` | `~/.claude` | send only | `syncthing/.claude/.stignore` | simple, keep 1 |
| `Documents` | `~/Documents` | send only | `syncthing/Documents/.stignore` | none |
| `Musique` | `~/Musique` | send and receive | `syncthing/Musique/.stignore` | none |
| `images/photos` | `~/Images` | send and receive | none | none |
| `images/screenshots` | `~/Images` | send and receive | none | none |
| `téléchargements` | `~/Téléchargements` | send and receive | `syncthing/Téléchargements/.stignore` | none |
| `notes` | `~/notes` | send and receive | `syncthing/notes/.stignore` | none |
| `dotfiles` | `~/dotfiles` | send only | `.stignore` at the repository root | none |
| `admin` | `~/admin` | send only | `syncthing/admin/.stignore` | none |
| `archive` | `~/archive` | send only | `syncthing/archive/.stignore` | none |

The `.stignore` paths are relative to `~/dotfiles`.

Every folder is shared with `ju-DG` and `ju-GO`.
`Musique`, `téléchargements`, `images/photos` and `images/screenshots` are also shared with `ju-TP2-windows`, the six others with `ju-TP2-ubuntu`.
