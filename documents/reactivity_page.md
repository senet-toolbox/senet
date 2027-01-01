{#reactivity}

# Reactivity

#### Most frameworks make variables reactive. Vapor makes the UI reactive.

This inversion removes `useState`, `useEffect`, and dependency arrays. There is no reactive primitive to learn — you create a variable, mutate it, and the element that reads it updates.

If you're new to app development: reactivity is the UI updating in real time, without a page refresh. Vapor's take is simpler than most. You don't declare what is reactive (`let counter = $state(0)`). Every element is reactive by default, and when the state it reads changes, only that element updates — **granularly**, down to the prop or style that actually changed.

Here is a counter that increments and changes color on hover. Inspect the elements: only the text and the color class are touched, nothing else re-renders.

```zig
const Vapor = @import("vapor");
const Button = Vapor.Button;
const Text = Vapor.Text;

var counter: usize = 0;
var text: []const u8 = "Increment";

pub fn increment() void {
    counter += 1;
    text = "Increment Again";
}

var color: Vapor.Types.Color = .palette(.text);
var changed_color: bool = false;

// Callbacks attached via .onHover / .onEvent receive the event.
fn changeColor(_: *Vapor.Event) void {
    changed_color = !changed_color;
    color = if (changed_color) .palette(.tint) else .palette(.text);
}

pub fn render() void {
    Button(increment, .{})
        .onHover(changeColor, .{})
        .children({
            Text(text).font(22, 700, color).end();
        });
}
```

@counter

We say Vapor handles **+90%** of state management, not 100%. That last 10% is one named function, `cycle()`, with one clear rule for when you need it. The rest of this page is mostly that one rule, plus the fact that everything else is ordinary Zig.

{#state-persists}

## State persists by default

Increment the counter above, navigate away, and come back — it's still incremented. The same is true of forms, modals, and any other component. Everything is stateful.

This is not a feature Vapor turns on. It's the absence of one. There's no unmount, no teardown, no lifecycle that wipes your variables. `counter` is a module-level variable, so it holds its value for exactly as long as a variable does. Nothing is resetting it because nothing is doing anything to it.

So you reset state the way you'd reset any variable — by assigning to it. Want a fresh counter when the user lands on a page? Reset it when they leave. The third argument of `Page` is a function that runs then:

```zig
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Button = Vapor.Button;
const Text = Vapor.Text;

var counter: usize = 0;

pub fn init() void {
    Page(.{ .route = "/counter" }, render, reset);
}

fn reset() void {
    counter = 0;
}

fn increment() void {
    counter += 1;
}

fn render() void {
    Button(increment, .{}).children({
        Text(counter).end();
    });
}
```

Don't reset it in `render()`: that runs on every update, so the counter would never leave 0. You can also reset in an [onMount](/docs/vapor/concepts/hooks), or right before you navigate.

This is the whole mental model for the page: there is no transpilation magic. State lifetime is variable lifetime, and you are in charge of it.

{#one-rule}

## One rule: events in, UI out

Vapor works as an event engine. Any event that enters Vapor runs your handler and reconciles the UI when that handler **returns**. The diff checks what was added, removed, or changed, and patches only those elements.

The same shape covers everything:

- a click → `Button` or `.onEvent(.click, ...)` handler runs → reconcile
- a hover → `onHover` handler runs → reconcile
- typed input → bound value updates → reconcile
- a timer fires → handler runs → reconcile
- a `fetch` completes → handler runs → reconcile

You don't manage any of this. You mutate normally inside the handler and the UI is correct when it returns. A click or typed text is shown as soon as its handlers are done. Other events wait for the next frame, so many of them in one frame cost one render.

@graphics

> **The rule:** an event into Vapor runs your handler and reconciles on return. You only call `cycle()` when the UI changed *without* an event entering Vapor.

That second sentence is the entire 10%. `cycle()` is defined by exclusion — it's for changes that didn't come in as an event:

- you ran your own external functionality outside Vapor's handlers
- you queried the rendered tree and built more elements from the result (this is how the numbered boxes on the right are made — querying is a function call, not an event, so the UI doesn't know to update until you ask it to)
- you change state in a lifecycle callback: `.onMount`, `.onUpdate`, `.onDestroy`, `Hooks` or `Vapor.onLayout`
- you change state in `.onResize`, or in a `Form`'s submit handler
- you're driving the UI from something continuous

Continuous streams fire many times a second, and a render for each is rarely what you want. So `.pointermove` handlers, `.scroll` handlers on elements, and listeners added with `Element.listen` don't reconcile on return. If you do want the UI to follow them, you read the values and call `cycle()` yourself. `.mousemove` handlers do reconcile every time, so use `.pointermove` instead.
The opposite switch exists too: `.cycle(false)` on an element stops its handlers from reconciling, for handlers that change no state.

{#using-cycle}

### Using cycle()

`cycle()` asks Vapor to update the UI now. It is agnostic to which variable changed — it reconciles **everything** that changed, not just the one you were thinking about. In the example below, `.onResize` does not reconcile by itself, and both `width` and `label` update from a single `cycle()`:

```zig
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;
const TextFmt = Vapor.TextFmt;

var width: f32 = 0;
var label: []const u8 = "Not measured";

fn onResize(entry: Vapor.Kit.ResizeEntry) void {
    width = entry.width;
    label = if (width < 600) "Narrow" else "Wide";
    Vapor.cycle(); // reconciles both reads below
}

pub fn render() void {
    Box().width(.percent(100)).onResize(onResize, .{}).children({
        Text(label).end();
        TextFmt("{d:.0}px", .{width}).end();
    });
}
```

The counter below does not need it. A click is an event, so Vapor updates on its own:

@cycle_example

{#timers}

### Timers

Timers are events, so they reconcile on their own too. Each has a name:

```zig
const Vapor = @import("vapor");
const Button = Vapor.Button;
const Text = Vapor.Text;

var seconds: u32 = 0;
var message: []const u8 = "";

fn tick() void {
    seconds += 1;
}

fn hideMessage() void {
    message = "";
}

fn start() void {
    message = "Started";
    Vapor.lib.loopInterval("clock", 1000, tick, .{}); // every second
    Vapor.timeout("hide-message", 3000, hideMessage, .{}); // once, after 3 seconds
}

fn stop() void {
    Vapor.lib.cancelTimeout("clock"); // stops both kinds
}

pub fn render() void {
    Button(start, .{}).children({
        Text("Start").end();
    });
    Button(stop, .{}).children({
        Text("Stop").end();
    });
    Text(seconds).end();
    Text(message).end();
}
```

A timer keeps running after the user leaves the page. Stop it in the page's third argument, as with `reset` above.

{#its-just-zig}

## It's just Zig

This is the part worth internalizing, because it's where Vapor differs most from React or Svelte. Vapor isn't transpiled — there's no compiler step rewriting your control flow into framework calls. So control flow *is* Zig control flow. The things other frameworks turn into APIs (`useState`, `<For>`, `<Show>`, prop drilling) are just language features here.

**Sharing state is an import.** No `useState`, no passing setters down the tree. Define the variable where it lives and import it where you need it — parent to child, child to parent, anywhere:

```zig file:GlobalCounter.zig
// GlobalCounter.zig
const Vapor = @import("vapor");
const Page = Vapor.Page;
const TextFmt = Vapor.TextFmt;

pub var count: u32 = 0;

pub fn init() void {
    Page(.{ .route = "/global-counter" }, render, null);
}

fn render() void {
    TextFmt("I am a counter: {d}", .{count}).end();
}
```

```zig file:Anywhere.zig
// Anywhere.zig
const Vapor = @import("vapor");
const Button = Vapor.Button;
const Text = Vapor.Text;
const GlobalCounter = @import("GlobalCounter.zig");

pub fn increment() void {
    GlobalCounter.count += 1;
}

pub fn render() void {
    Button(increment, .{}).children({
        Text("Increment the Global Counter").end();
    });
}
```

**Lists are loops.** There is no list component and no keyed-reconciliation API to learn. You write a `for`. You build elements inside it. If items need stable identity, you opt in with `.id()`:

```zig
const Vapor = @import("vapor");
const List = Vapor.List;
const ListItem = Vapor.ListItem;
const Link = Vapor.Link;
const Text = Vapor.Text;

const Section = struct { title: []const u8, link: []const u8 };
const sections = [_]Section{
    .{ .title = "State", .link = "state" },
    .{ .title = "Timers", .link = "timers" },
};
var current: ?usize = null;

pub fn render() void {
    List().children({
        for (sections, 0..) |section, i| {
            const active = i == (current orelse 0);
            const text_color: Vapor.Types.Color =
                if (active) .palette(.tint) else .palette(.text);

            ListItem().id(Vapor.fmtln("link-{s}", .{section.link})).hw(.fit, .percent(100)).children({
                Link(.{ .url = Vapor.fmtln("#{s}", .{section.link}), .aria_label = section.title })
                    .noDecoration()
                    .border(.left(2, if (active) .palette(.tint) else .transparent))
                    .pl(6)
                    .width(.full)
                    .layout(.left_center)
                    .children({
                        Text(section.title).font(14, 300, text_color).end();
                    });
            });
        }
    });
}
```

Everything Vapor-specific there is the element builders. The `for`, the `orelse`, the inline `if` for the color and border — all plain Zig.

**Conditionals are `if`.** Show or hide by branching in `render`, the same way you'd branch anywhere else. No `<Show>`, no ternary-in-JSX dance.

**Async is the same rule.** A completed `fetch` is just another event in, so you mutate inside the handler and the UI reconciles on return — `cycle()` runs under the hood when your handler finishes. You don't treat data-loading as a special reactive concern:

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Fetch = Vapor.Fetch;

pub export fn init() void {
    Vapor.init(.{});
    Vapor.Page(.{ .route = "/" }, render, null);

    const f = Vapor.fetch("/documents/kit_page.md", .{});
    f.debug = true;
    f.handle(handleResponse, .{});
}

fn render() void {
    Vapor.Text("Loading").end();
}

fn handleResponse(response: Fetch.Result) void {
    switch (response) {
        .ok => |data| {
            std.log.info("Status: {d}", .{data.status});
            std.log.info("Body: {s}", .{data.body});
            // mutate state here; the UI reconciles when this returns
        },
        .err => |err| {
            std.log.err("{s}", .{err.message});
        },
    }
}
```

So loops, conditionals, async, state sharing, and state lifetime aren't five framework features with five APIs. They're one fact — it's just Zig — and the single event rule on top.

{#performance}

## A note on performance

Every render runs the page's functions, builds a new tree in WASM, and compares it with the old one. That part grows with the size of the page. Touching the DOM, which is the slow part, grows only with what *changed*: Vapor patches the elements, props and styles that are different and leaves the rest alone.

See [Components](/docs/vapor/concepts/components) for numbers measured on a large page.
