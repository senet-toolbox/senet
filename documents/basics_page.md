{#basics}

# Basics

#### The main.zig file is the root entry point for your Vapor application

{#creating-a-vapor-app}

### main.zig

In main.zig we initialize Vapor, set up our routes, and whatever else we need.
It's simple to set up a Vapor app, all we have to do is import Vapor with `const Vapor = @import("vapor");` and then
call `Vapor.init(.{});` to initialize Vapor within the `init()` function.

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Button = Vapor.Button;
const Text = Vapor.Text;

// Initialize Vapor
export fn init() void {
    Vapor.init(.{});
    Vapor.Page(.{ .route = "/" }, Home, null);
}

var counter: u32 = 0;
fn increment() void {  counter += 1;  }

fn Home() void {
    Button(increment, .{}).children({
        Text("Increment").end();
    });
    Text(counter).end();
}
```

{#instantiate}

### Init and Export

The `init` function is called once when the vapor.wasm file is loaded. It initializes the Vapor framework and sets up the application environment.
We add our routes here, these routes are the pages that we can navigate to and from.

```zig
export fn init() void {
    Vapor.init(.{});
    Vapor.Page(.{ .route = "/" }, Home, null);
}

fn Home() void {
    Text("Hello").end();
}
```

The `export` keyword gives the wasm bridge access to the zig functions.

```zig
export fn init() void {
    // Initialize Vapor and register your pages here
}
```

You can create other export functions to interact with JS, from Zig, or vice versa with `extern` functions.
This is useful when you want to integrate various JS libraries into your Vapor app.

`init` is also the place for the rest of the setup:

- Themes: `Vapor.setGlobalStyleVariables`, see [Themes and Icons](/docs/vapor/concepts/theme-and-icons).
- Fonts: `Vapor.setFonts`, see [Themes and Icons](/docs/vapor/concepts/theme-and-icons).
- Animations: build them here, see [Animations](/docs/vapor/concepts/animation).
- Layouts: `Vapor.registerLayout`, see [Layouts](/docs/vapor/concepts/layout).

`std.log` prints to the browser's console once main.zig says so:

```zig
pub const std_options = std.Options{
    .logFn = Vapor.lib.log,
};
```

Vapor also needs two modules from your project, `config` and `theme`. A new metal project has both, see [Project Structure](/docs/vapor/concepts/project).

⚠️ NOTE: Vapor comes with the basic elements. Ready made components, like tables, dialogs and selects, are in a package of their own, `opaque-ui`. See [UI Components](/docs/vapor/concepts/ui-components).

### How it works

We create our route via the `Page()` function. `Page()`, takes a render function, which will be called when we navigate to the route.
In the scenario above, we pass in `Home()`.
Then when we navigate to the "/", Vapor internally calls `Home()`, then reconciles the UI, and updates the DOM.

### The Render Loop: A Key Concept

It is common convention to use the `render()` and `init()` naming convention when creating Components, and use the
name of route like "Home" or "About" for the page render function, as this explicitly reads as "render the UI", and "initialize the Data".

The function passed to `Page(...)` is called every time Vapor needs to update the UI. Just like any function, variables **inside** `render()` are reset each call:

```zig
fn render() void {
    var counter: usize = 0; // ⚠️ Reset to 0 every render!
    counter += 1;
    Text(counter).end(); // Always 1
}

fn renderCycle() void {
    while (true) {
        render();
    }
}
```

⚠️ Note: This is a conceptual model. In practice, Vapor only calls render()
after an event handler ran, or when you ask for it with `Vapor.cycle()`, not in an infinite loop.
Think of it as "render() gets called fresh each time we need to update the UI."
See [Reactivity](/docs/vapor/concepts/reactivity).

#### State is reset within render functions, so doing the following will not work:

```zig
// ❌ WRONG - resets every render
pub fn render() void {
    const count: usize = 0; // Always 0!
    Text(count).end();
}
```

#### Instead, move the state outside the render function:

```zig
// ✅ CORRECT - persists between renders
var count: usize = 0; // Outside render

pub fn render() void {
    Text(count).end();
}
```

### State

```zig
var counter: usize = 0;  // ✅ Persists

fn increment() void { counter += 1; }

fn render() void {
    const temp: usize = 0; // ❌ The same on every render
    Button(increment, .{}).children({
        Text(counter).end();
        Text(temp).end();
    });
}
```

In Vapor we separate data from UI. Everything inside the render function is UI, and gets called every time we want to update the UI. This is why, in all the examples
you will see, we have a `init()` function for initialization of data, and a `render()` function for rendering the UI.

Vapor treats data and UI as two separate things. This improves readability and debugging, since the lifecycle of the entire application is predictable, and deterministic.

- Everything inside `render()` is called every time we want to update the UI.
- Everything declared outside `render()` persists between renders. Functions outside `render()` can be called multiple times (like event handlers), but variables outside `render()` maintain their values.


This is why you'll see two functions in Vapor apps:

- `init()` - Initialize state (runs once)
- `render()` - Declare UI (runs on every update)

```zig file:main.zig
// 📁 main.zig
const Vapor = @import("vapor");
const Home = @import("routes/home/Page.zig");
export fn init() void {
    Vapor.init(.{});
    Home.init();
}
```

```zig file:routes/home/Page.zig
// 📁 routes/home/Page.zig
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;

var text: []const u8 = "";
pub fn init() void {
    text = "Welcome to Vapor!";
    Vapor.Page(.{ .route = "/home" }, render, null);
}

fn render() void {
    Box().children({
        Text(text).end();
    });
}
```
