# PLAN-SSH-JU-GO: reach the Windows 11 PC ju-GO over SSH from ju-TP

Opened 2026-12-20, not started: the user sets the connection up later, as a chantier of its own.
This file is tracked in a public repository: it never holds an address, a Windows account name, a list of exposed services or a key fingerprint.

## Objective

`ssh ju-GO '<command>'` runs non-interactively from `ju-TP`, so that Claude can work on `ju-GO` the way `adb` allowed on `ju-DG`.

## Success criteria

- `ssh ju-GO hostname` answers `ju-GO` from `ju-TP` without a prompt (`BatchMode yes`).
- The same connection forced to password authentication is refused.
- On `ju-GO`, the inbound rule `OpenSSH-Server-In-TCP` applies to the `Private` profile only.
- The first two still hold after `ju-GO` restarts with no session opened on it.

## Out of scope

- What will be done on `ju-GO` once it is reachable: the user has not said yet.
- WSL on `ju-GO`, and the direction `ju-GO` to `ju-TP`.

## Starting point, measured from ju-TP on 2026-12-20

- USB is ruled out: an ordinary cable between two PCs joins two hosts, and nothing enumerated with the cable that had just served `ju-DG`.
  Only a Thunderbolt or USB4 link would carry a network; `ju-TP` has Thunderbolt 4, `ju-GO` is unchecked.
- Both machines were on the same hotspot, `ju-GO.local` resolved through mDNS and TCP reached the machine, so the route chosen for `ju-TP2` (`DESIGN-SSH.md`) applies here.
- Port 22 did not answer. Whether OpenSSH Server is absent or filtered is to be read on `ju-GO`.
- `ju-GO` does not answer ping: test the port, never ICMP.

## To settle first

- Administrator or standard Windows account for the connection.
  It decides where the public key goes (step 3) and what the session may change.

## Steps

Steps 1 to 4 are the user's, in an elevated PowerShell on `ju-GO`.
Commands and paths come from Microsoft's documentation, read on 2026-12-20 in the GitHub repository `MicrosoftDocs/windowsserverdocs`, folder `WindowsServerDocs/administration/OpenSSH`; none has been run on `ju-GO`.

1. Install and start the server.

   ~~~powershell
   Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
   Start-Service sshd
   Set-Service -Name sshd -StartupType 'Automatic'
   ~~~

2. Restrict the firewall rule `OpenSSH-Server-In-TCP`.
   The command Microsoft gives to create it names no profile, so its scope is read before it is trusted.
   The hotspot must be classed `Private` on `ju-GO` (`Get-NetConnectionProfile`), or the restriction cuts the access.

   ~~~powershell
   Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' | Select-Object Enabled, Profile
   Set-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -Profile Private
   ~~~

3. Authorize the public key `~/.ssh/id_ed25519_lan.pub` of `ju-TP`, the key dedicated to the local network.
   - Standard account: `%USERPROFILE%\.ssh\authorized_keys`.
   - Administrator account: `%ProgramData%\ssh\administrators_authorized_keys`, the per-user file being ignored.
     Only the Administrators group and SYSTEM may have access to it.
     Group names are localized, so name the group by its SID: `icacls.exe "$env:ProgramData\ssh\administrators_authorized_keys" /inheritance:r /grant "*S-1-5-32-544:F" /grant "SYSTEM:F"`.
4. Once the key works, and not before, set `PasswordAuthentication no` in `%ProgramData%\ssh\sshd_config`, then `Restart-Service sshd`.
5. On `ju-TP`, add a `Host ju-GO` block to `ssh/.ssh/config`, on the model of `Host ju-TP2` without its `Port`.
   The `User` line publishes the Windows account name: the user rules on it before the commit.
   Compare the host key fingerprint with the one read on `ju-GO` at the first connection, since `accept-new` takes it unseen.
6. Check the success criteria, then record the installation in `_meta/notes/network/`, beside `ssh-lan-server.md`, and correct the `ju-GO` line of the memory `user_profile.md`, which says it has no SSH access.

## Known traps

- The default shell is `cmd.exe` until `DefaultShell` is set under `HKLM:\SOFTWARE\OpenSSH`.
- A Windows path in a remote command is parsed by two shells: prefer forward slashes, or a `.ps1` file copied over (measured on `ju-TP2`, `DESIGN-SSH.md`).
- The link depends on the hotspot passing mDNS and direct traffic between its clients.
