/*
 * Copyright (c) 2026, The PurpleI2P Project
 * This file is part of Purple i2pd project and licensed under BSD3
 * See full license text in LICENSE file at top of project tree
 *
 * What the browser adds to Firefox: the home page, the "New Identity" and
 * "i2pd console" buttons and a filter for outgoing requests.
 * Loaded by i2pdbrowser.cfg.
 */

import { AboutNewTab } from "resource:///modules/AboutNewTab.sys.mjs";
import { CustomizableUI } from "moz-src:///browser/components/customizableui/CustomizableUI.sys.mjs";
import { QuickSuggest } from "moz-src:///browser/components/urlbar/QuickSuggest.sys.mjs";

const HOME = "resource://i2pdbrowser/home.html";
const CONSOLE = `http://127.0.0.1:${Services.env.get("I2PDBROWSER_CONSOLE_PORT")}/`;

/*** Requests ***/

// Firefox 153 tells every site the real operating system. Here everybody says Windows. A
// site can still find it out by measuring how text is drawn, but not from its logs.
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
      origin.spec.startsWith("resource://i2pdbrowser/")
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

/*** Home page ***/

AboutNewTab.newTabURL = HOME;

const prefs = Services.prefs.getDefaultBranch("");

// Saved files must survive the end of the session, the profile does not
const downloads = Services.env.get("I2PDBROWSER_DOWNLOADS");
if (downloads) {
  prefs.setIntPref("browser.download.folderList", 2);
  prefs.setStringPref("browser.download.dir", downloads);
}

// While it starts, Firefox turns on what i2pdbrowser.cfg has turned off here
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

/*** Console tab ***/

// i2pd opens its console once it has found other routers. Until then the tab
// shows a connection error, so try again every few seconds.
function retryConsole(win) {
  win.setInterval(() => {
    for (const { linkedBrowser } of win.gBrowser.tabs) {
      if (
        linkedBrowser.currentURI.spec.startsWith(CONSOLE) &&
        linkedBrowser.documentURI?.spec.startsWith("about:neterror")
      ) {
        linkedBrowser.reload();
      }
    }
  }, 3000);
}

Services.obs.addObserver(retryConsole, "browser-delayed-startup-finished");

/*** NoScript ***/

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

/*** Toolbar buttons ***/

// The start script looks for this file when the browser has closed. If it is
// there, it starts i2pd and the browser again with nothing left from before.
async function newIdentity(win) {
  const { prompt } = Services;
  const confirmed = prompt.confirm(
    win,
    "New Identity",
    "This closes all tabs, deletes all data of this session and starts again " +
      "with a new I2P identity.\n\nContinue?"
  );
  if (confirmed) {
    await IOUtils.writeUTF8(
      PathUtils.join(PathUtils.profileDir, "new-identity"),
      ""
    );
    Services.startup.quit(Ci.nsIAppStartup.eForceQuit);
  }
}

function addButton(id, label, tooltiptext, onCommand) {
  CustomizableUI.createWidget({
    id,
    label,
    tooltiptext,
    defaultArea: CustomizableUI.AREA_NAVBAR,
    onCommand: event => onCommand(event.view),
    onCreated: node => {
      node.style.listStyleImage = `url("resource://i2pdbrowser/${id}.svg")`;
    },
  });
}

addButton(
  "i2pd-new-identity",
  "New Identity",
  "New Identity: delete everything and continue with a new I2P identity",
  newIdentity
);
addButton("i2pd-console", "i2pd console", "Open the i2pd console", win =>
  win.switchToTabHavingURI(CONSOLE, true)
);
