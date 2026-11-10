# Vapor Framework — Complete Reference

> **You are an expert assistant for the Vapor framework.** Vapor is a frontend UI framework written in Zig that compiles to WebAssembly and runs in the browser. There is no JavaScript runtime, no JSX, no templates. You write Zig, it compiles to WASM, it renders UI. Use this reference to answer any question about building with Vapor. Always provide working code examples using correct Vapor patterns.

---

## CRITICAL RULES FOR CODE GENERATION

These rules must be followed in ALL generated Vapor code. Violating any of them produces broken or incorrect output.

### Rule 1: State lives at module level
All mutable state MUST be declared as module-level `var`. Never declare state inside `render()` or inside `.children({})` blocks. Variables inside render are re-created every frame.

```zig
// ✅ CORRECT — state outside render persists between frames
var counter: i32 = 0;
var name: []const u8 = "";
var tasks: Vapor.Array(Task) = undefined;

fn render() void {
    Text(counter).end();  // reads module-level state
}

// ❌ WRONG — state inside render is re-created every frame
fn render() void {
    var counter: i32 = 0;  // BUG: always 0!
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
// ✅ CORRECT — both array and string use .persist
var todos = Vapor.array(Todo, .persist);
const text = Vapor.arena(.persist).dupe(u8, input) catch return;
todos.append(.{ .text = text }) catch return;

// ❌ WRONG — frame-allocated string stored in persist array
const text = Vapor.arena(.frame).dupe(u8, input) catch return;  // freed after render!
todos.append(.{ .text = text }) catch return;  // dangling pointer!
```

### Rule 3: Copy strings from TextField
TextField's `input_text` slice points to a reusable internal buffer. Always copy before storing.

```zig
var input_text: []const u8 = "";

fn saveInput() void {
    // ❌ WRONG — reference to reusable buffer
    saved = input_text;

    // ✅ CORRECT — copy to persistent memory
    saved = Vapor.arena(.persist).dupe(u8, input_text) catch return;
    input_text = "";
}
```

### Rule 4: .end() required on leaf elements
Inside `.children({})` blocks, every leaf element (Text, Image, TextField, Icon, etc.) MUST be terminated with `.end()`. Containers use `.children({})` instead.

### Rule 5: Init order matters
```
0. Vapor.init(.{})    — always first
1. Animations         — Vapor.Animation.new() once, then .build() each animation
2. Library inits      — ToastStruct.new(), TabsStruct.new(), etc.
3. Data stores        — Vapor.array(...), allocations
4. Components         — var x: T = .init(...)
5. Page registration  — Vapor.Page(.{}, render, deinit)
```

### Rule 6: Overlays render last
Sheets, Alerts, Toasts, Modals — any overlay component MUST be rendered at the end of the render tree for correct z-ordering.

### Rule 7: Conditional rendering — use wrapper elements and `.id()`
Vapor names each element from its type and its position among its siblings. Use a wrapper `Box()` around conditional elements to avoid sibling ID shifts in the virtual tree:

```zig
// ✅ CORRECT — Box wrapper keeps tree stable
Box().children({
    if (show_modal) {
        Modal.render();
    }
});
```

Give anything that can move an explicit `.id()` (rows of a list that can reorder, elements after a conditional sibling). Give each **branch that renders different content in one place** (a tab's panel, a wizard step) its own `.id()` on its root, so its content is built fresh instead of the old branch's elements being restyled into it. The id is also the DOM id, so it must be unique on the page.

```zig
Stack().id(@tagName(tab)).children({   // a name per tab
    switch (tab) {
        .profile => ProfilePanel(),
        .billing => BillingPanel(),
    }
});
```

### Rule 8: The .children({}) block is real Zig
Inside `.children({})`, you can use any Zig control flow: `if`, `for`, `switch`, `while`. This is not a template language.

```zig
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

Visit `localhost:5173` to see your app running. Vapor needs **Zig 0.16.0**.

An app provides two modules vapor imports: `config` (`IconTokens`, see ICONS) and `theme` (`ThemeTokens` and `Colors`, see THEMES). `metal vapor create` sets both up, plus the JS runtime (`bundle.min.js`) installed next to the wasm from the same vapor version.

**Builds:**
- `zig build -Dgenerate=true` prerenders every static route to `release/<route>/index.html`; dynamic routes render on the client from `release/app.html` (point the host's fallback for paths with no file at it).
- `addRelease` (from vapor's `build.zig`) builds the site to deploy into `release/`: it empties the folder first, runs `wasm-opt`/`brotli` when installed, and puts the wasm, JS runtime and CSS under `release/_vapor/` with content-hashed names, so the host can cache `/_vapor/*` forever (`public, max-age=31536000, immutable`) and serve `*.html` with `no-cache`. Without `.generate` the site is client-rendered from `index.html`.

```zig
// build.zig
const vapor = @import("vapor");
const release = b.step("release", "Build the site to deploy");
release.dependOn(vapor.addRelease(b, vapor_dep, .{
    .wasm = release_exe, // your app built with .optimize = .ReleaseSmall
    .generate = if (generate) b.addRunArtifact(generator_exe) else null, // prerender, optional
    .copy = &.{"robots.txt"},
}));
```

- Prerendered pages are visible before the wasm loads; once live, the runtime sets `data-vapor-ready` on `<html>` and fires `vapor:ready` on `window`. End-to-end tests should wait for it.
- A playground frame (`<html data-vapor-boot="playground">`) runs a build its parent posts via `Vapor.Wasm.runPlaygroundWasm(url.ptr, url.len)` and renders that build's `/` page.

**Key facts:**
- Hello World is ~28kb in release mode (includes router, hooks, reactivity)
- No special syntax — standard Zig programming
- Server-side pre-rendered HTML for SEO, then client-side WASM hydration
- All UI updates handled by WebAssembly, not JavaScript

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
var greeting: []const u8 = "hello";
const url: []const u8 = "/home";

// Zig often infers types:
var greeting = "hello";

// Indexing and slicing:
const hello_world: []const u8 = "hello world";
const first_letter = hello_world[0];      // 'h'
const first_three = hello_world[0..3];    // "hel"
```

### If / Else

```zig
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

```zig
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

// ❌ WRONG — can't capture index without 0..
for (items) |_, i| { }  // WON'T COMPILE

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

var user = User{ .name = "alice", .age = 30 };
const username = user.name;
```

### Anonymous Structs (dot-brace pattern)

This pattern is used everywhere in Vapor:

```zig
// Zig:
.{ .count = 12, .name = "test" }

// JavaScript equivalent:
// { count: 12, name: "test" }
```

### Printing / Debugging

```zig
std.log.info("hello", .{});                      // info level
std.log.debug("count is: {d}", .{count});        // {d} = digit/number
std.log.debug("name is: {s}", .{name});          // {s} = string
std.log.err("error: {any}", .{err});             // {any} = any type
Vapor.print(.info, "count is: {d}", .{count});   // Vapor's helper: level first (.err/.warn/.info/.debug)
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
| `"hello"`               | `"hello"` (type `[]const u8`)   |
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
const std = @import("std");
const Vapor = @import("vapor");
const Text = Vapor.Text;
const Button = Vapor.Button;

// This is called once when the WASM file loads
export fn init() void {
    Vapor.init(.{});

    // Register routes
    Vapor.Page(.{ .route = "/" }, Home, null);
    Vapor.Page(.{ .route = "/about" }, About, aboutDeinit);
    Vapor.Page(.{ .route = "/user/:id" }, UserPage, null);  // dynamic route

    // Or use @src() for file-based routing
    // Vapor.Page(.{ .src = @src() }, render, null);
}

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
```

- `export fn init()` — called once when WASM loads; `export` gives the JS bridge access
- `Vapor.init(.{})` — initializes the framework; call it first
- `Vapor.Animation.new()` — call once after `Vapor.init` if the app uses animations (before any `.build()`)
- `Vapor.reportErrors(.{ .url = "/errors/report", .release = "1.4.2", .environment = "production" })` — optional, after `Vapor.init`: when the app panics or traps, the JS runtime POSTs a JSON crash report (error, stack, element, route, last 20 events) to `url`, in the shape [reverb-errors](https://github.com/senet-toolbox/reverb-errors) records. Off until called; at most 10 reports per page.
- `Vapor.Page(config, renderFn, deinitFn)` — registers a route
- `pub` marks functions callable from other Zig files; `export` makes them callable from JS
- You can create other `export` functions to interact with JS, or `extern` functions for JS→Zig calls

---

## THE RENDER LOOP & STATE

The function passed to `Page(...)` is called every time Vapor needs to update the UI. Think of it as "render() gets called fresh each time we need to update."

```zig
// Conceptual model (NOT how it actually works — Vapor only calls render on state changes)
fn renderCycle() void {
    while (true) {
        render();
    }
}
```

This is why variables inside render reset:

```zig
// ❌ WRONG — resets every render
fn render() void {
    var count: usize = 0;  // Always 0!
    Text(count).end();
}

// ✅ CORRECT — persists between renders
var count: usize = 0;

fn render() void {
    Text(count).end();  // Shows actual count
}
```

### Convention: init() + render()

```zig
var text: []const u8 = "";

pub fn init() void {
    text = "Welcome to Vapor!";           // Initialize data (runs once)
    Vapor.Page(.{ .route = "/home" }, render, null);
}

fn render() void {
    // Declare UI (runs on every update)
    Vapor.Box().children({
        Vapor.Text(text).end();
    });
}
```

Vapor separates data from UI. Everything inside `render()` is UI that runs on updates. Everything outside `render()` persists. Functions outside render (event handlers) can be called multiple times, but module-level variables maintain their values.


---

## CORE COMPONENTS — COMPLETE REFERENCE

**⚠️ LAYOUT REMINDER: Box() = horizontal row. Stack() = vertical column. Use Stack() for most page layouts.**

### Text & TextFmt

```zig
// Basic text
Text("Hello World").end();
Text(counter).end();                           // Numbers auto-convert
Text(enum_value).end();                        // Enums auto-convert
Text(text_variable).end();                     // String variables

// Styled text
Text("Styled")
    .font(18, 700, .palette(.text_color))      // size, weight, color
    .fontFamily("Montserrat")
    .fontStyle(.italic)
    .textDecoration(.underline)
    .ellipsis(.dot)                            // Truncate with "..."
    .end();

// Formatted text with values
TextFmt("Count: {d}", .{counter}).end();
TextFmt("Hello {s}!", .{name}).end();
TextFmt("Page {d} of {d}", .{current, total}).end();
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
    .border(.round(.palette(.border_color), .all(8)))
    .shadow(.card(.hex("#00000011")))
    .children({
        Text("Child 1").end();
        Text("Child 2").end();
    });

// With style struct
const card_style = Vapor.Style{
    .layout = .center,
    .padding = .all(16),
    .visual = .{
        .background = .white,
        .border = .round(.hex("#e2e8f0"), .all(12)),
        .shadow = .card(.hex("#00000011")),
    },
};

Box().style(&card_style).children({ /* ... */ });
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
    Text("Page Title").font(28, 700, .palette(.text_color)).end();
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
fn handleClick() void { counter += 1; }

