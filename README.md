<p align="center">
  <img src="docs/mask.png" width="72" alt="">
  <img src="docs/mask.png" width="72" alt="">
  <img src="docs/mask.png" width="72" alt="">
  <img src="docs/mask.png" width="72" alt="">
  <img src="docs/mask.png" width="72" alt="">
  <img src="docs/mask.png" width="72" alt="">
  <img src="docs/mask.png" width="72" alt="">
  <img src="docs/mask.png" width="72" alt="">
  <br>
  <b>One of these is you.</b>
</p>

# I2Pd Browser

[![Version](docs/version.svg)](../../releases/latest)

Browse I2P, look like everybody else and leave nothing behind.

I2Pd Browser is Firefox and an [i2pd](https://i2pd.website) router in one folder. Start it and you are on I2P, without installing or setting up anything. Close it, and everything it knew about you is deleted.

I2P hides where you are. But a site can also recognize you by your browser: by your fonts, your screen, your language, your settings. That is why this browser borrows its privacy settings from [Tor Browser](https://www.torproject.org) and [LibreWolf](https://librewolf.net), and gives everybody the same answers.

![The start page, with links to well-known I2P sites](docs/screenshot.png)

## What it does

* **Everybody wears the same mask.** Most settings are the ones of Tor Browser, with some of LibreWolf on top. Even the fonts are the same for everybody.
* **No JavaScript, unless you ask for it.** The shield in the toolbar has the three security levels of Tor Browser. Every session starts with the safest one.
* **Every start is the first one.** You get an empty profile and a new I2P identity. The *New Identity* button does the same at any time.
* **Keep your router, if you want.** At the start you can choose one that stays in the folder of the browser and connects faster. Everything else is still deleted.
* **The router keeps quiet.** It runs hidden, on random ports, and carries no traffic for others. If you already use i2pd, yours is left alone.
* **Podman, if you have it.** Then i2pd runs in its official container and cannot see your files. Otherwise it runs as a normal program.
* **It stays current.** New versions of Firefox and i2pd are tested and released automatically.

The [documentation](docs/index.md) explains how all of this works, what a site sees of you, and what the browser cannot do.

## Download

Get the package for your system from the [releases](../../releases), unpack it and start:

* **Linux:** `start-i2pd-browser.desktop`
* **macOS 12 or newer:** `i2pdbrowser-portable`. Unpack it with `tar xf` in the Terminal. After a double click on the package macOS blocks the browser, because Apple has not checked it.
* **Windows 10 or newer:** `StartI2PdBrowser.bat`
* **Flatpak:** install the file with `flatpak install` and start *I2Pd Browser* from the menu.

The first page takes a minute or two, because i2pd has to find its way into the network.

The browser does not update itself, get the new package for that. What you have saved is in the folders `Downloads` and `Router` of the old one.

To build it yourself, see the folders [linux](linux), [macos](macos), [windows](windows) and [flatpak](flatpak).

## Donate

If you like the browser, you can support the work on it.

Bitcoin:

```
bc1q4y5h5pmandahz78r4s44kdka0qk4wwzaxv8ww9
```

Ethereum:

```
0xA96650d94A689e1169aaC002Aa809D4F30b1B9CF
```

---

A fork of [PurpleI2P/i2pdbrowser](https://github.com/PurpleI2P/i2pdbrowser). Not connected with Mozilla, the Tor Project or LibreWolf.
