#!/usr/bin/env python3
"""Compile every Zig sample in the docs against the versions build.zig.zon pins.

    python3 scripts/check-samples.py [document.md ...] [--reverb ../reverb]

Without arguments it checks all of documents/, including documents/reverb if a
reverb checkout is there. Exits non-zero if a sample does not compile.

A sample is a ```zig block. It is compiled as a file, or as the body of a
function if it has loose statements. `std`, `Vapor` and vapor's own names
(`Text`, `Box`, ...) are imported when the sample does not do it itself. What
else it needs is said after the word `zig`, where readers do not see it:

    ```zig in:name      the sample stands at the line `//SAMPLE` of
                        scripts/sample-contexts/name.zig
    ```zig file:a/B.zig the sample is that file, for other samples of the same
                        document to `@import`; file:main.zig is next to them
    ```zig build        a build.zig: `@import("vapor")` is vapor's build.zig
    ```zig web          in documents/reverb: a sample for vapor, not reverb
    ```zig fails        must NOT compile (the document shows a mistake)

Labels combine: ```zig fails in:name. A block with `test "..."` in it is
compiled for this computer, all others for the browser. Lists of options are not
Zig: put them in a ```text block. A build.zig.zon goes in a ```zon block.
"""

import argparse
import concurrent.futures
import glob
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys

SITE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTEXTS = os.path.join(SITE, "scripts/sample-contexts")
FENCE = re.compile(r"^\s*```(.*)$")
ERROR = re.compile(r"^(?:.*/)?(\w+)/(\S+\.zig):(\d+):(\d+): (error|note): (.*)$")


class Sample:
    def __init__(self, doc, line, labels, code):
        self.doc, self.line, self.code = doc, line, code
        self.fails = "fails" in labels
        self.build = "build" in labels
        self.web = "web" in labels
        self.context = next((l[3:] for l in labels if l.startswith("in:")), None)
        self.file = next((l[5:] for l in labels if l.startswith("file:")), None)
        self.test = re.search(r'^\s*test\b.*\{', code, re.M) is not None
        self.shift = 0  # lines before the sample in the generated file
        self.problem = None
        slug = re.sub(r"\W", "_", os.path.splitext(doc)[0])
        self.dir = slug
        self.name = self.file or f"sample_{line}.zig"

    @property
    def group(self):
        if self.doc.startswith("reverb/") and not (self.web or self.build):
            return "reverb"
        return "build" if self.build else "native" if self.test else "web"


def samples_in(path, doc):
    lines = open(path).read().split("\n")
    i = 0
    while i < len(lines):
        m = FENCE.match(lines[i])
        if m:
            end = i + 1
            while end < len(lines) and not FENCE.match(lines[end]):
                end += 1
            words = m[1].split()
            if words and words[0] == "zig":
                unknown = [w for w in words[1:] if w not in ("fails", "build", "web") and not w.startswith(("in:", "file:"))]
                if unknown:
                    sys.exit(f"{doc}:{i + 1}: unknown label {unknown[0]}")
                yield Sample(doc, i + 1, words[1:], "\n".join(lines[i + 1 : end]))
            i = end
        i += 1


def ast_errors(source):
    p = subprocess.run(["zig", "ast-check"], input=source, capture_output=True, text=True)
    return [(int(l), e) for l, e in re.findall(r"^<stdin>:(\d+):\d+: error: (.*)$", p.stderr, re.M)]


DECL = re.compile(r'^(?:pub )?(?:export )?(?:inline )?(?:fn|const|var|threadlocal var) (\w+|@"[^"]+")', re.M)


def top_level(text):
    """The lines outside every `{ }`: a sample's locals are not declarations."""
    depth, lines = 0, []
    for line in text.split("\n"):
        if depth == 0:
            lines.append(line)
        bare = re.sub(r"'(?:\\.|[^'\\])'|\"(?:\\.|[^\"\\])*\"|//.*|\\\\.*", "", line)
        depth += bare.count("{") - bare.count("}")
    return "\n".join(lines)


