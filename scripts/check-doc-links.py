#!/usr/bin/env python3
"""Checks that links in the docs lead somewhere.

Looks at every link in `documents/` to a page of this site, and at the
sidebars' sections and search entries, and fails if the page does not exist
or has no section with that name. Run it from anywhere:

    python3 scripts/check-doc-links.py
"""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DOCS = ROOT / "documents"
CONCEPTS = ROOT / "src/routes/docs/vapor/concepts/:concept"

errors = []


def anchors(document):
    text = (DOCS / document).read_text()
    text = re.sub(r"```.*?```", "", text, flags=re.S)
    found = re.findall(r"^\{#([^}\s]+)\}\s*$", text, flags=re.M)
    for name in {a for a in found if found.count(a) > 1}:
        errors.append(f"{document}: two sections are called #{name}")
    return set(found)


def documents():
    """Which document each page shows."""
    pages = {"/docs/vapor": "vapor_page.md", "/docs/metal": "metal_page.md", "/docs/reverb": "reverb/overview.md"}
    routes = (CONCEPTS / "Page.zig").read_text()
    for name, folder in re.findall(r'const (\w+) = @import\("([\w-]+)/Page\.zig"\)', routes):
        used = re.search(r'\.(?:@"([\w-]+)"|(\w+)) => \{\s*return %s\.render;' % name, routes)
        shown = re.search(r'"/documents/([\w/]+\.md)"', (CONCEPTS / folder / "Page.zig").read_text())
        if used:
            pages["/docs/vapor/concepts/" + (used[1] or used[2])] = shown and shown[1]
    for path in (DOCS / "reverb").glob("*.md"):
        pages["/docs/reverb/concepts/" + path.stem.replace("_", "-")] = f"reverb/{path.name}"
    return pages


pages = documents()
examples = {f"/examples/{name}" for name in re.findall(r'\.name = "([^"]+)"', (ROOT / "src/routes/examples/list.zig").read_text())}
sections = {page: anchors(document) if document else None for page, document in pages.items()}


def check(where, url, here=None):
    page, _, anchor = url.partition("#")
    page = page.rstrip("/") or (here if url.startswith("#") else "/")
    if page in ("/", "/install", "/huh", "/examples") or page in examples:
        return
    if page not in pages:
        errors.append(f"{where}: no page {page}")
    elif anchor and sections[page] is not None and anchor not in sections[page]:
        errors.append(f"{where}: {page} has no section #{anchor}")


for page, document in pages.items():
    if document:
        text = re.sub(r"```.*?```", "", (DOCS / document).read_text(), flags=re.S)
        text = re.sub(r"`[^`\n]*`", "", text)
        for url in re.findall(r"\]\(((?:/docs|/examples|#)[^)\s]*)\)", text):
            check(document, url, page)

for path in (ROOT / "src/components/DocNavbar.zig", ROOT / "src/routes/docs/reverb/menu.zig"):
    for item in re.split(r"\n    (?:MenuItem|\.)\{", path.read_text())[1:]:
        # The item's own link comes before its sections; `.link` in a section
        # is the name of an anchor.
        link = re.search(r'^        \.link = "([^"]+)"', item, flags=re.M)
        if not link:
            continue
        check(path.name, link[1])
        listed = re.findall(r'&\.\{ \.title = "[^"]*", \.link = "([^"]+)" \}', item)
        for anchor in listed:
            check(path.name, f"{link[1]}#{anchor}")
        for url in re.findall(r'\.url = "([^"]+)"', item):
            check(path.name, url)
        document = pages.get(link[1].rstrip("/"))
        # The sidebar lights up by position, so its order must be the page's.
        if document and sections[link[1].rstrip("/")] is not None:
            text = re.sub(r"```.*?```", "", (DOCS / document).read_text(), flags=re.S)
            order = [a for a in re.findall(r"^\{#([^}\s]+)\}\s*$", text, flags=re.M)]
            if listed and [a for a in order if a in listed] != listed:
                errors.append(f"{path.name}: the sections of {link[1]} are in another order than on the page")

for error in errors:
    print(error)
print(f"{len(pages)} pages, {len(errors)} wrong")
sys.exit(bool(errors))
