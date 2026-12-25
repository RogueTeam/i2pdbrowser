# I2Pd Browser

A fork of [PurpleI2P/i2pdbrowser](https://github.com/PurpleI2P/i2pdbrowser): Firefox ESR together with its own [i2pd](https://i2pd.website/) router. Start it and browse I2P, there is nothing to set up.

## What this fork does

* **Hide in the crowd.** It uses the settings of Tor Browser at its safest level. JavaScript is always off.
* **Leave nothing behind.** Every start has a new I2P identity. When you close the browser, everything except your downloads is deleted. The *New Identity* button does the same and starts again.
* **Keep to yourself.** i2pd runs hidden, on random ports, and carries no traffic for others. An i2pd that is already running on your computer is never touched.
* **Use Podman if it is there.** Then i2pd runs in its official container. Otherwise it runs as a normal program.
* **Stay up to date.** New versions of i2pd and Firefox are tested and released automatically.

The browser opens with well-known I2P sites and the console of i2pd.

## Download

Get the package for your system from the [releases](../../releases), unpack it and start:

* **Linux:** `start-i2pd-browser.desktop`
* **macOS 12 or newer:** `i2pdbrowser-portable`. Unpack it with `tar xf` in the Terminal. After a double click on the package macOS blocks the browser, because Apple has not checked it.
* **Windows 10 or newer:** `StartI2PdBrowser.bat`
* **Flatpak:** install the file with `flatpak install` and start *I2Pd Browser* from the menu.

i2pd starts from scratch every time, so the first page takes a minute or two.

The browser does not update itself, get the new package for that. Files that you have saved are in the folder `Downloads` of the old one.

To build it yourself, see the folders [linux](linux), [macos](macos), [windows](windows) and [flatpak](flatpak).
