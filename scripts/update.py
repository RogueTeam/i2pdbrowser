#!/usr/bin/env python3

# Copyright (c) 2026, The PurpleI2P Project
# This file is part of Purple i2pd project and licensed under BSD3
# See full license text in LICENSE file at top of project tree

"""Moves a part of the browser to its newest version.

    update.py i2pd     newest stable release
    update.py firefox  newest ESR

This changes the version file of the part and increases the last number in VERSION, which
leads to a new release. If there is no newer version, nothing changes.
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
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
I2PD = "https://github.com/PurpleI2P/i2pd"
CONTAINER = "https://hub.docker.com/v2/repositories/purplei2p/i2pd/tags/release-"


def get(url):
    """The content of an address, or nothing if it does not exist"""
    request = urllib.request.Request(url, headers={"User-Agent": "i2pdbrowser"})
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
        for platform in ("linux/i2pd", "macos/build/i2pd", "windows/build/i2pd"):
            target = ROOT / platform / "certificates"
            shutil.rmtree(target)
            shutil.copytree(certificates, target)


def main():
    part = sys.argv[1]
    newest = {"i2pd": newest_i2pd, "firefox": newest_firefox}[part]()
    file = ROOT / f"{part.upper()}_VERSION"
    current = file.read_text().strip()
    if number(newest) <= number(current):
        print(f"{part} {current} is the newest version")
        return

    print(f"{part} {current} -> {newest}")
    file.write_text(f"{newest}\n")
    if part == "i2pd":
        update_certificates(newest)

    file = ROOT / "VERSION"
    *start, last = file.read_text().strip().split(".")
    file.write_text(".".join([*start, str(int(last) + 1)]) + "\n")


if __name__ == "__main__":
    main()
