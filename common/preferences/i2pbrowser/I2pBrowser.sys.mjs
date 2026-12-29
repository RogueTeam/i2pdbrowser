/*
 * Copyright (c) 2026, I2P Browser and RogueTeam
 * This file is part of I2P Browser and licensed under BSD3
 * See full license text in LICENSE file at top of project tree
 *
 * What the browser adds to Firefox: the home page, the question which router to use, the
 * buttons for the security level, a new identity and the i2pd console, and a filter for
 * outgoing requests. Loaded by i2pbrowser.cfg.
 */

import { AboutNewTab } from "resource:///modules/AboutNewTab.sys.mjs";
import { BrowserWindowTracker } from "resource:///modules/BrowserWindowTracker.sys.mjs";
import { CustomizableUI } from "moz-src:///browser/components/customizableui/CustomizableUI.sys.mjs";
import { FileUtils } from "resource://gre/modules/FileUtils.sys.mjs";
import { QuickSuggest } from "moz-src:///browser/components/urlbar/QuickSuggest.sys.mjs";
import { setTimeout } from "resource://gre/modules/Timer.sys.mjs";

const HOME = "resource://i2pbrowser/home.html";
const CONSOLE = `http://127.0.0.1:${Services.env.get("I2PBROWSER_CONSOLE_PORT")}/`;

// The start script and this module leave files for each other in the folder of the session,
// which is one above the profile. It is deleted when the browser is closed.
const sessionFile = name => PathUtils.join(PathUtils.parent(PathUtils.profileDir), name);

// The start script must never find a file that is only half written
function leaveFile(name, text) {
  const path = sessionFile(name);
  return IOUtils.writeUTF8(path, text, { tmpPath: `${path}.tmp` });
}

const isThere = name => new FileUtils.File(sessionFile(name)).exists();

const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

/*** Requests ***/

// Firefox 153 tells every site the real operating system. Here everybody says Windows. A
// site can still find it out by measuring how text is drawn, but not from its logs. With
// JavaScript there are more ways, this only covers the values that most scripts look at.
const VERSION = `${parseInt(Services.appinfo.version)}.0`;
const USER_AGENT = `Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:${VERSION}) Gecko/20100101 Firefox/${VERSION}`;

function isAllowed(channel) {
  const { URI, loadInfo } = channel;
  const origin = loadInfo.triggeringPrincipal;

  // Only the user, the home page and the console itself may talk to the console
  if (URI.spec.startsWith(CONSOLE)) {
    return (
      origin.isSystemPrincipal ||
      origin.spec.startsWith(CONSOLE) ||
      origin.spec.startsWith("resource://i2pbrowser/")
    );
  }

  // Firefox services have nothing to look for in I2P
  return (
    URI.host.endsWith(".i2p") ||
    !origin.isSystemPrincipal ||
    loadInfo.externalContentPolicyType == Ci.nsIContentPolicy.TYPE_DOCUMENT
  );
}

function onRequest(subject) {
  const channel = subject.QueryInterface(Ci.nsIHttpChannel);
  if (!isAllowed(channel)) {
    channel.cancel(Cr.NS_ERROR_ABORT);
    return;
  }
  channel.setRequestHeader("User-Agent", USER_AGENT, false);
}

Services.obs.addObserver(onRequest, "http-on-modify-request");

// Every tab, and again when Firefox moves one to another process
function onNewTab(tab) {
  if (tab.isContent && tab.top == tab) {
    tab.customUserAgent = USER_AGENT;
    tab.customPlatform = "Win32";
  }
}

Services.obs.addObserver(onNewTab, "browsing-context-attached");

/*** Home page ***/

AboutNewTab.newTabURL = HOME;

const prefs = Services.prefs.getDefaultBranch("");

// Saved files must survive the end of the session, the profile does not
const downloads = Services.env.get("I2PBROWSER_DOWNLOADS");
if (downloads) {
  prefs.setIntPref("browser.download.folderList", 2);
  prefs.setStringPref("browser.download.dir", downloads);
}

// While it starts, Firefox turns on what i2pbrowser.cfg has turned off here
QuickSuggest.initPromise.then(() => {
  for (const name of [
    "browser.urlbar.addons.featureGate",
    "browser.urlbar.quicksuggest.enabled",
    "browser.urlbar.quicksuggest.online.available",
    "browser.urlbar.suggest.quicksuggest.all",
    "browser.urlbar.suggest.quicksuggest.sponsored",
    "browser.urlbar.weather.featureGate",
  ]) {
    prefs.setBoolPref(name, false);
  }
});

// On Windows Firefox keeps this directory outside of the session, whatever it is told.
// The start script reads its name from here and deletes it.
if (Services.appinfo.OS == "WINNT") {
  IOUtils.writeUTF8(
    PathUtils.join(PathUtils.profileDir, "update-directory"),
    Services.dirsvc.get("UpdRootD", Ci.nsIFile).path
  );
}

/*** Dialogs ***/

