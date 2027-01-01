# Vapor Framework — Complete Reference

> **You are an expert assistant for the Vapor framework.** Vapor is a frontend UI framework written in Zig that compiles to WebAssembly and runs in the browser. You write no JavaScript, no JSX and no templates: you write Zig, it compiles to WASM, and the small JS runtime that ships with Vapor applies its changes to the page. Use this reference to answer any question about building with Vapor. Always provide working code examples using correct Vapor patterns, and only use calls that are in this reference.

**About the samples:** they use the theme tokens a new app has (`.text`, `.background`, `.tint`). Any other `.palette(...)` token, and any icon but `.motherboard`, has to be added to the app first: see THEMES and ICONS AND FONTS. Names such as `Text`, `Box` and `Button` stand for `const Text = Vapor.Text;` and so on at the top of the file.

---

## CRITICAL RULES FOR CODE GENERATION

These rules must be followed in ALL generated Vapor code. Violating any of them produces broken or incorrect output.

### Rule 1: State lives at module level
All mutable state MUST be declared as module-level `var`. Never declare state inside `render()` or inside `.children({})` blocks. Variables inside render start over on every render.

```zig
const Task = struct { title: []const u8 };

// ✅ CORRECT — state outside render persists between renders
var counter: i32 = 0;
var name: []const u8 = "";
var tasks: Vapor.Array(Task) = undefined; // filled in init(), see Rule 5

fn increment() void { counter += 1; }

fn render() void {
    Button(increment, .{}).children({ Text("+").end(); });
    Text(counter).end(); // reads module-level state
}
```

```zig
// ❌ WRONG — state inside render starts over on every render
fn render() void {
    var counter: i32 = 0;
    counter += 1; // BUG: always shows 1
    Text(counter).end();
}
```

### Rule 2: Arena lifetime discipline
| Arena      | Lifetime           | Use for                                    |
|------------|--------------------|--------------------------------------------|
| `.frame`   | Two renders        | Temp strings, formatted text, filter copies |
| `.view`    | Until route change | Page-specific data                          |
| `.persist` | Entire session     | App state, component instances, user data   |

If data is stored in a `.persist` array, all strings/pointers inside must also be `.persist` allocated. Mismatched lifetimes = dangling pointers.

```zig
const Todo = struct { text: []const u8 };
var todos: Vapor.Array(Todo) = undefined;

pub fn init() void {
    todos = Vapor.array(Todo, .persist);
}

fn addTodo(input: []const u8) void {
    // ✅ CORRECT — both array and string use .persist
    const text = Vapor.arena(.persist).dupe(u8, input) catch return;
    todos.append(.{ .text = text }) catch return;

    // ❌ WRONG — freed two renders later, while todos still points to it:
    // const text = Vapor.arena(.frame).dupe(u8, input) catch return;
}
```

### Rule 3: Copy strings from TextField
TextField's `input_text` slice points to a reusable internal buffer. Always copy before storing.

```zig
var input_text: []const u8 = ""; // bound with TextField(.string).bind(&input_text)
var saved: []const u8 = "";

fn saveInput() void {
    // ❌ WRONG — points into the field's reusable buffer:
    // saved = input_text;

    // ✅ CORRECT — copy to persistent memory
    saved = Vapor.arena(.persist).dupe(u8, input_text) catch return;
    input_text = ""; // clears the field
}
```

### Rule 4: .end() required on leaf elements
Inside `.children({})` blocks, every leaf element (Text, Image, TextField, Icon, etc.) MUST be terminated with `.end()`. Containers use `.children({})` instead.

### Rule 5: Init order matters
```
0. Vapor.init(.{})    — always first
1. Themes and fonts   — Vapor.setGlobalStyleVariables(...), Vapor.setFonts(...)
2. Animations         — .build() each one
3. Library inits      — such as Opaque.new() of the opaque-ui package
4. Data stores        — Vapor.array(...), allocations
5. Page registration  — Vapor.Page(.{ .route = "/" }, render, deinit)
```

### Rule 6: Overlays render last
Sheets, Alerts, Toasts, Modals — any overlay component MUST be rendered at the end of the render tree for correct z-ordering.

### Rule 7: Conditional rendering — use wrapper elements and `.id()`
Vapor names each element from its type and its position among its siblings. Use a wrapper `Box()` around conditional elements to avoid sibling ID shifts in the virtual tree:

```zig in:learn_via_llm-ui
// ✅ CORRECT — Box wrapper keeps tree stable
Box().children({
    if (show_modal) {
        Modal.render();
    }
});
```