Button(handleClick, .{}).children({
    Text("Click Me").end();
});

// Button with context — passes data to handler
fn deleteItem(index: usize) void {
    _ = todos.orderedRemove(index);
}

Button(deleteItem, .{i}).children({
    Text("Delete").end();
});

// Multiple context args
fn handleAction(id: u32, name: []const u8) void {
    // ...
}
Button(handleAction, .{ item.id, item.name }).children({
    Text("Action").end();
});

// Styled button
Button(submit, .{})
    .padding(.xy(24, 12))
    .background(.palette(.tint))
    .border(.round(.transparent, .all(8)))
    .pointer()
    .hoverScale()
    .focusRing(.palette(.tint))   // ring while focused from the keyboard
    .children({
        Text("Submit").font(16, 600, .white).end();
    });

// CRITICAL: the handler gets exactly the args in the tuple — no event
// Button(fn, .{})      → fn() void
// Button(fn, .{a})     → fn(A) void
// Button(fn, .{a, b})  → fn(A, B) void
// Button(fn)           → ❌ DOES NOT COMPILE (the tuple is required)
// Button renders <button type="button">; inside a Form use SubmitButton() to submit.
```

### TextField

```zig
var input_text: []const u8 = "";

// Basic text field
TextField(.string)
    .bind(&input_text)
    .placeholder("Enter text...")
    .width(.percent(100))
    .padding(.all(12))
    .border(.round(.palette(.border_color), .all(8)))
    .end();

// Input types (Vapor.Types.InputTypes)
TextField(.string)     // Regular text      — bind a []const u8
TextField(.int)        // Integer           — bind an integer
TextField(.float)      // Decimal number    — bind a float
TextField(.password)   // Password (hidden) — bind a []const u8
TextField(.email)      // Email             — bind a []const u8
TextField(.telephone)  // Phone number
TextField(.date)       // Date

// Any other HTML attribute: inputmode, autocomplete, enterkeyhint, ...
TextField(.string)
    .bind(&code)
    .attribute("inputmode", "numeric")
    .attribute("autocomplete", "one-time-code")
    .focusRing(.palette(.tint))          // a text field shows it however it gets focus
    .end();

// With change handler — onChange(fn, args); the event comes last
fn handleChange(evt: *Vapor.Event) void {
    const new_text = evt.text();
    std.log.debug("Changed: {s}", .{new_text});
}

TextField(.string)
    .bind(&input_text)
    .onChange(handleChange, .{})
    .end();

// Submit on Enter
fn handleKeyDown(evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Enter")) {
        evt.preventDefault();
        submitForm();
    }
}

TextField(.string)
    .bind(&input_text)
    .onEvent(.keydown, handleKeyDown, .{})
    .placeholder("Press Enter to submit")
    .end();

// With context (e.g., form ID) — args are a tuple, the event is appended
fn handleKeyCtx(form_id: u32, evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Enter")) {
        evt.preventDefault();
        submitById(form_id);
    }
}

TextField(.string)
    .bind(&input_text)
    .onEvent(.keydown, handleKeyCtx, .{@as(u32, 1)})
    .end();
```

### TextArea

```zig
var textarea_text: []const u8 = "";

TextArea()
    .bind(&textarea_text)
    .width(.percent(100))
    .height(.px(200))
    .padding(.all(12))
    .border(.round(.palette(.border_color), .all(8)))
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
    Icon(.home).end();
});
```

A `Link` to another page opens it at the top, like a page load; a link to a `#hash` scrolls to that element. Modified clicks (new tab) and other origins behave as normal links.

### Image

```zig
Image(.{ .src = "/images/logo.png", .alt = "Company logo" })
    .width(.px(200))
    .border(.round(.transparent, .all(8)))
    .aspectRatio(.landscape)      // .square (1/1), .portrait (3/4), .landscape (16/9)
    .end();
```

### Icon

```zig
Icon(.search).end();
Icon(.plus).font(24, 300, .palette(.tint)).end();
Icon(.chevron_right).font(16, 700, .white).end();
Icon(.home).font(20, 400, .palette(.text_color)).end();
```

Icons are type-safe, compile-time checked. Only used icons are bundled.

### Label & Code

```zig
Label("Email Address").end();
Label("Password").font(14, 500, .palette(.text_color)).end();

Code("const x = 42;").end();
Code("npm install vapor")
    .padding(.xy(8, 4))
    .background(.palette(.surface))
    .border(.round(.palette(.border_color), .all(4)))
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

```zig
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
Divider(1).background(.palette(.border_color)).end();  // 1px-wide bar filling the height; no colour until you give one
```

### Svg & Graphic

```zig
// Inline SVG (small elements)
Svg(.{ .svg = svg_string }).end();
Svg(.{ .svg = svg_string, .override = true }).size(.squarePx(42)).end();

// Lazy-loaded SVG (large files)
Graphic(.{ .src = "/assets/logo.svg" })
    .fill(.palette(.text_color))
    .size(.squarePx(24))
    .end();
```

### Form

```zig
var email: []const u8 = "";
var password: []const u8 = "";

// Form(fn, args) calls fn(args..., *Vapor.Event) on submit
fn onSubmit(evt: *Vapor.Event) void {
    evt.preventDefault();
    // email and password are already bound; or read the fields by name:
    // const Login = struct { email: []const u8 = "", password: []const u8 = "" };
    // var empty: Login = .{};
    // if (evt.formData(&empty)) |data| { ... }   // matches .fieldName(...)
}

Form(onSubmit, .{}).children({
    TextField(.email).bind(&email).fieldName("email").placeholder("Email").width(.percent(100)).end();
    TextField(.password).bind(&password).fieldName("password").placeholder("Password").width(.percent(100)).end();
    SubmitButton().children({ Text("Submit").end(); });   // <button type="submit">
});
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

```zig
// Null() renders nothing but holds a position among its siblings, so a
// conditional element does not shift the keys of what follows. It returns
// void — no .end().
if (menu_open) Menu.render() else Vapor.Null();
Text("After the menu").end();   // keeps its identity whether or not the menu is open

// Often simpler — a wrapper Box:
Box().children({
    if (condition) {
        Text("Visible").end();
    }
});
```

### Collapse (Animated Open/Shut)

`Collapse(open)` is a box that slides open to its content's height, whatever it is, and shut to nothing, over 150ms, without moving its content. Shut, its content leaves the tab order and is hidden from screen readers. Style it like a `Box`; the builder calls style the content, so its padding folds away too.

```zig
Vapor.Collapse(item.is_open)
    .padding(.all(12))
    .children({
        Text(item.answer).end();
    });
```

