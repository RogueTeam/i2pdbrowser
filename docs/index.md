---
layout: default
title: I2P Browser
description: A browser for I2P that makes all its users look alike and forgets everything when you close it.
---

# Browse I2P and look like everybody else

I2P Browser is Firefox and an [i2pd](https://i2pd.website) router in one. Start it and you are on I2P, without setting up anything. Close it, and everything it knew about you is deleted.

I2P hides where you are. But a site can also recognize you by your browser: by your fonts, your screen, your language, your settings. That is why this browser borrows the privacy settings of [Tor Browser](https://www.torproject.org) and [LibreWolf](https://librewolf.net), and gives everybody the same answers.

![The start page, with links to well-known I2P sites](screenshot.png)

## Download

<table class="downloads">
  <tr>
    <th scope="row"><img src="systems/windows.svg" width="64" height="64" alt=""> Windows</th>
    <td>
      <a class="most" href="https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-windows-amd64.zip">AMD64 (Most Computers)</a>
      <a href="https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-windows-arm64.zip">ARM64 (ARM Computers)</a>
      <p>For Windows 10 or newer. Unpack the zip file and start <code>StartI2PBrowser.bat</code> in the new folder.</p>
    </td>
  </tr>
  <tr>
    <th scope="row"><img src="systems/macos.svg" width="64" height="64" alt=""> macOS</th>
    <td>
      <a class="most" href="https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-macos-arm64.dmg">ARM64 (Apple Chip M series)</a>
      <a href="https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-macos-amd64.dmg">AMD64 (Intel Chip)</a>
      <p>For macOS 12 or newer. Open the file and drag <em>I2P Browser</em> to your applications.</p>
    </td>
  </tr>
  <tr>
    <th scope="row"><img src="systems/linux.svg" width="64" height="64" alt=""> Linux</th>
    <td>
      <b>AppImage</b> <a class="most" href="https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-amd64.AppImage">AMD64</a> <a href="https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-arm64.AppImage">ARM64</a><br>
      <b>Flatpak</b> <a href="https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-amd64.flatpak">AMD64</a> <a href="https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-arm64.flatpak">ARM64</a><br>
      <b>tar</b> <a href="https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-amd64.tar.xz">AMD64</a> <a href="https://github.com/i2p-browser/browser/releases/latest/download/i2p-browser-linux-arm64.tar.xz">ARM64</a>
      <p>The AppImage is a single file for every distribution. Allow it to be executed, then start it. Install the Flatpak with <code>flatpak install</code> and the name of the file. The tar has a folder, start <code>start-i2p-browser.desktop</code> in it.</p>
    </td>
  </tr>
</table>

**Which one is mine?** Nearly all computers with Windows or Linux are AMD64, also if the chip is from Intel. ARM64 is for computers with a Snapdragon chip and for small boards like the Raspberry Pi. On a Mac, open *About This Mac* in the menu. If it says *Apple M1* or higher, take ARM64, otherwise AMD64.

**A warning at the first start is normal.** Windows and macOS warn about programs without a paid certificate, and this one has none. On Windows choose *More info*, then *Run anyway*. On a Mac try to open it once, then go to *System Settings*, *Privacy & Security* and choose *Open Anyway*. To check that your file is the right one, compare it with the [checksums](https://github.com/i2p-browser/browser/releases/latest/download/SHA512SUMS).

## Goals

* **Easy to start.** Nobody should have to learn about tunnels and proxies to open an I2P site.
* **Nobody stands out.** All users look the same, so a site cannot tell them apart or notice who comes back.
* **Nothing stays.** Every session starts empty and is deleted at the end. Only the router can stay, if you want that.
* **Nothing gets past I2P.** No request takes another way, not even by mistake.
* **Always current.** The browser uses the original Firefox and i2pd and picks up new versions of both every day.

It is made for I2P and nothing else. For the normal web, use Tor Browser or LibreWolf.

## How it works

1. **A folder for the session.** The start script makes a temporary folder and picks two random ports for i2pd. Everything that i2pd and Firefox write goes into this folder.

2. **Your choice.** The browser asks which router it should use: a fresh one or [one that is kept](#a-router-that-stays). Nothing connects to I2P before that.

3. **Its own i2pd.** The router runs hidden: it is not in the public list of routers, opens no port on your home router and carries no traffic for others. If you already use i2pd, yours is left alone.

4. **A new Firefox profile.** Firefox sends everything to the port of this i2pd. It never looks up a name anywhere else, and the only address it opens directly is the console of i2pd. Sites cannot reach that console, or anything else on your computer.

5. **The first page.** i2pd has to find other routers first, so this takes a minute or two. Later ones are faster. The second tab shows how far i2pd is.

6. **The end.** When you close the browser, i2pd is stopped and the folder is deleted. Only the files that you saved stay. The **New Identity** button, the flame in the toolbar, does the same and then starts again with a fresh router.

If your computer has Podman, i2pd runs in its official container. There it cannot see your files, has no rights and keeps its data in memory. Without Podman it runs as a normal program. You don't have to choose or install anything.

## JavaScript

Every session starts without JavaScript. Many sites in I2P work without it. If one doesn't, click on the shield in the toolbar and choose another level:

| Level | What it means |
| --- | --- |
| Safest | JavaScript, web fonts and SVG images are off. Audio and video only play after a click. |
| Safer | JavaScript runs, but slower and without the parts that are attacked most often. Audio and video only play after a click. |
| Standard | Everything is on. |

The browser restarts for this, because some of these settings only work from the start. Your router keeps running and your tabs are opened again, but you are logged out everywhere. The level counts for all sites and is not stored. When you close the browser or use New Identity, it is Safest again.

These are the levels of Tor Browser, with one difference. There, Safer only allows JavaScript on sites with HTTPS. In I2P hardly any site has that, and it isn't needed, because I2P encrypts everything itself.

## A router that stays

A fresh router knows nobody and is known by nobody. That is the safest choice, and the default. If you use the browser often, you can keep the router instead. It connects faster, because it still knows other routers and how well they work.

It is stored in the folder `Router` next to the browser. For the AppImage and on a Mac this is inside of a folder `i2p-browser`, which is next to the file or the app. The Flatpak has its own place, `~/.var/app/io.github.i2p_browser.browser/data/router`. The folder has the keys of the router and its list of other routers. It has no addresses of sites that you have opened, no cookies and nothing else from Firefox.

Sites can't recognize you by it, because they see a new I2P address in every session. Other routers can recognize it, even if you use it at another place. Start fresh if nobody should notice that. To get rid of the router, use the button in the question at the start, or delete the folder.

## What a site sees

| A site asks for | It gets |
| --- | --- |
| Your address | An I2P address that is new in every session |
| Your browser and system | Normal I2P sites get `MYOB/6.66 (AN/ON)`, which i2pd sends for everybody. Sites with HTTPS see Firefox on Windows, whatever you use. |
| Your fonts | The fonts that come with the browser, never the ones you have. On a Mac, Firefox can't do that, so there it gets the ones that every Mac has. |
| Your window | A rounded size that many others have too |
| Your language | English |
| Your clock, screen or graphics card | Nothing, because it needs JavaScript to ask. If that is on, it gets the time of Iceland, a screen as large as the page, and a graphics card called "Mozilla". |
| Your last visit | Nothing. The cookies are gone. |

To check this, we opened the same page on two Linux setups with a different distribution, theme, language, screen and other fonts, and compared 145 things that a site can measure without JavaScript. In a normal Firefox, 39 of them were the same. In this browser it was 143, and the other two are the height of the window, which depends on the screen.

With JavaScript on, at the level Standard, we compared 148 values that scripts use to recognize people. 138 were the same. Five show the height of the window, and the other five are different at every visit, even on the same computer.

## Where the settings come from

* **Tor Browser** is the model for most of them. Its three security levels are here too, and every session starts with the safest one. The protection against fingerprinting, the window sizes and the fonts are the ones of Tor Browser too.
* **LibreWolf** adds a few things on top. Sites get no reports about what the browser has blocked, none of them starts with special permissions, and nothing plays by itself.
* **I2P** needs some of its own. There are no name lookups and no WebRTC, and what Firefox likes to load in the background is blocked.

[NoScript](https://noscript.net) is included, as in Tor Browser. Everything else is plain Firefox. It is not a patched build, so security updates can be passed on right away.

## What it cannot do

* JavaScript makes attacks easier, and a site can find out more about you with it. Only turn it on when you need it.
* All sites that you open in one session see the same I2P address. Use New Identity between things that nobody should connect.
* A site that measures how text is drawn can find out if you use Windows, macOS or Linux. With JavaScript it can simply ask.
* Your internet provider can see that you use I2P, but not what for.
* A file that you open in another program can give you away, because that program doesn't use I2P.
* On Windows, Firefox also writes a few things outside of its folder. The browser removes them at the end, but Windows itself may remember that a program was started.
* The version for macOS is new. It is tested automatically, but macOS itself may also remember that a program was started, and nobody has looked at that yet.
* Windows can only run one i2pd at a time. If you have your own and no Podman, close it first.
* Nobody has audited this browser. It is a set of careful settings, not a guarantee.

## New versions

A job looks for new versions of i2pd and Firefox every day. It builds the browser with them, starts it and checks that everything still works: the settings, the fonts, the hidden router, and that nothing is left after closing. If so, there is a new release for all systems, with a list of what has changed.

The browser does not update itself. Download the new version, and take the folders `Downloads` and `Router` from the old one, if you have used them. A new AppImage or a new Mac app finds them, if you put it in the same place.

## Build it yourself

* **Linux:** run `linux/build/build`, then open `start-i2p-browser.desktop` in `out/linux`.
* **Windows:** start `windows\StartI2PBrowser.bat`. The first time it prepares everything itself, in `out\windows`.
* **macOS:** run `macos/build/build`, then open *I2P Browser* in `out/macos`.

This downloads Firefox, the fonts, NoScript and, if you need it, i2pd. The file `DOWNLOADS` has the address and the checksum of each part, so a version always consists of exactly the same things. There are no finished programs in the source code. The folders of the systems have more details, and `appimage` and `flatpak` show how to make these packages.

If you want to check what the browser does, start in the folder `common`, which has everything that the systems share. `session.sh` runs a session from the first folder to the last deleted file. On Windows, `start.ps1` does that. `i2pbrowser.cfg` has all the settings, with the reasons. `I2pBrowser.sys.mjs` is all that was added to Firefox: the start page, two questions, three buttons and a filter for requests.

## Donate

The browser is free. If you like it, you can support the work on it:

* <img class="coin" src="coins/monero.svg" width="22" height="22" alt=""> **Monero:** `48RPQ6NBL7p25dA5nTVBpoEV9wja1juQiG5NEPofJN8ucFSvqTqc44fEt3Xh15aKHSKhYn49XmSmtW4ZS17AaR1HBtDFZEw`
* <img class="coin" src="coins/bitcoin.svg" width="22" height="22" alt=""> **Bitcoin:** `bc1q4y5h5pmandahz78r4s44kdka0qk4wwzaxv8ww9`
* <img class="coin" src="coins/ethereum.svg" width="22" height="22" alt=""> **Ethereum:** `0xA96650d94A689e1169aaC002Aa809D4F30b1B9CF`

Payments with Monero are private. Payments with Bitcoin and Ethereum are public, so a donation can be traced back to you.

## Thanks

I2P Browser is a fork of [i2pdbrowser](https://github.com/PurpleI2P/i2pdbrowser) by the PurpleI2P project. It stands on the work of Mozilla, the Tor Project, Mullvad, LibreWolf and NoScript, but has no connection with them. The scripts have a BSD license, Firefox has the MPL, NoScript the GPL and the fonts the Open Font License.