Give anything that can move an explicit `.id()` (rows of a list that can reorder, elements after a conditional sibling). Give each **branch that renders different content in one place** (a tab's panel, a wizard step) its own `.id()` on its root, so its content is built fresh instead of the old branch's elements being restyled into it. The id is also the DOM id, so it must be unique on the page.

```zig in:learn_via_llm-ui
Stack().id(@tagName(tab)).children({   // a name per tab
    switch (tab) {
        .profile => ProfilePanel(),
        .billing => BillingPanel(),
    }
});
```

### Rule 8: The .children({}) block is real Zig
Inside `.children({})`, you can use any Zig control flow: `if`, `for`, `switch`, `while`. This is not a template language.

```zig in:learn_via_llm-ui
Stack().children({
    for (items) |item| {
        if (!item.visible) continue;
        switch (item.status) {
            .active => Text("Active").font(14, 500, .hex("#22c55e")).end(),
            .pending => Text("Pending").font(14, 500, .hex("#f59e0b")).end(),
            .failed => Text("Failed").font(14, 500, .hex("#ef4444")).end(),
        }
    }
});
```

---

## SETUP & QUICKSTART

```bash
curl -fsSL https://raw.githubusercontent.com/senet-toolbox/metal/main/install.sh | sh
metal vapor create my-app
cd my-app && metal vapor run --open
```

Visit `localhost:5173` to see your app running. Vapor needs **Zig 0.17.0**.

An app provides two modules vapor imports: `config` (`IconTokens`, see ICONS AND FONTS) and `theme` (`ThemeTokens` and `Colors`, see THEMES). `metal vapor create` sets both up, plus the JS runtime (`bundle.min.js`) installed next to the wasm from the same vapor version.

The framework comes right after `metal`: `metal vapor create my-app`, not `metal create vapor my-app`.

| Command, in the app's folder | Does |
|------------------------------|------|
| `metal vapor run` | Serves the app and reloads the page after each change (`--open`, `--port 3000`, `--host 0.0.0.0` for a phone on the same network) |
| `metal vapor gen page About` | Writes `src/routes/About.zig`; call its `init()` from `src/main.zig`. Also `component`, `card`, `button`, `fetch` |
| `metal vapor build` | Builds once |
| `metal vapor release` | Builds the site to deploy, in `release/` (see RELEASING) |
| `metal vapor update` | Moves the app to vapor's newest version; `metal vapor update 4.6.0` to a certain one |
| `metal doctor` | Checks the toolchain |
| `metal upgrade` | Updates metal itself |

**Quick rebuilds:** `metal vapor run` rebuilds only what a change touches, without LLVM. That needs one line in `build.zig`, which new apps have:

```zig build in:learn_via_llm-build
// build.zig, after exe is made
@import("vapor").addDevOption(b, exe);
```

It adds the option `-Ddev`. Without metal: `zig build -Ddev -fincremental --watch`. It is for development only: the wasm is larger, and a release build ignores it.

**Key facts:**
- No special syntax — standard Zig programming
- Pages can be prerendered as HTML (`-g`), which the wasm takes over once it has loaded
- The UI logic runs in WebAssembly; the JS runtime only applies the changes to the DOM

---

## RELEASING

`metal vapor release` makes the site to deploy in `release/`: the wasm built small, run through `wasm-opt` and `brotli` when they are installed, and the wasm, JS runtime and CSS under `release/_vapor/` with names that change with their contents. `metal vapor release -g` also writes every static route as HTML (`release/<route>/index.html`). Dynamic routes such as `/user/:id` always render on the client.

| Host setting | Without `-g` | With `-g` |
|--------------|--------------|-----------|
| A path that has no file is answered with | `index.html` | `app.html` |
| `Cache-Control` of `/_vapor/*` | `public, max-age=31536000, immutable` | the same |
| `Cache-Control` of `*.html` | `no-cache` | the same |

The command runs the `release` step of `build.zig`, which new apps have. In an app without it, `metal vapor release` only makes `zig-out/release/vapor.wasm`. Add the step like this:

```zig build in:learn_via_llm-build
// build.zig — @import("vapor") is vapor's build script here
const vapor = @import("vapor");
const release = b.step("release", "Build the site to deploy");
release.dependOn(vapor.addRelease(b, vapor_dep, .{
    .wasm = release_exe, // your app built with .optimize = .small
    .generate = if (generate) b.addRunArtifact(generator_exe) else null, // prerender, optional
    .copy = &.{"robots.txt"}, // files for the site's root
}));
```

- `release/` is emptied first: put files to keep in `.copy`, not in the folder.
- `template.html` must load the runtime as `/bundle.min.js`, as a new app's does.
- Zig 0.17 names the optimize modes `.debug`, `.small`, `.safe` and `.fast`.
- Prerendered pages are visible before the wasm loads; once live, the runtime sets `data-vapor-ready` on `<html>` and fires `vapor:ready` on `window`. End-to-end tests should wait for it.
- A playground frame (`<html data-vapor-boot="playground">`) runs a build its parent posts via `Vapor.Wasm.runPlaygroundWasm(url.ptr, url.len)` and renders that build's `/` page.

---

## MAC APPS (EXPERIMENTAL)

The same app also runs in a Mac window, drawn with AppKit views, without a browser. New apps are set up for it.

| Command | Does |
|---------|------|
| `metal vapor run --mac` | Shows the app in a window and restarts it after each change |
| `metal vapor build --mac` | Builds `zig-out/macos/<name>` |
| `metal vapor release --mac` | Makes the `.app`, signs it, has Apple approve it and zips it, in `zig-out/macos/`. `--no-sign` makes one for this Mac only |

Without metal: `zig build macos` and `zig build run-macos`. They come from `addMacApp` in `build.zig`:

```zig build in:learn_via_llm-build
_ = @import("vapor").addMacApp(b, .{
    .name = "my_app",
    .title = "My App",
    .root_source_file = b.path("src/main.zig"),
    .config = b.path("src/config.zig"),
    .theme = b.path("src/Theme.zig"),
    .optimize = optimize,
    // What the window cannot get from a server or template.html:
    .files = &.{ "assets/fonts", "assets/logo.svg" }, // for setFonts and Graphic
    .base_url = "https://example.com", // where Vapor.fetch("/api/users", ...) goes
    // Packages the app imports besides vapor, theme and config:
    .imports = &.{.{ .name = "vaporize", .from = .{ .package = "vaporize" } }},
    // Needed for release --mac:
    .bundle = .{
        .id = "com.example.my-app", // never change it: settings are kept under it
        .version = "1.2.0",
        .icon = b.path("macos/icon.png"), // square PNG, 1024 pixels or more
    },
});
```

**Do not use these in an app that must run in a Mac window**, they do nothing there: `Image`, `Html`, `Table`, `Video`, `Iframe`, canvas; `.inlineStyle(...)` and CSS rules for a `.class(...)`; `.blur`, text shadows and 3D rotation; cookies, `addGlobalListener`, `Element.listen`, `.createDraggable`, `evt.formData` and your own JS `extern fn`s. Use `Graphic` for pictures in SVG, the typed style calls, and `.bind` for forms.

Signing needs a "Developer ID Application" certificate and a notary login, once: `xcrun notarytool store-credentials metal --team-id TEAM123456 --apple-id you@example.com`.

---

## ZIG SYNTAX FOR WEB DEVELOPERS

### Variables

```zig
// Mutable (like let in JS)
var count: i32 = 0;
var name: []const u8 = "hello";

// Immutable (like const in JS)
const max_size: i32 = 100;
const title: []const u8 = "my app";
```

### Functions

```zig
fn sayHello() void {
    // void means "returns nothing"
}

fn add(a: i32, b: i32) i32 {
    return a + b;
}
```

### Strings

`[]const u8` means "string". It's a slice of bytes (pointer + length).

```zig
// A string is a slice, so a variable can hold any text
var greeting: []const u8 = "hello";
const url: []const u8 = "/home";

// Zig infers the type of a const. Give a `var` string its type: without it,
// the variable only takes strings of the same length.
const title = "my app";

// Indexing and slicing:
const hello_world: []const u8 = "hello world";
const first_letter = hello_world[0];      // 'h'
const first_three = hello_world[0..3];    // "hel"
```

### If / Else

```zig in:learn_via_llm-ui
if (count > 10) {
    // do something
} else if (count > 5) {
    // do something else
} else {
    // fallback
}

// Inline if expression (no ternary operator in Zig):
const flag = if (is_active) "America" else "Denmark";

// ❌ Ternary does NOT exist:
// const flag = is_active ? "America" : "Denmark";  // COMPILE ERROR
```

### Loops

```zig in:learn_via_llm-ui
// Value only
for (items) |item| {
    Text(item.name).end();
}

// Index only
for (0..items.len) |i| {
    Text(i).end();
}

// Both value AND index (note the 0.. is REQUIRED for index capture)
for (items, 0..) |item, i| {
    Button(deleteItem, .{i}).children({
        Text(item.name).end();
    });
}

// ❌ WRONG — can't capture index without 0.. — won't compile:
// for (items) |item, i| {}

// While loop
var n: usize = 0;
while (n < 10) : (n += 1) {
    // ...
}
```

### Structs (like objects)

```zig
const User = struct {
    name: []const u8,
    age: u32,
};

const user = User{ .name = "alice", .age = 30 };
const username = user.name;
```

### Anonymous Structs (dot-brace pattern)

This pattern is used everywhere in Vapor:

```zig
const Options = struct { count: u32, name: []const u8 };

// Zig takes the type from where the value goes:
const options: Options = .{ .count = 12, .name = "test" };

// JavaScript equivalent:
// { count: 12, name: "test" }
```

### Printing / Debugging

```zig in:learn_via_llm-ui
std.log.info("hello", .{});                         // info level
std.log.debug("count is: {d}", .{count});           // {d} = digit/number
std.log.debug("name is: {s}", .{name});             // {s} = string
std.log.err("failed: {t}", .{error.OutOfMemory});   // {t} = name of an error or enum tag
std.log.info("items: {any}", .{items});             // {any} = any type
Vapor.print(.info, "count is: {d}", .{count});      // Vapor's helper: level first (.err/.warn/.info/.debug)
```

Route `std.log` to the browser console by making `Vapor.lib.log` the app's log function (in `main.zig`); anything else Zig writes to stdout/stderr, a panic's message included, also reaches the console:

```zig
pub const std_options = std.Options{ .logFn = Vapor.lib.log };
```

### What You Can Ignore (for now)

These exist but you won't need them to build UIs:
- `comptime` — Vapor uses internally; you don't have to
- allocators / arenas — Vapor manages memory for you (use Vapor.arena())
- pointers (`*T`) — only needed for Instance components
- error unions (`!T`) — Vapor handles errors internally
- optionals (`?T`) — learn when you need it

### Quick Reference: JS → Zig

| JavaScript               | Zig                              |
|--------------------------|----------------------------------|
| `let x = 0`             | `var x: i32 = 0`                |
| `const x = 0`           | `const x: i32 = 0`              |
| `"hello"`               | `"hello"` (fits a `[]const u8`) |
| `function fn() {}`      | `fn name() void {}`             |
| `console.log(x)`        | `std.log.info("{d}", .{x})`     |
| `for (const x of arr)`  | `for (arr) \|x\|`               |
| `{ key: value }`        | `.{ .key = value }`             |
| `x ? a : b`             | `if (x) a else b`               |
| `obj.method()`          | `obj.method()`                   |
| `// comment`            | `// comment`                     |
| `arr.map(fn)`           | `for (arr) \|x\| { fn(x); }`   |
| `arr.filter(fn)`        | manual loop + append             |

---

## APPLICATION ENTRY POINT

```zig
// src/main.zig
const std = @import("std");
const Vapor = @import("vapor");
const Theme = @import("theme");
const Text = Vapor.Text;
const Button = Vapor.Button;

// This is called once when the WASM file loads
pub export fn init() void {
    Vapor.init(.{});

    // A new app does not do this. Without it every .palette(...) colour is missing.
    Vapor.setGlobalStyleVariables(.{ .themes = &.{
        .{ .name = "light", .theme = Theme.Light, .default = true },
        .{ .name = "dark", .theme = Theme.Dark },
    } });

    // Register routes
    Vapor.Page(.{ .route = "/" }, Home, null);
    Vapor.Page(.{ .route = "/about" }, About, aboutDeinit);
    Vapor.Page(.{ .route = "/user/:id" }, UserPage, null);  // dynamic route
}

// std.log in the browser console
pub const std_options = std.Options{ .logFn = Vapor.lib.log };

var counter: u32 = 0;
fn increment() void { counter += 1; }

fn Home() void {
    Button(increment, .{}).children({
        Text("Increment").end();
    });
    Text(counter).end();
}

fn About() void {
    Text("About Page").end();
}

fn aboutDeinit() void {
    // Called when navigating away from /about
    std.log.debug("Leaving about page", .{});
}

fn UserPage() void {
    Text(Vapor.routeParam("id") orelse "nobody").end(); // "42" on /user/42
}
```

- `pub export fn init()` — called once when WASM loads; `export` gives the JS runtime access, `pub` the static generator and tests
- `Vapor.init(.{})` — initializes the framework; call it first
- In a new app each page is a file with its own `pub fn init()` that calls `Vapor.Page`, and `main.zig` calls it: `@import("routes/Page.zig").init();`
- `Vapor.reportErrors(.{ .url = "/errors/report", .release = "1.4.2", .environment = "production" })` — optional, after `Vapor.init`: when the app panics or traps, the JS runtime POSTs a JSON crash report (error, stack, element, route, last 20 events) to `url`, in the shape [reverb-errors](https://github.com/senet-toolbox/reverb-errors) records. Off until called; at most 10 reports per page.
- `Vapor.Page(config, renderFn, deinitFn)` — registers a route. Of two pages with the same route, the last one registered shows
- `pub` marks functions callable from other Zig files; `export` makes them callable from JS
- To work with your own JS: `export fn` is a Zig function JS calls, `extern fn` is a JS function Zig calls

---

## THE RENDER LOOP & STATE

The function passed to `Page(...)` is called every time Vapor updates the UI: after an event, a timeout or a response, not continuously. Think of it as "render() gets called fresh each time we need to update."

This is why variables inside render reset:

```zig
// ❌ WRONG — starts over on every render
fn render() void {
    var count: usize = 0;
    count += 1;
    Text(count).end();  // Always 1!
}
```

```zig
// ✅ CORRECT — persists between renders
var count: usize = 0;

fn render() void {
    Text(count).end();  // Shows actual count
}
```

### Convention: init() + render()

```zig file:routes/Page.zig
// src/routes/Page.zig
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;

var text: []const u8 = "";

pub fn init() void {
    text = "Welcome to Vapor!";           // Initialize data (runs once)
    Vapor.Page(.{ .route = "/" }, render, null);
}

fn render() void {
    // Declare UI (runs on every update)
    Box().children({
        Text(text).end();
    });
}
```

`src/main.zig` calls it once: `@import("routes/Page.zig").init();`

Vapor separates data from UI. Everything inside `render()` is UI that runs on updates. Everything outside `render()` persists. Functions outside render (event handlers) can be called multiple times, but module-level variables maintain their values.


---

## CORE COMPONENTS — COMPLETE REFERENCE

**⚠️ LAYOUT REMINDER: Box() = horizontal row. Stack() = vertical column. Use Stack() for most page layouts.**

### Text & TextFmt

```zig in:learn_via_llm-ui
// Basic text
Text("Hello World").end();
Text(counter).end();                           // Numbers auto-convert
Text(status).end();                            // Enums show their tag's name
Text(name).end();                              // String variables

// Styled text
Text("Styled")
    .font(18, 700, .palette(.text))      // size, weight, color
    .fontFamily("Montserrat")
    .fontStyle(.italic)
    .textDecoration(.underline)
    .ellipsis(.dot)                            // Truncate with "..."
    .end();

// Formatted text with values
TextFmt("Count: {d}", .{counter}).end();
TextFmt("Hello {s}!", .{name}).end();
TextFmt("Page {d} of {d}", .{ current, total }).end();
TextFmt("{d} item{s}", .{ count, if (count == 1) "" else "s" }).end();
```

### Box (Generic Flex Container — HORIZONTAL by default)

```zig
// Basic container — children appear LEFT-TO-RIGHT (Row() is the same as Box())
Box().children({
    Text("Left").end();
    Text("Right").end();
});

// Make it vertical
Box().direction(.column).children({
    Text("Top").end();
    Text("Bottom").end();
});

// Fully styled
Box()
    .layout(.center)
    .direction(.column)
    .spacing(16)
    .padding(.all(20))
    .background(.palette(.background))
    .border(.round(.hex("#d4d4d8"), .all(8)))
    .shadow(.card(.hex("#00000011")))
    .children({
        Text("Child 1").end();
        Text("Child 2").end();
    });

// With style struct. In a Style, the shadow field is new_shadow (see STYLING)
const card_style = Vapor.Style{
    .layout = .center,
    .padding = .all(16),
    .visual = .{
        .background = .white,
        .border = .round(.hex("#e2e8f0"), .all(12)),
        .new_shadow = .card(.hex("#00000011")),
    },
};

Box().style(&card_style).children({
    Text("In a card").end();
});
```

### Stack (Vertical Container — COLUMN direction)

**Use Stack for most layouts.** It's the most common container.

```zig
// Items stack vertically
Stack().spacing(8).width(.percent(100)).children({
    Text("Item 1").end();
    Text("Item 2").end();
    Text("Item 3").end();
});

// Page layout
Stack().width(.percent(100)).height(.percent(100)).spacing(24).padding(.all(24)).children({
    Text("Page Title").font(28, 700, .palette(.text)).end();
    // content...
});
```

### Center

```zig
Center().height(.percent(100)).children({
    Text("Centered Content").end();
});

// Full page centered content
Center().width(.percent(100)).height(.percent(100)).background(.hex("#f0f0f0")).children({
    Stack().width(.px(500)).padding(.all(32)).spacing(16).children({
        Text("Welcome").font(32, 700, .black).end();
    });
});
```

### Button

```zig
// Button ALWAYS takes two arguments: the handler and a tuple of its args.
// No args → pass an empty tuple .{}
var counter: u32 = 0;
fn handleClick() void { counter += 1; }

// With args — they are passed to the handler
var names: Vapor.Array([]const u8) = undefined; // filled in init()
fn deleteName(index: usize) void {
    _ = names.orderedRemove(index);
}
fn rename(index: usize, new_name: []const u8) void {
    names.items[index] = new_name;
}

fn render() void {
    Button(handleClick, .{}).children({
        Text("Click Me").end();
    });

    for (names.items, 0..) |name, i| {
        Text(name).end();
        Button(rename, .{ i, "Zoe" }).children({ Text("Rename").end(); });
        Button(deleteName, .{i}).children({ Text("Delete").end(); });
    }

    // Styled button. A button has no background or border until you give it one.
    Button(handleClick, .{})
        .padding(.xy(24, 12))
        .background(.palette(.tint))
        .border(.round(.transparent, .all(8)))
        .pointer()
        .hoverScale()
        .focusRing(.palette(.tint))   // ring while focused from the keyboard
        .children({
            Text("Submit").font(16, 600, .palette(.background)).end();
        });
}

// CRITICAL: the handler gets exactly the args in the tuple — no event
// Button(fn, .{})      → fn() void
// Button(fn, .{a})     → fn(A) void
// Button(fn, .{a, b})  → fn(A, B) void
// Button(fn)           → ❌ DOES NOT COMPILE (the tuple is required)
// Button renders <button type="button">; inside a Form use SubmitButton() to submit.
```

### TextField

| Input type               | Shows             | `.bind` a pointer to |
|--------------------------|-------------------|----------------------|
| `TextField(.string)`     | Regular text      | `[]const u8`         |
| `TextField(.int)`        | Integer           | an integer           |
| `TextField(.float)`      | Decimal number    | a float              |
| `TextField(.password)`   | Password (hidden) | `[]const u8`         |
| `TextField(.email)`      | Email             | `[]const u8`         |
| `TextField(.telephone)`  | Phone number      | `[]const u8`         |
| `TextField(.date)`       | Date              | `[]const u8`         |

```zig
var input_text: []const u8 = "";
var code: []const u8 = "";
var age: i32 = 0;

// onChange(fn, args) — the event comes last
fn handleChange(evt: *Vapor.Event) void {
    std.log.debug("Changed: {s}", .{evt.text()});
}

// Submit on Enter
fn handleKeyDown(evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Enter")) {
        evt.preventDefault();
        std.log.info("Submitted: {s}", .{input_text});
    }
}

// With args (e.g., form ID) — they are a tuple, the event is appended
fn handleKeyCtx(form_id: u32, evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Enter")) std.log.info("Form {d}", .{form_id});
}

fn render() void {
    TextField(.string)
        .bind(&input_text)
        .placeholder("Enter text...")
        .width(.percent(100))
        .padding(.all(12))
        .border(.round(.hex("#d4d4d8"), .all(8)))
        .onChange(handleChange, .{})
        .onEvent(.keydown, handleKeyDown, .{})
        .end();

    TextField(.int).bind(&age).onEvent(.keydown, handleKeyCtx, .{@as(u32, 1)}).end();

    // Any other HTML attribute: inputmode, autocomplete, enterkeyhint, ...
    TextField(.string)
        .bind(&code)
        .attribute("inputmode", "numeric")
        .attribute("autocomplete", "one-time-code")
        .focusRing(.palette(.tint)) // a text field shows it however it gets focus
        .end();
}
```

> ⚠️ **`TextField` and `TextArea` have fewer calls than other elements.** They do NOT have `.hover`, `.transition`, `.transform`, `.scale`, `.opacity`, `.hidden`, `.minWidth`, `.maxWidth`, `.minHeight`, `.maxHeight`, `.responsive`, `.hideOn`, `.showOn`, `.borderStyle`, `.classFmt`, `.morph`, `.cycle`, `.onUpdate`, `.onDestroy` and `.onResize`: those do not compile. Put the field in a `Box` that has them and give the field `.width(.percent(100))`. They do have `.hoverBackground`, `.hoverText`, `.hoverScale`, `.duration`, `.focusVisible`, `.focusRing`, `.style`, `.class` and `.attribute`. Only they have `.bind`, `.placeholder`, `.required(true)`, `.caret` and `.resize`.

### TextArea

```zig
var textarea_text: []const u8 = "";

TextArea()
    .bind(&textarea_text)
    .width(.percent(100))
    .height(.px(200))
    .padding(.all(12))
    .border(.round(.hex("#d4d4d8"), .all(8)))
    .resize(.none)
    .fontFamily("monospace")
    .end();
```

### Link & RedirectLink

```zig
// Internal navigation (SPA-style, no page reload)
Link(.{ .url = "/about" }).children({
    Text("Go to About").end();
});

// External link
Link(.{ .url = "https://vapor.dev" })
    .textDecoration(.none)
    .children({
        Text("Visit Vapor").end();
    });

// Redirect link (always a full page load)
RedirectLink(.{ .url = "/about" }).children({
    Text("Redirect to About").end();
});

// Icon-only link: give it an accessible name
Link(.{ .url = "/", .aria_label = "Home" }).children({
    Icon(.motherboard).end();
});
```

A `Link` to another page opens it at the top, like a page load; a link to a `#hash` scrolls to that element. Modified clicks (new tab) and other origins behave as normal links.

### Image

```zig
Image(.{ .src = "/images/logo.png", .alt = "Company logo" })
    .width(.px(200))
    .border(.round(.transparent, .all(8)))
    .aspectRatio(.landscape)      // .square (1/1), .portrait (3/4), .landscape (16/9); see SIZING
    .end();
```

### Icon

```zig
Icon(.motherboard).end(); // the only icon a new app has
Icon(.search).end();      // the others are yours to add: see ICONS AND FONTS
Icon(.plus).font(24, 300, .palette(.tint)).end();
Icon(.home).font(20, 400, .palette(.text)).end();
```

Icon names are checked at compile time. An icon is a letter of an icon font, so size and colour it like text.

### Label & Code

```zig
Label("Email Address").end();
Label("Password").font(14, 500, .palette(.text)).end();

Code("const x = 42;").end();
Code("npm install vapor")
    .padding(.xy(8, 4))
    .background(.hex("#f4f4f5"))
    .border(.round(.hex("#d4d4d8"), .all(4)))
    .fontSize(14)
    .end();
```

### Heading & Html

```zig
Heading(1, "Main Title").end();    // h1
Heading(2, "Section").end();       // h2

Html(
    \\<strong style="color: rgb(var(--tint))">Bold</strong>
    \\and <em>italic</em> text.
).end();
```

### List & ListItem

```zig in:learn_via_llm-ui
List().direction(.column).spacing(8).children({
    for (items) |item| {
        ListItem().children({
            Text(item.name).end();
        });
    }
});
```

### Spacer

```zig
Spacer(32).end();  // 32px tall, fills the width
Divider(1).background(.hex("#d4d4d8")).end();  // 1px-wide bar filling the height; no colour until you give one
```

### Svg & Graphic

```zig in:learn_via_llm-ui
// Inline SVG (small elements)
Svg(.{ .svg = svg_string }).end();
Svg(.{ .svg = svg_string, .override = true }).size(.squarePx(42)).end();

// Lazy-loaded SVG (large files)
Graphic(.{ .src = "/assets/logo.svg" })
    .fill(.palette(.text))
    .size(.squarePx(24))
    .end();
// In debug builds an Svg over 2 KB is not shown without .override = true
```

### Form

```zig
var email: []const u8 = "";
var password: []const u8 = "";
var signed_in = false;

// Form(fn, args) calls fn(args..., *Vapor.Event) on submit
fn onSubmit(evt: *Vapor.Event) void {
    evt.preventDefault();
    signed_in = email.len > 0 and password.len > 0; // email and password are bound
    Vapor.cycle(); // REQUIRED: a Form's handler does not rerender the page by itself
}

fn render() void {
    Form(onSubmit, .{}).children({
        TextField(.email).bind(&email).fieldName("email").placeholder("Email").width(.percent(100)).end();
        TextField(.password).bind(&password).fieldName("password").placeholder("Password").width(.percent(100)).end();
        SubmitButton().children({ Text("Submit").end(); });   // <button type="submit">
    });
    if (signed_in) Text("Welcome").end();
}
```

Without `.bind`, read the fields from the event. `evt.formData` fills the struct's fields **in order**, so declare them in the order the form has them, and give every field a `.fieldName`:

```zig
const Login = struct { email: []const u8 = "", password: []const u8 = "" };

fn onLogin(evt: *Vapor.Event) void {
    evt.preventDefault();
    const empty: Login = .{};
    const login = evt.formData(&empty) orelse return;
    std.log.info("{s}", .{login.email});
}
```

### Video

```zig
// Video takes a POINTER to a Vapor.Types.Video that outlives the render
const intro_video = Vapor.Types.Video{
    .src = "/assets/video.mp4",
    .autoplay = true,
    .muted = true,
    .loop = true,
    .controls = false,
    .lazy = true,
};

Video(&intro_video).end();
```

### Anchor (Tooltip/Popover Positioning)

```zig
const anchor_name = "myAnchor";

Anchor(anchor_name).placement(.top).children({
    Text("Tooltip content").end();
});

Box().anchorSource(anchor_name).children({
    Text("Hover me").end();
});
```

An anchored element with no room on its side (a dropdown near the bottom of the window) flips to the other side.

### Null (Ghost Placeholder)

```zig in:learn_via_llm-ui
// Null() renders nothing but holds a position among its siblings, so a
// conditional element does not shift the keys of what follows. It returns
// void — no .end().
if (menu_open) Menu.render() else Vapor.Null();
Text("After the menu").end();   // keeps its identity whether or not the menu is open

// Often simpler — a wrapper Box:
Box().children({
    if (is_active) {
        Text("Visible").end();
    }
});
```

### Collapse (Animated Open/Shut)

`Collapse(open)` is a box that slides open to its content's height, whatever it is, and shut to nothing, over 150ms, without moving its content. Shut, its content leaves the tab order and is hidden from screen readers. Style it like a `Box`; the builder calls style the content, so its padding folds away too.

```zig in:learn_via_llm-ui
for (items) |item| {
    Vapor.Collapse(item.is_open)
        .padding(.all(12))
        .children({
            Text(item.answer).end();
        });
}
```

### Section

`Section()` is a `<section>` laid out like a `Stack`: a column unless you give it a direction.

```zig
Section().padding(.all(24)).spacing(16).children({
    Heading(2, "About us").end();
    Text("We make things.").end();
});
```

### Table

```zig in:learn_via_llm-ui
const Table = Vapor.Table;
const TableHead = Vapor.TableHead;
const TableHeader = Vapor.TableHeader;
const TableBody = Vapor.TableBody;
const TableRow = Vapor.TableRow;
const TableCell = Vapor.TableCell;

Table().width(.percent(100)).children({
    TableHead().children({                                       // <thead>
        TableRow().children({                                    // <tr>
            TableHeader().children({ Text("Name").end(); });     // <th>
            TableHeader().children({ Text("Title").end(); });
        });
    });
    TableBody().children({                                       // <tbody>
        for (items) |item| {
            TableRow().id(item.id).children({                    // an .id: rows can move
                TableCell().padding(.all(8)).children({ Text(item.name).end(); });   // <td>
                TableCell().padding(.all(8)).children({ Text(item.title).end(); });
            });
        }
    });
});
```

### Other Elements

- `Vapor.Iframe("/page.html").end()` — an `<iframe>`
- `Vapor.FieldSet().children({})` — a `<fieldset>` around form controls
- `Vapor.Number(value).end()` — a number as text
- `Vapor.Layer(.modal).children({})` — a container that moves into the element with id `layer-modal`, if the page has one, and renders in place if not. Also `.tooltip`, `.popover` and `.toast`

### Children vs Items

```zig in:learn_via_llm-ui
// .children({}) — scoped block
// - .end() IS required on leaf elements
// - You CAN run arbitrary Zig code inside
Box().children({
    var label: []const u8 = "Dynamic";
    if (is_active) {
        label = "Changed";
    }
    Text(label).end();
    Text("Static").end();
});

// .items(.{}) — tuple shorthand
// - .end() is NOT required on leaf elements
// - You CANNOT run arbitrary code inside
Box().items(.{
    Text("Hello"),
    Text("World"),
});
```

### Terminators Summary

| Terminator       | Use                                            |
|------------------|------------------------------------------------|
| `.end()`         | Required on ALL leaf elements                  |
| `.children({})` | Container with child block (Zig code allowed)  |
| `.items(.{})`    | Container with inline tuple (simpler)          |
| `.style(&s)`     | Not a terminator: starts from a shared style; `.children()`/`.end()` still follows |

---

## COMPONENT PATTERNS

### Pattern 1: Global Component (Shared State)

Most common. A Zig file with a `render()` function. Variables at file scope are shared across all uses.

```zig file:components/Counter.zig
// components/Counter.zig
const std = @import("std");
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;

// State — shared across all instances
var count: i32 = 0;

fn increment() void { count += 1; }
fn decrement() void { count -= 1; }

pub fn render() void {
    Box().layout(.center).spacing(16).padding(.all(20)).children({
        Button(decrement, .{}).children({
            Text("-").fontSize(18).end();
        });
        Text(count).font(24, 700, .palette(.text)).end();
        Button(increment, .{}).children({
            Text("+").fontSize(18).end();
        });
    });
}
```

Usage:
```zig
const Counter = @import("components/Counter.zig");

fn render() void {
    Counter.render();  // Both show same count
    Counter.render();  // ⚠️ Shared state!
}
```

### Pattern 2: Instance Component (Independent State)

Uses `@This()`. Each instance has its own state. Methods take a pointer to self.

```zig file:components/OwnCounter.zig
// components/OwnCounter.zig
const std = @import("std");
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;

const Counter = @This();
count: i32 = 0,

fn increment(self: *Counter) void {
    self.count += 1;
}

fn decrement(self: *Counter) void {
    self.count -= 1;
}

pub fn render(self: *Counter) void {
    Box().layout(.center).spacing(16).padding(.all(20)).children({
        // Pass self in the args tuple
        Button(decrement, .{self}).children({
            Text("-").fontSize(18).end();
        });
        Text(self.count).font(24, 700, .palette(.text)).end();
        Button(increment, .{self}).children({
            Text("+").fontSize(18).end();
        });
    });
}
```

Usage:
```zig
const Counter = @import("components/OwnCounter.zig");

var counter_a: Counter = .{};
var counter_b: Counter = .{};

fn render() void {
    counter_a.render();  // Independent count
    counter_b.render();  // Independent count
}
```

### Pattern 3: Function Component (Comptime Generics)

Uses Zig's `comptime` to generate components with different types at compile time.

```zig file:components/TypedCounter.zig
// components/TypedCounter.zig
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;

pub fn Counter(comptime T: type, initial_value: T) type {
    return struct {
        var count: T = initial_value;

        fn increment() void { count += 1; }
        fn decrement() void { count -= 1; }

        pub fn render() void {
            Box().layout(.center).spacing(16).padding(.all(20)).children({
                Button(decrement, .{}).children({
                    Text("-").fontSize(18).end();
                });
                Text(count).font(24, 700, .palette(.text)).end();
                Button(increment, .{}).children({
                    Text("+").fontSize(18).end();
                });
            });
        }
    };
}
```

Usage:
```zig
const Counter = @import("components/TypedCounter.zig").Counter;

const i32_counter = Counter(i32, -1);   // Starts at -1
const u64_counter = Counter(u64, 100);  // Starts at 100

fn render() void {
    i32_counter.render();
    u64_counter.render();
}
```

### With Props:
```zig
pub fn Counter(comptime T: type, initial: T, multiplier: T) type {
    return struct {
        var count: T = initial;

        fn multiPos(multi: T) void { count = count * multi; }
        fn multiNeg(multi: T) void { count = -1 * count * multi; }

        pub fn render() void {
            Box().layout(.center).spacing(16).children({
                Button(multiNeg, .{multiplier}).children({ Text("-").end(); });
                Text(count).font(24, 700, .palette(.text)).end();
                Button(multiPos, .{multiplier}).children({ Text("+").end(); });
            });
        }
    };
}

const doubling = Counter(i32, 1, 2);

fn render() void {
    doubling.render();
}
```

### When to Use Which Pattern

| Pattern  | Use When                                 |
|----------|------------------------------------------|
| Global   | Single instance, simple state            |
| Instance | Multiple instances, each needs own state |
| Function | Multiple instances with different types  |

Most of the time, use Global. Start there and reach for the others when you need independent state or type generics.


---

## STYLING — COMPLETE REFERENCE

Vapor has three approaches to styling, plus a comprehensive layout system that replaces CSS flexbox/grid complexity.

### Approach 1: Builder Pattern (Inline Chaining)

```zig
Text("Hello")
    .font(24, 700, .blue)
    .fontStyle(.italic)
    .textDecoration(.underline)
    .end();

Box()
    .layout(.center)
    .direction(.column)
    .spacing(16)
    .padding(.all(20))
    .background(.hex("#f5f5f5"))
    .border(.round(.hex("#e2e8f0"), .all(8)))
    .shadow(.card(.hex("#00000011")))
    .children({
        Text("In the box").end();
    });
```

### Approach 2: Style Structs (Reusable)

```zig in:learn_via_llm-ui
const button_style = Vapor.Style{
    .layout = .center,
    .size = .hw(.px(48), .px(160)),
    .padding = .xy(24, 12),
    .visual = .{
        .background = .palette(.tint),
        .border = .round(.transparent, .all(8)),
        .font_size = 16,
        .font_weight = 600,
        .text_color = .palette(.background),
        .new_shadow = .card(.hex("#00000011")),
    },
    .transition = .{ .duration = 200 },
    .interactive = .{ .hover = .{ .transform = .scale() } },
    .child_gap = 8,
};

// Apply with .style()
Button(save, .{}).style(&button_style).children({
    Text("Save").end();
});

// Chained calls override the shared style
Button(save, .{}).style(&button_style).padding(.all(32)).background(.hex("#FF0000")).children({
    Text("A bigger, red one").end();
});

// Calls that set one part keep the rest of the style's value
Button(save, .{}).style(&button_style).pl(40).radius(.all(0)).children({
    Text("More room on the left, square corners").end();
});
```

- Any call chained on the element overrides what `.style(&s)` sets for it.
- **Put `.style(&s)` first.** `.pl`, `.width`, `.zIndex`, `.radius`, `.borderStyle`, `.duration` and the like set one part of a value; they keep the style's other parts only when `.style` comes before them.
- A `.hover(...)` is laid over the style's hover, field by field. A `.focusVisible(...)` replaces the style's.
- **Use `.new_shadow`, never `.shadow`, in a `Style` or a `Visual`** (also in `.hover(.{ ... })`). The field `shadow` exists and compiles, but shows nothing. The chained call `.shadow(...)` is right.
- A `Style` sets most things under `.visual`: `background`, `border`, `text_color`, `font_size`, `font_weight`, `opacity`, `new_shadow`, `transform`, `layer`. At its top level: `layout`, `direction`, `size`, `padding`, `margin`, `child_gap`, `position`, `scroll`, `font_family`, `transition`, `interactive`, `flex_wrap`.

### Merge & Extend

`merge` and `extend` replace **whole groups**: a `.visual` in the second style replaces all of the first one's `.visual`, its border, font and shadow included. Repeat what should stay, or use chained calls instead.

```zig
const base = Vapor.Style{
    .padding = .all(8),
    .visual = .{ .background = .white, .border = .thin(.black) },
};

// merge — gives a NEW style; `base` stays as it is
const danger = base.merge(.{
    .visual = .{ .background = .hex("#FF0000"), .border = .thin(.black) }, // the border again
});

// extend — CHANGES the style in place (returns void)
var current = base;
fn makeRoomy() void {
    current.extend(.{ .padding = .all(16) });
}
```

### Approach 3: Inline CSS Strings

For CSS properties without a call in Vapor:

```zig in:learn_via_llm-ui
// Formatted
Box()
    .inlineStyle("grid-template-columns: repeat({d}, 1fr)", .{column_count})
    .children({});

// Static string
Box()
    .inlineStyle("clip-path: circle(50%)", .{})
    .children({});
```

> Prefer Vapor's typed calls. Inline styles have no effect in a Mac window, and letter spacing, line height, text case, word breaking and cutting off text all have calls of their own (see TYPOGRAPHY).

---

### LAYOUT OPTIONS

Vapor's layout system replaces `justify-content`, `align-items`, and `text-align`.

```text
.layout(.center)              // Center both axes
.layout(.left_center)         // Left horizontal, center vertical
.layout(.right_center)        // Right horizontal, center vertical
.layout(.top_left)            // Top left corner
.layout(.top_right)           // Top right corner
.layout(.top_center)          // Top center
.layout(.bottom_left)         // Bottom left corner
.layout(.bottom_right)        // Bottom right corner
.layout(.bottom_center)       // Bottom center
.layout(.x_between_center)    // Space-between horizontal, center vertical
.layout(.x_even_center)       // Space-evenly horizontal, center vertical
.layout(.y_between)           // Vertical space-between

// Shorthand
.center()                     // Same as .layout(.center)
```

These are direction-independent: `.layout(.top_left)` works correctly regardless of whether direction is `.row` or `.column`.

### SIZING

```text
.width(.px(200))              // Fixed pixels
.width(.percent(100))         // Percentage
.width(.fit)                  // Fit to content
.width(.expand)               // Takes the room left over (like flex: 1); .grow is the same
.width(.growFrom(240))        // 240px and a share of the room left over, less when there is
                              // not enough (flex: 1 1 240px). In a row with .wrap(.wrap), what
                              // does not fit at 240px goes to the next line
.width(.growShare(2, 220))    // the same with 2 shares: twice as much extra as a .growFrom(220)
.width(.growFromContent)      // its content's size and a share of the room left over
.width(.full)                 // 100%
.width(.vp(50))               // viewport units (vw for widths, vh for heights)
.height(.px(100))
.height(.percent(50))
.height(.auto)

// Bounds, kept beside the width or height (only .px and .percent are accepted)
.minWidth(.px(200))
.maxWidth(.px(800))
.minHeight(.px(100))
.maxHeight(.px(600))
.width(.percent(100)).maxWidth(.px(800))   // as wide as the parent, at most 800px
.width(.px(600)).maxWidth(.percent(100))   // 600px, but never wider than the parent

.shrink(false)                // keeps its size when its row or column has too little room

// Shorthand
.hw(.px(100), .px(200))       // height, width (note: height first!)
.size(.full)                  // width & height 100%
.size(.squarePx(100))         // 100x100 square
.size(.hw(.px(100), .percent(100)))

// Aspect ratio (an enum). Works on an element closed with .end(); on one closed
// with .children or .items it does nothing: there, put .aspect_ratio in a Style
.aspectRatio(.landscape)      // 16 / 9
.aspectRatio(.portrait)       // 3 / 4
.aspectRatio(.square)         // 1 / 1
```

### SPACING, PADDING, MARGIN

```text
// Gap between children
.spacing(16)

// PADDING (u8, unsigned — no negative values)
.padding(.all(20))                    // All sides
.padding(.horizontal(16))            // Left & right
.padding(.vertical(12))              // Top & bottom
.padding(.xy(16, 12))                // x = left & right 16, y = top & bottom 12
.padding(.{ .left = 12, .top = 4 })  // Named sides (unnamed sides are 0)
// Individual sides (keep the other sides; call AFTER .padding, which replaces all four,
// and after .style, whose other sides they keep):
.pt(16)    // padding-top
.pb(16)    // padding-bottom
.pl(24)    // padding-left
.pr(24)    // padding-right
.padX(16)  // left & right
.padY(8)   // top & bottom

// MARGIN (i16, signed — negative margins allowed!)
.margin(.all(8))
.margin(.{ .bottom = 16 })                      // Bottom only
.margin(.{ .top = 8 })                       // Top only
.margin(.{ .left = 8 })                       // Left only
.margin(.{ .right = 8 })                       // Right only
// Individual sides:
.mt(8)     // margin-top
.mb(8)     // margin-bottom
.ml(16)    // margin-left
.mr(16)    // margin-right
.mx(16)    // left & right
.my(8)     // top & bottom
.mt(-8)    // Negative margin (bleed effect)
```

### DIRECTION & WRAPPING

```text
.direction(.row)              // Horizontal (Box() default!)
.direction(.column)           // Vertical (Stack() default)
.wrap(.wrap)                  // Allow wrapping
.wrap(.nowrap)                // No wrapping (default)
```

### COLORS

```text
// Theme palette tokens (auto-update on theme change).
// The token names are YOUR app's ThemeTokens enum (see THEMES). A new app has three:
.palette(.text)
.palette(.background)
.palette(.tint)

// Direct colors
.hex("#FF5733")
.hex("#FF573380")              // #rgb, #rgba, #rrggbb and #rrggbbaa all work
.rgba(255, 87, 51, 0.5)        // r, g, b 0–255; alpha 0.0–1.0
.rgb(255, 87, 51)              // fully opaque
.white
.black
.transparent
// also .grey .red .green .blue .yellow .cyan .magenta .vapor_blue

// Semi-transparent: replaces the alpha
.transparentize(.palette(.tint), 0.5)        // alpha: 0.0=transparent, 1.0=opaque
.transparentize(.black, 0.5)
.transparentize(.hex("#FF0000"), 0.3)
```

### BACKGROUNDS

```text
.background(.palette(.background))
.background(.hex("#F5F5F5"))
.background(.transparent)
.background(.transparentize(.palette(.tint), 0.5))
.background(.white)

// Background layers (grids, dots, gradients)
.layer(.grid(14, 1, .hex("#f4f4f5")))             // grid pattern: size, thickness, color
.layer(.dot(0.5, 20, .white))                     // dot pattern

// Multiple layers
.layers(&.{
    .grid(14, 1, .hex("#f4f4f5")),
    .dot(0.5, 20, .transparentize(.white, 0.3)),
})
.background(.palette(.background))

// Gradient
.layer(.gradient(.linear, .to_bottom, &.{ .transparent, .palette(.background) }))
```

### BORDERS

```text
.border(.none)
.border(.thin(.hex("#d4d4d8")))                    // 1px solid all sides
.border(.round(.hex("#d4d4d8"), .all(8)))            // Rounded corners
.border(.solid(.all(2), .palette(.tint), .all(12)))          // width, color, radius
.border(.bottom(1, .hex("#d4d4d8")))                 // Bottom only
.border(.top(1, .hex("#d4d4d8")))                    // Top only
.border(.right(1, .hex("#d4d4d8")))                  // Right only
.border(.sharp(.all(1), .hex("#d4d4d8")))            // Sharp corners with width
.border(.{ .thickness = .all(1), .color = .hex("#d4d4d8"), .style = .dashed }) // Dashed

// Border radius only
.radius(.all(8))
.radius(.top(8))           // Top corners only
.radius(.bottom(8))        // Bottom corners only

// Border style
.borderStyle(.dashed)
.borderStyle(.solid)
```

### SHADOWS

```text
// These are chained calls. In a Style or .hover(.{ ... }) the field is .new_shadow = .card(...)
.shadow(.card(.hex("#00000033")))                            // 4px 4px offset, no blur
.shadow(.glow(30, .transparentize(.black, 0.1)))             // Glow effect (blur, spread = blur/2)
.shadow(.elevation(4, .transparentize(.black, 0.1)))         // 0, depth offset, depth*2 blur
.shadow(.dropShadow(0, 4, 6, 2, .transparentize(.black, 0.05))) // x, y, blur, spread, color
.shadow(.insetSpread(0, 2, 4, 0, .transparentize(.black, 0.1))) // inner shadow
// Several layers (up to 4):
.shadow(Vapor.Types.Shadow.init().drop(0, 1, 2, .transparentize(.black, 0.1)).drop(0, 8, 24, .transparentize(.black, 0.08)))
```

### TYPOGRAPHY

```text
.font(16, 400, .palette(.text))    // size, weight, color
.font(24, 700, null)                     // Inherit color
.fontSize(18)
.fontWeight(700)
.bold()                                  // Shorthand for .fontWeight(700)
.fontFamily("Montserrat")                // A font the app loads, see ICONS AND FONTS
.fontFamily("JetBrains Mono, monospace") // Another one if the first is not loaded
.fontStyle(.italic)
.fontStyle(.normal)
.textDecoration(.none)
.textDecoration(.underline)
.textDecoration(.line_through)
.noDecoration()                          // Shorthand for .textDecoration(.none)
.letterSpacing(0.5)                      // px, may be negative
.lineHeight(24)                          // px
.textTransform(.uppercase)               // or .lowercase .capitalize .none
.overflowWrap(.anywhere)                 // or .break_word .normal: where a long word breaks
.ellipsis(.dot)                          // One line, cut off with "..."
.maxLines(3)                             // Cut off with "…" after three lines
.whiteSpace(.normal)                     // Collapse whitespace, wrap
.whiteSpace(.nowrap)                     // No wrapping
.whiteSpace(.pre)                        // Preserve whitespace
.whiteSpace(.pre_wrap)                   // Preserve + allow wrap
.whiteSpace(.pre_line)                   // Collapse spaces, preserve newlines
.textColor(.hex("#333"))                 // Text color only
```

### POSITIONING

```text
.pos(.relative)
.pos(.absolute)
.pos(.fixed)
.pos(.tl(.px(0), .px(0), .absolute))      // top, left, position
.pos(.tr(.px(0), .px(0), .absolute))      // top, right, position
.pos(.bl(.px(0), .px(0), .absolute))      // bottom, left, position
.pos(.full(.fixed))                        // Full-screen fixed overlay
.pos(.{ .type = .sticky, .top = .px(0) })  // Literal: .type is .relative/.absolute/.fixed/.sticky
.zIndex(100)
.zIndex(999)                               // Overlays
```

### INTERACTIVITY

```text
.cursor(.pointer)
.cursor(.default)
.cursor(.grab)
.pointer()                                 // Shorthand for .cursor(.pointer)
.hoverScale()                              // Scale up on hover
.hoverBackground(.palette(.tint))          // Background on hover
.hoverText(.white)                         // Text color on hover

// Complex hover state (a Vapor.Types.Visual)
.hover(.{
    .background = .palette(.tint),
    .text_color = .palette(.background),
    .transform = .scaleDecimal(1.05),
    .new_shadow = .glow(20, .transparentize(.palette(.tint), 0.3)),   // NOT .shadow
})

// Keyboard focus — CSS :focus-visible. Tabbing to a button shows it, a mouse
// click does not; a text field shows it however it gets focus.
.focusRing(.palette(.tint))                // 2px solid outline, 2px out from the element
.focusVisible(.ring(.palette(.tint)))      // the same thing, spelled out
.focusVisible(.{                           // any Visual
    .outline = .solid,
    .outline_width = 3,                    // px
    .outline_offset = -3,                  // px; negative draws it inside
    .outline_color = .palette(.tint),
    .background = .transparentize(.palette(.tint), 0.1),
})

.duration(200)                             // Transition ms — animates the LOOK only (see TRANSITIONS)
.hidden(should_hide)                       // display:none, keeps in tree (preserves IDs)
```

In a `Style` struct the same states live in `.interactive = .{ .hover = ..., .focus_visible = ..., .cursor = ... }`.

> `.interaction(...)`, `Interactive.focus` and `Interactive.focus_within` do not exist. Use `.hover(...)` / `.hoverScale()` / `.hoverBackground(...)` / `.hoverText(...)` for hover, and `.focusVisible(...)` / `.focusRing(...)` for focus.

### TRANSITIONS (Property-Level)

`.duration(ms)`, or a `.transition(...)` that names no property, animates how an element **looks**: colours, opacity, shadow, corners, outline, transform and filters (the `.look` group). It does **not** animate size, position or spacing — otherwise switching tabs would animate the old tab's sizes into the new one's and crossing a breakpoint would animate. Name what should animate:

```text
.transition(.{ .properties = &.{ .look, .width }, .duration = 200 })            // looks, and width
.transition(.{ .properties = &.{ .opacity, .border_radius }, .duration = 200 })
.transition(.{ .properties = &.{.layout}, .duration = 200, .timing = .easeInOut }) // size, spacing, place
.transition(.{ .properties = &.{.all}, .duration = 200, .delay = 100 })         // everything, 100ms later
```

- Groups: `.look`, `.layout` (width/height and their min/max, padding, margin, gap, border width, top/right/bottom/left), `.all`. A property listed twice (directly or via a group) is written once.
- Single properties are the CSS name in snake_case: `.color`, `.background_color`, `.border_color`, `.border_radius`, `.outline_color`, `.outline_width`, `.outline_offset`, `.opacity`, `.box_shadow`, `.transform`, `.translate`, `.scale`, `.rotate`, `.filter`, `.backdrop_filter`, `.clip_path`, `.width`, `.height`, `.min_width`, `.max_width`, `.min_height`, `.max_height`, `.padding`, `.margin`, `.gap`, `.border_width`, `.top`, `.right`, `.bottom`, `.left`, `.font_size`, `.line_height`, `.letter_spacing`, `.fill`, `.stroke`, `.stroke_width`, `.stroke_dasharray`, `.stroke_dashoffset`, `.cx`, `.cy`, `.r`, `.d`, `.background`, `.border`.
- Deprecated (still work): `.none` → `.look`, `.linear` → `.all`, `.x_position`/`.y_position` → `.translate`, `.rotation` → `.rotate`.
- After a `.transition(...)` or a `.style` with one, `.duration(ms)` changes only how long it takes.
- `.morph(true)` animates an element's style changes when it is reused, across pages too.

### VISUAL EFFECTS

```text
.opacity(0.5)                              // 0.0 transparent, 1.0 opaque
.blur(10)                                  // Backdrop blur (frosted glass)
.scale(1.5)                                // Scale transform
.transform(.scaleDecimal(0.95))            // Arbitrary transform
.transformOrigin(.top)                     // enum: .top .bottom .left .right .top_center .bottom_center .center_left .center_right
```

### SCROLL

```text
.scroll(.scrollY())                       // Vertical scroll
.scroll(.scrollX())                       // Horizontal scroll
.scroll(.none())                           // No scroll
.scroll(.{ .x = .scroll, .y = .hidden })   // Horizontal only
```

### MULTI-COLUMN LAYOUT

```zig in:learn_via_llm-ui
Box().columns(3).wrap(.wrap).spacing(16).children({
    for (articles) |article| {
        Box().width(.percent(33)).padding(.all(12)).children({
            Text(article.title).bold().end();
            Text(article.excerpt).end();
        });
    }
});
```

Each child needs a width in percent: that is its share of the row. Without one, `.columns` does nothing. `.wrap(.wrap)` lets the fourth child start a new row. For columns that fit themselves to the screen, use `.wrap(.wrap)` with `.width(.growFrom(240))` on the children.

### IDs, CLASSES, INHERITANCE

```text
.id("main-content")                        // stable identity + DOM id; unique per page
.class("card-container")                   // adds the class; "card wide" adds both
.classFmt("item-{d}", .{index})

// Any other HTML attribute (data-*, title, inputmode, ...). Written in prerendered
// pages too, follows state, and removed when a render leaves it out. Chain several.
.attribute("data-state", if (open) "open" else "closed")
.attribute("title", "Drag to reorder")
// Refused: on* handlers, id, class, style, href, src (they have their own calls).
// Roles and aria-* belong in .a11y(...)/.role(...)/.ariaLabel(...), which check them.

// While the PARENT is hovered, take these fields from the parent's .hover(...)
.inheritHover(&.{ .background, .text_color })
// .inherit(&.{...}) is accepted but NOT implemented yet: it does nothing
```

```zig
// Scroll to an element by its id; also .behavior = .smooth
fn toContent() void {
    Vapor.scrollIntoView("main-content", .{ .block = .start });
}
```

**Which style wins**, when a class of your own stylesheet (a `<style>` in `template.html`) and Vapor both style an element:

1. What the element sets itself: `.padding(...)`, `.background(...)`, `.style(&s)`
2. Your class's rules
3. Vapor's defaults: `display: flex` on a box, no padding or margin, a button without background or border

So a class can give a box padding, and `.padding(...)` on one element overrides it there. Elements may share a class and still have styles of their own. Classes do nothing in a Mac window.

### ACCESSIBILITY

```text
.ariaLabel("Close dialog")
.role(.button)
.ariaExpanded(is_open)
.ariaSelected(is_active)
.ariaControls("panel-id")
.ariaActiveDescendant(active_id)
.ariaHidden(true)
.tabIndex(0)                               // 0 joins the tab order, -1 = focusable from code only
.a11y(Vapor.Accessibility.init().setRole(.dialog).setModal(true).setLabel("Settings")) // all ARIA at once
```

Prerendered pages carry every ARIA attribute (roles and states included), escaped.

### TEXT PERSISTENCE

By default, `Text()` persists strings across frames using an internal string table. For known-stable strings:

```zig
Text("Static string").unmanaged().end();  // Skip persistence, for literals and globals
```

### ANCHOR POSITIONING

```text
.anchorSource("myAnchor")                  // On the element to stick to
.placement(.top)                           // On the Anchor("myAnchor"): which side it is on
.placement(.bottom_right)
```

### SCREEN SIZES (RESPONSIVE)

Platforms: `.mobile` is narrower than 768px, `.tablet` 768px and wider, `.desktop` 1024px and wider; where they overlap the wider size's rule wins. Everything here is CSS `@media`, so it follows rotation/resizing and a **prerendered page is right on every screen before the wasm loads**.

```zig in:learn_via_llm-ui
// Show / hide by screen size
Button(openMenu, .{}).showOn(.mobile).children({ Text("Menu").end(); });  // phones only
Row().showOn(.tablet).children({ Text("Full nav").end(); });              // tablet and desktop
Box().hideOn(.mobile).children({ Text("Sidebar").end(); });               // everything but phones

// Style overrides for one screen size (a Vapor.Types.ResponsiveStyle)
Stack()
    .width(.percent(50))
    .padding(.all(32))
    .responsive(.mobile, .{
        .size = .w(.percent(100)),          // full width on phones
        .padding = .all(16),
        .visual = .{ .font_size = 14 },
    })
    .children({
        Text("Content").end();
    });
```

- `ResponsiveStyle` fields: `size`, `padding`, `margin`, `direction`, `child_gap`/`spacing`, `flex_wrap`, `flex_type`, `shrink`, `scroll`, `layout`, `position`, `placement`, `aspect_ratio`, `font_family`, `visual`. An override writes only what it sets (a Stack stays a column).
- Call `.responsive(platform, ...)` **once per platform** — a second call for the same platform replaces the first. It keeps a `.hideOn`/`.showOn` set on that platform.
- Prefer these to branching on `Vapor.isMobile()`: that works in the browser, but the static generator always answers false, so prerendered pages get the desktop branch.

---

### COMPLETE BUILDER METHOD REFERENCE

For every element but `TextField` and `TextArea`, which lack some of these (see TextField).

#### Layout & Sizing
| Method | Signature | Description |
|--------|-----------|-------------|
| `.layout(v)` | `(Layout) → Self` | Flex alignment |
| `.direction(v)` | `(Direction) → Self` | Row or column |
| `.spacing(v)` | `(u8) → Self` | Gap between children |
| `.wrap(v)` | `(FlexWrap) → Self` | Flex wrap |
| `.center()` | `() → Self` | Shorthand .layout(.center) |
| `.columns(n)` | `(u8) → *const Self` | n children per row; each needs a percent width, its share of the row |
| `.size(v)` | `(Size) → Self` | Width + height |
| `.width(v)` | `(Sizing) → Self` | Width |
| `.height(v)` | `(Sizing) → Self` | Height |
| `.hw(h,w)` | `(Sizing,Sizing) → Self` | Height, width |
| `.minWidth(v)` | `(Sizing) → Self` | Min width (.px/.percent), beside the width |
| `.maxWidth(v)` | `(Sizing) → Self` | Max width (.px/.percent), beside the width |
| `.minHeight(v)` | `(Sizing) → Self` | Min height, beside the height |
| `.maxHeight(v)` | `(Sizing) → Self` | Max height, beside the height |
| `.shrink(v)` | `(bool) → Self` | `false`: keeps its size when there is too little room |
| `.aspectRatio(v)` | `(AspectRatio) → Self` | `.square`, `.portrait`, `.landscape`; only with `.end()` |
| `.placement(v)` | `(AnchorPlacement) → Self` | Side of the `Anchor`'s source |
| `.anchorSource(n)` | `([]const u8) → Self` | What an `Anchor(n)` sticks to |
| `.responsive(p,s)` | `(Platform, ResponsiveStyle) → Self` | Overrides for one screen size |
| `.hideOn(p)` | `(Platform) → Self` | Hide on a screen size (CSS) |
| `.showOn(p)` | `(Platform) → Self` | Show only on a screen size (CSS) |
| `.showScrollBar(v)` | `(bool) → Self` | Scroll bar visibility |

#### Padding & Margin
| Method | Signature | Description |
|--------|-----------|-------------|
| `.padding(v)` | `(Padding) → Self` | All padding options |
| `.pt(v)` | `(u8) → Self` | Padding top |
| `.pb(v)` | `(u8) → Self` | Padding bottom |
| `.pl(v)` | `(u8) → Self` | Padding left |
| `.pr(v)` | `(u8) → Self` | Padding right |
| `.padX(v)` / `.padY(v)` | `(u8) → Self` | Left+right / top+bottom |
| `.margin(v)` | `(Margin) → Self` | All margin options |
| `.mt(v)` | `(i16) → Self` | Margin top (signed!) |
| `.mb(v)` | `(i16) → Self` | Margin bottom |
| `.ml(v)` | `(i16) → Self` | Margin left |
| `.mr(v)` | `(i16) → Self` | Margin right |
| `.mx(v)` / `.my(v)` | `(i16) → Self` | Left+right / top+bottom |

#### Visual
| Method | Signature | Description |
|--------|-----------|-------------|
| `.background(v)` | `(Color) → Self` | Background color |
| `.textColor(v)` | `(?Color) → Self` | Text color |
| `.fill(v)` | `(Color) → Self` | SVG fill |
| `.stroke(v)` | `(Color) → Self` | SVG stroke |
| `.opacity(v)` | `(f16) → Self` | Opacity 0.0–1.0 |
| `.font(s,w,c)` | `(u8,?u16,?Color) → Self` | Size, weight, color |
| `.fontSize(v)` | `(u8) → Self` | Font size |
| `.fontWeight(v)` | `(u16) → Self` | Font weight |
| `.bold()` | `() → Self` | weight(700) |
| `.fontFamily(v)` | `([]const u8) → Self` | Font family |
| `.fontStyle(v)` | `(FontStyle) → Self` | Italic etc |
| `.textDecoration(v)` | `(TextDecoration) → Self` | Underline etc |
| `.noDecoration()` | `() → Self` | Remove decoration |
| `.ellipsis(v)` | `(Ellipsis) → Self` | One line, cut off |
| `.maxLines(n)` | `(u8) → Self` | Cut off after n lines |
| `.whiteSpace(v)` | `(WhiteSpace) → Self` | Whitespace handling |
| `.letterSpacing(px)` / `.lineHeight(px)` | `(f32) → Self` | In pixels |
| `.textTransform(v)` | `(TextTransform) → Self` | `.uppercase`, `.lowercase`, `.capitalize`, `.none` |
| `.overflowWrap(v)` | `(OverflowWrap) → Self` | `.anywhere`, `.break_word`, `.normal` |
| `.border(v)` | `(Border) → Self` | Border |
| `.borderStyle(v)` | `(BorderStyle) → Self` | Dashed, solid etc |
| `.radius(v)` | `(BorderRadius) → Self` | Border radius |
| `.shadow(v)` | `(?Shadow) → Self` | Box shadow |
| `.blur(v)` | `(?u8) → Self` | Backdrop blur |
| `.outline(v,c)` | `(Outline, ?Color) → Self` | Outline style + colour (takes no space) |
| `.layer(v)` | `(?BackgroundLayer) → Self` | Background layer |
| `.layers(v)` | `(?[]const BackgroundLayer) → Self` | Multiple layers |
| `.colorMix(v)` | `(ColorMix) → Self` | CSS `color-mix` |

#### Transform
| Method | Signature | Description |
|--------|-----------|-------------|
| `.transform(v)` | `(?Transform) → Self` | Arbitrary transform |
| `.scale(v)` | `(f16) → Self` | Scale shorthand |
| `.transformOrigin(v)` | `(TransformOrigin) → Self` | Transform origin |

#### Position
| Method | Signature | Description |
|--------|-----------|-------------|
| `.pos(v)` | `(Position) → Self` | Full position |
| `.zIndex(v)` | `(?i16) → Self` | Z-index |

#### Interactivity
| Method | Signature | Description |
|--------|-----------|-------------|
| `.cursor(v)` | `(Cursor) → Self` | Cursor style |
| `.pointer()` | `() → Self` | cursor(.pointer) |
| `.hover(v)` | `(Visual) → Self` | Full hover override |
| `.hoverBackground(v)` | `(Color) → Self` | Hover bg |
| `.hoverText(v)` | `(Color) → Self` | Hover text color |
| `.hoverScale()` | `() → Self` | Hover scale effect (104%) |
| `.hoverTarget(cls,v)` | `([]const u8, Visual) → Self` | While hovered, style descendants with class `cls` |
| `.focusVisible(v)` | `(Visual) → Self` | Style while keyboard-focused (`:focus-visible`) |
| `.focusRing(c)` | `(Color) → Self` | `.focusVisible(.ring(c))`: 2px outline, 2px offset |
| `.transition(v)` | `(Transition) → Self` | Transition config (`.look` unless named) |
| `.duration(v)` | `(u32) → Self` | Transition ms; the look only, unless a `.transition` names more |
| `.morph(v)` | `(bool) → Self` | Animate style changes when reused |
| `.hidden(v)` | `(bool) → Self` | Conditional hide |
| `.scroll(v)` | `(Scroll) → Self` | Scroll behavior |

#### Events
| Method | Signature | Description |
|--------|-----------|-------------|
| `.onEvent(ev,fn,args)` | `(EventType, fn, tuple) → Self` | Any event; `fn(args..., *Event)` |
| `.onChange(fn,args)` | `(fn, tuple) → *const Self` | DOM `input` event; `fn(args..., *Event)` |
| `.onHover(fn,args)` | `(fn, tuple) → *const Self` | Pointer enters; `fn(args..., *Event)` |
| `.onLeave(fn,args)` | `(fn, tuple) → *const Self` | Pointer leaves; `fn(args..., *Event)` |
| `.ifMouseOver(fn,args)` | `(fn, tuple) → *const Self` | Pointer moves onto it, and again when it leaves |
| `.onHoverCtx(fn,args)` | `(fn, tuple) → Self` | mouseenter; `fn(args..., *Event)` |
| `.onFocus(cb)` | `(fn(*Event) void) → Self` | Focus |
| `.onBlur(cb)` | `(fn(*Event) void) → Self` | Blur |
| `.onDragStart(cb)` | `(fn(*Event) void) → Self` | Pointer pressed |
| `.onMount(fn,args)` | `(fn, tuple) → *const Self` | Once on the page; `fn(args...)` |
| `.onUpdate(fn,args)` | `(fn, tuple) → *const Self` | When a render changes it |
| `.onDestroy(fn,args)` | `(fn, tuple) → *const Self` | When removed |
| `.onResize(fn,args)` | `(fn, tuple) → *const Self` | ResizeObserver; `fn(args..., Vapor.Kit.ResizeEntry)` |
| `.cycle(v)` | `(bool) → *const Self` | `false`: this element's events don't rerender |

#### Element Binding
| Method | Signature | Description |
|--------|-----------|-------------|
| `.ref(el)` | `(*Element) → Self` | Bind for DOM access |
| `.bind(ptr)` | `(*T) → Self` | Two-way value binding (TextField/TextArea only) |
| `.createDraggable(d)` | `(*Draggable) → Self` | Attach draggable |

#### Identity & Styles
| Method | Signature | Description |
|--------|-----------|-------------|
| `.id(v)` | `([]const u8) → Self` | Stable identity + DOM id |
| `.attribute(n,v)` | `([]const u8, []const u8) → Self` | Any other HTML attribute |
| `.class(v)` | `([]const u8) → Self` | Adds the class (see "Which style wins") |
| `.classFmt(fmt,args)` | `(comptime,any) → Self` | Adds a formatted class |
| `.style(ptr)` | `(*const Style) → Self` | Shared style, first in the chain; the other calls override it |
| `.inlineStyle(fmt,args)` | `(comptime,any) → Self` | Raw CSS, formatted (`{{`/`}}` for literal braces) |
| `.inherit(fields)` | `([]StyleFields) → Self` | Not implemented yet (no-op) |
| `.inheritHover(fields)` | `([]StyleFields) → Self` | Take fields from the parent's hover style |

#### Animation
| Method | Signature | Description |
|--------|-----------|-------------|
| `.animation(tag)` | `(?[]const u8) → Self` | Running animation |
| `.animationEnter(tag)` | `(?[]const u8) → Self` | Enter animation |
| `.animationExit(tag)` | `(?[]const u8) → Self` | Exit animation |

#### Accessibility
| Method | Signature | Description |
|--------|-----------|-------------|
| `.a11y(v)` | `(Accessibility) → Self` | All ARIA at once |
| `.ariaLabel(v)` | `([]const u8) → Self` | Accessible name |
| `.role(v)` | `(Role) → Self` | ARIA role |
| `.ariaExpanded(v)` | `(bool) → Self` | Expanded state |
| `.ariaSelected(v)` | `(bool) → Self` | Selected state |
| `.ariaControls(v)` | `([]const u8) → Self` | Controls target |
| `.ariaActiveDescendant(v)` | `(?[]const u8) → Self` | The active item's id |
| `.ariaHidden(v)` | `(bool) → Self` | Hide from a11y |
| `.tabIndex(v)` | `(i16) → Self` | Tab order |

#### Misc
| Method | Signature | Description |
|--------|-----------|-------------|
| `.fieldName(v)` | `([]const u8) → Self` | Form field name |
| `.unmanaged()` | `() → Self` | Disable text persistence |
| `.listStyle(v)` | `(ListStyle) → Self` | List bullet style |
| `.edges(v)` | `(?[]const u8) → Self` | Named edge style |


---

## ROUTING

### Route Registration

```zig
// src/main.zig
pub export fn init() void {
    Vapor.init(.{});

    // Explicit string routes
    Vapor.Page(.{ .route = "/" }, Home, null);
    Vapor.Page(.{ .route = "/about" }, About, aboutDeinit);

    // Dynamic routes with parameters. Static routes win over dynamic ones at the
    // same position (/user/new before /user/:id); routes can nest under a dynamic segment.
    Vapor.Page(.{ .route = "/user/:id" }, UserPage, null);
    Vapor.Page(.{ .route = "/user/:id/edit" }, EditUserPage, null);

    // Rendered for any path no page matches. Without it, Vapor shows a built-in
    // "Page not found" page (inside your layouts) with Go back and Home buttons.
    Vapor.Page(.{ .route = "/error" }, NotFoundPage, null);

    // A page in a file of its own registers itself in its init()
    @import("routes/app/about/Page.zig").init();
}

fn Home() void { Text("Home").end(); }
fn About() void { Text("About").end(); }
fn aboutDeinit() void {} // runs when the app leaves /about

fn UserPage() void {
    // "42" on /user/42. Valid during render: Vapor.dupe(id, .persist) to keep it
    const id = Vapor.routeParam("id") orelse return;
    Text(id).end();
}
fn EditUserPage() void { Text("Edit").end(); }
fn NotFoundPage() void { Text("Nothing here").end(); }
```

### File-Based Routing with @src()

The route is the file's folder under `src/routes/`. The file's own name does not count:

| File | Route |
|------|-------|
| `src/routes/Page.zig` | `/` |
| `src/routes/home/Page.zig` | `/home` (not `/`) |
| `src/routes/app/about/Page.zig` | `/app/about` |

`src/main.zig` still has to call each page's `init()`.

```zig file:routes/app/about/Page.zig
// src/routes/app/about/Page.zig → "/app/about"
const Vapor = @import("vapor");

pub fn init() void {
    Vapor.Page(.{ .src = @src() }, render, deinit);
}

fn deinit() void {
    // Called when navigating AWAY from this page
    Vapor.print(.info, "Leaving about page", .{});
}

fn render() void {
    Vapor.Text("About page content").end();
}
```

### Navigation

```zig
// Programmatic navigation
fn goHome() void {
    Vapor.navigate("/");
}

fn goToUser(id: u32) void {
    Vapor.navigate(Vapor.fmtln("/user/{d}", .{id}));
}

fn render() void {
    // Button navigation
    Button(goHome, .{}).children({ Text("Go Home").end(); });
    Button(goToUser, .{@as(u32, 42)}).children({ Text("User 42").end(); });

    // Link component (SPA-style, no page reload)
    Link(.{ .url = "/about" }).children({ Text("About").end(); });

    // External link
    Link(.{ .url = "https://vapor.dev" }).children({ Text("Vapor").end(); });
}
```

| Call | Does |
|------|------|
| `Vapor.navigate(path)` | Go to a page in the app, no page load |
| `Vapor.back()` | Back one history entry (Forward still works afterwards) |
| `Vapor.pushPath(path)` | Add a history entry without navigating |
| `Vapor.redirect(url)` | Leave the app with a full page load |
| `Vapor.openTab(url)` | Open `url` in a new tab |
| `Vapor.currentPath()` | Current path, e.g. `"/users/42"` — **never a trailing slash** (`/docs/intro/` reads `/docs/intro`), so it compares equal to route paths |
| `Vapor.routeParam("id")` | A dynamic segment's value, or `null` |
| `Vapor.queryString()` | `"?a=1"` or `null` |
| `Vapor.queryParams()` | Decoded `?std.StringHashMap([]const u8)` (frame memory) |
| `Vapor.origin()` | `"https://example.com"` |
| `Vapor.scrollTo(x, y)` | Scroll the window |

```zig in:learn_via_llm-ui
// Mark the current page in a menu
for (items) |item| {
    const active = std.mem.eql(u8, Vapor.currentPath(), item.route);
    Link(.{ .url = item.route }).children({
        Text(item.name).fontWeight(if (active) 700 else 400).end();
    });
}
```

---

## LAYOUTS (SHARED UI)

Layouts wrap pages at a route prefix. Components in a layout render on every sub-path.

```zig in:learn_via_llm-pages
fn registerLayouts() !void {
    try Vapor.registerLayout("/", siteLayout, .{});                   // every page
    try Vapor.registerLayout("/app", appLayout, .{});
    try Vapor.registerLayout("/docs", docsLayout, .{ .reset = true }); // without siteLayout
}

fn siteLayout(page: Vapor.PageFn) void {
    Navbar.render();
    page();
}

fn appLayout(page: Vapor.PageFn) void {
    Text("App").end();  // Shows on ALL /app/* routes, inside siteLayout
    page();             // The actual page content renders here
    Footer.render();    // Shows on ALL /app/* routes
}

fn docsLayout(page: Vapor.PageFn) void {
    DocsNavbar.render();
    page();
    Footer.render();
}
```

- `page` is `*const fn () void` — the current route's render function
- Layouts nest, outermost first: `/app/about` renders in `siteLayout`, in it `appLayout`, in it the page
- `.reset = true` drops the layouts above: `/docs/intro` renders only in `docsLayout`
- State persists across route changes by default. Full page reload resets state.
- Call `registerLayouts() catch {};` in `init()`, after `Vapor.init`. `"/root"` is reserved

---

## REACTIVITY

Vapor inverts reactivity: the **UI** is reactive, not the variables. You mutate variables directly, and Vapor detects what changed.

### Atomic Mode (Default) — Handles 90%+ of cases

Any user interaction or event triggers Vapor to check what changed and update only affected elements. Zero state management boilerplate.

```zig
var counter: usize = 0;
var text: []const u8 = "Initial";

fn increment() void {
    counter += 1;       // Just mutate directly
    text = "Updated";   // Vapor detects the change automatically
}

fn render() void {
    Button(increment, .{}).children({ Text("Click").end(); });
    Text(counter).end();  // Auto-updates when counter changes
    Text(text).end();     // Auto-updates when text changes
}
```

### Static Elements

`Vapor.Builder(.static)` is kept only for source compatibility: every state type returns the same builder (`Vapor.PureComponent`), so `Static.Text(...)` behaves exactly like `Text(...)`. There is no per-element "never update" mode — unchanged elements already produce no DOM work. For strings that outlive the page (literals, globals) `.unmanaged()` skips the text copy.

### Retained Mode (Explicit Control)

Nothing updates until you call `Vapor.cycle()`. Turn it on in `Vapor.init`:

```zig
pub export fn init() void {
    Vapor.init(.{ .mode = .retained });
    Vapor.Page(.{ .route = "/" }, render, null);
}

var counter: usize = 0;

fn increment() void {
    counter += 1;
    Vapor.cycle();  // Manually trigger UI update
}

fn render() void {
    Button(increment, .{}).children({ Text(counter).end(); });
}
```

### When You Need cycle() in Atomic Mode

Vapor updates the page by itself after an event, a timeout or a response. Call `Vapor.cycle()` after changing state in:

- a `Form`'s submit handler
- a `.pointermove` or `.scroll` handler (they can fire many times a frame)
- a handler added with `Element.listen`, or on an element with `.cycle(false)`

### Cross-File State Sharing

Since Vapor is just Zig (no transpilation), import variables directly:

```zig file:GlobalState.zig
// GlobalState.zig
pub var count: u32 = 0;
pub var user_name: []const u8 = "";
```

```zig
// AnyOtherFile.zig
const State = @import("GlobalState.zig");

fn increment() void { State.count += 1; }

fn render() void {
    Text(State.user_name).end();
    Button(increment, .{}).children({ Text(State.count).end(); });
}
```

No context, no stores, no prop drilling.

---

## MEMORY ARENAS

The app's memory grows as it needs it. You say how long something has to last by choosing an arena.

| Arena      | Lifetime              | Use For                                       |
|------------|-----------------------|-----------------------------------------------|
| `.frame`   | Two renders           | Formatted strings, temp display values        |
| `.view`    | Until you leave the page (after its deinit runs) | Page-specific data, search results, form state|
| `.persist` | Entire session        | User data, todos, saved preferences, app state|

Those three are the only arenas (`Vapor.Arena`). A global that points into `.view` memory must be reset in the page's deinit or reallocated on the next visit.

### Usage

```zig
const Item = struct { name: []const u8 = "" };
const AppState = struct { visits: u32 = 0 };

var counter: u32 = 0;
var input_text: []const u8 = "";
var page_items: []Item = &.{};
var saved_name: []const u8 = "";
var app_state: *AppState = undefined;

pub fn init() void {
    // Persist — lives as long as the app
    app_state = Vapor.arena(.persist).create(AppState) catch return;
    app_state.* = .{};
}

fn mounted() void {
    // View — freed when the app leaves the page
    page_items = Vapor.arena(.view).alloc(Item, 100) catch return;
    for (page_items) |*item| item.* = .{};
}

fn saveName() void {
    saved_name = Vapor.dupe(input_text, .persist); // "" if there is no memory
}

fn render() void {
    // Frame — freed two renders later
    const label = Vapor.fmtln("Count: {d}", .{counter});  // uses the frame arena
    Text(label).end();
}
```

### Arena Decision Flowchart

```
Is this data needed after render completes?
├── No  → .frame (or Vapor.fmtln)
└── Yes → Is it needed after leaving the page?
    ├── No  → .view
    └── Yes → .persist
```

**Rule of thumb:** `.persist` in `init()`, `.view` in mount/navigation, `.frame` in `render()`.

---

## DYNAMIC ARRAYS

Vapor wraps `std.array_list.Managed(T)` with automatic arena allocation.

### Creating

```zig
const Todo = struct { text: []const u8, completed: bool = false };

// A file-scope array starts as undefined and is made in init():
// Vapor.array(...) cannot run at file scope.
var todos: Vapor.Array(Todo) = undefined;

pub fn init() void {
    todos = Vapor.array(Todo, .persist);     // .view: until the page is left; .frame: this render
}
```

### Methods

```zig
const Todo = struct { text: []const u8 };

fn edit(todos: *Vapor.Array(Todo), index: usize) void {
    // Adding
    todos.append(.{ .text = "one" }) catch return;
    todos.appendSlice(&.{ .{ .text = "two" }, .{ .text = "three" } }) catch return;

    // Accessing
    const first = todos.items[0];
    const all = todos.items;                  // underlying slice
    std.log.info("{s} of {d}", .{ first.text, all.len });

    // Iteration
    for (todos.items) |todo| std.log.info("{s}", .{todo.text});
    for (todos.items, 0..) |todo, i| std.log.info("{d}: {s}", .{ i, todo.text });
    for (todos.items) |*todo| todo.text = "changed"; // a pointer, to change the items

    // Removing
    _ = todos.orderedRemove(index);           // preserve order
    _ = todos.swapRemove(index);              // faster (swaps with last)
    todos.clearRetainingCapacity();           // remove all, keep memory
    todos.clearAndFree();                     // remove all, free memory
}
```

### Match Arenas!

```zig
const Todo = struct { text: []const u8 };
var todos: Vapor.Array(Todo) = undefined;     // Vapor.array(Todo, .persist) in init()

fn add(input: []const u8) void {
    // ✅ CORRECT — both .persist
    const text = Vapor.arena(.persist).dupe(u8, input) catch return;
    todos.append(.{ .text = text }) catch return;

    // ❌ WRONG — .frame data in .persist array = dangling pointer
    // const text = Vapor.arena(.frame).dupe(u8, input) catch return;
}
```

### Common Array Patterns

**Filtering for display (use .frame):**
```zig
const Todo = struct { text: []const u8, completed: bool = false };
var todos: Vapor.Array(Todo) = undefined;     // Vapor.array(Todo, .persist) in init()

fn render() void {
    var active = Vapor.array(Todo, .frame);   // freed by itself, after the render
    for (todos.items) |todo| {
        if (!todo.completed) active.append(todo) catch continue;
    }
    for (active.items) |todo| { Text(todo.text).end(); }
}
```

**Page-specific data (use .view):**
```zig
const SearchResult = struct { title: []const u8 };
var results: ?Vapor.Array(SearchResult) = null;
fn mounted() void {                             // e.g. Vapor.Hooks(.{ .mounted = mounted })
    results = Vapor.array(SearchResult, .view); // freed when the app leaves this page
}

fn deinit() void {                              // the page's deinit: Vapor.Page(..., render, deinit)
    results = null;                             // drop the pointer into .view memory
}
```

---

## FORM HANDLING & USER INPUT

### The Core Problem: String Copies

TextField's text slice points to an internal buffer that gets reused. ALWAYS copy before storing.

```zig
var input_text: []const u8 = "";
var saved_items: Vapor.Array([]const u8) = undefined;

fn saveItem() void {
    if (input_text.len == 0) return;

    // ✅ Copy to persistent memory
    const persisted = Vapor.arena(.persist).dupe(u8, input_text) catch return;
    saved_items.append(persisted) catch return;
    input_text = "";  // Clear input
}

fn render() void {
    TextField(.string)
        .bind(&input_text)
        .placeholder("Enter item...")
        .end();

    Button(saveItem, .{}).children({ Text("Add").end(); });

    for (saved_items.items) |item| {
        Text(item).end();
    }
}
```

### Keyboard Events in Forms

```zig
var input_text: []const u8 = "";

fn handleKeyDown(evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Enter")) {
        evt.preventDefault();
        std.log.info("Submitted: {s}", .{input_text});
    }
}

fn render() void {
    TextField(.string)
        .bind(&input_text)
        .onEvent(.keydown, handleKeyDown, .{})
        .placeholder("Press Enter to submit")
        .end();
}
```

### With Context Data

```zig
var input_text: []const u8 = "";

fn handleKeyDownCtx(form_id: u32, evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Enter")) {
        evt.preventDefault();
        std.log.info("Form {d}: {s}", .{ form_id, input_text });
    }
}

fn render() void {
    TextField(.string)
        .bind(&input_text)
        .onEvent(.keydown, handleKeyDownCtx, .{@as(u32, 1)})
        .end();
}
```

---

## EVENTS & HANDLERS

### Handler Signature Reference

| Pattern                                   | Handler Signature                |
|-------------------------------------------|----------------------------------|
| `Button(fn, .{})`                         | `fn() void`                      |
| `Button(fn, .{a, b})`                     | `fn(A, B) void`                  |
| `Form(fn, .{})`                           | `fn(*Vapor.Event) void`          |
| `.onEvent(.event, fn, .{})`               | `fn(*Vapor.Event) void`          |
| `.onEvent(.event, fn, .{a})`              | `fn(A, *Vapor.Event) void`       |
| `.onChange(fn, .{})`                      | `fn(*Vapor.Event) void`          |
| `.onHover(fn, .{})` / `.onLeave(fn, .{})` (elements) | `fn(*Vapor.Event) void` |
| `.onHover(fn)` / `.onLeave(fn)` / `.onKeyDown(fn)` (TextField only) | `fn(*Vapor.Event) void` |
| `.onFocus(fn)` / `.onBlur(fn)`            | `fn(*Vapor.Event) void`          |
| `.onMount(fn, .{a})` / `Vapor.onMount(fn, .{a})` | `fn(A) void`              |
| `Vapor.addGlobalListener(.keydown, fn)`   | `fn(*Vapor.Event) void`          |

The args are always a tuple (`.{}` for none). Handlers taking an event get it **last**, after the args. A wrong signature is a compile error. After a handler runs, vapor rerenders the page, except for a `Form`'s submit, `.pointermove` and `.scroll`: call `Vapor.cycle()` in those.

### Event Methods

| Method                | Description                |
|-----------------------|----------------------------|
| `evt.key()`           | Get pressed key name       |
| `evt.text()`          | Get input text value       |
| `evt.number()`        | Input value as `!i32` (`error.EmptyString` when empty); also `int64()`, `float()` |
| `evt.metaKey()`       | Check if meta/cmd pressed  |
| `evt.shiftKey()`      | Check if shift pressed     |
| `evt.ctrlKey()`       | Check if ctrl pressed      |
| `evt.altKey()`        | Check if alt pressed       |
| `evt.preventDefault()`| Prevent default action     |
| `evt.stopPropagation()`| Stop bubbling             |
| `evt.clientX()` / `clientY()` / `offsetX()` / `pageX()` / `movementX()` ... | Pointer position (`f32`) |
| `evt.formData(&value)` | A submitted `Form`'s fields as a copy of `value.*`, filled **in the order** of the form's fields; each needs a `.fieldName` |

### Element Events

```zig
const Item = struct { name: []const u8 };
var items: []Item = &.{};
var hovered = false;
var current_item: ?*Item = null;
var text: []const u8 = "";

fn handleHover(_: *Vapor.Event) void { hovered = true; }
fn handleLeave(_: *Vapor.Event) void { hovered = false; }

// With args: they come first, the event last
fn handleHoverItem(item: *Item, _: *Vapor.Event) void {
    current_item = item;
}
fn handleFocus(field_id: u32, _: *Vapor.Event) void { std.log.info("focus {d}", .{field_id}); }
fn handleBlur(field_id: u32, _: *Vapor.Event) void { std.log.info("blur {d}", .{field_id}); }

fn render() void {
    // Hover events
    Box()
        .onHover(handleHover, .{})
        .onLeave(handleLeave, .{})
        .children({ Text(if (hovered) "Over" else "Out").end(); });

    for (items) |*item| {
        Box()
            .onEvent(.pointerenter, handleHoverItem, .{item})
            .children({ Text(item.name).end(); });
    }

    // Focus/Blur
    TextField(.string)
        .bind(&text)
        .onEvent(.focus, handleFocus, .{@as(u32, 1)})
        .onEvent(.blur, handleBlur, .{@as(u32, 1)})
        .end();
}
```

### Global Events

```zig
var search_open = false;
var key_listener: ?u32 = null;

fn mount() void {
    key_listener = Vapor.addGlobalListener(.keydown, handleKeyPress);
}

fn destroy() void {
    if (key_listener) |id| _ = Vapor.removeGlobalListener(.keydown, id);
    key_listener = null;
}

fn handleKeyPress(evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Escape")) {
        evt.preventDefault();
        search_open = false;
    }
    if (std.mem.eql(u8, evt.key(), "k") and evt.metaKey()) {
        evt.preventDefault();
        search_open = true;
    }
}

fn render() void {
    Vapor.Hooks(.{ .mounted = mount, .destroy = destroy })({
        if (search_open) Text("Search").end();
    });
}
```

### Element Listeners

`Element.listen` attaches a listener that is not part of the render: it stays
across rerenders and its events do not rerender the page, which suits frequent
events such as `scroll` or `pointermove`. Call `Vapor.cycle()` from the handler
when it changes what the page shows. For ordinary handlers use `.onEvent`.

```zig
var field: Vapor.Element = .{};
var key_listener: ?Vapor.Listener = null;

fn mount() void {
    // The element must be on the page, so listen from onMount (or a handler).
    key_listener = field.listen(.keydown, onKey, .{});
}

fn destroy() void {
    if (key_listener) |listener| listener.remove();
    key_listener = null;
}

fn onKey(evt: *Vapor.Event) void {
    std.log.debug("{s}", .{evt.key()});
}

fn render() void {
    Vapor.Hooks(.{ .mounted = mount, .destroy = destroy })({
        TextField(.string).ref(&field).end();
    });
}
```

### Draggable Elements

```zig
var drag_handle: Vapor.Draggable = .{};   // keep it in a global (must outlive the element)

fn render() void {
    Box()
        .createDraggable(&drag_handle)        // no .ref needed; drag_handle.x / .y / .is_dragging update
        .width(.px(100))
        .height(.px(100))
        .background(.palette(.tint))
        .cursor(.grab)
        .children({
            Text("Drag me").end();
        });
}
```

### Type Safety

Handler signatures are checked at compile time: a handler whose parameters don't match its args tuple (plus the trailing `*Vapor.Event` for event handlers) does not compile. Event types are not restricted per element — `.onEvent(.click, select, .{id})` works on a `Box` — but `.onChange` listens for the DOM `input` event, so it only fires on fields (`TextField`, `TextArea`).

---

## LIFECYCLE HOOKS

### Component Hooks

```zig
fn mount() void {
    std.log.debug("Mounted", .{});
    // Fetch data, set up listeners, etc.
}

fn destroy() void {
    std.log.debug("Destroyed", .{});
    // Clean up listeners, etc.
}

fn render() void {
    Vapor.Hooks(.{ .mounted = mount, .destroy = destroy })({
        // Children rendered inside this hook scope
        Text("Hello").end();
    });
}
```

Available hooks (`Vapor.HooksFuncs`, all `fn () void`): `.mounted`, `.created` (both fire once the element is on the page), `.updated`, `.destroy`. Destroy hooks also run when the app leaves the page.

For mount with arguments, use the element's `.onMount(fn, args)` (also `.onUpdate`, `.onDestroy`), or `Vapor.onMount(fn, args)` inside the UI:
```zig in:learn_via_llm-ui
Box().onMount(loadUser, .{user_id}).children({   // fn loadUser(id: u32) void
    Text("User").end();
});
```

### Tree Hooks

```zig in:learn_via_llm-ui
// After the virtual DOM is generated. Cleared after each render: register it in render()
Vapor.onCommit(callback);            // fn () void

// After the render is laid out on the page
Vapor.onLayout(callback, .{});       // fn (args...) void

// Manual update trigger
Vapor.cycle();
```

`onLayout` is useful for work that needs the rendered DOM (e.g., querying heading positions after markdown renders, moving keyboard focus). `onCommit` callbacks fire once per render cycle — no recursion. `Vapor.onPopState(fn)` runs on the browser's back/forward buttons.

---

## ROUTER HOOKS

```zig
fn registerHooks() void {
    // Returns ?usize (an id, or null outside the browser) — not an error union
    _ = Vapor.registerHook("/app", appHook, .before);         // Before navigating
    _ = Vapor.registerHook("/app/about", aboutHook, .after);  // After navigating
    // Only .before and .after exist (Vapor.lib.HookType)
}

fn appHook(ctx: Vapor.lib.HookContext) void {
    Vapor.print(.info, "Navigating to: {s}", .{ctx.to_path});
}

fn aboutHook(ctx: Vapor.lib.HookContext) void {
    Vapor.print(.info, "Came from: {s}", .{ctx.from_path});
}
```

`HookContext` contains:
- `from_path: []const u8`
- `to_path: []const u8`
- `params: std.StringHashMap([]const u8)`
- `query: std.StringHashMap([]const u8)`


---

## THEMES

### Defining Theme Colors (Theme.zig)

```zig
// src/Theme.zig — a new app's, with a fourth colour, border, added
const Vapor = @import("vapor");
const Color = Vapor.Types.Color;

pub const Mode = enum(u8) { light, dark };

pub const ThemeTokens = enum(u8) { none, text, background, tint, border };

pub const Colors = struct {
    text: Color,
    background: Color,
    tint: Color,
    border: Color,
};

pub const Light = Colors{
    .text = .black,
    .background = .white,
    .tint = .hex("#002bff"),
    .border = .hex("#d4d4d8"),
};

pub const Dark = Colors{
    .text = .hex("#EAEAEA"),
    .background = .hex("#0F0F0F"),
    .tint = .hex("#C2FE0A"),
    .border = .hex("#27272a"),
};

pub var mode: Mode = .light;

// The JS runtime calls this at the start when the visitor's theme is dark
pub export fn setTheme(new_mode: Mode) void {
    mode = new_mode;
}

pub fn toggleTheme() void {
    mode = switch (mode) {
        .dark => .light,
        .light => .dark,
    };
    Vapor.lib.toggleTheme(); // switches the page, and remembers the choice
}
```

To add a colour, add its name in **four** places: `ThemeTokens`, `Colors`, `Light` and `Dark`. `.palette(.border)` then works. A token without a colour of the same name compiles, but shows no colour. Theme colours must be literal colours (`.hex`, `.rgb`, `.white`, ...), not `.palette(...)`; their alpha is not used (use `.transparentize(.palette(.tint), 0.5)` where you need it).

### Registering Themes

A new app does not do this yet. Without it, every `.palette(...)` colour is missing:

```zig
const Theme = @import("theme"); // the module, not the file

pub export fn init() void {
    Vapor.init(.{});
    Vapor.setGlobalStyleVariables(.{
        .themes = &.{
            .{ .name = "light", .theme = Theme.Light, .default = true },
            .{ .name = "dark", .theme = Theme.Dark },
        },
    });
    @import("routes/Page.zig").init();
}
```

- Exactly one theme is the `.default`. The other must be named `"dark"`: that is the one `Vapor.lib.toggleTheme()` switches to, and the one visitors with a dark system see.
- You can register more themes, but to show one your own JS has to set `<html data-theme="midnight">`.
- Texts without a colour get the one of `body` in `template.html`. Make that `color: rgb(var(--text));`, or they stay black in the dark theme.

### Using Theme Colors

```zig
const Theme = @import("theme");

fn render() void {
    // All .palette() colours change with the theme
    Box().background(.palette(.background)).border(.thin(.palette(.tint))).children({
        Text("Hello").font(16, 500, .palette(.text)).end();

        // Theme toggle button
        Button(Theme.toggleTheme, .{}).children({
            Text(if (Theme.mode == .dark) "Light" else "Dark").end();
        });
    });
}
```

### Theme Constants Pattern (for non-palette colors)

```zig
const Colors = struct {
    const muted = Vapor.Types.Color.hex("#71717a");
    const accent = Vapor.Types.Color.hex("#6366f1");
    const success = Vapor.Types.Color.hex("#10b981");
    const err = Vapor.Types.Color.hex("#ef4444");
};

fn render() void {
    Text("Error").font(14, 600, Colors.err).end();
}
```

---

## ICONS AND FONTS

### Icons

Icons are letters of an icon font. Name the ones the app uses in `src/config.zig`. A new app loads bootstrap-icons in `template.html`, so the class of any of its icons works (`"bi bi-<name>"`, names on icons.getbootstrap.com):

```zig
// src/config.zig
pub const IconTokens = struct {
    web: ?[]const u8 = null,    // class of the icon font's stylesheet
    svg: ?[]const u8 = null,    // not used
    letter: ?[]const u8 = null, // letter in the font given to Vapor.setFonts

    pub const motherboard = IconTokens{ .web = "bi bi-motherboard" };
    pub const search = IconTokens{ .web = "bi bi-search" };
    pub const home = IconTokens{ .web = "bi bi-house" };
    pub const plus = IconTokens{ .web = "bi bi-plus" };
    pub const check = IconTokens{ .web = "bi bi-check" };
    pub const chevron_down = IconTokens{ .web = "bi bi-chevron-down" };
    pub const moon = IconTokens{ .web = "bi bi-moon" };
};
```

Usage:
```zig
Icon(.search).end();
Icon(.home).font(20, 400, .palette(.tint)).end();
Icon(.check).font(16, 300, .palette(.text)).margin(.all(8)).end();
```

An icon that is not in `IconTokens` is a compile error. Add it there before you use it.

### Fonts

`.fontFamily("Inter")` only works if the app loads that font. List the app's fonts once, in `init`, after `Vapor.init`, and put the files in `assets/`:

```zig
pub export fn init() void {
    Vapor.init(.{});
    Vapor.setFonts(.{
        // For texts without a .fontFamily
        .body = "Inter, sans-serif",
        // The font of icons with a .letter
        .icons = "bootstrap-icons",
        .files = &.{
            // A variable font has all its weights in one file
            .{ .family = "Inter", .src = "/assets/fonts/Inter.woff2", .weight = 100, .max_weight = 900 },
            .{ .family = "Barlow", .src = "/assets/fonts/Barlow-Bold.woff2", .weight = 700 },
            .{ .family = "bootstrap-icons", .src = "/assets/fonts/bootstrap-icons.woff2" },
        },
    });
    @import("routes/Page.zig").init();
}
```

- `template.html` then needs no `@font-face`, Google Fonts or icon stylesheet.
- With `.icons` set, give icons their letter in that font: `pub const search = IconTokens{ .letter = "\u{f52a}" };`. An icon with only a `.web` class still needs the stylesheet.
- A browser loads a file when a text first uses it. To have one from the start, add `<link rel="preload" as="font" type="font/woff2" href="/assets/fonts/Inter.woff2" crossorigin>` to `template.html`.
- A Mac window uses the same list, if the files are in `.files` of `addMacApp`.

---

## ANIMATIONS — COMPLETE REFERENCE

### Core Concepts

Animations are defined as constants at file scope, then `.build()` is called at runtime in `init()`. They are registered globally by name.

```zig
const Animation = Vapor.Animation;

// Define at file scope (comptime)
const fadeIn = Animation.init("fadeIn")
    .prop(.opacity, 0, 1)
    .duration(300)
    .easing(.easeOut)
    .fill(.forwards);

// Build at runtime, in init, after Vapor.init
pub export fn init() void {
    Vapor.init(.{});
    fadeIn.build();
    Vapor.Page(.{ .route = "/" }, render, null);
}

fn render() void {
    Box().animationEnter("fadeIn").children({
        Text("Hello").end();
    });
}
```

Do not call `Vapor.Animation.new()`: `Vapor.init` does it, and calling it again drops the animations built before.

### Basic Animations with .prop()

```zig
// Single property
const fadeIn = Animation.init("fadeIn")
    .prop(.opacity, 0, 1);

// Multiple properties (animate simultaneously)
const growIn = Animation.init("growIn")
    .prop(.scale, 0.5, 1)
    .prop(.opacity, 0, 1);

const slideIn = Animation.init("slideIn")
    .prop(.translateX, -100, 0)
    .prop(.opacity, 0, 1);

const bounce = Animation.init("bounce")
    .prop(.translateY, 0, -20)
    .prop(.scale, 1, 1.1)
    .duration(300)
    .easing(.easeOutBack)
    .iterations(2);
```

### Timing Controls

```text
.duration(300)           // Duration in milliseconds
.delay(200)              // Delay before starting
.iterations(3)           // Play 3 times
.infinite()              // Loop forever
.dir(.normal)            // Forward
.dir(.reverse)           // Backward
.dir(.alternate)         // Forward then backward
.dir(.alternateReverse)  // Backward then forward
.fill(.none)             // Return to initial state after
.fill(.forwards)         // Keep final state (MOST COMMON)
.fill(.backwards)        // Apply initial state during delay
.fill(.both)             // Both forwards and backwards
```

### Easing Functions

**Basic:** `.linear`, `.ease`, `.easeIn`, `.easeOut`, `.easeInOut`
**Quad:** `.easeInQuad`, `.easeOutQuad`, `.easeInOutQuad`
**Cubic:** `.easeInCubic`, `.easeOutCubic`, `.easeInOutCubic`
**Back (overshoot):** `.easeInBack`, `.easeOutBack`, `.easeInOutBack`
**Bounce:** `.easeOutBounce`

### Keyframe Animations

For complex multi-step animations:

```zig
const glitch = Animation.init("glitch")
    .at(0)
        .set(.translateX, 0)
        .set(.opacity, 1)
    .at(20)
        .set(.translateX, -5)
        .set(.opacity, 0.8)
    .at(40)
        .set(.translateX, 5)
        .set(.opacity, 1)
    .at(60)
        .set(.translateX, -3)
        .set(.opacity, 0.9)
    .at(80)
        .set(.translateX, 3)
        .set(.opacity, 1)
    .at(100)
        .set(.translateX, 0)
        .set(.opacity, 1)
    .duration(200)
    .infinite();
```

Keyframe methods:
- `.at(percent)` — Set keyframe position (0–100)
- `.set(property, value)` — Set property at current keyframe
- `.setUnit(property, value, unit)` — Set with specific unit (.px, .percent, .deg, etc.)
- `.setColor(property, color)` — Set color at keyframe

### Animation Presets

```text
// Fade
Animation.fadeIn("myFadeIn")
Animation.fadeOut("myFadeOut")

// Slide (distance in pixels)
Animation.slideInLeft("slideL", 100)
Animation.slideInRight("slideR", 100)
Animation.slideInUp("slideU", 100)
Animation.slideInDown("slideD", 100)
Animation.slideOutLeft("outL", 100)
Animation.slideOutRight("outR", 100)
Animation.slideOutUp("outU", 100)
Animation.slideOutDown("outD", 100)

// Zoom
Animation.zoomIn("zoomIn")
Animation.zoomOut("zoomOut")

// Continuous (infinite)
Animation.spin("spinner")    // 360° rotation
Animation.pulse("pulse")     // Subtle scale pulse
```

A preset is an animation like any other: change it, and `.build()` it in `init()`:

```zig
const customFade = Vapor.Animation.fadeIn("customFade").duration(800).easing(.easeOutCubic);

pub fn init() void {
    customFade.build();
}
```

### Applying Animations

```zig in:learn_via_llm-ui
// Enter animation (plays when element enters DOM)
Box().animationEnter("fadeIn").children({ Text("In").end(); });

// Exit animation (plays before element is removed)
Box().animationExit("fadeOut").children({ Text("Out").end(); });

// Both enter and exit
Box()
    .animationEnter("slideIn")
    .animationExit("slideOut")
    .children({ Text("In and out").end(); });

// Runs while the condition holds; null is no animation
Text("Loading").animation(if (loading) "spinner" else null).end();

// Hover animation
Button(save, .{}).hover(.{ .animation = "pulse" }).children({ Text("Save").end(); });
```

The names are those given to `Animation.init("...")` or a preset. A name that was never built shows nothing.

### Exit Animations

When an element with an exit animation is removed, Vapor automatically:
1. Plays the exit animation
2. Waits for it to complete
3. Removes the element from the DOM

```zig
const Animation = Vapor.Animation;
var show_toast = false;
const enter = Animation.init("toast-enter")
    .prop(.translateY, -20, 0)
    .prop(.opacity, 0, 1)
    .duration(300).easing(.easeOut).fill(.forwards);

const exit = Animation.init("toast-exit")
    .prop(.opacity, 1, 0)
    .prop(.scale, 1, 0.95)
    .duration(200).easing(.easeIn).fill(.forwards);

pub fn init() void {
    enter.build();
    exit.build();
}

fn render() void {
    if (show_toast) {
        Box().animationEnter("toast-enter").animationExit("toast-exit").children({
            Text("Notification!").end();
        });
    }
}
```

### CSS Transitions (vs Animations)

Use transitions for smooth property changes on state updates. Use animations for complex sequences.

```zig in:learn_via_llm-ui
// Transition — smooth sidebar expand/collapse. Width and padding must be NAMED:
// .duration(ms) alone animates only the look (colours, opacity, transform...).
Box()
    .width(if (expanded) .px(240) else .px(60))
    .transition(.{
        .properties = &.{ .width, .opacity, .padding },   // or &.{ .look, .layout }
        .duration = 100,
        .timing = .easeInOut,
    })
    .children({ Text("Sidebar").end(); });
```

### Animatable Properties

**Transforms:** `.translateX`, `.translateY`, `.translateZ`, `.scale`, `.scaleX`, `.scaleY`, `.rotate`, `.rotateX`, `.rotateY`, `.rotateZ`, `.skewX`, `.skewY`
**Visual:** `.opacity`, `.blur`, `.brightness`, `.saturate`, `.backgroundColor`
**Layout:** `.width`, `.height`, `.top`, `.bottom`, `.left`, `.right`, `.marginTop`, `.marginBottom`, `.marginLeft`, `.marginRight`, `.paddingTop`, `.paddingBottom`, `.paddingLeft`, `.paddingRight`, `.borderRadius`, `.borderWidth`

### Best Practices

1. Define animations as file-scope constants; `.build()` them in init, after `Vapor.init`
2. Use meaningful names — they're global ("modalFadeIn" not "fade")
3. Use `.fill(.forwards)` to keep final state
4. Prefer transforms over layout properties (GPU-accelerated)
5. Keep durations 150–300ms (>500ms feels sluggish)
6. `.easeOut` for entrances, `.easeIn` for exits
7. Never build inside render() — it builds every frame

---

## VAPORIZE: FORMS FROM STRUCTS

Define a struct → get a complete validated form with zero boilerplate. Vaporize is a package of its own. Add it with `zig fetch --save=vaporize "git+https://github.com/senet-toolbox/vaporize#zig-0.17"`, and in `build.zig` give it the app's vapor:

```zig build in:learn_via_llm-build
// build.zig — in a new app: in appFor, where vapor_module is made
const vaporize_module = b.dependency("vaporize", .{ .target = target, .optimize = optimize }).module("vaporize");
vaporize_module.addImport("vapor", vapor_module);
// then add .{ .name = "vaporize", .module = vaporize_module } to the app's .imports
```

Its forms use theme tokens and icons a new app does not have; the compiler names the ones to add.

```zig
const Vaporize = @import("vaporize");

const LoginForm = struct {
    email: []const u8 = "",
    password: []const u8 = "",
};

var vaporizer: Vaporize.Compiler = undefined;
var form: Vaporize.Form(LoginForm) = .{};

pub fn init() void {
    vaporizer = Vaporize.init(Vapor.arena(.persist), .{}) catch return;
    form.compile() catch return;
}

fn render() void { form.render(); }
```

### Type-Driven Field Generation

| Zig Type             | Generated Input  |
|----------------------|------------------|
| `[]const u8`         | TextField        |
| `[]const []const u8` | TextArea         |
| `i32`, `u32`, etc.   | Number TextField |
| `enum`               | Radio buttons    |
| `struct`             | A section with its fields |
| `Vaporize.Condition(Form)` | A switch that shows or hides another field |

`bool`, floats and arrays such as `[16]u8` get **no input**, without an error.

### Validation

```zig
const Vaporize = @import("vaporize");
const Validation = Vaporize.Validation;

const Form = struct {
    username: []const u8 = "",
    email: []const u8 = "",
    password: []const u8 = "",
    age: u6 = 0,

    pub var __validations = .{
        .username = Validation{ .min = 3, .max = 10, .err = "3-10 characters" },
        .email = Validation{ .field_type = .email },
        .password = Validation{ .field_type = .password },
        .age = Validation{ .min_value = 18, .max_value = 120, .err = "Must be 18-120" },
    };
};
```

**Validation options:** `.field_type` (.string/.email/.password/.telephone/.number/.credit_card/.expiry/.cvv), `.min`/`.max` (string length), `.min_value`/`.max_value` (numeric), `.includes`/`.excludes` (text), `.required`, `.match` with `.target_field`, `.placeholder`, `.err`. `.pattern` and `.depends_on` exist but do nothing.

**Type boundaries as validation:** `u6` holds 0–63. To limit a text, use `.max = 16`.

### Custom Components, Nested Structs, Conditionals

```zig
const Vaporize = @import("vaporize");

const Order = struct {
    // Nested structs become form sections
    account: struct { email: []const u8 = "", password: []const u8 = "" } = .{},

    // Conditional fields: a switch that shows or hides the field it names
    shipping_same: Vaporize.Condition(Order) = .{
        .callback = sameAsBilling,
        .target_field = "shipping",
    },
    shipping: struct { address: []const u8 = "", city: []const u8 = "" } = .{},

    // A component of your own for a field
    payment_method: []const u8 = "",
    pub const __components = .{ .payment_method = PaymentMethod };
};

fn sameAsBilling(order: *Order) void {
    order.shipping = .{ .address = "", .city = "" };
}

fn PaymentMethod(order: *Order, err: ?Vaporize.ValidationError) void {
    TextField(.string).bind(&order.payment_method).end();
    if (err) |e| Text(e.message).end();
}
```

### Form Submission

```zig
const Vaporize = @import("vaporize");

const Login = struct { email: []const u8 = "" };
var form: Vaporize.Form(Login) = .{ .on_submit = onSubmit };

fn onSubmit(data: Login) void {
    // data is your actual struct, fully typed and validated
    std.log.info("{s}", .{data.email});
}
```

---

## VAPORIZE: MARKDOWN TO UI

```zig
const Vaporize = @import("vaporize");

var vaporizer: Vaporize.Compiler = undefined;
var markdown: vaporizer.MarkDown(.{}) = .{}; // vaporizer.MarkDown, not Vaporize.MarkDown

const content =
    \\# Main Heading
    \\
    \\- Item 1
    \\  - Nested item
    \\- Item 2
;

pub fn init() void {
    vaporizer = Vaporize.init(Vapor.arena(.persist), .{}) catch return;
    markdown.compile(content) catch return;
}

fn render() void {
    markdown.render() catch return; // an error if it was not compiled
}
```

### Embedding Components

```zig
const Vaporize = @import("vaporize");

var vaporizer: Vaporize.Compiler = undefined; // Vaporize.init(...) in init()
var markdown: vaporizer.MarkDown(.{
    .{ .tag = "counter", .function = counter },
}) = .{};

var count: u32 = 0;
fn increment() void { count += 1; }

fn counter() void {
    Button(increment, .{}).children({ Text(count).end(); });
}

// In the markdown text, a line with @counter shows the component
```

Share one vaporizer instance across files.

---

## HTTP DATA FETCHING

### GET Request

```zig
fn fetchData() void {
    Vapor.fetch("http://localhost:8080/api/data", .{
        .method = .GET,
        .use_credentials = true,
    }).handle(handleResponse, .{});
}

fn handleResponse(response: Vapor.Fetch.Result) void {
    switch (response) {
        .ok => |resp| {
            // resp.status (u16), resp.body ([]const u8) — parse JSON, populate state, etc.
            std.log.info("{d}: {s}", .{ resp.status, resp.body });
        },
        .err => |resp| {
            std.log.err("Failed: {s}", .{resp.message});
        },
    }
}
```

`Vapor.fetch(url, options)` returns a `*Vapor.Fetch.Request`; keep it to read `req.state()` (`.idle`, `.loading`, `.ok`, `.err`) or `req.response()` while rendering. `handle(cb, args)` calls `cb(result, args...)`. GET/OPTIONS requests to the same URL share one `Request`; other methods get their own unless you pass the same `.key`.

### POST Request

```zig
var requesting: bool = false;
var err_msg: ?[]const u8 = null;

fn submitData() void {
    requesting = true;
    Vapor.fetch("http://localhost:8080/api/submit", .{
        .method = .POST,
        .use_credentials = true,                                // send cookies cross-origin
        .headers = .{ .content_type = "application/json" },
        .body = "{\"name\":\"Ada\"}",
        .body_type = .json,
    }).handle(handleSubmitResponse, .{});
}

fn handleSubmitResponse(response: Vapor.Fetch.Result) void {
    requesting = false;
    switch (response) {
        .ok => err_msg = null,
        .err => |resp| { err_msg = resp.message; },
    }
}
```

---

## BOUND ELEMENTS

Bind to DOM elements for programmatic access. An `Element` works once its element is on the page: use it in a mount hook or an event handler, not in `render()` itself.

```zig
var box: Vapor.Element = .{};
var search_field: Vapor.Element = .{};
var query: []const u8 = "";

fn mount() void {
    search_field.focus();  // Focus on mount
}

fn render() void {
    Vapor.Hooks(.{ .mounted = mount })({
        Box().ref(&box).children({
            TextField(.string).ref(&search_field).bind(&query).end();
        });
    });
}

// Get bounds
fn logPosition() void {
    if (box.getBoundingClientRect()) |bounds| {
        std.log.info("{d},{d} {d}x{d}", .{ bounds.left, bounds.top, bounds.width, bounds.height });
    }
}

// Scroll
fn scroll() void {
    box.scrollToTop(100);
    box.scrollIntoView(.{ .block = .nearest });
}
```

---

## RENDERING ENGINE

Vapor uses a virtual DOM with game-engine-style reconciliation:

1. **Tree Construction** — builds UI tree in WASM memory
2. **Diffing** — compares current and new tree states
3. **Dirty Tracking** — marks changed nodes
4. **Selective Updates** — outputs three arrays:
   - Nodes to **remove**
   - Nodes to **add**
   - Nodes to **update**

Applied to the DOM granularly. Access via:
```zig
fn logChanges() void {
    std.log.info("{d} changed, {d} added, {d} removed", .{
        Vapor.lib.dirty_nodes.items.len,
        Vapor.lib.added_nodes.items.len,
        Vapor.Animation.removalCount(),
    });
}
```

**Key difference from React:** your page's whole `render()` runs on every update, and only the elements that come out different touch the DOM. There is no memoizing and no dependency list to maintain.

---

## PERFORMANCE

Measured by vapor's authors on a page of 2,000 rows (20,000 elements), version 4.5.1:

| Action                  | Time     |
|-------------------------|----------|
| Move or delete a row    | 15-17 ms |
| Add 1,000 rows          | 59-66 ms |

- The size of an app's wasm depends almost entirely on what it uses; icon sets and component libraries take most. Measure your own release build.
- Give rows an `.id()`, so a moved row is moved and not rebuilt.
- Long list? Render only the part on screen.

---

## PROJECT STRUCTURE

```
my-app/
├── build.zig                 # Packages, release and Mac app
├── build.zig.zon             # Dependencies and their versions
├── template.html             # The page the app runs in: title, fonts, body styles
├── assets/                   # Served at /assets/...
└── src/
    ├── main.zig              # Entry: Vapor.init, themes, pages, layouts
    ├── generator.zig         # Writes the prerendered pages
    ├── Theme.zig             # Theme color definitions
    ├── config.zig            # Icon tokens
    ├── components/           # Reusable components (one per file)
    │   ├── Counter.zig
    │   └── Navbar.zig
    └── routes/               # Page files
        ├── Page.zig          # → "/"
        ├── about/
        │   └── Page.zig      # → "/about"
        └── dashboard/
            ├── Page.zig      # → "/dashboard"
            └── settings/
                └── Page.zig  # → "/dashboard/settings"
```

Routes come from the folders when a page registers with `.src = @src()`. `zig-out/` and `release/` are made by builds: do not edit them.

**Conventions:**
- One component per file
- State at file scope
- Cross-file sharing via `@import`
- Mark functions as `pub` to call from other files
- `export` for JS bridge access

### File Structure Convention

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Stack = Vapor.Stack;
const Text = Vapor.Text;
const Button = Vapor.Button;

const Task = struct { title: []const u8 };

// ============ ANIMATIONS ============
const fadeIn = Vapor.Animation.fadeIn("taskFadeIn");

// ============ STYLES ============
const card_style = Vapor.Style{ .padding = .all(16), .child_gap = 8 };

// ============ STATE ============
var tasks: Vapor.Array(Task) = undefined;
var show_help = false;

// ============ INIT ============
pub fn init() void {
    fadeIn.build();
    tasks = Vapor.array(Task, .persist);
    Vapor.Page(.{ .src = @src() }, render, null);
}

// ============ HANDLERS ============
fn addTask() void {
    tasks.append(.{ .title = "New task" }) catch return;
}
fn deleteTask(index: usize) void {
    _ = tasks.orderedRemove(index);
}
fn toggleHelp() void { show_help = !show_help; }

// ============ UI HELPERS ============
fn renderCard(task: Task, index: usize) void {
    Stack().style(&card_style).animationEnter("taskFadeIn").children({
        Text(task.title).end();
        Button(deleteTask, .{index}).children({ Text("Delete").end(); });
    });
}

// ============ RENDER ============
fn render() void {
    // Main UI
    Button(addTask, .{}).children({ Text("Add").end(); });
    Button(toggleHelp, .{}).children({ Text("Help").end(); });
    for (tasks.items, 0..) |task, i| renderCard(task, i);

    // Overlays LAST
    if (show_help) {
        Stack().pos(.full(.fixed)).zIndex(999).background(.white).children({
            Text("Help").end();
            Button(toggleHelp, .{}).children({ Text("Close").end(); });
        });
    }
}
```

---

## TESTING YOUR APP

`Vapor.testing.App` renders your pages natively inside `zig build test` — no browser — so tests can read what pages show and fire events at them. Elements are found by their `.id()`. After each event the page renders again, as in the browser; links, `Vapor.navigate` and `Vapor.back` are followed.

```zig file:main.zig
// src/main.zig
const Vapor = @import("vapor");

var count: u32 = 0;
var name: []const u8 = "";
fn increment() void { count += 1; }

pub export fn init() void {
    Vapor.init(.{});
    Vapor.Page(.{ .route = "/" }, Home, null);
    Vapor.Page(.{ .route = "/about" }, About, null);
}

fn Home() void {
    Vapor.Text(count).id("count").end();
    Vapor.Button(increment, .{}).id("increment").children({ Vapor.Text("+").end(); });
    Vapor.TextField(.string).id("name").bind(&name).end();
    Vapor.Text(name).id("greeting").end();
    Vapor.Link(.{ .url = "/about" }).id("about-link").children({ Vapor.Text("About").end(); });
}

fn About() void { Vapor.Text("About").end(); }
```

```zig
const std = @import("std");
const Vapor = @import("vapor");
const app_main = @import("main.zig");

test "the counter counts" {
    var app = try Vapor.testing.App.start(app_main.init);   // your exported init
    defer app.deinit();

    try app.visit("/");
    try app.expectText("count", "0");
    try app.click("increment");          // reaches the Button through its label too
    try app.expectText("count", "1");

    try app.input("name", "Ziggy");      // fires the field's input event
    try app.expectText("greeting", "Ziggy");

    try app.click("about-link");
    try std.testing.expectEqualStrings("/about", app.path());
}
```

- Also: `app.fire(id, .keydown, .{ .key = "Enter", .ctrl = true })`, `app.text(id)`, `app.exists(id)`, `app.find(id)` (walk the tree), `app.html(allocator)` (the page as HTML, for snapshots), `app.rerender()`.
- The test module needs `link_libc = true`.
- Not simulated (need a browser): layout, CSS, `fetch`, timers, and the DOM hooks `onMount`, `onDestroy`, `onLayout`.
- Unknown paths render the built-in not-found page, whose elements have ids (`vapor-not-found`, `vapor-not-found-back`, `vapor-not-found-home`, ...).

---

## GOTCHAS & COMMON MISTAKES

| Mistake | Fix |
|---------|-----|
| State inside `render()` | Move `var` declarations outside render |
| `saved = input_text` (string reference) | `saved = Vapor.arena(.persist).dupe(u8, input_text) catch return` |
| `Button(fn)` | `Button(fn, .{})` — the args tuple is always required |
| `for (items) \|_, i\|` | Use `for (items, 0..) \|item, i\|` — need `0..` for index |
| `.frame` data in `.persist` array | Match arena lifetimes — both must be `.persist` |
| Using `Box()` for vertical lists | Use `Stack()` — Box is ROW (horizontal) by default |
| Animations do nothing | `.build()` each inside `init()`, after `Vapor.init`; attach it by the same name. Never call `Vapor.Animation.new()` |
| Forgetting `.end()` on leaf elements | Always terminate Text, Image, TextField, Icon, etc. |
| Mount logic in `render()` | Use `Vapor.Hooks(.{ .mounted = fn })({})` |
| Wrong event handler signature | `Button(fn, .{a})`→`fn(A) void` (no event); `.onEvent(.e, fn, .{a})`→`fn(A, *Event) void` |
| `.onEvent(.click, fn)` / `.onChange(fn)` | Pass the args tuple: `.onEvent(.click, fn, .{})`, `.onChange(fn, .{})` |
| onClick on Box | Use `.onEvent(.click, fn, .{})` — `onClick` doesn't exist |
| A `Form`'s, `.scroll` or `.pointermove` handler changes state, but the page does not | Call `Vapor.cycle()` at the end of it |
| onChange on Box | It listens for the DOM `input` event: use it on TextField/TextArea |
| `.background(.{ .color = c })` | `.background(c)` — background and text colour both take a plain `Color` |
| `.rgba(255, 0, 0, 255)` | Alpha is 0.0–1.0: `.rgba(255, 0, 0, 1.0)` or `.rgb(255, 0, 0)` |
| `.interaction(...)`, `Interactive.focus` | They do not exist — use `.hover(...)` and `.focusVisible(...)` / `.focusRing(c)` |
| `.visual = .{ .shadow = ... }` or `.hover(.{ .shadow = ... })` shows nothing | The field is `.new_shadow`; only the chained call is `.shadow(...)` |
| `.padding(...)` or `.pl(...)` before `.style(&s)` | Put `.style(&s)` first: the calls after it override it, and `.pl` keeps the style's other sides |
| `style.merge(.{ .visual = ... })` loses the border and font | `merge` and `extend` replace the whole `.visual`. Repeat what should stay, or chain calls |
| `.palette(...)` shows no colour | Register the themes with `Vapor.setGlobalStyleVariables` in `init`; a new app does not |
| `.palette(.primary)`, `Icon(.close)` do not compile | A new app has only `.text`, `.background`, `.tint` and the icon `.motherboard`. Add yours in `Theme.zig` and `config.zig` |
| `.hover(...)`, `.maxWidth(...)` or `.hideOn(...)` on a `TextField` | It does not have them. Put it in a `Box` that does |
| `.fontFamily("Inter")` shows another font | The app has to load it: `Vapor.setFonts` |
| `.columns(3)` does nothing | Give each child `.width(.percent(33))`, and the parent `.wrap(.wrap)` |
| `/* comment */`, `a ? b : c`, `x ** 3` | Not in Zig 0.17: use `//`, `if (a) b else c`, `@splat` |
| Tabs/steps switching content in one place look glitchy or animate old sizes | Give each branch's root its own `.id(...)` so its content is built fresh |
| Expecting `.duration(200)` to animate width/height/padding | `.duration` animates only the look; name them: `.transition(.{ .properties = &.{ .look, .layout }, .duration = 200 })` |
| `metal create vapor app`, `metal release` | The framework comes first: `metal vapor create app`, `metal vapor release` |
| Two `.responsive(.mobile, ...)` calls | The second replaces the first — put all mobile overrides in one call |
| `if (Vapor.isMobile())` for layout | The static generator always answers false; use `.hideOn`/`.showOn`/`.responsive` (CSS) |
| Comparing `Vapor.currentPath()` with a trailing-slash route | `currentPath()` never ends in `/` (except `"/"`); register and compare routes without it |
| `try Vapor.registerHook(...)` | It returns `?usize`: `_ = Vapor.registerHook(path, fn, .before);` |
| `Vapor.print("msg", .{})` | Takes a level first: `Vapor.print(.info, "msg", .{})` |
| Forgetting `pub` on functions | Other files can't call non-pub functions |
| Not calling `Vapor.init(.{})` first | Must be first call in `export fn init()` |

---

## DOM UTILITIES

```zig in:learn_via_llm-ui
Vapor.alert("Say {s}", .{"Hi"});
Vapor.scrollIntoView(element_id, .{ .block = .nearest });
if (Vapor.getComponentBounds(element_id)) |bounds| std.log.info("{d}", .{bounds.width});
const heading_ids = Vapor.queryComponentIds(.Heading) catch &.{};
Vapor.navigate("/path");
Vapor.FileReader.downloadFile("data.json", content, .@"application/json");
const label = Vapor.fmtln("Count: {d}", .{counter});  // frame-scoped formatted string
Vapor.timeout("hide-toast", 3000, hideToast, .{});   // fn() once after 3s; same name replaces a pending one
Vapor.lib.cancelTimeout("hide-toast");
Vapor.lib.loopInterval("clock", 1000, callback, .{}); // fn() every second; start it once, in init()
Vapor.Clipboard.copy("text");
```

### Storage

```zig
fn remember() void {
    Vapor.store("volume", @as(u32, 80));  // localStorage: a string, number, bool or enum
    Vapor.setCookie("seen=yes; Path=/; SameSite=Lax");
}

pub fn init() void {
    const volume = Vapor.load(u32, "volume") orelse 50; // null if missing or not a u32
    const seen = Vapor.getCookie("seen") != null;
    std.log.info("{d} {}", .{ volume, seen });
}
```

The key `"theme"` is taken: it holds the visitor's light or dark choice.

### More Modules

- `Vapor.Browser` — canvas, audio, geolocation, IndexedDB, websockets, notifications and other browser APIs
- `keystone`, a module of the vapor package — sign-in with Google, GitHub, Apple or Azure; needs a backend. In `build.zig`: `exe.root_module.addImport("keystone", vapor_dep.module("keystone"));`
- `opaque-ui`, a package — ready-made components such as `Toast`, `Tabs`, `Select`, `Sheet`, `DatePicker` and `Table`. Call `Opaque.new()` in `init()`. It needs more theme tokens and icons than a new app has; the compiler names them

---

## COMPLETE EXAMPLES

### Example 1: Todo List Application

A complete, properly laid out todo list with add, delete, toggle, Enter key support, and item count.

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Stack = Vapor.Stack;
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;
const TextField = Vapor.TextField;
const TextFmt = Vapor.TextFmt;
const Center = Vapor.Center;

// ============ DATA ============
const TodoItem = struct {
    text: []const u8,
    completed: bool = false,
};

// ============ STATE ============
var todos: Vapor.Array(TodoItem) = undefined;
var input: []const u8 = "";

// ============ INIT ============
pub fn init() void {
    todos = Vapor.array(TodoItem, .persist);
    Vapor.Page(.{ .src = @src() }, render, null);
}

// ============ HANDLERS ============
fn addTodo() void {
    if (input.len == 0) return;
    const copy = Vapor.arena(.persist).dupe(u8, input) catch return;
    todos.append(.{ .text = copy }) catch return;
    input = "";
}

fn deleteTodo(i: usize) void {
    if (i < todos.items.len) _ = todos.orderedRemove(i);
}

fn toggleTodo(i: usize) void {
    if (i < todos.items.len) todos.items[i].completed = !todos.items[i].completed;
}

fn onKey(evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Enter")) {
        evt.preventDefault();
        addTodo();
    }
}

// ============ STYLES ============
const container_style = Vapor.Style{
    .size = .{ .width = .px(500) },
    .padding = .all(24),
    .visual = .{
        .background = .white,
        .border = .round(.hex("#e2e8f0"), .all(12)),
        .new_shadow = .card(.hex("#00000011")),
    },
};

const add_btn_style = Vapor.Style{
    .padding = .xy(20, 12),
    .visual = .{
        .background = .hex("#4299e1"),
        .text_color = .white,
        .font_weight = 600,
        .border = .round(.transparent, .all(8)),
    },
    .interactive = .{ .hover = .{ .transform = .scale() } },
};

const todo_item_style = Vapor.Style{
    .layout = .x_between_center,
    .padding = .xy(16, 12),
    .visual = .{
        .background = .hex("#f7fafc"),
        .border = .round(.hex("#e2e8f0"), .all(8)),
    },
};

// ============ RENDER ============
fn render() void {
    Center().height(.percent(100)).background(.hex("#f0f0f0")).children({
        // Stack = vertical layout for the whole card
        Stack().style(&container_style).spacing(16).children({

            // Title
            Text("My Todos").font(24, 700, .hex("#1a202c")).end();

            // Input row — Box = horizontal (input beside button)
            Box().spacing(8).layout(.left_center).children({
                TextField(.string)
                    .bind(&input)
                    .placeholder("What needs to be done?")
                    .width(.expand)
                    .padding(.all(12))
                    .border(.round(.hex("#e2e8f0"), .all(8)))
                    .onEvent(.keydown, onKey, .{})
                    .end();
                Button(addTodo, .{}).style(&add_btn_style).children({
                    Text("Add").end();
                });
            });

            // Todo items — Stack = vertical list
            Stack().spacing(8).children({
                if (todos.items.len == 0) {
                    Text("No todos yet. Add one above!")
                        .font(14, 400, .hex("#a0aec0"))
                        .padding(.all(20))
                        .end();
                } else {
                    for (todos.items, 0..) |todo, i| {
                        renderTodoItem(todo, i);
                    }
                }
            });

            // Footer count
            if (todos.items.len > 0) {
                TextFmt("{d} item{s}", .{
                    todos.items.len,
                    if (todos.items.len == 1) "" else "s",
                }).font(12, 400, .hex("#a0aec0")).margin(.{ .top = 4 }).end();
            }
        });
    });
}

fn renderTodoItem(todo: TodoItem, index: usize) void {
    // Box = horizontal row (text on left, buttons on right)
    Box().style(&todo_item_style).children({
        // Left side: text
        Text(todo.text)
            .font(16, if (todo.completed) 400 else 500,
                if (todo.completed) .hex("#a0aec0") else .hex("#2d3748"))
            .textDecoration(if (todo.completed) .line_through else .none)
            .end();

        // Right side: action buttons (horizontal)
        Box().spacing(8).children({
            Button(toggleTodo, .{index}).pointer().children({
                Text(if (todo.completed) "Undo" else "Done")
                    .font(13, 500, .hex("#4299e1")).end();
            });
            Button(deleteTodo, .{index}).pointer().children({
                Text("Delete").font(13, 500, .hex("#e53e3e")).end();
            });
        });
    });
}
```

### Example 2: Dashboard with Sidebar Navigation

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Stack = Vapor.Stack;
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;

// ============ NAV ITEMS ============
const NavItem = enum {
    overview,
    tables,
    settings,

    pub fn label(self: NavItem) []const u8 {
        return switch (self) {
            .overview => "Overview",
            .tables => "Tables",
            .settings => "Settings",
        };
    }

    pub fn route(self: NavItem) []const u8 {
        return switch (self) {
            .overview => "/dashboard",
            .tables => "/dashboard/tables",
            .settings => "/dashboard/settings",
        };
    }
};

// ============ STATE ============
var selected_nav: NavItem = .overview;
var sidebar_expanded: bool = false;

// ============ HANDLERS ============
fn selectNav(item: NavItem) void {
    selected_nav = item;
    // To give each section its own URL instead, register a Page per item.route()
    // and call Vapor.navigate(item.route()) — an unregistered path shows the not-found page.
}

fn onSidebarHover(_: *Vapor.Event) void { sidebar_expanded = true; }
fn onSidebarLeave(_: *Vapor.Event) void { sidebar_expanded = false; }

// ============ INIT ============
pub fn init() void {
    Vapor.Page(.{ .route = "/dashboard" }, render, null);
}

// ============ RENDER ============
fn render() void {
    // Full page: sidebar + content side by side
    Box().width(.percent(100)).height(.percent(100)).children({

        // Sidebar (vertical)
        renderSidebar();

        // Main content (takes remaining space). The .id per section makes each
        // branch build its own elements instead of restyling the previous section's.
        Stack()
            .id(@tagName(selected_nav))
            .width(.expand)
            .height(.percent(100))
            .padding(.all(24))
            .spacing(24)
            .scroll(.scrollY())
            .children({
            switch (selected_nav) {
                .overview => renderOverview(),
                .tables => Text("Tables Page").end(),
                .settings => Text("Settings Page").end(),
            }
        });
    });
}

fn renderSidebar() void {
    const width: Vapor.Types.Sizing = if (sidebar_expanded) .px(220) else .px(60);

    Stack()
        .width(width)
        .height(.percent(100))
        .padding(.all(10))
        .spacing(4)
        .background(.palette(.background))
        .border(.right(1, .hex("#d4d4d8")))
        .transition(.{
            .properties = &.{ .width, .opacity, .padding },
            .duration = 100,
            .timing = .easeInOut,
        })
        .onHover(onSidebarHover, .{})
        .onLeave(onSidebarLeave, .{})
        .children({

        // Nav items
        for (std.enums.values(NavItem)) |nav| {
            const active = selected_nav == nav;

            Button(selectNav, .{nav})
                .width(.percent(100))
                .height(.px(40))
                .layout(.left_center)
                .spacing(12)
                .padding(.xy(12, 0))
                .pointer()
                .duration(150)
                .background(if (active) .palette(.tint) else .transparent)
                .hover(.{
                    .background = if (active) .palette(.tint) else .transparentize(.palette(.tint), 0.15),
                })
                .children({

                // Collapsed, the button shows the first letter
                Text(if (sidebar_expanded) nav.label() else nav.label()[0..1])
                    .font(14, if (active) 600 else 400,
                        if (active) .palette(.background) else .palette(.text))
                    .end();
            });
        }
    });
}

fn renderOverview() void {
    Text("Dashboard Overview").font(28, 700, .palette(.text)).end();

    // Summary cards (horizontal row)
    Box().width(.percent(100)).spacing(16).children({
        summaryCard("Total Users", "12,847");
        summaryCard("Active Sessions", "342");
        summaryCard("Revenue", "$48,500");
    });
}

fn summaryCard(title: []const u8, value: []const u8) void {
    Stack()
        .width(.expand)
        .padding(.all(16))
        .spacing(8)
        .border(.thin(.hex("#d4d4d8")))
        .children({
        Text(title).font(14, 300, .hex("#71717a")).end();
        Text(value).font(28, 600, .palette(.text)).end();
    });
}
```

### Example 3: Modal Dialog

```zig
var show_modal: bool = false;

fn openModal() void { show_modal = true; }
fn closeModal() void { show_modal = false; }

fn render() void {
    // Main content
    Center().height(.percent(100)).children({
        Button(openModal, .{})
            .padding(.xy(24, 12))
            .background(.palette(.tint))
            .border(.round(.transparent, .all(8)))
            .pointer()
            .children({ Text("Open Modal").font(16, 600, .palette(.background)).end(); });
    });

    // Modal overlay — rendered LAST for correct z-order
    if (show_modal) {
        Center()
            .pos(.full(.fixed))
            .zIndex(999)
            .background(.transparentize(.black, 0.5))
            .children({
                // Fills the overlay: a click beside the modal closes it
                Button(closeModal, .{}).pos(.full(.absolute)).ariaLabel("Close").end();

                // .pos(.relative) puts the modal above that button
                Stack()
                    .role(.dialog)
                    .ariaLabel("Modal Title")
                    .pos(.relative)
                    .width(.px(400))
                    .maxWidth(.percent(90))
                    .padding(.all(24))
                    .spacing(16)
                    .background(.palette(.background))
                    .border(.round(.hex("#d4d4d8"), .all(12)))
                    .shadow(.card(.hex("#00000022")))
                    .children({
                        Text("Modal Title").font(20, 600, .palette(.text)).end();
                        Text("This is the modal content. You can put anything here.")
                            .font(14, 400, .palette(.text)).end();
                        Box().layout(.right_center).children({
                            Button(closeModal, .{})
                                .padding(.xy(20, 10))
                                .background(.palette(.tint))
                                .border(.round(.transparent, .all(8)))
                                .pointer()
                                .children({ Text("Close").font(14, 600, .palette(.background)).end(); });
                        });
                    });
            });
    }
}
```

### Example 4: Form with Validation

```zig
var email: []const u8 = "";
var password: []const u8 = "";
var email_error: ?[]const u8 = null;
var password_error: ?[]const u8 = null;

fn validateEmail() bool {
    if (email.len == 0) { email_error = "Email is required"; return false; }
    if (std.mem.indexOf(u8, email, "@") == null) { email_error = "Invalid email format"; return false; }
    email_error = null;
    return true;
}

fn validatePassword() bool {
    if (password.len < 8) { password_error = "Password must be at least 8 characters"; return false; }
    password_error = null;
    return true;
}

fn submit() void {
    const email_ok = validateEmail();
    const pass_ok = validatePassword();
    if (email_ok and pass_ok) {
        // Submit form...
        std.log.info("Submitting: {s}", .{email});
    }
}

fn onKeyDown(evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Enter")) { evt.preventDefault(); submit(); }
}

fn render() void {
    Center().height(.percent(100)).background(.hex("#f5f5f5")).children({
        Stack().width(.px(400)).padding(.all(32)).spacing(20)
            .background(.white).border(.round(.hex("#e2e8f0"), .all(12)))
            .shadow(.card(.hex("#00000011")))
            .children({

            Text("Sign In").font(24, 700, .hex("#1a202c")).end();

            // Email field
            Stack().spacing(4).children({
                Label("Email").font(14, 500, .hex("#4a5568")).end();
                TextField(.email)
                    .bind(&email)
                    .placeholder("you@example.com")
                    .width(.percent(100))
                    .padding(.all(12))
                    .border(.round(
                        if (email_error != null) .hex("#e53e3e") else .hex("#e2e8f0"),
                        .all(8),
                    ))
                    .onEvent(.keydown, onKeyDown, .{})
                    .end();
                if (email_error) |err| {
                    Text(err).font(12, 400, .hex("#e53e3e")).end();
                }
            });

            // Password field
            Stack().spacing(4).children({
                Label("Password").font(14, 500, .hex("#4a5568")).end();
                TextField(.password)
                    .bind(&password)
                    .placeholder("Enter password")
                    .width(.percent(100))
                    .padding(.all(12))
                    .border(.round(
                        if (password_error != null) .hex("#e53e3e") else .hex("#e2e8f0"),
                        .all(8),
                    ))
                    .onEvent(.keydown, onKeyDown, .{})
                    .end();
                if (password_error) |err| {
                    Text(err).font(12, 400, .hex("#e53e3e")).end();
                }
            });

            // Submit button
            Button(submit, .{})
                .width(.percent(100))
                .padding(.vertical(14))
                .layout(.center)
                .background(.hex("#4299e1"))
                .border(.round(.transparent, .all(8)))
                .pointer()
                .hoverScale()
                .children({
                    Text("Sign In").font(16, 600, .white).end();
                });
        });
    });
}
```

### Example 5: Dropdown / Select
The arrow is a text character, so the example needs no icon. With `chevron_down` in `config.zig`, use `Icon(.chevron_down)`.
```zig
var show_dropdown: bool = false;
var selected_option: ?[]const u8 = null;

const options = [_][]const u8{ "Option A", "Option B", "Option C", "Option D" };

fn toggleDropdown() void { show_dropdown = !show_dropdown; }

fn selectOption(option: []const u8) void {
    selected_option = option;
    show_dropdown = false;
}

fn render() void {
    Box().pos(.relative).children({
        // Trigger button
        Button(toggleDropdown, .{})
            .width(.px(200))
            .padding(.xy(12, 10))
            .layout(.x_between_center)
            .border(.round(.hex("#d4d4d8"), .all(8)))
            .pointer()
            .children({
                Text(selected_option orelse "Select...").font(14, 400, .palette(.text)).end();
                Text(if (show_dropdown) "▲" else "▼").font(10, 400, .palette(.text)).end();
            });

        // Dropdown menu
        if (show_dropdown) {
            Stack()
                .pos(.tl(.px(44), .px(0), .absolute))
                .zIndex(100)
                .width(.px(200))
                .background(.palette(.background))
                .border(.round(.hex("#d4d4d8"), .all(8)))
                .shadow(.card(.transparentize(.black, 0.1)))
                .children({
                for (options) |option| {
                    const is_selected = if (selected_option) |sel| std.mem.eql(u8, sel, option) else false;

                    Button(selectOption, .{option})
                        .width(.percent(100))
                        .padding(.xy(12, 8))
                        .pointer()
                        .background(if (is_selected) .palette(.tint) else .transparent)
                        .hover(.{ .background = if (is_selected) .palette(.tint) else .transparentize(.palette(.tint), 0.15) })
                        .children({
                            Text(option).font(14, 400,
                                if (is_selected) .palette(.background) else .palette(.text)).end();
                        });
                }
            });
        }
    });
}
```

### Example 6: Loading / Error / Content Pattern

```zig
const User = struct { id: u32, name: []const u8 };

var loading: bool = false;
var err_msg: ?[]const u8 = null;
var users: []const User = &.{};

fn fetchUsers() void {
    loading = true;
    err_msg = null;
    Vapor.fetch("http://localhost:8080/api/users", .{}).handle(handleResponse, .{});
}

fn handleResponse(response: Vapor.Fetch.Result) void {
    loading = false;
    switch (response) {
        .ok => |resp| {
            // Parsed into .persist memory, which outlives the response
            users = std.json.parseFromSliceLeaky([]const User, Vapor.arena(.persist), resp.body, .{
                .ignore_unknown_fields = true,
                .allocate = .alloc_always,
            }) catch {
                err_msg = "The server sent something else";
                return;
            };
        },
        .err => |resp| err_msg = resp.message,
    }
}

fn render() void {
    Stack().width(.percent(100)).height(.percent(100)).children({
        if (loading) {
            Center().width(.percent(100)).height(.percent(100)).children({
                Text("Loading...").font(16, 400, .palette(.text)).end();
            });
        } else if (err_msg) |err| {
            Stack().padding(.all(16)).spacing(8).children({
                Text("Error").font(16, 600, .hex("#e53e3e")).end();
                Text(err).font(14, 400, .hex("#e53e3e")).end();
                Button(fetchUsers, .{}).children({ Text("Retry").end(); });
            });
        } else {
            for (users) |user| Text(user.name).end();
        }
    });

    // Mount hook to fetch on first load
    Vapor.Hooks(.{ .mounted = fetchUsers })({});
}
```

### Example 7: Status Badge Component

```zig
const Status = enum {
    healthy, degraded, unhealthy,

    pub fn label(self: Status) []const u8 {
        return switch (self) {
            .healthy => "Healthy",
            .degraded => "Degraded",
            .unhealthy => "Unhealthy",
        };
    }

    pub fn color(self: Status) Vapor.Types.Color {
        return switch (self) {
            .healthy => .hex("#10b981"),
            .degraded => .hex("#f59e0b"),
            .unhealthy => .hex("#ef4444"),
        };
    }
};

fn StatusBadge(status: Status) void {
    Box()
        .layout(.left_center)
        .spacing(6)
        .padding(.xy(8, 4))
        .background(.transparentize(status.color(), 0.1))
        .radius(.all(4))
        .children({
        // Dot indicator
        Box()
            .size(.squarePx(6))
            .radius(.all(3))
            .background(status.color())
            .end();
        Text(status.label())
            .font(12, 500, status.color())
            .end();
    });
}

// Usage
fn render() void {
    Box().spacing(8).children({
        StatusBadge(.healthy);
        StatusBadge(.degraded);
    });
}
```

### Example 8: Confirmation Dialog Pattern

```zig
const Action = enum { none, delete, ban };
var pending: Action = .none;

fn askDelete() void { pending = .delete; }
fn askBan() void { pending = .ban; }
fn cancel() void { pending = .none; }
fn confirmDelete() void {
    std.log.info("deleted", .{});
    pending = .none;
}
fn confirmBan() void {
    std.log.info("banned", .{});
    pending = .none;
}

fn render() void {
    switch (pending) {
        .none => {
            Box().spacing(8).children({
                Button(askDelete, .{}).children({ Text("Delete").end(); });
                Button(askBan, .{}).children({ Text("Ban User").end(); });
            });
        },
        .delete => confirmDialog("Delete User?", "This cannot be undone.", confirmDelete),
        .ban => confirmDialog("Ban User?", "User will be moved to banned list.", confirmBan),
    }
}

fn confirmDialog(title: []const u8, message: []const u8, on_confirm: anytype) void {
    Stack().spacing(12).padding(.all(16))
        .border(.thin(.hex("#d4d4d8")))
        .radius(.all(6))
        .children({
        Text(title).font(16, 600, .palette(.text)).end();
        Text(message).font(14, 400, .palette(.text)).end();
        Box().spacing(8).mt(4).children({
            Button(on_confirm, .{}).padding(.xy(16, 0)).height(.px(34)).layout(.center)
                .background(.hex("#DC2626")).radius(.all(4)).pointer()
                .children({ Text("Confirm").font(14, 500, .white).end(); });
            Button(cancel, .{}).padding(.xy(16, 0)).height(.px(34)).layout(.center)
                .border(.thin(.hex("#d4d4d8"))).radius(.all(4)).pointer()
                .children({ Text("Cancel").font(14, 500, .palette(.text)).end(); });
        });
    });
}
```