### Section

```zig
Section().children({
    Text("This section has intersection observer support").end();
});
```

### Children vs Items

```zig
// .children({}) — scoped block
// - .end() IS required on leaf elements
// - You CAN run arbitrary Zig code inside
Box().children({
    var label: []const u8 = "Dynamic";
    if (some_condition) {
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
| `.style(&s)`     | Apply style struct, then `.children()`/`.end()`|

---

## COMPONENT PATTERNS

### Pattern 1: Global Component (Shared State)

Most common. A Zig file with a `render()` function. Variables at file scope are shared across all uses.

```zig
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
        Text(count).font(24, 700, .palette(.text_color)).end();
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

```zig
// components/Counter.zig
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
        Text(self.count).font(24, 700, .palette(.text_color)).end();
        Button(increment, .{self}).children({
            Text("+").fontSize(18).end();
        });
    });
}
```

Usage:
```zig
const Counter = @import("components/Counter.zig");

var counter_a: Counter = .{};
var counter_b: Counter = .{};

fn render() void {
    counter_a.render();  // Independent count
    counter_b.render();  // Independent count
}
```

### Pattern 3: Function Component (Comptime Generics)

Uses Zig's `comptime` to generate components with different types at compile time.

```zig
// components/Counter.zig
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
                Text(count).font(24, 700, .palette(.text_color)).end();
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
const Counter = @import("components/Counter.zig").Counter;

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
                Text(count).font(24, 700, .palette(.text_color)).end();
                Button(multiPos, .{multiplier}).children({ Text("+").end(); });
            });
        }
    };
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
    .children({ /* ... */ });
```

### Approach 2: Style Structs (Reusable)

```zig
const button_style = Vapor.Style{
    .layout = .center,
    .size = .hw(.px(48), .px(160)),
    .padding = .xy(24, 12),
    .visual = .{
        .background = .palette(.tint),
        .border = .round(.transparent, .all(8)),
        .font_size = 16,
        .font_weight = 600,
        .text_color = .white,
        .shadow = .card(.hex("#00000011")),
    },
    .transition = .{ .duration = 200 },
    .interactive = .{ .hover = .{ .transform = .scale() } },
    .child_gap = 8,
};

// Apply with .style()
Button(action, .{}).style(&button_style).children({
    Text("Click").end();
});

// Chained methods after .style() override the shared style
Box().style(&button_style).padding(.all(32)).background(.hex("#FF0000")).children({
    // padding and background override the base style
});
```

`.style(&s)` is the starting point; any builder method chained after it overrides that one property.

### Merge & Extend

```zig
// merge — creates a NEW style (does not mutate)
fn mergedStyle() Vapor.Style {
    var base = button_style;
    return base.merge(Vapor.Style{
        .visual = .{ .background = .hex("#FF0000") },
    });
}

// extend — MUTATES the style in place (returns void)
var mutable_style = button_style;
mutable_style.extend(Vapor.Style{
    .padding = .all(16),
});
```

### Approach 3: Inline CSS Strings

For CSS properties not yet in Vapor's type system:

```zig
// Formatted
Box()
    .inlineStyle("grid-template-columns: repeat({d}, 1fr)", .{column_count})
    .children({ /* ... */ });

// Static string
Box()
    .inlineStyle("clip-path: circle(50%)", .{})
    .children({ /* ... */ });
```

> Prefer Vapor's typed API when possible. Inline styles bypass diffing.

---

### LAYOUT OPTIONS

Vapor's layout system replaces `justify-content`, `align-items`, and `text-align`.

```zig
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

```zig
.width(.px(200))              // Fixed pixels
.width(.percent(100))         // Percentage
.width(.fit)                  // Fit to content
.width(.expand)               // Flex expand (like flex: 1); .grow is the same
.width(.full)                 // 100%
.width(.vp(50))               // viewport units (vw for widths, vh for heights)
.height(.px(100))
.height(.percent(50))
.height(.auto)

// Min/Max constraints (only .px and .percent are accepted)
.minWidth(.px(200))
.maxWidth(.px(800))
.minHeight(.px(100))
.maxHeight(.px(600))

// ⚠️ width, minWidth and maxWidth share ONE slot — the last call wins
// (height, minHeight and maxHeight likewise). This does NOT give a capped width:
//   .width(.percent(100)).maxWidth(.px(800))   // → only max-width: 800px
// For a fixed width that never overflows its container:
.width(.px(600)).inlineStyle("max-width: 100%", .{})

// Shorthand
.hw(.px(100), .px(200))       // height, width (note: height first!)
.size(.full)                  // width & height 100%
.size(.squarePx(100))        // 100x100 square
.size(.hw(.px(100), .percent(100)))

// Aspect ratio (an enum)
.aspectRatio(.landscape)      // 16 / 9
.aspectRatio(.portrait)       // 3 / 4
.aspectRatio(.square)         // 1 / 1
```

### SPACING, PADDING, MARGIN

```zig
// Gap between children
.spacing(16)

// PADDING (u8, unsigned — no negative values)
.padding(.all(20))                    // All sides
.padding(.horizontal(16))            // Left & right
.padding(.vertical(12))              // Top & bottom
.padding(.xy(16, 12))                // x = left & right 16, y = top & bottom 12
.padding(.{ .left = 12, .top = 4 })  // Named sides (unnamed sides are 0)
// Individual sides (keep the other sides; call AFTER .padding, which replaces all four):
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

```zig
.direction(.row)              // Horizontal (Box() default!)
.direction(.column)           // Vertical (Stack() default)
.wrap(.wrap)                  // Allow wrapping
.wrap(.nowrap)                // No wrapping (default)
```

### COLORS

```zig
// Theme palette tokens (auto-update on theme change).
// The token names are YOUR app's ThemeTokens enum (see THEMES); these are examples.
.palette(.text_color)
.palette(.tint)
.palette(.background)
.palette(.border_color)
.palette(.primary)
.palette(.secondary)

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

```zig
.background(.palette(.background))
.background(.hex("#F5F5F5"))
.background(.transparent)
.background(.transparentize(.palette(.tint), 0.5))
.background(.white)

// Background layers (grids, dots, gradients)
.layer(.grid(14, 1, .palette(.grid_color)))       // grid pattern
.layer(.dot(0.5, 20, .white))                     // dot pattern

// Multiple layers
.layers(&.{
    .grid(14, 1, .palette(.grid_color)),
    .dot(0.5, 20, .transparentize(.white, 0.3)),
})
.background(.palette(.background))

// Gradient
.layer(.gradient(.linear, .to_bottom, &.{ .transparent, .palette(.background) }))
```

### BORDERS

```zig
.border(.none)
.border(.thin(.palette(.border_color)))                    // 1px solid all sides
.border(.round(.palette(.border_color), .all(8)))            // Rounded corners
.border(.solid(.all(2), .palette(.tint), .all(12)))          // width, color, radius
.border(.bottom(1, .palette(.border_color)))                 // Bottom only
.border(.top(1, .palette(.border_color)))                    // Top only
.border(.right(1, .palette(.border_color)))                  // Right only
.border(.sharp(.all(1), .palette(.border_color)))            // Sharp corners with width
.border(.{ .thickness = .all(1), .color = .palette(.border_color), .style = .dashed }) // Dashed

// Border radius only
.radius(.all(8))
.radius(.top(8))           // Top corners only
.radius(.bottom(8))        // Bottom corners only

// Border style
.borderStyle(.dashed)
.borderStyle(.solid)
```

### SHADOWS

```zig
.shadow(.card(.hex("#00000033")))                            // 4px 4px offset, no blur
.shadow(.glow(30, .transparentize(.black, 0.1)))             // Glow effect (blur, spread = blur/2)
.shadow(.elevation(4, .transparentize(.black, 0.1)))         // 0, depth offset, depth*2 blur
.shadow(.dropShadow(0, 4, 6, 2, .transparentize(.black, 0.05))) // x, y, blur, spread, color
.shadow(.insetSpread(0, 2, 4, 0, .transparentize(.black, 0.1))) // inner shadow
// Several layers (up to 4):
.shadow(Vapor.Types.Shadow.init().drop(0, 1, 2, .transparentize(.black, 0.1)).drop(0, 8, 24, .transparentize(.black, 0.08)))
```

### TYPOGRAPHY

```zig
.font(16, 400, .palette(.text_color))    // size, weight, color
.font(24, 700, null)                     // Inherit color
.fontSize(18)
.fontWeight(700)
.bold()                                  // Shorthand for .fontWeight(700)
.fontFamily("Montserrat")
.fontFamily("JetBrains Mono, monospace")
.fontStyle(.italic)
.fontStyle(.normal)
.textDecoration(.none)
.textDecoration(.underline)
.textDecoration(.line_through)
.noDecoration()                          // Shorthand for .textDecoration(.none)
.ellipsis(.dot)                          // Truncate with "..."
.whiteSpace(.normal)                     // Collapse whitespace, wrap
.whiteSpace(.nowrap)                     // No wrapping
.whiteSpace(.pre)                        // Preserve whitespace
.whiteSpace(.pre_wrap)                   // Preserve + allow wrap
.whiteSpace(.pre_line)                   // Collapse spaces, preserve newlines
.textColor(.hex("#333"))                 // Text color only
```

### POSITIONING

```zig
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

