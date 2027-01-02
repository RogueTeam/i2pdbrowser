<p align="center">
  <img src="docs/logo.svg" width="72" alt="">
  <img src="docs/logo.svg" width="72" alt="">
  <img src="docs/logo.svg" width="72" alt="">
  <img src="docs/logo.svg" width="72" alt="">
  <img src="docs/logo.svg" width="72" alt="">
  <img src="docs/logo.svg" width="72" alt="">
  <img src="docs/logo.svg" width="72" alt="">
  <img src="docs/logo.svg" width="72" alt="">
  <br>
  <b>One of these is you.</b>
</p>

# I2P Browser

[![Version](docs/version.svg)](../../releases/latest)

Browse I2P, look like everybody else and leave nothing behind.

I2P Browser is Firefox and an [i2pd](https://i2pd.website) router in one. Start it and you are on I2P, without setting up anything. Close it, and everything it knew about you is deleted.

This is an independent project. It is not associated with i2pd, or with the I2P project and its Java router.

I2P hides where you are. But a site can also recognize you by your browser: by your fonts, your screen, your language, your settings. That is why this browser borrows its privacy settings from [Tor Browser](https://www.torproject.org) and [LibreWolf](https://librewolf.net), and gives everybody the same answers.

![The start page, with links to well-known I2P sites](docs/screenshot.png)

## What it does

* **Everybody wears the same mask.** Most settings are the ones of Tor Browser, with some of LibreWolf on top. Not even your fonts give you away.
* **No JavaScript, unless you ask for it.** The shield in the toolbar has the three security levels of Tor Browser. Every session starts with the safest one.
* **Every start is the first one.** You get an empty profile and a new I2P identity. The *New Identity* button does the same at any time.
* **Keep your router, if you want.** At the start you can choose one that stays in the folder of the browser and connects faster. Everything else is still deleted.
* **The router keeps quiet.** It runs hidden, on random ports, and carries no traffic for others. If you already use i2pd, yours is left alone.
* **Podman, if you have it.** Then i2pd runs in its official container and cannot see your files. Otherwise it runs as a normal program.
* **It stays current.** New versions of Firefox and i2pd are tested and released automatically.

The [documentation](docs/documentation.md) explains how all of this works, what a site sees of you, and what the browser cannot do.

## Download

| | AMD64 (Most Computers) | ARM64 (ARM Computers) |
| --- | --- | --- |
| <img src="docs/systems/windows.svg" width="20" align="absmiddle" alt=""> **Windows** 10 or newer | [zip](https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-windows-amd64.zip) | [zip](https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-windows-arm64.zip) |
| <img src="docs/systems/macos.svg" width="20" align="absmiddle" alt=""> **macOS** 12 or newer | [dmg (Intel Chip)](https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-macos-amd64.dmg) | [dmg (Apple Chip M series)](https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-macos-arm64.dmg) |
| <img src="docs/systems/linux.svg" width="20" align="absmiddle" alt=""> **Linux** | [AppImage](https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-amd64.AppImage), [Flatpak](https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-amd64.flatpak), [tar](https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-amd64.tar.xz) | [AppImage](https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-arm64.AppImage), [Flatpak](https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-arm64.flatpak), [tar](https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-arm64.tar.xz) |

* **Windows:** unpack the zip file and start `StartI2PBrowser.bat`.
* **macOS:** open the file and drag *I2P Browser* to your applications.
* **Linux:** start the AppImage, install the Flatpak with `flatpak install`, or unpack the tar and open `start-i2p-browser.desktop`.

Windows and macOS warn about it at the first start, because it has no paid certificate. The [documentation](docs/documentation.md#the-first-start) says what to do then.

The first page takes a minute or two, because i2pd has to find its way into the network.

The browser does not update itself, get the new package for that. What you have saved is in the folders `Downloads` and `Router` of the old one.

To build it yourself, see the folders [linux](linux), [windows](windows), [macos](macos), [appimage](appimage) and [flatpak](flatpak).

## Donate

If you like the browser, you can support the work on it. Payments with Monero are private. Payments with Bitcoin and Ethereum are public.

<img src="docs/coins/monero.svg" width="20" align="absmiddle" alt=""> **Monero**

```
48RPQ6NBL7p25dA5nTVBpoEV9wja1juQiG5NEPofJN8ucFSvqTqc44fEt3Xh15aKHSKhYn49XmSmtW4ZS17AaR1HBtDFZEw
```

<img src="docs/coins/bitcoin.svg" width="20" align="absmiddle" alt=""> **Bitcoin**

```
bc1q4y5h5pmandahz78r4s44kdka0qk4wwzaxv8ww9
```

<img src="docs/coins/ethereum.svg" width="20" align="absmiddle" alt=""> **Ethereum**

```
0xA96650d94A689e1169aaC002Aa809D4F30b1B9CF
```

---

Started as a fork of [PurpleI2P/i2pdbrowser](https://github.com/PurpleI2P/i2pdbrowser). Not connected with Mozilla, the Tor Project or LibreWolf either.
