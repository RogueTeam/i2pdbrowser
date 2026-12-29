I2P Browser for macOS
=====

This folder only has what is different on macOS. What all systems share is in [common](../common).

How to use
-----
1. Run `./build` in the folder `build`. It downloads Firefox, adds the settings and puts the finished `I2P Browser.app` into `out/macos`. It needs macOS 12 or newer.
2. Open the app there, or move it to your applications.

To update, run `./build` again. Your `Downloads` and your `Router` are next to the app, in the folder `i2p-browser`.

Where i2pd comes from
-----
If Podman is available, i2pd runs in its official container. Otherwise `./build` downloads i2pd. Set `I2PD_NO_PODMAN=1` to never use Podman.

The download is for Intel. On a Mac with an Apple chip it needs Rosetta: `softwareupdate --install-rosetta`. Or run `scripts/build-i2pd` before `./build`, then it has an i2pd for this chip.

The app
-----
It consists of a script, i2pd and the original Firefox. The script waits until Firefox is closed and then deletes the session. The files of Firefox have changed, so the build signs the app again, without a name. That's why macOS asks before it opens an app that was downloaded.