```zig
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
    .text_color = .white,
    .transform = .scaleDecimal(1.05),
    .shadow = .glow(20, .transparentize(.palette(.tint), 0.3)),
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

> **Removed in 3.9:** `.interaction(...)` and `Interactive.focus` / `Interactive.focus_within` no longer exist. Use `.hover(...)` / `.hoverScale()` / `.hoverBackground(...)` / `.hoverText(...)` for hover, and `.focusVisible(...)` / `.focusRing(...)` for focus.

### TRANSITIONS (Property-Level)

`.duration(ms)`, or a `.transition(...)` that names no property, animates how an element **looks**: colours, opacity, shadow, corners, outline, transform and filters (the `.look` group). It does **not** animate size, position or spacing — otherwise switching tabs would animate the old tab's sizes into the new one's and crossing a breakpoint would animate. Name what should animate:

```zig
.transition(.{ .properties = &.{ .look, .width }, .duration = 200 })            // looks, and width
.transition(.{ .properties = &.{ .opacity, .border_radius }, .duration = 200 })
.transition(.{ .properties = &.{.layout}, .duration = 200, .timing = .easeInOut }) // size, spacing, place
.transition(.{ .properties = &.{.all}, .duration = 200 })                       // everything
```

- Groups: `.look`, `.layout` (width/height and their min/max, padding, margin, gap, border width, top/right/bottom/left), `.all`. A property listed twice (directly or via a group) is written once.
- Single properties are the CSS name in snake_case: `.color`, `.background_color`, `.border_color`, `.border_radius`, `.outline_color`, `.outline_width`, `.outline_offset`, `.opacity`, `.box_shadow`, `.transform`, `.translate`, `.scale`, `.rotate`, `.filter`, `.backdrop_filter`, `.clip_path`, `.width`, `.height`, `.min_width`, `.max_width`, `.min_height`, `.max_height`, `.padding`, `.margin`, `.gap`, `.border_width`, `.top`, `.right`, `.bottom`, `.left`, `.font_size`, `.line_height`, `.letter_spacing`, `.fill`, `.stroke`, `.stroke_width`, `.stroke_dasharray`, `.stroke_dashoffset`, `.cx`, `.cy`, `.r`, `.d`, `.background`, `.border`.
- Deprecated (still work): `.none` → `.look`, `.linear` → `.all`, `.x_position`/`.y_position` → `.translate`, `.rotation` → `.rotate`.
- `.duration(ms)` **replaces** any `.transition(...)` on the element, so don't chain both.
- `.morph(true)` animates an element's style changes when it is reused, across pages too.

### VISUAL EFFECTS

```zig
.opacity(0.5)                              // 0.0 transparent, 1.0 opaque
.blur(10)                                  // Backdrop blur (frosted glass)
.scale(1.5)                                // Scale transform
.transform(.scaleDecimal(0.95))            // Arbitrary transform
.transformOrigin(.top)                     // enum: .top .bottom .left .right .top_center .bottom_center .center_left .center_right
```

### SCROLL

```zig
.scroll(.scrollY())                       // Vertical scroll
.scroll(.scrollX())                       // Horizontal scroll
.scroll(.none())                           // No scroll
.scroll(.{ .x = .scroll, .y = .hidden })   // Horizontal only
```

### MULTI-COLUMN LAYOUT

```zig
Box().columns(3).spacing(16).children({
    for (articles) |article| {
        Box().padding(.all(12)).children({
            Text(article.title).bold().end();
            Text(article.excerpt).end();
        });
    }
});
```

### IDs, CLASSES, INHERITANCE

```zig
.id("main-content")                        // stable identity + DOM id; unique per page
.class("card-container")
.classFmt("item-{d}", .{index})

// Any other HTML attribute (data-*, title, inputmode, ...). Written in prerendered
// pages too, follows state, and removed when a render leaves it out. Chain several.
.attribute("data-state", if (open) "open" else "closed")
.attribute("title", "Drag to reorder")
// Refused: on* handlers, id, class, style, href, src (they have their own calls).
// Roles and aria-* belong in .a11y(...)/.role(...)/.ariaLabel(...), which check them.

// Scroll to element by ID
Vapor.scrollIntoView("main-content", .{ .block = .start });   // .behavior = .smooth too

// While the PARENT is hovered, take these fields from the parent's .hover(...)
.inheritHover(&.{ .background, .text_color })
// .inherit(&.{...}) is accepted but NOT implemented yet: it does nothing
```

> ⚠️ **`.class("name")` names one shared style.** An element with a class gets its whole style written as a single CSS rule under that name, and the rule is written once — by the first element that uses the name. A second element with the same class but a different size, padding or colour silently gets the first one's styles. Only give the same class name to elements styled identically; use `.classFmt(...)` or no class for the rest. Elements without a class get generated, content-hashed class names and never collide.

### ACCESSIBILITY

```zig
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
Text("Static string").unmanaged().end();  // Skip persistence for performance
```

### ANCHOR POSITIONING

```zig
.anchorSource("myAnchor")                  // Mark as anchor source
.placement(.top)                     // Set anchor placement direction
.placement(.bottom_right)                  // Alias
```

### SCREEN SIZES (RESPONSIVE)

Platforms: `.mobile` is narrower than 768px, `.tablet` 768px and wider, `.desktop` 1024px and wider; where they overlap the wider size's rule wins. Everything here is CSS `@media`, so it follows rotation/resizing and a **prerendered page is right on every screen before the wasm loads**.

```zig
// Show / hide by screen size
Button(openMenu, .{}).showOn(.mobile).children({ ... });   // phones only (hamburger)
Row().showOn(.tablet).children({ ... });                    // tablet and desktop (full nav)
Box().hideOn(.mobile).children({ ... });                    // everything but phones

// Style overrides for one screen size (a Vapor.Types.ResponsiveStyle)
Stack()
    .width(.percent(50))
    .padding(.all(32))
    .responsive(.mobile, .{
        .size = .w(.percent(100)),          // full width on phones
        .padding = .all(16),
        .visual = .{ .font_size = 14 },
    })
    .children({ ... });
