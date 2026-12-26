I2Pd Browser for macOS
=====

There is no finished package for macOS, only this source. Nobody tests it there at the moment, so it may not work.

This folder only has what is different on macOS. What all systems share is in [common](../common).

How to use
-----
1. Run `./build` in the folder `build`. It downloads Firefox and the fonts, adds the settings and puts the finished browser into `out/macos`.
2. Start `./i2pdbrowser-portable` there. It needs macOS 12 or newer.

To update, run `./build` again. Your `Downloads` and your `Router` stay.

Where i2pd comes from
-----
If Podman is available, i2pd runs in its official container. Otherwise `./build` downloads i2pd. Set `I2PD_NO_PODMAN=1` to never use Podman.

On a Mac with an Apple chip the downloaded i2pd needs Rosetta: `softwareupdate --install-rosetta`
