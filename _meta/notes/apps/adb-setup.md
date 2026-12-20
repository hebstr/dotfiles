# adb on ju-TP

*2026-12-20T14:19:54Z by Showboat 0.6.1*
<!-- showboat-id: daf9373c-1249-403c-b491-36d55863764d -->

Installed on 2026-12-20 to inventory and clean the phone `ju-DG` over USB (`.agents/plan/PLAN-PHONE.md`).
`android-sdk-platform-tools-common` carries the udev rules (`51-android.rules`) that give a non-root user access to the device.
The archive version (34.0.4) is enough over USB; Google's platform-tools are newer but nothing here needs them. Kept current by the `apt` module of `sys-update`.

~~~text
sudo -A apt-get install -y adb android-sdk-platform-tools-common
~~~

Observed: 7 packages newly installed, none upgraded or removed, exit 0.
Undo: `sudo apt-get purge adb android-sdk-platform-tools-common`, then `sudo apt-get autoremove`.

The binary resolves and answers:

```bash
command -v adb && adb --version | sed -n 2p
```

```output
/usr/bin/adb
Version 34.0.4-debian
```