// Covers the window until the user has answered. The page finds the data in its arguments
// and puts the answer there.
function openDialog(win, page, data) {
  return win.gDialogBox.open(`chrome://i2pbrowser/content/${page}.html`, data);
}

/*** Router ***/

// Nothing connects to I2P before the user has decided which router to use. The start script
// waits for the file "router" and starts i2pd. If that does not work, it leaves the reason in
// "problem" and deletes the answer. After "New Identity" and after a change of the security
// level the answer is already there.
async function connect(win) {
  while (!(await fetch(CONSOLE).catch(() => null))) {
    if (!isThere("router")) {
      await askForRouter(win);
    }
    await sleep(500);
  }
}

async function askForRouter(win) {
  const folder = Services.env.get("I2PBROWSER_STORED_ROUTER");
  const isStored = folder && (await IOUtils.exists(PathUtils.join(folder, "router.keys")));
  const problem = await IOUtils.readUTF8(sessionFile("problem")).catch(() => "");
  const { answer } = await openDialog(win, "connect", { folder, isStored, problem });
  // Who closes the dialog gets a fresh router
  await leaveFile("router", answer || "fresh");
}

// i2pd opens its proxy and its console once it has found other routers. Until then tabs show
// an error, so try again every few seconds.
function retryTabs(win) {
  win.setInterval(() => {
    for (const { linkedBrowser } of win.gBrowser.tabs) {
      const page = linkedBrowser.documentURI?.spec ?? "";
      const isConsole = linkedBrowser.currentURI.spec.startsWith(CONSOLE);
      if (
        page.startsWith("about:neterror?e=proxyConnectFailure") ||
        (isConsole && page.startsWith("about:neterror"))
      ) {
        linkedBrowser.reload();
      }
    }
  }, 3000);
}

Services.obs.addObserver(retryTabs, "browser-delayed-startup-finished");

/*** Security level ***/

// The start script passes on what the user has chosen, see section 2 of i2pbrowser.cfg
const LEVEL =
  ["safer", "standard"].find(level => level == Services.env.get("I2PBROWSER_SECURITY_LEVEL")) ??
  "safest";

// Some settings only work from the start of Firefox, so it has to start again. i2pd keeps
// running. The new Firefox has an empty profile and only gets the addresses of the tabs.
async function chooseLevel(win) {
  const { answer } = await openDialog(win, "level", { level: LEVEL });
  if (!answer || answer == LEVEL) {
    return;
  }
  const windows = BrowserWindowTracker.orderedWindows;
  const tabs = windows.flatMap(({ gBrowser }) => gBrowser.tabs).filter(getAddress);
  await IOUtils.writeJSON(sessionFile("tabs"), {
    addresses: tabs.map(getAddress),
    selected: Math.max(0, tabs.indexOf(win.gBrowser.selectedTab)),
  });
  await leaveFile("security-level", answer);
  Services.startup.quit(Ci.nsIAppStartup.eForceQuit);
}

// Pages that are still loading have no address yet
function getAddress({ linkedBrowser: { currentURI, userTypedValue } }) {
  const address = currentURI.spec == "about:blank" ? userTypedValue : currentURI.spec;
  return address == HOME || /^https?:/.test(address) ? address : null;
}

async function openTabsAgain(win) {
  const { addresses, selected } = await IOUtils.readJSON(sessionFile("tabs"));
  await IOUtils.remove(sessionFile("tabs"));
  await noScriptIsReady;
  if (addresses.length) {
    win.gBrowser.loadTabs(addresses, {
      replace: true,
      triggeringPrincipal: Services.scriptSecurityManager.getSystemPrincipal(),
    });
    win.gBrowser.selectedTab = win.gBrowser.tabs[selected];
  }
}

/*** NoScript ***/

const NOSCRIPT = "{73a6fe31-595d-460b-a920-fcc0f8843232}";

// What pages may do, taken from Tor Browser. One thing is different: there, sites without
// HTTPS never run scripts at the level "safer". Here nearly all sites are like that, and it
// does no harm, because I2P encrypts everything itself.
const CAPABILITIES = {
  safest: ["frame", "other", "noscript"],
  safer: ["fetch", "font", "frame", "object", "other", "script", "noscript"],
  standard: ["fetch", "font", "frame", "media", "object", "other", "script", "wasm", "webgl", "noscript"],
};

// Its own button is only in the menu for extensions, the shield does the work
CustomizableUI.addListener({
  onWidgetCreated(id) {
    if (id == "_73a6fe31-595d-460b-a920-fcc0f8843232_-browser-action") {
      CustomizableUI.addWidgetToArea(id, CustomizableUI.AREA_ADDONS);
    }
  },
});

