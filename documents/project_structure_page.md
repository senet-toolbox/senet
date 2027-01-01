{#project-structure}

# Project Structure

Project structure in Vapor is really up to you. You can create any folder, and import whatever you want. This is what `metal vapor create my-app` starts you with:

```
my-app/
├── src/
│   ├── main.zig          # init(): starts Vapor, registers the pages
│   ├── routes/
│   │   └── Page.zig      # the page at /
│   ├── config.zig        # IconTokens: the icons you use
│   ├── Theme.zig         # ThemeTokens and Colors: your colours
│   └── generator.zig     # writes the pages as HTML, for -Dgenerate
├── assets/               # images, fonts, icons
├── template.html         # the HTML around your app
├── build.zig
└── build.zig.zon         # the version of Vapor, and other packages
```

- **/src** holds your code. Vapor needs two of the files: `config.zig` and `Theme.zig`. See [Theme and Icons](/docs/vapor/concepts/theme-and-icons).
- **/src/routes** holds the pages. The name only matters when you let `@src()` give a page its path, as below.
- **/assets** is where fonts go too. `Vapor.setFonts` lists them, see [Fonts](/docs/vapor/concepts/theme-and-icons#fonts).
- **template.html** is the page that loads the runtime (`<script type="module" src="/bundle.min.js">`); releases build their pages from it.
- The JS runtime that loads `vapor.wasm` ships with Vapor. `build.zig` installs `bundle.min.js` and `browser.min.js` from the vapor dependency into `zig-out/bin/`, next to the wasm, so the two always come from the same Vapor version.

{#adding-pages}

## Adding pages

Every page is registered in `init()`, by its path or by where its file is:

```zig file:main.zig
// 📁 src/main.zig
const std = @import("std");
const Vapor = @import("vapor");

pub export fn init() void {
    Vapor.init(.{});
    @import("routes/Page.zig").init(); // the page at /
    @import("routes/users/Page.zig").init(); // the page at /users
}

// Sends std.log to the browser's console
pub const std_options = std.Options{
    .logFn = Vapor.lib.log,
};
```

```zig file:routes/Page.zig
// 📁 src/routes/Page.zig
const Vapor = @import("vapor");
const Button = Vapor.Button;
const Text = Vapor.Text;

var count: u32 = 0;
var name: []const u8 = "";

pub fn init() void {
    Vapor.Page(.{ .route = "/" }, render, null);
}

fn increment() void {
    count += 1;
}

fn render() void {
    Vapor.Stack().spacing(16).children({
        Button(increment, .{}).id("increment").children({
            Text("Increment").end();
        });
        Text(count).id("count").end();

        Vapor.TextField(.string).id("name").bind(&name).end();
        Text(name).id("greeting").end();

        Vapor.Link(.{ .url = "/users", .aria_label = "Users" }).id("users-link").children({
            Text("Users").end();
        });
    });
}
```

```zig file:routes/users/Page.zig
// 📁 src/routes/users/Page.zig
const Vapor = @import("vapor");

pub fn init() void {
    // The folder in src/routes is the path: /users
    Vapor.Page(.{ .src = @src() }, render, null);

    // Or write the path yourself. This one is /users/42, /users/43, ...
    Vapor.Page(.{ .route = "/users/:id" }, renderUser, null);
}

fn render() void {
    Vapor.Text("Users").end();
}

fn renderUser() void {
    Vapor.Text(Vapor.routeParam("id") orelse "").end();
}
```

[Routing](/docs/vapor/concepts/routing) has the rest.

{#working-on-it}

## Working on it

`metal vapor run` builds the app, serves it, and reloads the page on each change. It rebuilds only what the change touches, as long as `build.zig` has this line, which new apps do:

```zig build in:project-build
// build.zig, after exe is made
@import("vapor").addDevOption(b, exe);
```

`metal vapor update` moves the app to the newest Vapor. It changes `build.zig.zon` and nothing else, so read Vapor's changelog when the major version goes up. All commands are on the [Metal](/docs/metal) page.

{#testing}

## Testing your app

`Vapor.testing.App` renders your pages without a browser, inside `zig build test`, so you can check what they show and fire events at them. This tests the home page above:

```zig
// 📁 src/tests.zig
const std = @import("std");
const Vapor = @import("vapor");
const app_main = @import("main.zig");

test "the home page" {
    var app = try Vapor.testing.App.start(app_main.init);
    defer app.deinit();

    try app.visit("/");
    try app.expectText("count", "0");
    try app.click("increment");
    try app.expectText("count", "1");

    try app.input("name", "Ziggy"); // types into the field
    try app.expectText("greeting", "Ziggy");

    try app.click("users-link"); // links, Vapor.navigate and back are followed
    try std.testing.expectEqualStrings("/users", app.path());
}
```

`zig build test` needs a step for it. In the `build.zig` of a new app, add it at the end of `build()`:

```zig build in:project-build-test
// 📁 build.zig
const tests = b.addTest(.{
    .root_module = b.createModule(.{
        .root_source_file = b.path("src/tests.zig"),
        .target = b.graph.host, // this computer, not the browser
        .optimize = .debug,
        .link_libc = true,
        .imports = appFor(b, b.graph.host, .debug, options).imports,
    }),
});
b.step("test", "Run the tests").dependOn(&b.addRunArtifact(tests).step);
```

Elements are found by `.id()`, so give the ones a test touches an id. After each event the page renders again, as in the browser. `app.fire("editor", .keydown, .{ .key = "Enter", .ctrl = true })` fires any other event, `app.find(id)` gives you an element, and `app.html(allocator)` writes the page as HTML for snapshots. Layout, CSS, `fetch`, timers and the hooks the runtime runs on the DOM (`onMount`, `onDestroy`, `onLayout`) need a browser and are not simulated.

End-to-end tests in a real browser should wait until the page is live: after the first render the runtime sets `data-vapor-ready` on `<html>` and fires `vapor:ready` on `window`.

{#releasing}

## Releasing

`metal vapor release` makes the site to upload, in `release/`. Add `-g` to write every route's page as HTML too. [Releasing](/docs/vapor/concepts/releasing) says what is in it, how to set up the host, and what an older app needs in its `build.zig`.

{#other-systems}

## A Mac app

The same project can build a Mac app: `metal vapor run --mac` shows it in a window. See [Mac Apps](/docs/vapor/concepts/mac-apps).
