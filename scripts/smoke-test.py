#!/usr/bin/env python3

# Copyright (c) 2026, The PurpleI2P Project
# This file is part of Purple i2pd project and licensed under BSD3
# See full license text in LICENSE file at top of project tree

"""Starts a finished browser without a window and checks that it works as it should.

    smoke-test.py COMMAND [ARGUMENT...]

COMMAND is what the user starts, for example linux/browser/start-i2pd-browser. If there is
Podman, i2pd must run in its container, unless I2PD_NO_PODMAN is set.
"""

import glob
import json
import os
import pathlib
import shutil
import socket
import subprocess
import sys
import tempfile
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent

CHECK = """
const done = arguments[0];
const console = `http://127.0.0.1:${Services.env.get("I2PDBROWSER_CONSOLE_PORT")}/`;
const { AddonManager } = ChromeUtils.importESModule(
  "resource://gre/modules/AddonManager.sys.mjs"
);
let userAgent;
Services.obs.addObserver(subject => {
  userAgent = subject.QueryInterface(Ci.nsIHttpChannel).getRequestHeader("User-Agent");
}, "http-on-examine-response");

(async () => {
  const page = await (await fetch(console, { cache: "no-store" })).text();
  const status = name => page.match(`<b>${name}:</b>\\s*([^<]*)`)?.[1].trim();

  // On Linux the list also has these names, which stand for one of the fonts
  const generic = ["serif", "sans-serif", "monospace", "math"];
  const ownFonts = Services.prefs.getStringPref("font.system.whitelist").split(", ");
  const fonts = Cc["@mozilla.org/gfx/fontenumerator;1"]
    .getService(Ci.nsIFontEnumerator)
    .EnumerateAllFonts();

  // i2pd answers with an error page, because it only connects to I2P
  const tab = gBrowser.addTrustedTab("http://example.com/");
  while (tab.hasAttribute("busy") || tab.linkedBrowser.currentURI.spec == "about:blank") {
    await new Promise(resolve => setTimeout(resolve, 100));
  }

  const startPage = await (await fetch("resource://i2pdbrowser/home.html")).text();

  return {
    version: startPage.match(/>(\d+\.\d+\.\d+)</)?.[1],
    firefox: Services.appinfo.version,
    i2pd: status("Version"),
    container: status("Data path") == "/home/i2pd/data",
    hidden: /^(Firewalled|Unknown)/.test(status("Network status")), // unknown if offline
    pages: gBrowser.tabs.slice(0, 2).map(tab => tab.linkedBrowser.currentURI.spec),
    clearnet: tab.linkedBrowser.contentTitle,
    direct: Services.prefs.getStringPref("network.proxy.no_proxies_on"),
    userAgent,
    otherFonts: fonts.filter(font => !ownFonts.concat(generic).includes(font)),
    missingFonts: ownFonts.filter(font => !fonts.includes(font)),
    javascript: Services.prefs.getBoolPref("javascript.enabled"),
    noscript: (await AddonManager.getAddonByID("{73a6fe31-595d-460b-a920-fcc0f8843232}"))?.isActive,
    buttons: ["i2pd-new-identity", "i2pd-console"].every(id =>
      document.querySelector(`#nav-bar #${id}`)
    ),
    console,
  };
})().then(done, error => done({ error: String(error) }));
"""


class Browser:
    """Remote control of Firefox: https://firefox-source-docs.mozilla.org/testing/marionette/"""

    def __init__(self):
        self.connection = socket.create_connection(("127.0.0.1", 2828), timeout=60)
        self.receive()
        self.send("WebDriver:NewSession", {})
        self.send("Marionette:SetContext", {"value": "chrome"})

    def receive(self):
        length = b""
        while not length.endswith(b":"):
            byte = self.connection.recv(1)
            if not byte:
                raise ConnectionError("The browser has closed the connection")
            length += byte
        data = b""
        while len(data) < int(length[:-1]):
            data += self.connection.recv(65536)
        return json.loads(data)

    def send(self, command, parameters):
        message = json.dumps([0, 1, command, parameters])
        self.connection.sendall(f"{len(message)}:{message}".encode())
        _, _, error, result = self.receive()
        if error:
            raise RuntimeError(error)
        return result

    def run(self, script):
        parameters = {"script": script, "args": [], "sandbox": "system"}
        return self.send("WebDriver:ExecuteAsyncScript", parameters)["value"]


def wait_for(what, minutes, attempt):
    """Repeats attempt until it returns something"""
    end = time.monotonic() + minutes * 60
    while True:
        try:
            result = attempt()
            if result:
                return result
        except OSError:
            pass
        if time.monotonic() > end:
            sys.exit(f"FAILED {what}: nothing after {minutes} minutes")
        time.sleep(1)


def leftovers():
    """Where sessions keep their data: on Windows next to the program, else in /tmp"""
    folders = f"{tempfile.gettempdir()}/i2pdbrowser.*", f"{os.path.dirname(sys.argv[1])}/session"
    return [found for folder in folders for found in glob.glob(folder)]


def main():
    before = leftovers()
    command = [os.path.normpath(sys.argv[1]), *sys.argv[2:]]
    command += ["-marionette", "-remote-allow-system-access"]
    process = subprocess.Popen(command, env={**os.environ, "MOZ_HEADLESS": "1"})
    browser = wait_for("browser", 5, Browser)

    # i2pd opens its console after it has looked for other routers, found or not
    result = {}
    def is_ready():
        result.update(browser.run(CHECK))
        return "firefox" in result
    wait_for("i2pd console", 8, is_ready)

    version = lambda name: (ROOT / name).read_text().strip()
    firefox = version("FIREFOX_VERSION").removesuffix("esr")
    major = firefox.split(".")[0]
    expected = {
        "version": json.loads((ROOT / "package.json").read_text())["version"],
        "firefox": firefox,
        "i2pd": version("I2PD_VERSION"),
        "container": bool(shutil.which("podman")) and not os.environ.get("I2PD_NO_PODMAN"),
        "hidden": True,
        "pages": ["resource://i2pdbrowser/home.html", result["console"]],
        "clearnet": "I2Pd HTTP proxy",
        "direct": result["console"].removeprefix("http://").rstrip("/"),
        "userAgent": f"Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:{major}.0) Gecko/20100101 Firefox/{major}.0",
        "otherFonts": [],
        "missingFonts": [],
        "javascript": False,
        "noscript": True,
        "buttons": True,
    }
    failed = False
    for name, value in expected.items():
        correct = result.get(name) == value
        failed |= not correct
        print("ok    " if correct else "FAILED", name, result.get(name), flush=True)

    browser.run("arguments[0](); Services.startup.quit(Ci.nsIAppStartup.eForceQuit);")
    wait_for("end of the browser", 2, lambda: process.poll() is not None)
    wait_for("deletion of all data", 1, lambda: leftovers() == before)
    print("ok     nothing left behind")
    sys.exit(failed)


if __name__ == "__main__":
    main()