```

- `ResponsiveStyle` fields: `size`, `padding`, `margin`, `direction`, `child_gap`/`spacing`, `flex_wrap`, `flex_type`, `scroll`, `layout`, `position`, `placement`, `aspect_ratio`, `font_family`, `visual`. An override writes only what it sets (a Stack stays a column).
- Call `.responsive(platform, ...)` **once per platform** — a second call for the same platform replaces the first. It keeps a `.hideOn`/`.showOn` set on that platform.
- Prefer these to branching on `Vapor.isMobile()`: that works in the browser, but the static generator always answers false, so prerendered pages get the desktop branch.

---

### COMPLETE BUILDER METHOD REFERENCE

#### Layout & Sizing
| Method | Signature | Description |
|--------|-----------|-------------|
| `.layout(v)` | `(Layout) → Self` | Flex alignment |
| `.direction(v)` | `(Direction) → Self` | Row or column |
| `.spacing(v)` | `(u8) → Self` | Gap between children |
| `.wrap(v)` | `(FlexWrap) → Self` | Flex wrap |
| `.center()` | `() → Self` | Shorthand .layout(.center) |
| `.columns(n)` | `(u8) → *const Self` | n children per row; a child's percent width is its share of the row |
| `.size(v)` | `(Size) → Self` | Width + height |
| `.width(v)` | `(Sizing) → Self` | Width |
| `.height(v)` | `(Sizing) → Self` | Height |
| `.hw(h,w)` | `(Sizing,Sizing) → Self` | Height, width |
| `.minWidth(v)` | `(Sizing) → Self` | Min width (.px/.percent); shares width's slot |
| `.maxWidth(v)` | `(Sizing) → Self` | Max width (.px/.percent); shares width's slot |
| `.minHeight(v)` | `(Sizing) → Self` | Min height; shares height's slot |
| `.maxHeight(v)` | `(Sizing) → Self` | Max height; shares height's slot |
| `.aspectRatio(v)` | `(AspectRatio) → Self` | `.square`, `.portrait`, `.landscape` |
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
| `.ellipsis(v)` | `(Ellipsis) → Self` | Text truncation |
| `.whiteSpace(v)` | `(WhiteSpace) → Self` | Whitespace handling |
| `.border(v)` | `(Border) → Self` | Border |
| `.borderStyle(v)` | `(BorderStyle) → Self` | Dashed, solid etc |
| `.radius(v)` | `(BorderRadius) → Self` | Border radius |
| `.shadow(v)` | `(?Shadow) → Self` | Box shadow |
| `.blur(v)` | `(?u8) → Self` | Backdrop blur |
| `.outline(v,c)` | `(Outline, ?Color) → Self` | Outline style + colour (takes no space) |
| `.layer(v)` | `(?BackgroundLayer) → Self` | Background layer |
| `.layers(v)` | `(?[]BackgroundLayer) → Self` | Multiple layers |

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
| `.duration(v)` | `(u32) → Self` | Transition ms, look only; replaces `.transition` |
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
| `.class(v)` | `([]const u8) → Self` | Named class = one shared rule (see warning above) |
| `.classFmt(fmt,args)` | `(comptime,any) → Self` | Dynamic class |
| `.style(ptr)` | `(*const Style) → Self` | Shared style; chained methods override it |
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
| `.ariaLabel(v)` | `([]const u8) → Self` | Accessible name |
| `.role(v)` | `(Role) → Self` | ARIA role |
| `.ariaExpanded(v)` | `(bool) → Self` | Expanded state |
| `.ariaSelected(v)` | `(bool) → Self` | Selected state |
| `.ariaControls(v)` | `([]const u8) → Self` | Controls target |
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
// main.zig
const Vapor = @import("vapor");

export fn init() void {
    Vapor.init(.{});

    // Explicit string routes
    Vapor.Page(.{ .route = "/" }, Home, null);
    Vapor.Page(.{ .route = "/about" }, About, aboutDeinit);

    // Dynamic routes with parameters. Static routes win over dynamic ones at the
    // same position (/user/new before /user/:id); routes can nest under a dynamic segment.
    Vapor.Page(.{ .route = "/user/:id" }, UserPage, null);
    Vapor.Page(.{ .route = "/user/:id/edit" }, EditUserPage, null);
    // In UserPage's render: Vapor.routeParam("id") → "42" on /user/42 (?[]const u8,
    // valid during render — Vapor.dupe it to keep it)

    // Rendered for any path no page matches. Without it, Vapor shows a built-in
    // "Page not found" page (inside your layouts) with Go back and Home buttons.
    Vapor.Page(.{ .route = "/error" }, NotFoundPage, null);

    // File-based routing using @src()
    // Place files in routes/ directory. The path auto-resolves.
    // routes/app/about/page.zig → route "/app/about"
    const AboutPage = @import("routes/app/about/page.zig");
    AboutPage.init();
}
```

### File-Based Routing with @src()

```zig
// routes/app/about/page.zig → automatically becomes "/app/about"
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
    const url = Vapor.fmtln("/user/{d}", .{id});
    Vapor.navigate(url);
}

// Button navigation
Button(goHome, .{}).children({ Text("Go Home").end(); });

// Link component (SPA-style, no page reload)
Link(.{ .url = "/about" }).children({
    Text("About").end();
});

// External link
Link(.{ .url = "https://vapor.dev" }).children({
    Text("Vapor").end();
});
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

```zig
// Mark the current page in a menu
const active = std.mem.eql(u8, Vapor.currentPath(), item.route);
```

---

## LAYOUTS (SHARED UI)

Layouts wrap pages at a route prefix. Components in a layout render on every sub-path.

```zig
fn registerLayouts() !void {
    try Vapor.registerLayout("/app", appLayout, .{});
    try Vapor.registerLayout("/docs", docsLayout, .{ .reset = true });
}

