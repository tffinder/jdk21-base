#!/usr/bin/env python3
"""Resolve the newest BiSheng JDK 21 binary pair on Huawei Cloud's mirror."""
from html.parser import HTMLParser
from pathlib import PurePosixPath
from urllib.parse import unquote, urlsplit
from urllib.request import Request, urlopen
import os
import re
import sys

MIRROR = "https://mirrors.huaweicloud.com/kunpeng/archive/compiler/bisheng_jdk/"
ARCHIVES = re.compile(
    r"^bisheng-jdk-(21\.0\.(?P<patch>[0-9]+)(?:-b(?P<build>[0-9]+))?)-linux-(?P<arch>x64|aarch64)\.tar\.gz$"
)
ARCHES = {"x64", "aarch64"}


class Links(HTMLParser):
    def __init__(self):
        super().__init__()
        self.hrefs = []

    def handle_starttag(self, tag, attrs):
        if tag.lower() == "a":
            self.hrefs.extend(value for key, value in attrs if key.lower() == "href" and value)


def main():
    request = Request(MIRROR, headers={"User-Agent": "jdk21-base-updater/1.0"})
    with urlopen(request, timeout=45) as response:
        html = response.read().decode("utf-8", "replace")

    links = Links()
    links.feed(html)
    names = {unquote(PurePosixPath(urlsplit(href).path).name) for href in links.hrefs}
    candidates = {}
    for name in names:
        match = ARCHIVES.fullmatch(name)
        if not match:
            continue
        version = match.group(1)
        candidates.setdefault(version, set()).add(match.group("arch"))

    usable = []
    for version, arches in candidates.items():
        if arches != ARCHES:
            continue
        expected = {
            f"bisheng-jdk-{version}-linux-{arch}.tar.gz"
            for arch in ARCHES
        }
        if all(name in names and name + ".sha256" in names for name in expected):
            patch = int(re.search(r"21\.0\.(\d+)", version).group(1))
            build_match = re.search(r"-b(\d+)$", version)
            build = int(build_match.group(1)) if build_match else 0
            usable.append(((patch, build), version))

    if not usable:
        raise RuntimeError("No complete BiSheng JDK 21 x64/aarch64 archive pair with SHA-256 files was found")

    version = max(usable)[1]
    print(f"Latest BiSheng JDK 21 binary pair on Huawei Cloud mirror: {version}")
    output = os.environ.get("GITHUB_OUTPUT")
    if output:
        with open(output, "a", encoding="utf-8") as stream:
            stream.write(f"version={version}\n")
            stream.write(f"mirror={MIRROR}\n")


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"upstream resolution failed: {error}", file=sys.stderr)
        raise