def generate(sample, public, library):
    """The file to compile for a sample, and the AST errors left in it."""
    code = re.sub(r"\bexport fn\b", "fn", sample.code)
    if sample.context:
        path = os.path.join(CONTEXTS, sample.context + ".zig")
        if not os.path.exists(path):
            return "", [(1, f"no context {os.path.relpath(path, SITE)}")]
        before, found, after = open(path).read().partition("//SAMPLE")
        if not found:
            return "", [(1, f"{sample.context}.zig has no //SAMPLE line")]
        before = re.sub(r"\bexport fn\b", "fn", before)
        shapes = [(before, after)]
    else:
        shapes = [("", ""), ("fn sampleBody() !void {\n", "\n}\n")]

    best = None
    for index, (before, after) in enumerate(shapes):
        body = bool(index) or sample.context is not None
        imports, discards = {}, []
        for _ in range(12):
            inner = code + "".join(f"\n_ = &{d};" for d in discards)
            text = f"{before}{inner}\n{after}"
            # Everything a file declares must be used for Zig to check it.
            names = [] if sample.test else dict.fromkeys(DECL.findall(top_level(text)))
            refs = "".join(f" _ = &{n};" for n in names if n not in ("std_options",))
            head = " ".join(f"const {n} = {v};" for n, v in imports.items())
            source = f"{head}\n{text}\npub fn sampleRefs() void {{{refs}}}\n"
            shift = 1 + before.count("\n")
            errors, changed = ast_errors(source), False
            left = []
            for line, message in errors:
                m = re.match(r"use of undeclared identifier '(\w+)'", message)
                if m and m[1] in imports:
                    continue
                if m and m[1] in public:
                    imports[m[1]] = public[m[1]]
                    changed = True
                    continue
                if body and message.startswith("unused local"):
                    row = source.split("\n")[line - 1]
                    n = re.search(r"\b(?:const|var) (\w+)", row)
                    if n and shift < line <= shift + code.count("\n") + 1 and n[1] not in discards and re.match(r"(?:const|var) ", row):
                        discards.append(n[1])
                        changed = True
                        continue
                left.append((line - shift, message))
            if not changed:
                break
        if best is None or len(left) < len(best[1]):
            best = (source, left, shift)
        if not left:
            break
    sample.shift = best[2]
    return best[0], best[1]


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


def root_for(samples):
    """A root file that reaches every sample's `sampleRefs`."""
    imports = "".join(f'    @import("{s.dir}/{s.name}").sampleRefs();\n' for s in samples)
    return "pub export fn sampleRoot() void {\n" + imports + "}\n"


def compile_group(out, group, samples, args):
    root = os.path.join(out, group + ".zig")
    text = root_for(samples)
    if group in ("native", "reverb"):
        text += "test { " + " ".join(f'_ = @import("{s.dir}/{s.name}");' for s in samples) + " }\n"
    if group == "build":
        # What `zig build` gives `b.dependency` to look packages up in.
        text += "pub const dependencies = struct {\n    pub const packages = struct {};\n"
        text += "    pub const root_deps: []const struct { []const u8, []const u8 } = &.{};\n};\n"
    write(root, text)
    if group == "reverb":
        package = os.path.join(out, "reverb-package")
        rel = os.path.relpath(os.path.realpath(args.reverb), os.path.realpath(package))
        write(package + "/build.zig.zon", REVERB_ZON % json.dumps(rel))
        write(package + "/build.zig", REVERB_BUILD)
        command, cwd = ["zig", "build", f"-Droot={os.path.abspath(root)}"], package
        os.makedirs(package, exist_ok=True)
    else:
        command, cwd = ["zig", "build", "check-samples", f"-Dsamples={os.path.abspath(root)}", f"-Dsamples-kind={group}"], SITE
    p = subprocess.run(command, cwd=cwd, capture_output=True, text=True)
    return p.returncode, p.stderr


REVERB_ZON = """.{
    .name = .reverb_samples,
    .version = "0.0.0",
    .fingerprint = 0x8e7e2d6c5d1f0a11,
    .dependencies = .{ .reverb = .{ .path = %s } },
    .paths = .{""},
}
"""
REVERB_BUILD = """const std = @import("std");
pub fn build(b: *std.Build) void {
    const root = b.option([]const u8, "root", "the samples") orelse return;
    const reverb = b.dependency("reverb", .{ .target = b.graph.host, .optimize = .debug });
    const object = b.addTest(.{ .name = "samples", .root_module = b.createModule(.{
        .root_source_file = .{ .cwd_relative = root },
        .target = b.graph.host,
        .optimize = .debug,
        .link_libc = true,
        .imports = &.{.{ .name = "reverb", .module = reverb.module("reverb") }},
    }) });
    b.default_step.dependOn(&object.step);
}
"""


def fingerprint_fix(package, stderr):
    m = re.search(r"use this value: (0x[0-9a-f]+)", stderr)
    if not m:
        return False
    path = package + "/build.zig.zon"
    text = re.sub(r"0x[0-9a-f]{16}|0x[0-9a-f]+", m[1], open(path).read(), count=1)
    write(path, text)
    return True


