I2P Browser for Windows
=====

This folder only has what is different on Windows. What all systems share is in [common](../common).

How to use
-----
Start `StartI2PBrowser.bat`. The first time it downloads Firefox and the fonts, adds the settings and puts the finished browser into `out\windows`.

To update, run `build.cmd` in the folder `build`. Your `Downloads` and your `Router` stay.

This only uses programs that are part of Windows, `curl` and `tar`. The `tar` of Windows 10 may be too old for the fonts, then build it on Windows 11.

Where i2pd comes from
-----
If Podman is available, i2pd runs in its official container. Otherwise `build.cmd` downloads i2pd. Set `I2PD_NO_PODMAN=1` to never use Podman.

There is no i2pd for ARM64 to download yet. On such a computer the one for AMD64 works too, or build your own before with `scripts/build-i2pd`.

Windows can only run one i2pd at a time. If you have your own, close it before you start the browser without Podman.