fn appLayout(page: Vapor.PageFn) void {
    Navbar.render();    // Shows on ALL /app/* routes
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
- `.reset = true` breaks the layout hierarchy (parent layout won't apply)
- State persists across route changes by default. Full page reload resets state.
- You can register layouts anywhere in your codebase

```zig
// Example: /app/about will render with the appLayout
// /docs/getting-started will render with docsLayout (parent layout reset)

fn registerLayouts() !void {
    try Vapor.registerLayout("/app", layout, .{});
    try Vapor.registerLayout("/app/about", layoutAbout, .{ .reset = true });
}

// Now /app/about uses ONLY layoutAbout, not layout + layoutAbout
```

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

### Immediate Mode

Entire render tree runs every frame. Vapor still only updates affected DOM elements.

```zig
export fn init() void {
    Vapor.init(.{ .mode = .immediate });
    Vapor.Page(.{ .route = "/" }, render, null);
}
```

### Retained Mode (Explicit Control)

You must explicitly tell Vapor when to update.

#### Using cycle()
```zig
var counter: usize = 0;

fn increment() void {
    counter += 1;
    Vapor.cycle();  // Manually trigger UI update
}
```

### Cross-File State Sharing

Since Vapor is just Zig (no transpilation), import variables directly:

```zig
// GlobalState.zig
pub var count: u32 = 0;
pub var user_name: []const u8 = "";

// AnyOtherFile.zig
const State = @import("GlobalState.zig");
fn increment() void { State.count += 1; }
fn render() void { Text(State.user_name).end(); }
```

No context, no stores, no prop drilling.

---

## MEMORY ARENAS

WASM has a fixed memory buffer. Vapor simplifies management with arenas.

| Arena      | Lifetime              | Use For                                       |
|------------|-----------------------|-----------------------------------------------|
| `.frame`   | Two renders           | Formatted strings, temp display values        |
| `.view`    | Until you leave the page (after its deinit runs) | Page-specific data, search results, form state|
| `.persist` | Entire session        | User data, todos, saved preferences, app state|

Those three are the only arenas (`Vapor.Arena`). A global that points into `.view` memory must be reset in the page's deinit or reallocated on the next visit.

### Usage

```zig
// Frame — auto-freed after render
const label = Vapor.fmtln("Count: {d}", .{counter});  // uses frame arena internally
Text(label).end();

// View — freed on navigation
var page_items = Vapor.arena(.view).alloc(Item, 100) catch return;

// Persist — lives forever
const text_copy = Vapor.arena(.persist).dupe(u8, input_text) catch return;

// Persist — create struct
var app_state = Vapor.arena(.persist).create(AppState) catch unreachable;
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
var todos = Vapor.array(TodoItem, .persist);         // Lives entire session
var search_results = Vapor.array(Result, .view);     // Lives until route change
var temp_items = Vapor.array(Item, .frame);           // Lives only this render

// With explicit type annotation
var todos: Vapor.Array(TodoItem) = Vapor.array(TodoItem, .persist);

// Initialize in init() for arrays that start as undefined
var todos: Vapor.Array(TodoItem) = undefined;
pub fn init() void {
    todos = Vapor.array(TodoItem, .persist);
}
```

### Methods

```zig
// Adding
todos.append(item) catch return;
todos.appendSlice(&.{ item1, item2 }) catch return;

// Accessing
const first = todos.items[0];
const all = todos.items;                  // underlying slice
const count = todos.items.len;

// Removing
_ = todos.orderedRemove(index);           // preserve order
_ = todos.swapRemove(index);             // faster (swaps with last)
todos.clearRetainingCapacity();           // remove all, keep memory
todos.clearAndFree();                     // remove all, free memory

// Iteration
for (todos.items) |todo| { }
for (todos.items, 0..) |todo, i| { }
```

### Match Arenas!

```zig
// ✅ CORRECT — both .persist
var todos = Vapor.array(TodoItem, .persist);
const text = Vapor.arena(.persist).dupe(u8, input) catch return;
todos.append(.{ .text = text }) catch return;

// ❌ WRONG — .frame data in .persist array = dangling pointer
const text = Vapor.arena(.frame).dupe(u8, input) catch return;
todos.append(.{ .text = text }) catch return;
```

### Common Array Patterns

**Filtering for display (use .frame):**
```zig
fn render() void {
    var active = Vapor.array(TodoItem, .frame);
    for (todos.items) |todo| {
        if (!todo.completed) active.append(todo) catch continue;
    }
    for (active.items) |todo| { Text(todo.text).end(); }
    // active is automatically freed after render
}
```

**Page-specific data (use .view):**
```zig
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
fn handleKeyDown(evt: *Vapor.Event) void {
    const key = evt.key();
    if (std.mem.eql(u8, key, "Enter")) {
        evt.preventDefault();
        submitForm();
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
fn handleKeyDownCtx(form_id: u32, evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Enter")) {
        evt.preventDefault();
        submitById(form_id);
    }
}

TextField(.string)
    .bind(&input_text)
    .onEvent(.keydown, handleKeyDownCtx, .{@as(u32, 1)})
    .end();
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

The args are always a tuple (`.{}` for none). Handlers taking an event get it **last**, after the args. A wrong signature is a compile error. After a handler runs, vapor rerenders the page.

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
| `evt.formData(&value)` | A submitted `Form`'s fields as a copy of `value.*` (fields matched by `.fieldName`) |

### Element Events

```zig
// Hover events
Box()
    .onHover(handleHover, .{})
    .onLeave(handleLeave, .{})
    .children({ /* ... */ });

fn handleHover(_: *Vapor.Event) void { hovered = true; }
fn handleLeave(_: *Vapor.Event) void { hovered = false; }

// With context
Box()
    .onEvent(.pointerenter, handleHoverItem, .{item})
    .children({ /* ... */ });

fn handleHoverItem(item: *Item, _: *Vapor.Event) void {
    current_item = item;
}

// Focus/Blur
TextField(.string)
    .onEvent(.focus, handleFocus, .{id})
    .onEvent(.blur, handleBlur, .{id})
    .end();
```

### Global Events

```zig
fn mount() void {
    _ = Vapor.addGlobalListener(.keydown, handleKeyPress);
}

fn handleKeyPress(evt: *Vapor.Event) void {
    const key = evt.key();
    if (std.mem.eql(u8, key, "Escape")) {
        evt.preventDefault();
        close();
    }
    if (std.mem.eql(u8, key, "k") and evt.metaKey()) {
        evt.preventDefault();
        openSearch();
    }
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
    _ = evt;
}

fn render() void {
    Vapor.Hooks(.{ .mounted = mount, .destroy = destroy })({
        TextField(.string).ref(&field).onChange(onWrite, .{}).end();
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

Available hooks (`Vapor.HooksFuncs`, all `fn () void`): `.mounted`, `.created` (both fire once the element is on the page), `.updated`, `.destroy`

For mount with arguments, use the element's `.onMount(fn, args)` (also `.onUpdate`, `.onDestroy`), or `Vapor.onMount(fn, args)` inside the UI:
```zig
Box().onMount(loadUser, .{user_id}).children({   // fn loadUser(id: u32) void
    // children
});
```

### Tree Hooks

```zig
// After the virtual DOM is generated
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
const std = @import("std");
const Vapor = @import("vapor");
const Color = Vapor.Types.Color;

pub const Mode = enum(u8) { light, dark };

pub const ThemeTokens = enum(u8) {
    tint, border_color, text_color, background, primary, secondary,
};

pub const Colors = struct {
    tint: Color,
    border_color: Color,
    text_color: Color,
    background: Color,
    primary: Color,
    secondary: Color,
};

pub const Light = Colors{
    .tint = .hex("#002bff"),
    .border_color = .hex("#262626"),
    .text_color = .hex("#212121"),
    .background = .white,
    .primary = .rgb(255, 255, 255),
    .secondary = .rgb(0, 0, 0),
};

pub const Dark = Colors{
    .tint = .hex("#F2FF00"),
    .border_color = .hex("#27272a"),
    .text_color = .hex("#EAEAEA"),
    .background = .hex("#0F0F0F"),
    .primary = .rgb(0, 0, 0),
    .secondary = .rgba(255, 255, 255, 1.0),
};

pub var mode: Mode = .light;

pub fn toggleTheme() void {
    mode = switch (mode) {
        .dark => .light,
        .light => .dark,
    };
    Vapor.store("theme", @tagName(mode));   // read back with Vapor.load([]const u8, "theme")
    Vapor.lib.toggleTheme();
}
```

Each `ThemeTokens` tag must have a `Colors` field of the same name: a theme is written as CSS variables `--<field>` and `.palette(.<token>)` reads `--<token>`. Theme colours must be literal colours (`.hex`, `.rgb`, `.white`, ...), not `.palette(...)`; their alpha is not used (use `.transparentize(.palette(.x), a)` at the call site).

### Registering Themes

```zig
// In main.zig init()
Vapor.setGlobalStyleVariables(.{
    .themes = &[_]Vapor.ThemeDefinition{
        Vapor.ThemeDefinition{ .name = "light", .theme = Theme.Light, .default = true },
        Vapor.ThemeDefinition{ .name = "dark", .theme = Theme.Dark },
    },
});

// You can register unlimited themes:
// Vapor.ThemeDefinition{ .name = "midnight", .theme = Theme.Midnight },
// Vapor.ThemeDefinition{ .name = "forest", .theme = Theme.Forest },
```

> Registering themes adds ~11kb to bundle size.

### Using Theme Colors

```zig
// All .palette() references auto-update when theme changes
Text("Hello").font(16, 500, .palette(.text_color)).end();
Box().background(.palette(.background)).border(.thin(.palette(.border_color))).children({ ... });

// Theme toggle button
Button(Theme.toggleTheme, .{}).children({
    Icon(.cloud_moon).font(16, 400, .palette(.text_color)).end();
});
```

### Theme Constants Pattern (for non-palette colors)

```zig
pub const Theme = struct {
    pub const text = Vapor.Types.Color.palette(.text_color);
    pub const muted = Vapor.Types.Color.hex("#71717a");
    pub const border_light = Vapor.Types.Color.hex("#3f3f46");
    pub const accent = Vapor.Types.Color.hex("#6366f1");
    pub const success = Vapor.Types.Color.hex("#10b981");
    pub const warning = Vapor.Types.Color.hex("#F5590B");
    pub const err = Vapor.Types.Color.hex("#ef4444");
};

// Usage
Text("Error").font(14, 600, Theme.err).end();
```

---

## ICONS

Define type-safe icons in `config.zig`:

```zig
pub const IconTokens = struct {
    web: ?[]const u8 = null,
    svg: ?[]const u8 = null,

    pub const list_task = IconTokens{ .web = "bi bi-view-list", .svg = "\u{f0e1}" };
    pub const cloud_download_fill = IconTokens{ .web = "bi bi-cloud-download-fill", .svg = "\u{f0e2}" };
    pub const plus = IconTokens{ .web = "bi bi-plus", .svg = "\u{f0fe}" };
    pub const arrow_right = IconTokens{ .web = "bi bi-arrow-right", .svg = "\u{f0e9}" };
    pub const search = IconTokens{ .web = "bi bi-search", .svg = "\u{f0e8}" };
    pub const home = IconTokens{ .web = "bi bi-house", .svg = "\u{f0e3}" };
    pub const cloud_moon = IconTokens{ .web = "bi bi-cloud-moon", .svg = "\u{f0e6}" };
    pub const check = IconTokens{ .web = "bi bi-check", .svg = "\u{f0e7}" };
    pub const command = IconTokens{ .web = "bi bi-command", .svg = "\u{f0eb}" };
};
```

Usage:
```zig
Icon(.search).end();
Icon(.home).font(20, 400, .palette(.tint)).end();
Icon(.check).font(16, 300, .palette(.text_color)).margin(.all(8)).end();
```

Benefits: compile-time checked, IDE auto-completion, only used icons bundled, cross-platform (web + native SVG).

---

## ANIMATIONS — COMPLETE REFERENCE

### Core Concepts

Animations are defined as compile-time constants, then `.build()` is called at runtime in `init()`. They are registered globally by name.

```zig
const Animation = Vapor.Animation;

// Define at file scope (comptime)
const fadeIn = Animation.init("fadeIn")
    .prop(.opacity, 0, 1)
    .duration(300)
    .easing(.easeOut)
    .fill(.forwards);

// Build at runtime (MUST be in init, NOT at comptime)
pub fn init() void {
    Vapor.init(.{});
    Vapor.Animation.new();   // creates the registry once; without it .build() does nothing
    fadeIn.build();
    Vapor.Page(.{ .route = "/" }, render, null);
}
```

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

```zig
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

```zig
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

// Presets are customizable:
_ = Animation.fadeIn("customFade").duration(800).easing(.easeOutCubic);
```

### Applying Animations

```zig
// Enter animation (plays when element enters DOM)
Box().animationEnter("fadeIn").children({ ... });

// Exit animation (plays before element is removed)
Box().animationExit("fadeOut").children({ ... });

// Both enter and exit
Box()
    .animationEnter("slideIn")
    .animationExit("slideOut")
    .children({ ... });

// Currently running animation
Text("Loading").animation(if (loading) "spin" else null).end();

// Conditional animation
if (is_winning) {
    cell = cell.animation("win-pulse");
}

// Hover animation
Button(action, .{}).hover(.{ .animation = "pulse" }).children({ ... });
```

### Exit Animations

When an element with an exit animation is removed, Vapor automatically:
1. Plays the exit animation
2. Waits for it to complete
3. Removes the element from the DOM

```zig
const enter = Animation.init("toast-enter")
    .prop(.translateY, -20, 0)
    .prop(.opacity, 0, 1)
    .duration(300).easing(.easeOut).fill(.forwards);

const exit = Animation.init("toast-exit")
    .prop(.opacity, 1, 0)
    .prop(.scale, 1, 0.95)
    .duration(200).easing(.easeIn).fill(.forwards);

fn init() void { enter.build(); exit.build(); } // after Vapor.Animation.new()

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

```zig
// Transition — smooth sidebar expand/collapse. Width and padding must be NAMED:
// .duration(ms) alone animates only the look (colours, opacity, transform...).
Box()
    .width(if (expanded) .px(240) else .px(60))
    .transition(.{
        .properties = &.{ .width, .opacity, .padding },   // or &.{ .look, .layout }
        .duration = 100,
        .timing = .easeInOut,
    })
    .children({ ... });
```

### Animatable Properties

**Transforms:** `.translateX`, `.translateY`, `.translateZ`, `.scale`, `.scaleX`, `.scaleY`, `.rotate`, `.rotateX`, `.rotateY`, `.rotateZ`, `.skewX`, `.skewY`
**Visual:** `.opacity`, `.blur`, `.brightness`, `.saturate`, `.backgroundColor`
**Layout:** `.width`, `.height`, `.top`, `.bottom`, `.left`, `.right`, `.marginTop`, `.marginBottom`, `.marginLeft`, `.marginRight`, `.paddingTop`, `.paddingBottom`, `.paddingLeft`, `.paddingRight`, `.borderRadius`, `.borderWidth`

### Best Practices

1. Define animations as file-scope constants; call `Vapor.Animation.new()` once, then `.build()` in init
2. Use meaningful names — they're global ("modalFadeIn" not "fade")
3. Use `.fill(.forwards)` to keep final state
4. Prefer transforms over layout properties (GPU-accelerated)
5. Keep durations 150–300ms (>500ms feels sluggish)
6. `.easeOut` for entrances, `.easeIn` for exits
7. Never build inside render() — it builds every frame

---

## VAPORIZE: FORMS FROM STRUCTS

Define a struct → get a complete validated form with zero boilerplate.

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
| `bool`               | Checkbox         |
| `enum`               | Radio buttons    |

### Validation

```zig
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

**Validation options:** `.field_type` (.email/.password/.telephone/.credit_card/.expiry/.cvv/.string), `.min`/`.max` (string length), `.min_value`/`.max_value` (numeric), `.required`, `.match` (`.target_field`), `.depends_on`, `.placeholder`, `.err`

**Type boundaries as validation:** `u6` holds 0–63. `[16]u8` limits to 16 characters.

### Custom Components, Nested Structs, Conditionals

```zig
pub const __components = .{
    .payment_method = PaymentMethodComponent,
};

// Nested structs become form sections
const Form = struct {
    account: struct { email: []const u8 = "", password: []const u8 = "" } = .{},
    shipping: struct { address: []const u8 = "", city: []const u8 = "" } = .{},
};

// Conditional fields
shipping_same: Vaporize.Condition(Form) = .{
    .callback = sameAsBilling,
    .target_field = "shipping",
},
```

### Form Submission

```zig
var form: Vaporize.Form(Form) = .{ .on_submit = onSubmit };
fn onSubmit(data: Form) void {
    // data is your actual struct, fully typed and validated
}
```

---

## VAPORIZE: MARKDOWN TO UI

```zig
var vaporizer: Vaporize.Compiler = undefined;
var markdown: Vaporize.MarkDown(.{}) = .{};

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
fn render() void { markdown.render(); }
```

### Embedding Components

```zig
var markdown: vaporizer.MarkDown(.{
    .{ .tag = "counter", .function = counter },
    .{ .tag = "demo", .function = interactiveDemo },
}) = .{};

// In markdown text: @counter and @demo embed the components
```

Share one vaporizer instance across files. Memory scales logarithmically.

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

fn submitData() void {
    requesting = true;
    Vapor.fetch("http://localhost:8080/api/submit", .{
        .method = .POST,
        .use_credentials = true,                                // send cookies cross-origin
        .headers = .{ .content_type = "application/json" },
        .body = json_string,
        .body_type = .json,
    }).handle(handleSubmitResponse, .{});
}

fn handleSubmitResponse(response: Vapor.Fetch.Result) void {
    requesting = false;
    switch (response) {
        .ok => { /* success */ },
        .err => |resp| { err_msg = resp.message; },
    }
}
```

---

## BINDED ELEMENTS

Bind to DOM elements for programmatic access:

```zig
var box: Vapor.Element = .{};
var search_field: Vapor.Element = .{};

fn mount() void {
    search_field.focus();  // Focus on mount
}

fn render() void {
    Box().ref(&box).children({ /* ... */ });
    TextField(.string).ref(&search_field).bind(&search_field.text).end();
}

// Get bounds
fn getPosition() void {
    if (box.getBoundingClientRect()) |bounds| {
        const x = bounds.left;
        const y = bounds.top;
        const w = bounds.width;
        const h = bounds.height;
    }
}

// Scroll
box.scrollToTop(100);
box.scrollIntoView(.{ .block = .nearest });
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
const dirty = Vapor.lib.dirty_nodes;
const added = Vapor.lib.added_nodes;
const removal_count = Vapor.Animation.removalCount();
```

**Key difference from React:** Changing a parent's state doesn't re-render children. Only elements that *display* changed data are updated. Component-agnostic.

**Performance:** 10,000 nodes reconciled in ~12ms on M1 MacBook Pro at 80FPS.

---

## PERFORMANCE

| Metric                 | Vapor   | React   | Svelte  |
|------------------------|---------|---------|---------|
| Hello World bundle     | ~28kb   | ~130kb  | ~5kb    |
| 1,000 rows create      | ~50ms   | ~60ms   | ~50ms   |
| 10,000 rows create     | ~450ms  | ~544ms  | ~347ms  |
| 1,000 rows update      | 2-3ms   | ~20ms   | ~17ms   |
| 10,000 rows update     | 2-3ms   | ~94ms   | ~108ms  |

Vapor compacts styles at runtime, removes dead CSS. ~40x compression ratio for production apps.

**Full Stack (Tether):**
- Frontend (Vapor): 10k+ node updates at 60fps, ~20kb bundle
- Backend (Reverb): 220k req/sec, HTTP/WebSocket, zero deps
- Database (Canopy): SQL + RESP, in-memory hashmap perf
- All from one `metal release` command.

---

## PROJECT STRUCTURE

```
my-app/
├── src/
│   ├── main.zig              # Entry: Vapor.init, routes, layouts
│   ├── Theme.zig             # Theme color definitions
│   ├── config.zig            # Icon tokens, app config
│   ├── components/           # Reusable components (one per file)
│   │   ├── Counter.zig
│   │   ├── Navbar.zig
│   │   └── Footer.zig
│   └── routes/               # Page files (used with @src())
│       ├── home/
│       │   └── Page.zig      # → route "/"
│       ├── about/
│       │   └── Page.zig      # → route "/about"
│       └── dashboard/
│           ├── Page.zig       # → route "/dashboard"
│           └── settings/
│               └── Page.zig   # → route "/dashboard/settings"
└── web/
    └── index.html             # WASM bridge files
```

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
// ... imports ...

// ============ THEME ============
const Theme = struct { /* ... */ };

// ============ ANIMATIONS ============
const fadeIn = Animation.init("fadeIn")...;

// ============ STYLES ============
const card_style = Vapor.Style{ /* ... */ };

// ============ STATE ============
var counter: i32 = 0;
var tasks: Vapor.Array(Task) = undefined;

// ============ INIT ============
pub fn init() void {
    fadeIn.build();
    tasks = Vapor.array(Task, .persist);
    Vapor.Page(.{ .src = @src() }, render, null);
}

// ============ HANDLERS ============
fn addTask() void { /* ... */ }
fn deleteTask(index: usize) void { /* ... */ }

// ============ UI HELPERS ============
fn renderCard(task: Task) void { /* ... */ }

// ============ RENDER ============
fn render() void {
    // Main UI
    // ...
    // Overlays LAST
    alert.render();
}
```

---

## TESTING YOUR APP

`Vapor.testing.App` renders your pages natively inside `zig build test` — no browser — so tests can read what pages show and fire events at them. Elements are found by their `.id()`. After each event the page renders again, as in the browser; links, `Vapor.navigate` and `Vapor.back` are followed.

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
    try app.fire("editor", .keydown, .{ .key = "Enter", .ctrl = true });

    try app.click("about-link");
    try std.testing.expectEqualStrings("/about", app.path());
}
```

- Also: `app.text(id)`, `app.exists(id)`, `app.find(id)` (walk the tree), `app.html(allocator)` (the page as HTML, for snapshots), `app.rerender()`.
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
| Building animation at comptime / animations do nothing | Call `Vapor.Animation.new()` once, then `.build()` inside `init()` at runtime |
| Forgetting `.end()` on leaf elements | Always terminate Text, Image, TextField, Icon, etc. |
| Mount logic in `render()` | Use `Vapor.Hooks(.{ .mounted = fn })({})` |
| Wrong event handler signature | `Button(fn, .{a})`→`fn(A) void` (no event); `.onEvent(.e, fn, .{a})`→`fn(A, *Event) void` |
| `.onEvent(.click, fn)` / `.onChange(fn)` | Pass the args tuple: `.onEvent(.click, fn, .{})`, `.onChange(fn, .{})` |
| onClick on Box | Use `.onEvent(.click, fn, .{})` — `onClick` doesn't exist |
| onChange on Box | It listens for the DOM `input` event: use it on TextField/TextArea |
| `.background(.{ .color = c })` | `.background(c)` — background and text colour both take a plain `Color` |
| `.rgba(255, 0, 0, 255)` | Alpha is 0.0–1.0: `.rgba(255, 0, 0, 1.0)` or `.rgb(255, 0, 0)` |
| `.interaction(...)`, `Interactive.focus` | Removed in 3.9 — use `.hover(...)` and `.focusVisible(...)` / `.focusRing(c)` |
| `.width(.percent(100)).maxWidth(.px(800))` | width, minWidth and maxWidth share ONE slot (last call wins; same for heights). Use `.width(.px(800)).inlineStyle("max-width: 100%", .{})` |
| Same `.class("card")` on elements with different sizes/colours | A named class is one CSS rule, written by the first element that uses it — the others silently get its styles. Share a class name only between identically styled elements |
| Tabs/steps switching content in one place look glitchy or animate old sizes | Give each branch's root its own `.id(...)` so its content is built fresh |
| Expecting `.duration(200)` to animate width/height/padding | `.duration` animates only the look; name them: `.transition(.{ .properties = &.{ .look, .layout }, .duration = 200 })` |
| `.transition(...)` then `.duration(ms)` | `.duration` replaces the whole transition — use one or the other |
| Two `.responsive(.mobile, ...)` calls | The second replaces the first — put all mobile overrides in one call |
| `if (Vapor.isMobile())` for layout | The static generator always answers false; use `.hideOn`/`.showOn`/`.responsive` (CSS) |
| Comparing `Vapor.currentPath()` with a trailing-slash route | `currentPath()` never ends in `/` (except `"/"`); register and compare routes without it |
| `try Vapor.registerHook(...)` | It returns `?usize`: `_ = Vapor.registerHook(path, fn, .before);` |
| `Vapor.print("msg", .{})` | Takes a level first: `Vapor.print(.info, "msg", .{})` |
| Forgetting `pub` on functions | Other files can't call non-pub functions |
| Not calling `Vapor.init(.{})` first | Must be first call in `export fn init()` |

---

## DOM UTILITIES

```zig
Vapor.alert("Say {s}", .{"Hi"});
Vapor.scrollIntoView(element_id, .{ .block = .nearest });
if (Vapor.getComponentBounds(element_id)) |bounds| { /* ... */ }
const heading_ids = Vapor.queryComponentIds(.Heading) catch &.{};
Vapor.navigate("/path");
Vapor.FileReader.downloadFile("data.json", content, .@"application/json");
Vapor.fmtln("Count: {d}", .{counter});  // frame-scoped formatted string
Vapor.timeout("hide-toast", 3000, hideToast, .{});   // fn() once after 3s; same name replaces a pending one
Vapor.lib.cancelTimeout("hide-toast");
Vapor.Clipboard.copy("text");
```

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
        .shadow = .card(.hex("#00000011")),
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
const Icon = Vapor.Icon;
const Center = Vapor.Center;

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
        .border(.right(1, .palette(.border_color)))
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
                    .background = if (active) .palette(.tint) else .palette(.highlight_color),
                })
                .children({

                if (sidebar_expanded) {
                    Text(nav.label())
                        .font(14, if (active) 600 else 400,
                            if (active) .white else .palette(.text_color))
                        .end();
                }
            });
        }
    });
}

