I2Pd Browser for Linux
=====

This folder only has what is different on Linux. What all systems share is in [common](../common).

How to use
-----
1. Run `./build` in the folder `build`. It downloads Firefox and the fonts, adds the settings and puts the finished browser into `out/linux`.
2. Start `./start-i2pd-browser.desktop` there.

To update, run `./build` again. Your `Downloads` and your `Router` stay.

Where i2pd comes from
-----
* If Podman is available, i2pd runs in its official container.
* Otherwise the browser uses the i2pd that is installed.
* If there is none, `./build` gets the official package on Debian, Ubuntu and their relatives. It is only unpacked, not installed.
* On any other distribution install i2pd with your package manager, or run `scripts/build-i2pd` before `./build`.

Set `I2PD_NO_PODMAN=1` to never use Podman.
