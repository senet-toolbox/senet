#!/usr/bin/env python3
"""Puts the released site in the folder that is deployed.

    metal vapor release -g
    python3 scripts/deploy.py ~/Desktop/KVM4-Server/senet

Replaces what the release has, and leaves everything else in the folder as it
is: `example-apps/`, and the pages of older sites. Then look at it with
`git status` there, commit and push.

The docs pages under `concepts/` are drawn by the app and not written by the
release. Each gets a copy of app.html, so the server sends that for them
whatever its rule for a path without a file.
"""

import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
RELEASE = ROOT / "release"
VAPOR = ROOT / "src/routes/docs/vapor/concepts/:concept/Page.zig"


def concepts():
    for quoted, plain in re.findall(r'\.(?:@"([\w-]+)"|(\w+)) => \{\s*return \w+\.render;', VAPOR.read_text()):
        yield "vapor", quoted or plain
    for path in (ROOT / "documents/reverb").glob("*.md"):
        if path.stem != "overview":
            yield "reverb", path.stem.replace("_", "-")


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    site = pathlib.Path(sys.argv[1]).expanduser()
    if not (site / ".git").is_dir():
        sys.exit(f"{site} is not a git repository, so what this replaces could not be brought back")
    if not (RELEASE / "app.html").is_file():
        sys.exit("release/ has no prerendered site: run `metal vapor release -g` first")

    skip = shutil.ignore_patterns(".DS_Store")
    for entry in RELEASE.iterdir():
        target = site / entry.name
        if entry.name == ".DS_Store":
            continue
        if entry.is_file():
            shutil.copy2(entry, target)
        elif entry.name in ("assets", "src"):
            # Older pages still use pictures that this site no longer has.
            shutil.copytree(entry, target, dirs_exist_ok=True, ignore=skip)
        else:
            shutil.rmtree(target, ignore_errors=True)
            shutil.copytree(entry, target, ignore=skip)

    count = 0
    for docs, concept in concepts():
        page = site / "docs" / docs / "concepts" / concept / "index.html"
        page.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(RELEASE / "app.html", page)
        count += 1
    print(f"The release is in {site}, with {count} docs pages from app.html")


main()
