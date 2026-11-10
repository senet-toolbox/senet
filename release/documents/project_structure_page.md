{#project-structure}

# Project Structure

Project structure in Vapor, is really up to you, by default Vapor, uses the routes directory to hold all the routes.
Vapor, as you know, Web, and more are to come. Other than that, you can create any folder, and import whatever you want, the routes directory is just
used for when we make use of the `@src()` function.

![Diagram](/assets/project_structure.svg)

- The **/src** directory hold `main` and `routes`, and anything else you want to use or create, plus the two modules Vapor requires: `config.zig` (`IconTokens`) and `Theme.zig` (`ThemeTokens` and `Colors`).
- The JS runtime that loads `vapor.wasm` ships with Vapor. `build.zig` installs `bundle.min.js` and `browser.min.js` from the vapor dependency into `zig-out/bin/`, next to the wasm, so the two always come from the same Vapor version.
- **template.html** is the page that loads the runtime (`<script type="module" src="/bundle.min.js">`); releases build their pages from it.

`metal vapor create` sets all of this up.

```zig
// 📁 main.zig
const Vapor = @import("vapor");
const Docs = @import("routes/docs/Docs.zig");
const Users = @import("routes/users/UsersPage.zig");
const Home = @import("routes/home/Page.zig");

// Page initialization
pub export fn init() void {
    Vapor.init(.{});
    Vapor.Page(.{ .route = "/docs" }, Docs.render, null);
    Vapor.Page(.{ .route = "/app/data/:users" }, Users.render, null);

    // Or use @src() for file-based routing
    Home.init(); // registers "/home"
}
```

```zig
// 📁 /routes/home/Page.zig
const Vapor = @import("vapor");
pub fn init() void {
    Vapor.Page(.{ .src = @src() }, render, null);
}

fn render() void {
    Vapor.Text("Home").end();
}
```

{#testing}

## Testing your app

`Vapor.testing.App` renders your pages natively inside `zig build test`, so you can check what they show and fire events at them without a browser:

```zig
const std = @import("std");
const Vapor = @import("vapor");
const app_main = @import("main.zig");

test "the counter counts" {
    var app = try Vapor.testing.App.start(app_main.init);
    defer app.deinit();

    try app.visit("/");
    try app.expectText("count", "0");
    try app.click("increment");          // reaches the Button through its label too
    try app.expectText("count", "1");

    try app.input("name", "Ziggy");      // fires the field's input event
    try app.fire("editor", .keydown, .{ .key = "Enter", .ctrl = true });

    try app.click("about-link");         // links, Vapor.navigate and back are followed
    try std.testing.expectEqualStrings("/about", app.path());
}
```

Elements are found by `.id()`, so give the ones a test touches an id. After each event the page renders again, as in the browser. `app.find(id)` walks the tree and `app.html(allocator)` writes the page as HTML for snapshots. The test module needs `link_libc = true`. Layout, CSS, `fetch`, timers and the hooks the runtime runs on the DOM (`onMount`, `onDestroy`, `onLayout`) need a browser and are not simulated.

End-to-end tests in a real browser should wait until the page is live: after the first render the runtime sets `data-vapor-ready` on `<html>` and fires `vapor:ready` on `window`.

{#releasing}

## Releasing

`addRelease`, from vapor's `build.zig`, builds the site to deploy into `release/`:

```zig
// build.zig
const vapor = @import("vapor");

const release = b.step("release", "Build the site to deploy");
release.dependOn(vapor.addRelease(b, vapor_dep, .{
    .wasm = release_exe, // your app built with .optimize = .ReleaseSmall
    // Prerendered pages, only when asked for (zig build release -Dgenerate=true):
    .generate = if (generate) b.addRunArtifact(generator_exe) else null,
    .copy = &.{"robots.txt"},
}));
```

It empties `release/` first, so pages of removed routes do not linger, writes the pages, runs `wasm-opt` and `brotli` on the wasm when they are installed, and moves the wasm, the JS runtime and the generated CSS to `release/_vapor/` under names that hash their contents (`vapor.1b5450ba33.wasm`). Every page is rewritten to load those names, and `<html data-vapor-wasm>` tells the runtime where the wasm is. A file only gets a new name when it changes, so the host can cache `_vapor/` forever and only revalidate the HTML:

| Path        | Cache-Control                         |
| ----------- | ------------------------------------- |
| `/_vapor/*` | `public, max-age=31536000, immutable` |
| `*.html`    | `no-cache`                            |

Prerendering is opt-in. Without `.generate` the site is client-rendered: `template.html` becomes its one page, `index.html`, so point the host's fallback for paths with no file at `index.html`. With it, every static route is prerendered to `release/<route>/index.html`, dynamic routes render on the client from `release/app.html`, and the fallback is `app.html` (e.g. Netlify `/* /app.html 200`). Unknown paths then render your `/error` page, or the built-in not-found page. The template must load the runtime as `"/bundle.min.js"`.