// Tor Browser sends NoScript the same message. Its Firefox has a function for that.
async function setUpNoScript() {
  const { BroadcastConduit } = ChromeUtils.importESModule(
    "resource://gre/modules/ConduitsParent.sys.mjs"
  );
  const preset = level => ({ capabilities: CAPABILITIES[level], temp: false });
  const settings = {
    __meta: { name: "updateSettings", recipientInfo: null },
    policy: {
      DEFAULT: preset(LEVEL),
      TRUSTED: preset("standard"),
      UNTRUSTED: preset("safest"),
      sites: { trusted: [], untrusted: [], custom: {}, temp: [] },
      enforced: true,
      autoAllowTop: false,
    },
    sync: { TabGuardMode: "incognito", TabGuardPrompt: "post" },
    isTorBrowser: true,
    tabId: -1,
  };
  const conduit = new BroadcastConduit({}, { id: "I2pBrowser", cast: ["RuntimeMessage"] });
  const message = {
    extensionId: NOSCRIPT,
    holder: new StructuredCloneHolder("I2pBrowser", null, settings),
    query: true,
    sender: { id: NOSCRIPT, envType: "addon_child" },
  };
  // Nobody answers as long as NoScript is not running
  for (let tries = 0; tries < 300; tries++) {
    await WebExtensionPolicy.getByID(NOSCRIPT)?.extension.wakeupBackground?.();
    const { promises } = conduit.castRuntimeMessage("messenger", message);
    const answers = await Promise.all(promises);
    if (answers.some(answer => answer?.response)) {
      break;
    }
    await sleep(100);
  }
  conduit.close();
}

// NoScript welcomes the user in every new profile, and here every start has one
function skipNoScriptWelcome(win) {
  const { gBrowser } = win;
  const { addTab } = gBrowser;
  gBrowser.addTab = function (uri, ...args) {
    if (/^moz-extension:.*\?onboarding$/.test(uri)) {
      return gBrowser.selectedTab;
    }
    return addTab.call(gBrowser, uri, ...args);
  };
}

Services.obs.addObserver(skipNoScriptWelcome, "browser-delayed-startup-finished");

/*** Start ***/

let noScriptIsReady;

function onFirstWindow(win) {
  Services.obs.removeObserver(onFirstWindow, "browser-window-before-show");
  noScriptIsReady = setUpNoScript().catch(console.error);

  const hasTabs = isThere("tabs");
  if (hasTabs) {
    win.gBrowserInit.uriToLoadPromise = null; // no home page
  }
  Services.obs.addObserver(function onReady(subject) {
    if (subject == win) {
      Services.obs.removeObserver(onReady, "browser-delayed-startup-finished");
      connect(win).catch(console.error);
      if (hasTabs) {
        openTabsAgain(win).catch(console.error);
      }
    }
  }, "browser-delayed-startup-finished");
}

Services.obs.addObserver(onFirstWindow, "browser-window-before-show");

/*** End ***/

// On a Mac, programs keep running without a window. But here closing the last one has to end
// the session, because only then its data is deleted.
if (Services.appinfo.OS == "Darwin") {
  Services.ww.registerNotification((win, topic) => {
    const others = BrowserWindowTracker.orderedWindows.filter(other => other != win);
    if (topic == "domwindowclosed" && !others.length) {
      Services.startup.quit(Ci.nsIAppStartup.eForceQuit);
    }
  });
}

/*** Window icon ***/

// Firefox takes its own icon, on Linux the one of an installed Firefox and on Windows the
// one of firefox.exe. With this name it finds ours, in browser/chrome/icons/default.
Services.obs.addObserver(win => {
  win.document.documentElement.setAttribute("icon", "default128");
}, "browser-window-before-show");

/*** Toolbar buttons ***/

// The start script looks for this file when the browser has closed. If it is
// there, it starts i2pd and the browser again with nothing left from before.
async function newIdentity(win) {
  const { prompt } = Services;
  const confirmed = prompt.confirm(
    win,
    "New Identity",
    "This closes all tabs, deletes all data of this session and starts again " +
      "with a fresh router.\n\nContinue?"
  );
  if (confirmed) {
    await leaveFile("new-identity", "");
    Services.startup.quit(Ci.nsIAppStartup.eForceQuit);
  }
}

function addButton(id, label, tooltiptext, onCommand, icon = id) {
  CustomizableUI.createWidget({
    id,
    label,
    tooltiptext,
    defaultArea: CustomizableUI.AREA_NAVBAR,
    onCommand: event => onCommand(event.view),
    onCreated: node => {
      node.style.listStyleImage = `url("resource://i2pbrowser/${icon}.svg")`;
    },
  });
}

addButton(
  "i2pd-security-level",
  "Security level",
  `Security level: ${LEVEL[0].toUpperCase()}${LEVEL.slice(1)}`,
  chooseLevel,
  `i2pd-security-${LEVEL}`
);
addButton(
  "i2pd-new-identity",
  "New Identity",
  "New Identity: delete this session and continue with a fresh router",
  newIdentity
);
addButton("i2pd-console", "i2pd console", "Open the i2pd console", win =>
  win.switchToTabHavingURI(CONSOLE, true)
);
