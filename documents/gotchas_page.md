{#gotchas}

# Gotchas & Common Mistakes

#### Avoid these pitfalls when building with Vapor.

{#string-slice-gotcha}

## String Slices Are References, Not Copies

The TextField component owns the text of a bound value:

```zig
var user_input: []const u8 = "";

var list = Vapor.persist.array([]const u8);

fn saveInput() void {
    // ❌ This stores a reference to the TextField's memory
    // When the user types again, that memory is freed, and the
    // items in the list can show anything
    list.append(user_input);
}

fn render() void {
    TextField(.string)
        .bind(&user_input)
        .end();
}
```

**The Problem:** String slices (`[]const u8`) in Zig are just a pointer and length—they don't own the data.

```zig
var user_input: []const u8 = "";
var my_saved_data: []const u8 = "";

fn saveInput() void {
    // ❌ The slice still points to memory that the TextField will free
    my_saved_data = user_input;
}
```

**The Fix:** Copy strings that need to outlive their source.

```zig
var user_input: []const u8 = "";
var list = Vapor.persist.array([]const u8);

fn saveInput() void {
    // ✅ Copy to persistent memory
    list.append(Vapor.persist.dupe(user_input));
}
```

Free the copy with `Vapor.persist.free(text)` when you remove it from the list.

{#event-handler-gotcha}

## Event Handler Signatures

**The Problem:** Wrong function signatures for event handlers.

```zig fails
// ❌ WRONG - Button handler shouldn't take Event
fn handleClick(evt: *Vapor.Event) void {
    evt.preventDefault();
}

// ❌ WRONG - Button never passes an Event
fn handleDelete(evt: *Vapor.Event, id: u32) void {
    evt.preventDefault();
    std.log.info("delete {d}", .{id});
}

fn render() void {
    Button(handleClick, .{}).children({}); // Won't compile!
    Button(handleDelete, .{42}).children({}); // Won't compile!
}
```

**The Fix:** Match the expected signatures:

```zig
// ✅ Button - no parameters
fn handleClick() void {
    std.log.info("clicked", .{});
}

// ✅ Button - context params only (no Event)
fn handleDelete(id: u32) void {
    std.log.info("delete {d}", .{id});
}

// ✅ onEvent - Event pointer
fn handleKeyDown(evt: *Vapor.Event) void {
    std.log.info("key {s}", .{evt.key()});
}

// ✅ onEvent - arg first, then Event
fn handleHover(item_id: u32, evt: *Vapor.Event) void {
    std.log.info("item {d} at {d}", .{ item_id, evt.clientX() });
}

fn render() void {
    Button(handleClick, .{}).children({
        Text("Click").end();
    });
    Button(handleDelete, .{42}).children({
        Text("Delete").end();
    });
    TextField(.string).onEvent(.keydown, handleKeyDown, .{}).end();
    Box().onEvent(.pointerenter, handleHover, .{7}).children({
        Text("Item 7").end();
    });
}
```

**Handler Signature Reference:**

| Pattern                         | Signature                     |
| ------------------------------- | ----------------------------- |
| `Button(fn, .{a, b})`           | `fn(A, B) void`               |
| `.onEvent(.event, fn, .{args})` | `fn(args, *Vapor.Event) void` |

{#state-in-render-gotcha}

## State Inside Render Functions

**The Problem:** Declaring state inside `render()` resets it every render.

```zig fails
fn render() void {
    var count: u32 = 0;  // ❌ Always 0!

    Button(increment, .{}).children({
        Text(count).end();
    });
}

fn increment() void {
    count += 1;  // ❌ Won't compile - count not in scope
}
```

**The Fix:** State lives outside render functions.

```zig
var count: u32 = 0;  // ✅ Persists between renders

fn render() void {
    Button(increment, .{}).children({
        Text(count).end();
    });
}

fn increment() void {
    count += 1;  // ✅ Works!
}
```

Or within a struct. If you plan on reusing the component in multiple places and want separate state.

```zig
// components/Counter.zig
const Counter = @This();
count: u32 = 0, // ✅ Persists between renders

fn render(counter: *Counter) void {
    Button(increment, .{counter}).children({
        Text(counter.count).end();
    });
}

fn increment(counter: *Counter) void {
    counter.count += 1;  // ✅ Works!
}
```

{#moving-elements-gotcha}

## Moving Elements Need an `.id()`

Vapor names every element automatically, from its type and its position among
its siblings. The reconciler matches the old tree to the new one by that name,
so an element that **moves** gets a new name and is treated as a delete plus an
insert — not as the same element in a new place.

```zig in:gotchas-todos
// ❌ Reorder this list and every row below the change is destroyed and rebuilt
for (todos.items) |todo| {
    Row().children({
        Text(todo.title).end();
    });
}

// ✅ The id travels with the row, so a move stays a move
for (todos.items) |todo| {
    Row().id(todo.id).children({
        Text(todo.title).end();
    });
}
```

Use an id whenever:

- a list can reorder, sort, or filter
- items are inserted or removed anywhere except the end
- different content renders in one place, such as a tab's panel
- an element sits **after** a sibling that renders conditionally

That last one is the surprising case. A switch that toggles an extra field into
a form renumbers everything below it, so the submit button underneath is torn
down and rebuilt on every toggle:

```zig in:gotchas-body
Form(submit, .{}).children({
    if (show_details) {
        TextField(.string).end();
    }
    Button(save, .{}).id("save-btn").children({   // ← keeps its identity
        Text("Save").end();
    });
});
```

A tab's panel is the other case worth knowing. Unnamed, the second tab's
elements take the first tab's names, so the old elements are restyled into the
new content instead of being built, and any transition on them animates the
change. Give each branch's root its own id:

```zig in:gotchas-body
Stack().id(@tagName(active_tab)).children({   // ← a name per tab
    switch (active_tab) {
        .home => Text("Home").end(),
        .settings => Text("Settings").end(),
    }
});
```

The symptoms of a missing id are an element that briefly appears twice — the
outgoing copy is held while its exit animation runs — or one that loses DOM
state it should have kept: scroll position, focus, text selection, or an
in-flight CSS transition.

The value becomes the element's DOM id as well, so it has to be unique in the
document. `.src(@src())` is a shortcut that derives one from the call site,
which is enough when an element only needs to be distinguished from its
siblings rather than tracked across moves.

{#size-limits-gotcha}

## Size Limits Take Only `.px` and `.percent`

`.minWidth`, `.maxWidth`, `.minHeight` and `.maxHeight` take only `.px` and `.percent` sizes; anything else is ignored, with an error in the console. They work together with `.width` and `.height`:

```zig
// 640px wide, never wider than its container
Box().width(.px(640)).maxWidth(.percent(100)).children({
    Text("Article").end();
});
```

{#class-order-gotcha}

## Which Style Wins

**The Problem:** An element can get its look from several places, and they don't count the same.

1. What the element sets itself wins: `.padding(.all(8))`, `.background(.red)`.
2. Then its `.style(...)`. A chained call overrides it, whether it comes before or after.
3. Then the rules for its `.class("card")` in your own stylesheet.
4. Vapor's defaults come last.

```zig
// ❌ .padding of .card in your stylesheet has no effect here
Box().class("card").padding(.all(8)).children({
    Text("Card").end();
});
```

**The Fix:** Set a property in one place, in Zig or in the stylesheet.

In an app's own Mac window, rules for a `.class` and `.inlineStyle` have no effect at all. Use the builder methods for anything that should show there. See [Mac Apps](/docs/vapor/concepts/mac-apps).

{#lifecycle-gotcha}

## Lifecycle Callbacks Don't Rerender

**The Problem:** Vapor rerenders after an event handler, but not after `.onMount`, `.onDestroy`, `.onResize` or `Vapor.onLayout`, and not after a `Form`'s submit handler. What you change there shows up only with the next render.

**The Fix:** Call `Vapor.cycle()` at the end:

```zig
var ready = false;

fn mount() void {
    ready = true;
    Vapor.cycle(); // ✅ Without it, the page keeps saying "Loading"
}

fn render() void {
    Box().onMount(mount, .{}).children({
        Text(if (ready) "Ready" else "Loading").end();
    });
}
```

{#hook-path-gotcha}

## Router Hooks Ignore Paths With a `-`

**The Problem:** A hook registered with `Vapor.registerHook` for a path that contains a `-`, like `/sign-in`, never runs. There is no error.

**The Fix:** Use the page's own functions instead:

```zig
pub fn init() void {
    Vapor.Page(.{ .route = "/sign-in" }, render, left);
}

fn opened() void {
    std.log.info("sign-in opened", .{});
}

fn left() void {
    std.log.info("sign-in left", .{});
}

fn render() void {
    Box().onMount(opened, .{}).children({
        Text("Sign in").end();
    });
}
```

{#duration-size-gotcha}

## `.duration()` Doesn't Animate Size

**The Problem:** `.duration(ms)`, and a `.transition(...)` that names no properties, animate how an element looks: colours, opacity, shadow, corners, transform and filters. Width, height, position and spacing jump.

```zig in:gotchas-body
// ❌ The sidebar snaps to its new width
Stack().width(.px(if (expanded) 240 else 64)).duration(200).children({
    Text("Menu").end();
});
```

**The Fix:** Name what should animate:

```zig in:gotchas-body
// ✅ The width animates, along with the rest of the look
Stack()
    .width(.px(if (expanded) 240 else 64))
    .transition(.{ .properties = &.{ .look, .width }, .duration = 200 })
    .children({
        Text("Menu").end();
    });
```

`.layout` animates every size, spacing and position property, and `.all` everything.

{#is-mobile-gotcha}

## `isMobile()` Is False in Prerendered Pages

**The Problem:** The static generator has no screen, so `Vapor.isMobile()` answers false and every prerendered page gets the desktop branch. Phones show the desktop layout until the app loads. `.mobileDesktopPercent(...)` is decided the same way.

```zig in:gotchas-body
// ❌ Prerendered as the desktop nav on every screen
if (Vapor.isMobile()) {
    MobileNav.render();
} else {
    DesktopNav.render();
}
```

**The Fix:** Let CSS decide, with `.showOn()`, `.hideOn()` or `.responsive()`:

```zig in:gotchas-body
// ✅ Right on every screen, before and after the app loads
Box().showOn(.mobile).children({
    MobileNav.render();
});
Box().hideOn(.mobile).children({
    DesktopNav.render();
});
```
