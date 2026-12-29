#!/usr/bin/env python3

# Copyright (c) 2026, I2P Browser and RogueTeam
# This file is part of I2P Browser and licensed under BSD3
# See full license text in LICENSE file at top of project tree

"""Starts a finished browser without a window and checks that it works as it should.

    smoke-test.py COMMAND [ARGUMENT...]

COMMAND is what the user starts, for example out/linux/browser/start-i2p-browser. If there
is Podman, i2pd must run in its container, unless I2PD_NO_PODMAN is set.

The browser is started three times: with a router that is kept, with the same router again,
and to delete it. In between comes a new identity, which must have another router. The second
time it is ended by closing the window, because that has to be enough on every system.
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

DIALOG = """
const done = arguments[0];
const dialog = window.gDialogBox?.dialog?.frameContentWindow?.document;
if (dialog?.readyState != "complete") {
  return done(null);
}
"""

# If i2pd did not start, the browser asks again and shows why
ROUTER = r"""
const done = arguments[0];
const dialog = window.gDialogBox?.dialog?.frameContentWindow?.document;
const problem = dialog?.getElementById("problem")?.textContent;
if (problem) {
  return done({ problem });
}
const console = `http://127.0.0.1:${Services.env.get("I2PBROWSER_CONSOLE_PORT")}/`;
fetch(console, { cache: "no-store" })
  .then(answer => answer.text())
  .then(page => page.match(/<b>Router Ident:<\/b>\s*([^<]+)/)[1])
  .then(done, () => done(null));
