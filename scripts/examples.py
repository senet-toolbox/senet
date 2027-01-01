#!/usr/bin/env python3
"""The apps of /examples, from a checkout of senet-toolbox/examples.

    python3 scripts/examples.py copy ../examples    copies the code the pages show
    python3 scripts/examples.py check ../examples   fails if it is not the same
    python3 scripts/examples.py serve ../examples   runs the apps for a site on
                                                    this computer

The pages show the files that src/routes/examples/list.zig names, from
documents/examples/. `copy` takes them from the last commit of the checkout and
writes that commit to documents/examples/commit; `check` compares them with that
commit. On senet.run each app is at <name>.examples.senet.run: its release/
folder, made by `metal vapor release`. `serve` does the same on this computer, at
http://<name>.localhost:5180, for the release/ folders that are there.
"""

import functools
import http.server
import os
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
COPIES = ROOT / "documents/examples"
PORT = 5180


def files():
    """The files the pages show: app/path."""
    text = (ROOT / "src/routes/examples/list.zig").read_text()
    for app in re.split(r"\n    \.\{\n", text)[1:]:
        name = re.search(r'\.name = "([^"]+)"', app)[1]
        for path in re.findall(r'\.path = "([^"]+)"', app):
            yield f"{name}/{path}"


def git(checkout, *command):
    return subprocess.run(["git", "-C", checkout, *command], check=True, capture_output=True).stdout


def copy(checkout):
    commit = git(checkout, "rev-parse", "HEAD").decode().strip()
    for old in COPIES.glob("*/src/**/*.zig"):
        old.unlink()
    for file in files():
        target = COPIES / file
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(git(checkout, "show", f"{commit}:{file}"))
    (COPIES / "commit").write_text(commit + "\n")
    print(f"copied from {commit[:7]}")


def check(checkout):
    commit = (COPIES / "commit").read_text().strip()
    shown, wrong = set(files()), []
    for file in shown:
        copied = COPIES / file
        if not copied.exists() or copied.read_bytes() != git(checkout, "show", f"{commit}:{file}"):
            wrong.append(file)
    wrong += [str(p.relative_to(COPIES)) for p in COPIES.glob("*/src/**/*.zig") if str(p.relative_to(COPIES)) not in shown]
    for file in wrong:
        print(f"{file} is not as in {commit[:7]}")
    print(f"{len(shown)} files, {len(wrong)} wrong")
    return bool(wrong)


class Apps(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm", ".woff2": "font/woff2"}

    def __init__(self, *args, checkout, **more):
        self.checkout = pathlib.Path(checkout).resolve()
        super().__init__(*args, **more)

    def translate_path(self, path):
        name = self.headers.get("Host", "").split(".")[0].split(":")[0]
        release = self.checkout / name / "release"
        self.directory = str(release if re.fullmatch(r"[\w-]+", name) and release.is_dir() else self.checkout / "none")
        found = super().translate_path(path)
        # A page of the app and not a file.
        return found if os.path.exists(found) or os.path.splitext(found)[1] else os.path.join(self.directory, "index.html")

    def log_message(self, *args):
        pass


def serve(checkout):
    apps = sorted(p.parent.name for p in pathlib.Path(checkout).glob("*/release") if (p / "index.html").exists())
    if not apps:
        sys.exit("No app there has a release/: run `metal vapor release` in its folder")
    for app in apps:
        print(f"http://{app}.localhost:{PORT}", flush=True)
    handler = functools.partial(Apps, checkout=checkout)
    try:
        http.server.ThreadingHTTPServer(("127.0.0.1", PORT), handler).serve_forever()
    except KeyboardInterrupt:
        pass


commands = {"copy": copy, "check": check, "serve": serve}
if len(sys.argv) != 3 or sys.argv[1] not in commands:
    sys.exit(__doc__)
sys.exit(commands[sys.argv[1]](sys.argv[2]))
