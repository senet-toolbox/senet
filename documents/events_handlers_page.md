{#events-and-handlers}

# Events and Handlers

Events and Handlers in Vapor use a very similar approach to fetching.
We pass a callback and arguments, which is called when an event is triggered.

There are element event listeners and global event listeners.

{#basic-event-listener}

### Basic event listener

Here is a basic example of an global event listener. Which listens for the `keydown` event, and then checks if the key pressed is `k` and the meta key is pressed.

```zig
const std = @import("std");
const Vapor = @import("vapor");

fn onKeyPress(evt: *Vapor.Event) void {
    const key = evt.key();
    if (std.mem.eql(u8, key, "k") and evt.metaKey()) {
        evt.preventDefault();
        std.log.debug("Open dialog", .{});
    } else if (std.mem.eql(u8, key, "Escape")) {
        evt.preventDefault();
        std.log.debug("Close dialog", .{});
    }
}

var key_listener: ?u32 = null;

fn mount() void {
    // Here we set a globally event listener for onKeyPress
    key_listener = Vapor.addGlobalListener(.keydown, onKeyPress);
}

fn destroy() void {
    if (key_listener) |id| _ = Vapor.removeGlobalListener(.keydown, id);
}

pub fn render() void {
    Vapor.Box().onMount(mount, .{}).onDestroy(destroy, .{}).children({
        Vapor.Text("Press Cmd + K").end();
    });
}
```

`addGlobalListener` returns the listener's id (`?u32`, `null` outside the browser); pass it to `removeGlobalListener` to detach it. `addGlobalListenerCtx(.keydown, cb, args)` passes `args` to the callback before the event.

{#binded-event-listener}

### Bound event listener

`Vapor.Element` is a struct that contains functions and fields of a native element, we can attach event listeners and mutate the underlying element.
We first create an element handle with `var el: Vapor.Element = .{};` (never `undefined`), bind it with `.ref(&el)`, and then attach a listener to it. By default, Vapor will auto attach ids to the bound element,
and update the values. For example, there is no need to do the typical `getText` and `setText` implementation.

```zig
const std = @import("std");
const Vapor = @import("vapor");
const TextField = Vapor.TextField;
const Text = Vapor.Text;

var binded_textfield: Vapor.Element = .{};
var text: []const u8 = "";
fn onWrite(evt: *Vapor.Event) void {
    const input_text = evt.text(); // this is from the event itself, and only valid for this render
    std.log.debug("{s}", .{input_text});
}

fn onKeyUp(evt: *Vapor.Event) void {
    const key = evt.key(); // this is from the event itself
    std.log.debug("Last Key pressed: {s}", .{key});
}

fn mount() void {
    std.log.info("Mounted", .{});
    if (binded_textfield.getBoundingClientRect()) |bounds| {
        std.log.info("Bounds: {any}", .{bounds});
    }
    if (binded_textfield.getOffsets()) |offsets| {
        std.log.info("Offsets: {any}", .{offsets});
    }
}

pub fn render() void {
    TextField(.string)
        .ref(&binded_textfield)
        .bind(&text)
        .onMount(mount, .{})
        .onChange(onWrite, .{})
        .onEvent(.keyup, onKeyUp, .{})
        .focus() // immediately focuses the element
        .end();
    Text(text).end(); // text is updated automatically
}
```

{#element-listeners}

### Listeners outside rendering

Handlers attached on the builder (`.onEvent`, `.onChange`, ...) are part of the render: every render attaches them again, and after one runs Vapor rerenders the page (not for `.pointermove` and `.scroll`, and not on an element with `.cycle(false)`).
`Element.listen` is for listeners that should not be tied to rendering, such as `scroll` or `pointermove` on one element. It stays across renders until you remove it or the element leaves the page, and its events do not rerender; call `Vapor.cycle()` from the handler when the page should change.
The element has to be on the page, so call `listen` from `onMount` or an event handler:

```zig
const Vapor = @import("vapor");
const Stack = Vapor.Stack;
const Text = Vapor.Text;

var panel: Vapor.Element = .{};
var scroll_listener: ?Vapor.Listener = null;
var scrolled: bool = false;

fn onScroll(evt: *Vapor.Event) void {
    const now = evt.scrollTop() > 0;
    if (now == scrolled) return;
    scrolled = now;
    Vapor.cycle(); // only when the page should change
}

fn mounted() void {
    scroll_listener = panel.listen(.scroll, onScroll, .{});
}

fn stopListening() void {
    if (scroll_listener) |listener| listener.remove();
    scroll_listener = null;
}

pub fn render() void {
    Text(if (scrolled) "Scrolled" else "At the top").end();
    Stack()
        .ref(&panel)
        .height(.px(200))
        .scroll(.scrollY())
        .onMount(mounted, .{})
        .onDestroy(stopListening, .{})
        .children({
            for (0..50) |i| Text(i).end();
        });
}
```

{#shortcuts}

### Shortcuts

The most used events have a method of their own: `.onHover`, `.onLeave`, `.onFocus`, `.onBlur` and `.onChange`. They rerender like any other event.

`.onResize` calls you when the size of the element changes, and once at the start. It does not rerender by itself:

```zig
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;

var narrow: bool = false;

fn onResize(entry: Vapor.Kit.ResizeEntry) void {
    narrow = entry.width < 600;
    Vapor.cycle();
}

pub fn render() void {
    Box().width(.percent(100)).onResize(onResize, .{}).children({
        Text(if (narrow) "Narrow" else "Wide").end();
    });
}
```

{#type-safety}

### Type safety

Since we are using Zig, Vapor checks events at compile time. The event is an enum (`.click`, `.keydown`, `.input`, ...), so a misspelled event name does not compile, and the handler is called with the arguments tuple you pass followed by the `*Vapor.Event`, so a handler whose signature does not match does not compile either.
`.onMount`, `.onUpdate` and `.onDestroy` refuse anything that is not a function, and `.onResize` requires a callback that takes a `Vapor.Kit.ResizeEntry`.

{#field-saftey}

### Field safety

The values an event carries are read through methods on `*Vapor.Event`, each with a fixed return type:

| Method | Returns | Value |
| ------ | ------- | ----- |
| `key()` | `[]const u8` | The key pressed, like `a` or `Enter` |
| `text()` | `[]const u8` | The field's text |
| `inputType()` | `[]const u8` | The kind of edit, like `insertText` |
| `number()`, `int64()`, `float()` | `!i32`, `!i64`, `!f32` | The field's text as a number, or `error.EmptyString` |
| `metaKey()`, `shiftKey()`, `ctrlKey()`, `altKey()` | `bool` | Whether the key was held |
| `clientX()`, `clientY()` | `f32` | The pointer, from the corner of the window |
| `pageX()`, `pageY()` | `f32` | The pointer, from the corner of the page |
| `offsetX()`, `offsetY()` | `f32` | The pointer, from the corner of the element |
| `movementX()`, `movementY()` | `f32` | How far the pointer moved since the last event |
| `scrollTop()` | `f32` | How far the element is scrolled |
| `formData(&value)` | `?T` | The fields of a submitted `Form`, see [Common Patterns](/docs/vapor/concepts/common-patterns) |

`preventDefault()` stops what the browser would do, and `stopPropagation()` keeps the event from the handlers of the elements around it.

Strings are valid for the current render; copy them with `Vapor.persist.dupe` to keep them.

{#events-on-the-mac}

### In a Mac window

In an app's own Mac window, global listeners, `Element.listen`, dragging and `formData` don't work. A `TextField` reports only Enter, Escape, Tab, Backspace and the up and down arrows to `.keydown`; a `TextArea` reports every key. See [Mac Apps](/docs/vapor/concepts/mac-apps).
