I2Pd Browser for Linux
=====

How to use
-----
1. Run `./build` in the folder `build`. It downloads Firefox and the fonts, and adds the settings.
2. Start `./start-i2pd-browser.desktop`.

To update, run `./build` again.

Where i2pd comes from
-----
* If Podman is available, i2pd runs in its official container.
* Otherwise the browser uses the i2pd that is installed.
* If there is none, `./build` gets the official package on Debian, Ubuntu and their relatives. It is only unpacked into `i2pd/files`, not installed.
* On any other distribution install i2pd with your package manager, or build one with `../scripts/build-i2pd`.

Set `I2PD_NO_PODMAN=1` to never use Podman.
