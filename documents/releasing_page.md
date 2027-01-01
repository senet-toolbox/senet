{#releasing}

# Releasing

#### From your app to a folder you can upload.

A released app is a folder of files. There is no server to run: any host for static sites will do. This page is about making that folder, about keeping Vapor up to date, and about fast builds while you work.

{#metal-vapor-release}

## Making the Site

In your app's folder:

%metal vapor release

This makes the site in `release/`. It:

1. Empties `release/`, so pages you removed do not stay behind.
2. Builds the wasm as small as it can.
3. Runs `wasm-opt` and `brotli` on it, if they are installed. They make the file much smaller, so install both.
4. Writes the pages, and gives the files they load a name made from their contents.

`metal vapor run --static` serves what is in `release/` on your own computer, to look at it first.

{#whats-in-release}

### What Is in It

```text
release/
├── index.html                     # template.html, loading the files below
├── assets/                        # a copy of your assets
└── _vapor/
    ├── vapor.1b5450ba33.wasm      # your app
    ├── vapor.1b5450ba33.wasm.br   # the same, if brotli is installed
    ├── bundle.8f2c01d9ae.js       # the JS runtime
    └── browser.03be7714c2.js      # loaded only by apps that need it
```

A name only changes when the file does. That is why a browser can keep these files forever, and still never shows an old version of your app.

`template.html` must load the runtime as `"/bundle.min.js"`, as the one of a new app does. The release puts the new name there.

{#prerendering}

### Writing Every Page as HTML

%metal vapor release -g

With `-g`, each page is also written as HTML, in `release/<route>/index.html`. A visitor sees the page before the wasm has loaded, and search engines can read it.

A route with a value in it, such as `/users/:id`, cannot be written in advance. It is drawn in the browser, from `release/app.html`.

{#the-host}

## Setting Up the Host

Upload `release/` to the root of a domain: the pages load their files from `/_vapor/`. Then tell the host two things.

**Which page to send for a path without a file.** Your app finds the right page from the path, so the host has to send the app for every path:

| You released with | Send this file |
| ----------------- | -------------- |
| `metal vapor release` | `/index.html` |
| `metal vapor release -g` | `/app.html` |

On Netlify, this is one line in a file named `_redirects`:

```text
/*  /app.html  200
```

Without it, a visitor who reloads `/users/42` gets the host's "not found". With it, a path your app does not know shows your page for `/error`, or Vapor's own "not found" page if you have none.

**How long a browser may keep each file:**

| Path        | Cache-Control                         |
| ----------- | ------------------------------------- |
| `/_vapor/*` | `public, max-age=31536000, immutable` |
| `*.html`    | `no-cache`                            |

`no-cache` means the browser asks whether the page changed. It is the page that names the newest files, so do not let it be kept longer.

If your host can send files that are compressed already, turn that on for the `.br` file.

{#add-release}

## The Release Step

`metal vapor release` runs the `release` step of your `build.zig`. Apps made with Metal 3.4.0 or later have it. In an older app the command only makes `zig-out/release/vapor.wasm`, and says so.

To add the step, call `addRelease` from Vapor's `build.zig`:

```zig build in:releasing-site
// build.zig
const vapor = @import("vapor");

const release = b.step("release", "Build the site to deploy");
release.dependOn(vapor.addRelease(b, vapor_dep, .{
    .wasm = release_exe,
    .generate = if (generate) b.addRunArtifact(generator_exe) else null,
    .copy = &.{"robots.txt"},
}));
```

| Option     | Default     | What it is                                                             |
| ---------- | ----------- | ---------------------------------------------------------------------- |
| `wasm`     |             | Your app, built small. Build Vapor small too                            |
| `generate` | `null`      | The program that writes the pages as HTML. Without it there is one page |
| `copy`     | `&.{}`      | Files for the root of the site, such as robots.txt                     |
| `out_dir`  | `"release"` | Where the site goes. Keep the default if you write pages as HTML       |

`vapor_dep` is what `b.dependency("vapor", ...)` gave you, and `generate` is the option `-Dgenerate`. The quickest way to get all of it right is to make a new app with `metal vapor create` and copy its `build.zig`.

### Without Metal

Metal only calls Zig, so you can do that yourself:

%zig build release --release=small

Add `-Dgenerate=true` for what `-g` does.

{#updating-vapor}

## Moving to a Newer Vapor

%metal vapor update

This moves the app in this folder to Vapor's newest version. It changes `build.zig.zon` and nothing else. If your app follows a branch, it gets the newest commit of that branch.

To move to something else, name it. It can be a version, a branch or a commit:

%metal vapor update 4.6.0

- It never goes back to an older version, unless you name that version.
- An app fixed to one commit has to be told once what to follow: `metal vapor update main`.
- An app that uses a Vapor on your own disk is not changed. Update it there.

When the first number of the version goes up, your code may need changes. Vapor's [changelog](https://github.com/senet-toolbox/vapor/blob/main/CHANGELOG.md) lists them. Many are only new names, and Vapor can write those for you. Run this in a copy of Vapor's repository:

%zig build migrate -- ../my-app/src --write

Leave out `--write` to see what it would change.

`metal upgrade` is something else: it updates Metal itself.

{#quick-rebuilds}

## Quick Builds While You Work

`metal vapor run` keeps Zig running, and rebuilds only what your change touches. New apps have this. In an older app, add one line to `build.zig`, after `exe` is made:

```zig build in:releasing-dev
@import("vapor").addDevOption(b, exe);
```

This gives your app the option `-Ddev`, which makes the wasm without LLVM. To use it without Metal, leave this running:

%zig build -Ddev -fincremental --watch

- The wasm is larger, and a crash names functions but no lines.
- A release never uses it.
- `-fincremental` is new in Zig. If something looks wrong, restart without it. In `metal vapor run`, press `r` to build from the beginning.

To turn it off for `metal vapor run`, put this in `metal.zon`, next to `build.zig`:

```zon
.{
    .quick_build = false,
}
```
