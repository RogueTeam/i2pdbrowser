I2Pd Browser for macOS
=====

How to use
-----
1. Run `./build` in the folder `build`. It downloads Firefox and the fonts, and adds the settings.
2. Start `./i2pdbrowser-portable`.

To update, run `./build` again.

Where i2pd comes from
-----
If Podman is available, i2pd runs in its official container. Otherwise `./build` downloads i2pd. Set `I2PD_NO_PODMAN=1` to never use Podman.

On a Mac with an Apple chip the downloaded i2pd needs Rosetta: `softwareupdate --install-rosetta`
