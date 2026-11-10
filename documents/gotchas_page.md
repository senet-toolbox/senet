{#gotchas}

# Gotchas & Common Mistakes

#### Avoid these pitfalls when building with Vapor.

{#string-slice-gotcha}

## String Slices Are References, Not Copies

The TextField Component, holds an internal buffer to binded values:

```zig
var user_input: []const u8 = "";

var list = Vapor.persist.array([]const u8);

fn saveInput() void {
    // ❌ This stores a reference to TextField's internal buffer
    // When the user types again, this reference points to new data!
    // every item in the list will have the same text now;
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

fn saveInput() void {
    // ❌ This stores a reference to TextField's internal buffer
    // When the user types again, this reference points to new data!
    my_saved_data = user_input;
}
```

**The Fix:** Copy strings that need to outlive their source.

```zig
fn saveInput() void {
    // ✅ Copy to persistent memory
    my_saved_data = Vapor.persist.dupe(user_input);
    list.append(my_saved_data);
}
```

{#event-handler-gotcha}

## Event Handler Signatures

**The Problem:** Wrong function signatures for event handlers.

```zig
// ❌ WRONG - Button handler shouldn't take Event
fn handleClick(evt: *Vapor.Event) void {
    // ...
}
Button(handleClick)  // Won't compile!

// ❌ WRONG - Button handler has wrong parameter order
fn handleDelete(evt: *Vapor.Event, id: u32) void {
    // ...
}
Button(handleDelete, .{42})  // Won't compile!
```

**The Fix:** Match the expected signatures:

```zig
// ✅ Button - no parameters
fn handleClick() void {
    // ...
}
Button(handleClick, .{})

// ✅ Button - context params only (no Event)
fn handleDelete(id: u32) void {
    // ...
}
Button(handleDelete, .{42})

// ✅ onEvent - Event pointer
fn handleKeyDown(evt: *Vapor.Event) void {
    const key = evt.key();
    // ...
}
TextField(.string).onEvent(.keydown, handleKeyDown, .{})

// ✅ onEvent - arg first, then Event
fn handleHover(item_id: u32, evt: *Vapor.Event) void {
    // ...
}
Box().onEvent(.pointerenter, handleHover, .{item_id})
```

**Handler Signature Reference:**

| Pattern                         | Signature                     |
| ------------------------------- | ----------------------------- |
| `Button(fn, .{a, b})`           | `fn(A, B) void`               |
| `.onEvent(.event, fn, .{args})` | `fn(args, *Vapor.Event) void` |

{#state-in-render-gotcha}

## State Inside Render Functions

**The Problem:** Declaring state inside `render()` resets it every frame.

```zig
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

Or within a struct. If you plan on reusing the component in multiple place and want seperate state.

```zig
const Counter = @This();
count: u32 = 0;  // ✅ Persists between renders

fn render(counter: *Counter) void {
    Button(increment, .{counter}).children({
        Text(counter.count).end();
    });
}

fn increment(counter: *Counter) void {
    counter.count += 1;  // ✅ Works!
}
```

## Moving Elements Need an `.id()`

Vapor names every element automatically, from its type and its position among
its siblings. The reconciler matches the old tree to the new one by that name,
so an element that **moves** gets a new name and is treated as a delete plus an
insert — not as the same element in a new place.

```zig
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

```zig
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

```zig
Stack().id(@tagName(active_tab)).children({   // ← a name per tab
    switch (active_tab) { ... }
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

{#width-slot-gotcha}

## `width`, `minWidth` and `maxWidth` Share One Slot

**The Problem:** An element has one width setting. `.width`, `.minWidth` and `.maxWidth` all write it, so the last call wins. `.height`, `.minHeight` and `.maxHeight` work the same way.

```zig
// ❌ Ends up as max-width: 100% only, the 640px width is gone
Box().width(.px(640)).maxWidth(.percent(100)).children({ ... });
```

**The Fix:** Use one of them, and write the other limit as CSS:

```zig
// ✅ 640px wide, never wider than its container
Box().width(.px(640)).inlineStyle("max-width: 100%", .{}).children({ ... });
```

`.minWidth`, `.maxWidth`, `.minHeight` and `.maxHeight` take only `.px` and `.percent` sizes; anything else is ignored, with an error in the console.

{#duration-size-gotcha}

## `.duration()` Doesn't Animate Size

**The Problem:** `.duration(ms)`, and a `.transition(...)` that names no properties, animate how an element looks: colours, opacity, shadow, corners, transform and filters. Width, height, position and spacing jump.

```zig
// ❌ The sidebar snaps to its new width
Stack().width(.px(if (expanded) 240 else 64)).duration(200).children({ ... });
```

**The Fix:** Name what should animate:

```zig
// ✅ The width animates, along with the rest of the look
Stack()
    .width(.px(if (expanded) 240 else 64))
    .transition(.{ .properties = &.{ .look, .width }, .duration = 200 })
    .children({ ... });
```

`.layout` animates every size, spacing and position property, and `.all` everything.

{#is-mobile-gotcha}

## `isMobile()` Is False in Prerendered Pages

**The Problem:** The static generator has no screen, so `Vapor.isMobile()` answers false and every prerendered page gets the desktop branch. Phones show the desktop layout until the app loads. `.mobileDesktopPercent(...)` is decided the same way.

```zig
// ❌ Prerendered as the desktop nav on every screen
if (Vapor.isMobile()) {
    MobileNav.render();
} else {
    DesktopNav.render();
}
```

**The Fix:** Let CSS decide, with `.showOn()`, `.hideOn()` or `.responsive()`:

```zig
// ✅ Right on every screen, before and after the app loads
Box().showOn(.mobile).children({
    MobileNav.render();
});
Box().hideOn(.mobile).children({
    DesktopNav.render();
});
```
