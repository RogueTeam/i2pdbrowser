#!/usr/bin/env python3

# Copyright (c) 2026, I2P Browser and RogueTeam
# This file is part of I2P Browser and licensed under BSD3
# See full license text in LICENSE file at top of project tree

"""Moves a part of the browser to its newest version.

    update.py i2pd     newest stable release
    update.py firefox  newest ESR
    update.py addons   NoScript and the dictionaries

i2pd and Firefox have a file with their version. The add-ons are in DOWNLOADS, with their
address and checksum. Prints the message for the commit, or nothing if all is up to date. Only
"fix" leads to a new release, so new add-ons wait for the next one.
"""

import io
import json
import pathlib
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.error
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
I2PD = "https://github.com/PurpleI2P/i2pd"
CONTAINER = "https://hub.docker.com/v2/repositories/purplei2p/i2pd/tags/release-"
ADDON = "https://addons.mozilla.org/api/v5/addons/addon/"


def get(url):
    """The content of an address, or nothing if it does not exist"""
    request = urllib.request.Request(url, headers={"User-Agent": "i2pbrowser"})
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return response.read()
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return b""
        raise


def number(version):
    return [int(part) for part in version.removesuffix("esr").split(".")]


def is_complete(version):
    """Not every tag has downloads, and new ones get them some time later"""
    checksums = get(f"{I2PD}/releases/download/{version}/SHA512SUMS").decode()
    files = ("osx.tar.gz", "win32_mingw.zip", "win64_mingw.zip")
    return all(f"i2pd_{version}_{file}" in checksums for file in files) and get(CONTAINER + version)


def newest_i2pd():
    command = ["git", "ls-remote", "--tags", "--refs", I2PD]
    tags = subprocess.run(command, check=True, capture_output=True, text=True).stdout
    versions = re.findall(r"refs/tags/(\d+(?:\.\d+){2,3})$", tags, re.MULTILINE)
    return next(filter(is_complete, sorted(versions, key=number, reverse=True)))


def newest_firefox():
    versions = get("https://product-details.mozilla.org/1.0/firefox_versions.json")
    return json.loads(versions)["FIREFOX_ESR"]


def update_certificates(version):
    """i2pd only accepts the first routers from servers whose certificate it has"""
    source = io.BytesIO(get(f"{I2PD}/archive/refs/tags/{version}.tar.gz"))
    with tempfile.TemporaryDirectory() as directory:
        tarfile.open(fileobj=source).extractall(directory, filter="data")
        [certificates] = pathlib.Path(directory).glob("*/contrib/certificates")
        target = ROOT / "common/i2pd/certificates"
        shutil.rmtree(target)
        shutil.copytree(certificates, target)


def update_addons():
    """Returns the names of the new files"""
    path = ROOT / "DOWNLOADS"
    lines = path.read_text().splitlines()
    new = []
    for i, line in enumerate(lines):
        id, _, url = line.split()
        if not url.endswith(".xpi"):
            continue
        file = json.loads(get(ADDON + urllib.parse.quote(id) + "/"))["current_version"]["file"]
        if file["url"] != url:
            checksum = file["hash"].removeprefix("sha256:")
            lines[i] = f"{id:<39} {checksum}  {file['url']}"
            new.append(file["url"].rsplit("/")[-1])
    path.write_text("\n".join(lines) + "\n")
    return new


def main():
    part = sys.argv[1]
    if part == "addons":
        new = update_addons()
        if new:
            print(f"chore(addons): update to {', '.join(new)}")
        return

    newest = {"i2pd": newest_i2pd, "firefox": newest_firefox}[part]()
    file = ROOT / f"{part.upper()}_VERSION"
    if number(newest) <= number(file.read_text().strip()):
        return
    file.write_text(f"{newest}\n")
    if part == "i2pd":
        update_certificates(newest)
    print(f"fix({part}): update to {newest}")


if __name__ == "__main__":
    main()
