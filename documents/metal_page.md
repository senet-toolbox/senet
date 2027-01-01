{#metal}
# Metal

Metal is the command line tool for the toolbox. It creates apps, runs them while you develop, builds what you deploy, and updates Vapor.

{#install}
## Install

%curl -fsSL https://raw.githubusercontent.com/senet-toolbox/metal/main/install.sh | sh

You need **Zig 0.17**, on macOS or Linux. The script checks the download, and puts `metal` in `~/.local/bin`. It does not need sudo.

Run `metal doctor` to see if anything is missing. `wasm-opt` and `brotli` make a release smaller; you need them only for that.

To get a newer Metal later:

%metal upgrade

{#quickstart}
## Quickstart

%metal vapor create my-app

%cd my-app

%metal vapor run --open

The app is now at `http://127.0.0.1:5173`. Change a file, and the page reloads.

To start from a complete app instead, name one of the [examples](/examples):

%metal vapor create my-board --example task-board

{#commands}
## Commands

A command names the framework first: `metal vapor run`. For servers, see [Reverb](#reverb).

| Command | What it does |
|---|---|
| `metal vapor create my-app` | Makes a new app, in a new folder |
| `metal vapor create my-app --example notes` | The same, from an [example](/examples) |
| `metal vapor run` | Builds, serves and watches the app, and reloads the page |
| `metal vapor build` | Builds once |
| `metal vapor release` | Makes the site to deploy |
| `metal vapor update` | Moves the app to the newest Vapor |
| `metal vapor add vaporize` | Adds a package |
| `metal vapor gen page About` | Writes a file from a template |
| `metal doctor` | Checks your tools |
| `metal clean` | Removes what Zig built |
| `metal upgrade` | Updates Metal itself |
| `metal version` | Shows the version |
| `metal help` | Shows help |
| `metal vapor help` | Shows more, with every option |

`metal vapor add` knows `vapor`, `vaporize` and `opaque-ui`.

{#run}
## Running Your App

`metal vapor run` shows a note in the corner of the page while it builds, and when a build fails. Until the next good build, the page shows the last one that worked.

| Option | What it does |
|---|---|
| `-p 8080` | The port. Without it, 5173 or the next free one |
| `--open` | Opens the browser |
| `--host 0.0.0.0` | Lets other devices on your network open the app |
| `-r` | A release build |
| `-g` | Prerenders the pages |
| `-s` | Serves the release you made |
| `--mac` | Shows the app in a Mac window |

Use `--host` only on a network you trust: the server has no login, and serves the files of your project.

Rebuilds are quick because Metal keeps Zig running, and only what you changed is built again. New apps are set up for that. An older app needs one line in its `build.zig`; see [Releasing](/docs/vapor/concepts/releasing).

{#release}
## Releasing a Site

%metal vapor release

This makes the whole site in `release/`, ready to upload to any host for static files. There is no server to run. Add `-g` to also write every page as HTML.

[Releasing](/docs/vapor/concepts/releasing) explains what is in the folder, and what your host must do.

{#update}
## Updating Vapor

%metal vapor update

This moves the app in the current folder to the newest Vapor. If the app follows a branch, it gets that branch's newest commit. You can also name a version, a branch or a commit:

%metal vapor update 4.6.0

Only `build.zig.zon` changes. Read Vapor's changelog before you move to a new major version.

{#gen}
## Generating Files

%metal vapor gen page About

| Type | Where it goes |
|---|---|
| `page` | `src/routes/` |
| `component` | `src/components/` |
| `card` | `src/components/` |
| `button` | `src/components/` |
| `fetch` | `src/components/` |

Each file says at the top how to use it. `-o src/other/Name.zig` writes it somewhere else, `--dry-run` only shows what would be written, and `-f` replaces a file that is there.

{#mac}
## Mac Apps

Experimental. The same app runs in a Mac window, without a browser:

%metal vapor run --mac

`metal vapor release --mac` makes a signed `.app` to share. See [Mac Apps](/docs/vapor/concepts/mac-apps).

{#reverb}
## Reverb

%metal reverb create my-server

%cd my-server

%metal reverb run

A Reverb app is its own server, so Metal builds it, starts it, and starts it again after each change.

| Command | What it does |
|---|---|
| `metal reverb run -p 3000` | Gives the server its port, in the `PORT` variable |
| `metal reverb gen crud Todos` | Writes `src/handlers/Todos.zig` |
| `metal reverb add pg-orm` | Adds a [package](/docs/reverb/concepts/packages) |
| `metal reverb update` | Moves the server to the newest Reverb |
| `metal reverb release` | Makes the program to deploy, in `zig-out/bin/` |

`gen` knows `handler`, `crud`, `middleware` and `websocket`. `release --target x86_64-linux-musl` builds for a Linux server.

A new server reads `PORT`. If yours does not, `-p` does nothing. `--host` is only for Vapor; a server has its host in its [settings](/docs/reverb/concepts/configuration).

The [Quickstart](/docs/reverb/concepts/quickstart) explains the code.

{#settings}
## Settings

Put a `metal.zon` in the app's folder to change the defaults. Everything in it is optional, and an option on the command line wins over it.

```zon
.{
    .port = 5173,
    .host = "127.0.0.1",
    // Instead of `zig build`, for the first build and after each change.
    .build_command = .{ "zig", "build", "-Dfoo" },
    // For a backend with more than one program in zig-out/bin.
    .run_command = .{"zig-out/bin/my-server"},
    // `false` runs the whole `zig build` after each change.
    .quick_build = true,
}
```

{#exit-codes}
## In Scripts

| Code | Meaning |
|---|---|
| `0` | It worked |
| `1` | The command ran and failed |
| `2` | The command was wrong |
| `130` | You stopped it with Ctrl-C |

So `metal vapor release && ./deploy.sh` deploys only a release that worked.