def report(samples, out, stderr):
    """Puts the compiler's errors on the samples they are in; returns the rest."""
    by_file = {(s.dir, s.name): s for s in samples}
    rest = []
    for line in stderr.split("\n"):
        m = ERROR.match(line)
        if not m or m[5] != "error":
            continue
        where = line.split(":", 1)[0]
        rel = os.path.relpath(where, out) if os.path.isabs(where) else where.split("docs-samples", 1)[-1].split("/", 2)[-1]
        d, _, name = rel.partition("/")
        sample = by_file.get((d, name))
        if sample:
            at = int(m[3]) - sample.shift + sample.line
            sample.problem = (sample.problem or []) + [f"{sample.doc}:{at}: {m[6]}"]
        else:
            rest.append(line)
    # Errors outside the samples (std, vapor) name the sample in their trace.
    for s in samples:
        trace = re.search(rf"{re.escape(s.dir)}/{re.escape(s.name)}:(\d+)", stderr)
        if trace and not s.problem:
            s.problem = [f"{s.doc}:{int(trace[1]) - s.shift + s.line}: " + (rest[0].split(": error: ")[-1] if rest else "does not compile")]
    return rest


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("documents", nargs="*", help="names under documents/; all of them by default")
    parser.add_argument("--reverb", default=os.path.join(SITE, "../reverb"), help="a reverb checkout, for documents/reverb")
    args = parser.parse_args()

    docs = os.path.join(SITE, "documents")
    names = [d.split("documents/")[-1] for d in args.documents] or sorted(
        os.path.relpath(p, docs) for p in glob.glob(docs + "/**/*.md", recursive=True)
    )
    skipped = []
    if not os.path.isdir(args.reverb):
        skipped = [n for n in names if n.startswith("reverb/")]
        names = [n for n in names if n not in skipped]

    samples = [s for n in names for s in samples_in(os.path.join(docs, n), n)]

    key = hashlib.sha1(" ".join(names).encode()).hexdigest()[:8]
    out = os.path.join(SITE, ".zig-cache/docs-samples", key)
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)

    public = {"std": '@import("std")', "Vapor": '@import("vapor")', "Theme": '@import("theme")'}
    public |= {"Vaporize": '@import("vaporize")', "Opaque": '@import("opaque-ui")'}
    for name in vapor_names():
        public.setdefault(name, f'@import("vapor").{name}')
    reverb_public = {
        "std": '@import("std")',
        "reverb": '@import("reverb")',
        "Context": '@import("reverb").Context',
    }

    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        results = list(pool.map(lambda s: generate(s, reverb_public if s.group == "reverb" else public, None), samples))
    for s, (source, errors) in zip(samples, results):
        write(os.path.join(out, s.dir, s.name), source)
        if errors:
            s.problem = [f"{s.doc}:{s.line + l}: {m}" for l, m in errors]

    bad = []
    good = [s for s in samples if not s.problem and not s.fails]
    broken_files = {(s.dir, s.name) for s in samples if s.problem}
    for group in ("web", "native", "build", "reverb"):
        mine = [s for s in good if s.group == group and (s.dir, s.name) not in broken_files]
        if not mine:
            continue
        code, stderr = compile_group(out, group, mine, args)
        if group == "reverb" and code and fingerprint_fix(os.path.join(out, "reverb-package"), stderr):
            p = subprocess.run(["zig", "build", f"-Droot={os.path.join(out, 'reverb.zig')}"], cwd=os.path.join(out, "reverb-package"), capture_output=True, text=True)
            code, stderr = p.returncode, p.stderr
        if code:
            report(mine, out, stderr)
            if not any(s.problem for s in mine):
                bad.append(f"{group}: zig build failed:\n{stderr[:3000]}")

    # One at a time: each has to fail by itself.
    for s in samples:
        if not s.fails:
            continue
        if s.problem:
            s.problem = None
            continue
        code, stderr = compile_group(out, s.group, [s], args)
        if code == 0:
            s.problem = [f"{s.doc}:{s.line}: marked `fails`, but compiles"]

    for s in samples:
        bad += s.problem or []
    print("\n".join(bad))
    failed = sum(1 for s in samples if s.problem)
    print(f"{len(samples)} samples in {len(names)} documents, {failed} wrong" + ("; see the error above, which is in none of them" if bad and not failed else "") + (f"; skipped {len(skipped)} reverb documents, no checkout at {args.reverb}" if skipped else ""))
    return 1 if bad else 0


def vapor_names():
    """vapor's public names, from the version build.zig.zon pins."""
    zon = open(os.path.join(SITE, "build.zig.zon")).read()
    entry = re.search(r"\.vapor = \.\{(.*?)\n        \}|\.vapor = \.\{([^\n]*)\}", zon, re.S)
    text = entry[1] or entry[2]
    path = re.search(r'\.path = "([^"]+)"', text)
    hash_ = re.search(r'\.hash = "([^"]+)"', text)
    places = [os.path.join(SITE, path[1])] if path else []
    if hash_:
        places += [os.path.join(SITE, "zig-pkg", hash_[1]), os.path.join(global_cache(), "p", hash_[1])]
    for attempt in range(2):
        for place in places:
            root = os.path.join(place, "src/root.zig")
            if os.path.exists(root):
                return re.findall(r"^\s*pub (?:const|fn|var|inline fn)\s+(\w+)", open(root).read(), re.M)
        subprocess.run(["zig", "build", "--fetch"], cwd=SITE)
    sys.exit("error: vapor's source is not there; run `zig build` first")


def global_cache():
    env = subprocess.run(["zig", "env"], capture_output=True, text=True).stdout
    m = re.search(r'global_cache_dir"?\s*[:=]\s*"([^"]+)"', env)
    return m[1] if m else ""


if __name__ == "__main__":
    sys.exit(main())