"""

SCRIPT = """
const done = arguments[0];
const page = "data:text/html,<title>off</title><script>document.title = 'on'</script>";
const tab = gBrowser.addTrustedTab(page);
setTimeout(() => done(tab.linkedBrowser.contentTitle == "on"), 3000);
"""

CHECK = r"""
const done = arguments[0];
const console = `http://127.0.0.1:${Services.env.get("I2PBROWSER_CONSOLE_PORT")}/`;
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
  // Firefox does not care about upper and lower case in it
  const allowed = new Set(ownFonts.concat(generic).map(font => font.toLowerCase()));
  const fonts = Cc["@mozilla.org/gfx/fontenumerator;1"]
    .getService(Ci.nsIFontEnumerator)
    .EnumerateAllFonts();

  // i2pd answers with an error page, because it only connects to I2P
  const tab = gBrowser.addTrustedTab("http://example.com/");
  while (tab.hasAttribute("busy") || tab.linkedBrowser.currentURI.spec == "about:blank") {
    await new Promise(resolve => setTimeout(resolve, 100));
  }

  const startPage = await (await fetch("resource://i2pbrowser/home.html")).text();

  // Firefox for Mac cannot use fonts that come with it. Its list also has names that not
  // every Mac knows, so only look for the most important ones there.
  const isMac = Services.appinfo.OS == "Darwin";
  const macFonts = ["Arial", "Courier New", "Helvetica", "Menlo", "Times New Roman"];

  // Only the authorities that belong to Firefox may confirm who a site is
  const authorities = Cc["@mozilla.org/security/x509certdb;1"]
    .getService(Ci.nsIX509CertDB)
    .getCerts()
    .filter(certificate => certificate.tokenName != "Builtin Object Token");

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
    platform: tab.linkedBrowser.browsingContext.customPlatform,
    otherFonts: fonts.filter(font => !allowed.has(font.toLowerCase())),
    missingFonts: (isMac ? macFonts : ownFonts).filter(font => !fonts.includes(font)),
    otherAuthorities: authorities.map(certificate => certificate.commonName),
    javascript: Services.prefs.getBoolPref("javascript.enabled"),
    noscript: (await AddonManager.getAddonByID("{73a6fe31-595d-460b-a920-fcc0f8843232}"))?.isActive,
    buttons: ["i2pd-security-level", "i2pd-new-identity", "i2pd-console"].every(id =>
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

    def dialog(self, script="done(true)"):
        """Runs a script in the dialog that is open, once there is one"""
        return wait_for("dialog", 1, lambda: self.run(DIALOG + script))

    def choose(self, value):
        self.dialog(
            f"dialog.querySelector('[value={value}]').click();"
            "setTimeout(() => dialog.querySelector('.primary').click(), 100); done(true);"
        )

    def press(self, button):
        self.run(f"setTimeout(() => {button}.click(), 100); arguments[0]();")

    def quit(self):
        self.run("arguments[0](); Services.startup.quit(Ci.nsIAppStartup.eForceQuit);")

    def close(self):
        """Closes the window, as a user would do it"""
        self.run("arguments[0](); setTimeout(() => BrowserCommands.tryToCloseWindow(), 100);")

    def wait_for_end(self):
        try:
            while self.connection.recv(65536):
                pass
        except ConnectionError:
            pass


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
    folders = f"{tempfile.gettempdir()}/i2pbrowser.*", f"{os.path.dirname(sys.argv[1])}/session"
    return [found for folder in folders for found in glob.glob(folder)]


class Test:
    browser = None
    failed = False

    def check(self, name, value, expected):
        correct = value == expected
        self.failed |= not correct
        print("ok    " if correct else "FAILED", name, value, flush=True)

    def start(self):
        self.before = leftovers()
        command = [os.path.normpath(sys.argv[1]), *sys.argv[2:]]
        # These also work after a restart of the browser, options would not
        remote = {"MOZ_MARIONETTE": "1", "MOZ_REMOTE_ALLOW_SYSTEM_ACCESS": "1"}
        self.process = subprocess.Popen(command, env={**os.environ, **remote, "MOZ_HEADLESS": "1"})
        self.browser = wait_for("browser", 5, Browser)

    def wait_for_restart(self):
        self.browser.wait_for_end()
        self.browser = wait_for("browser after a restart", 5, Browser)

    def quit(self, by_closing=False):
        if by_closing:
            self.browser.close()
        else:
            self.browser.quit()
        wait_for("end of the browser", 2, lambda: self.process.poll() is not None)
        wait_for("deletion of all data", 1, lambda: leftovers() == self.before)

    def router(self):
        """The identity of the router, once i2pd runs"""
        # i2pd opens its console after it has looked for other routers, found or not
        router = wait_for("i2pd console", 8, lambda: self.browser.run(ROUTER))
        if isinstance(router, dict):
            sys.exit(f"FAILED i2pd: {router['problem']}")
        return router

    def run(self):
        self.start()
        browser = self.browser
        folder = browser.run("arguments[0](Services.env.get('I2PBROWSER_STORED_ROUTER'))")
        if os.path.exists(os.path.join(folder, "router.keys")):
            sys.exit(f"This test deletes the stored router in {folder}. Move it away first.")
        early = browser.dialog() and browser.run(ROUTER)
        self.check("i2pd runs before the user has decided", bool(early), False)
        browser.choose("stored")
        router = self.router()
        self.check_session(browser.run(CHECK))

        browser.press("document.getElementById('i2pd-security-level')")
        browser.choose("standard")
        self.wait_for_restart()
        self.check("JavaScript at the level standard", self.browser.run(SCRIPT), True)
        self.check("same router at another level", self.router() == router, True)

        self.browser.press("document.getElementById('i2pd-new-identity')")
        time.sleep(2)
        self.browser.send("WebDriver:AcceptAlert", {})
        self.wait_for_restart()
        self.check("JavaScript with a new identity", self.browser.run(SCRIPT), False)
        self.check("same router with a new identity", self.router() == router, False)
        self.quit()
        print("ok     nothing left behind")

        self.start()
        self.browser.choose("stored")
        self.check("stored router is the same", self.router() == router, True)
        self.quit(by_closing=True)
        print("ok     closing the window ends the session")

        self.start()
        self.browser.dialog("dialog.getElementById('delete').click(); done(true);")
        wait_for("deletion of the stored router", 1, lambda: not os.path.exists(folder))
        print("ok     stored router deleted")
        self.quit()

    def check_session(self, result):
        version = lambda name: (ROOT / name).read_text().strip()
        firefox = version("FIREFOX_VERSION").removesuffix("esr")
        major = firefox.split(".")[0]
        expected = {
            "version": json.loads((ROOT / "package.json").read_text())["version"],
            "firefox": firefox,
            "i2pd": version("I2PD_VERSION"),
            "container": bool(shutil.which("podman")) and not os.environ.get("I2PD_NO_PODMAN"),
            "hidden": True,
            "pages": ["resource://i2pbrowser/home.html", result["console"]],
            "clearnet": "I2Pd HTTP proxy",
            "direct": result["console"].removeprefix("http://").rstrip("/"),
            "userAgent": f"Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:{major}.0) Gecko/20100101 Firefox/{major}.0",
            "platform": "Win32",
            "otherFonts": [],
            "missingFonts": [],
            "otherAuthorities": [],
            "javascript": False,
            "noscript": True,
            "buttons": True,
        }
        for name, value in expected.items():
            self.check(name, result.get(name), value)


if __name__ == "__main__":
    test = Test()
    try:
        test.run()
    except BaseException:
        if test.browser:
            test.browser.quit()
        raise
    sys.exit(test.failed)