fn renderOverview() void {
    Text("Dashboard Overview").font(28, 700, .palette(.text_color)).end();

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
        .border(.thin(.palette(.border_color)))
        .children({
        Text(title).font(14, 300, .palette(.text_secondary)).end();
        Text(value).font(28, 600, .palette(.text_color)).end();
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
            .children({ Text("Open Modal").font(16, 600, .white).end(); });
    });

    // Modal overlay — rendered LAST for correct z-order
    if (show_modal) {
        // Backdrop
        Box()
            .pos(.full(.fixed))
            .zIndex(999)
            .background(.transparentize(.black, 0.5))
            .children({
                Button(closeModal, .{}).size(.full).end();
            });

        // Modal content
        Center()
            .pos(.full(.fixed))
            .zIndex(1000)
            .children({
                Stack()
                    .width(.px(400))
                    .padding(.all(24))
                    .spacing(16)
                    .background(.palette(.background))
                    .border(.round(.palette(.border_color), .all(12)))
                    .shadow(.card(.hex("#00000022")))
                    .children({
                        Text("Modal Title").font(20, 600, .palette(.text_color)).end();
                        Text("This is the modal content. You can put anything here.")
                            .font(14, 400, .palette(.text_color)).end();
                        Box().layout(.right_center).children({
                            Button(closeModal, .{})
                                .padding(.xy(20, 10))
                                .background(.palette(.tint))
                                .border(.round(.transparent, .all(8)))
                                .pointer()
                                .children({ Text("Close").font(14, 600, .white).end(); });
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
            .border(.round(.palette(.border_color), .all(8)))
            .pointer()
            .children({
                Text(selected_option orelse "Select...").font(14, 400, .palette(.text_color)).end();
                Icon(.chevron_down).font(12, 400, .palette(.text_color)).end();
            });

        // Dropdown menu
        if (show_dropdown) {
            Stack()
                .pos(.tl(.px(44), .px(0), .absolute))
                .zIndex(100)
                .width(.px(200))
                .background(.palette(.background))
                .border(.round(.palette(.border_color), .all(8)))
                .shadow(.card(.transparentize(.black, 0.1)))
                .children({
                for (options) |option| {
                    const is_selected = if (selected_option) |sel| std.mem.eql(u8, sel, option) else false;

                    Button(selectOption, .{option})
                        .width(.percent(100))
                        .padding(.xy(12, 8))
                        .pointer()
                        .background(if (is_selected) .palette(.tint) else .transparent)
                        .hover(.{ .background = if (is_selected) .palette(.tint) else .palette(.highlight_color) })
                        .children({
                            Text(option).font(14, 400,
                                if (is_selected) .white else .palette(.text_color)).end();
                        });
                }
            });
        }
    });
}
```

### Example 6: Loading / Error / Content Pattern

```zig
var loading: bool = false;
var err_msg: ?[]const u8 = null;
var data: ?[]const DataItem = null;

fn fetchData() void {
    loading = true;
    err_msg = null;
    Vapor.fetch("http://localhost:8080/api/data", .{
        .method = .GET,
    }).handle(handleResponse, .{});
}

fn handleResponse(response: Vapor.Fetch.Result) void {
    loading = false;
    switch (response) {
        .ok => |resp| { _ = resp; /* parse resp.body into data */ },
        .err => |resp| { err_msg = resp.message; },
    }
}

fn render() void {
    Stack().width(.percent(100)).height(.percent(100)).children({
        if (loading) {
            Center().width(.percent(100)).height(.percent(100)).children({
                Text("Loading...").font(16, 400, .palette(.text_color)).end();
            });
        } else if (err_msg) |err| {
            Stack().padding(.all(16)).spacing(8).children({
                Text("Error").font(16, 600, .hex("#e53e3e")).end();
                Text(err).font(14, 400, .hex("#e53e3e")).end();
                Button(fetchData, .{}).children({ Text("Retry").end(); });
            });
        } else {
            renderContent();
        }
    });

    // Mount hook to fetch on first load
    Vapor.Hooks(.{ .mounted = fetchData })({});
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
StatusBadge(.healthy);
StatusBadge(.degraded);
```

### Example 8: Confirmation Dialog Pattern

```zig
const Action = enum { none, delete, ban };
var pending: Action = .none;

fn askDelete() void { pending = .delete; }
fn askBan() void { pending = .ban; }
fn cancel() void { pending = .none; }
fn confirmDelete() void { /* do delete */ pending = .none; }
fn confirmBan() void { /* do ban */ pending = .none; }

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
        .border(.thin(.palette(.border_color)))
        .radius(.all(6))
        .children({
        Text(title).font(16, 600, .palette(.text_color)).end();
        Text(message).font(14, 400, .palette(.text_color)).end();
        Box().spacing(8).mt(4).children({
            Button(on_confirm, .{}).padding(.xy(16, 0)).height(.px(34)).layout(.center)
                .background(.hex("#DC2626")).radius(.all(4)).pointer()
                .children({ Text("Confirm").font(14, 500, .white).end(); });
            Button(cancel, .{}).padding(.xy(16, 0)).height(.px(34)).layout(.center)
                .border(.thin(.palette(.border_color))).radius(.all(4)).pointer()
                .children({ Text("Cancel").font(14, 500, .palette(.text_color)).end(); });
        });
    });
}
```
