{#events-and-handlers}

# Events and Handlers

Events and Handlers in Vapor use a very similar approach to fetching.
We pass a callback and arguments, which is called when an event is triggered.

There are element event listeners and global event lisenters.

{#basic-event-listener}

### Basic event listener

Here is a basic example of an global event listener. Which listens for the `keydown` event, and then checks if the key pressed is `k` and the meta key is pressed.

```zig
const Vapor = @import("vapor");

fn onKeyPress(evt: *Vapor.Event) void {
    const key = evt.key();
    if (std.mem.eql(u8, key, "k") and evt.metaKey()) {
        evt.preventDefault();
        std.log.debug("Open dialog\n", .{});
    } else if (std.mem.eql(u8, key, "Escape")) {
        evt.preventDefault();
        std.log.debug("Close dialog\n", .{});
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
```

`addGlobalListener` returns the listener's id (`?u32`, `null` outside the browser); pass it to `removeGlobalListener` to detach it. `addGlobalListenerCtx(.keydown, cb, args)` passes `args` to the callback before the event.

{#binded-event-listener}

### Binded event listener

`Vapor.Element` (called `Binded` before vapor 3.0) is a struct that contains functions and fields of a native element, we can attach event listeners and mutate the underlying element.
We first create an element handle with `var el: Vapor.Element = .{};` (never `undefined`), bind it with `.ref(&el)`, and then attach a listener to it. By default, Vapor will auto attach ids to the binded element,
and update the values. For example, there is no need to do the typical `getText` and `setText` implementation.

```zig
const std = @import("std");
const Vapor = @import("vapor");
const TextField = Vapor.TextField;
const Text = Vapor.Text;

var binded_textfield: Vapor.Element = .{};
var text: []const u8 = "";
fn onWrite(evt: *Vapor.Event) void {
    const input_text = evt.text(); // this is from the event itself, only exsist within this function scope.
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
        .focus() // immediatley focuses the element
        .end();
    Text(text).end(); // text is updated automatically
}
```

{#element-listeners}

### Listeners outside rendering

Handlers attached on the builder (`.onEvent`, `.onChange`, ...) are part of the render: every render attaches them again, and after one runs Vapor rerenders the page.
`Element.listen` is for listeners that should not be tied to rendering, such as `scroll` or `pointermove` on one element. It stays across renders until you remove it or the element leaves the page, and its events do not rerender; call `Vapor.cycle()` from the handler when the page should change.
The element has to be on the page, so call `listen` from `onMount` or an event handler:

```zig
var panel: Vapor.Element = .{};
var scroll_listener: ?Vapor.Listener = null;

fn mounted() void {
    scroll_listener = panel.listen(.scroll, onScroll, .{});
}
// later: if (scroll_listener) |l| l.remove();
```

{#type-safety}

### Type safety

Since we are using Zig, Vapor checks events at compile time. The event is an enum (`.click`, `.keydown`, `.input`, ...), so a misspelled event name does not compile, and the handler is called with the arguments tuple you pass followed by the `*Vapor.Event`, so a handler whose signature does not match does not compile either.
`.onMount`, `.onUpdate` and `.onDestroy` refuse anything that is not a function, and `.onResize` requires a callback that takes a `Vapor.Kit.ResizeEntry`.

{#field-saftey}

### Field saftey

The values an event carries are read through methods on `*Vapor.Event`, each with a fixed return type: `key()` and `text()` return `[]const u8`, `metaKey()`, `shiftKey()`, `ctrlKey()` and `altKey()` return `bool`, `number()` returns `!i32` (`error.EmptyString` for an empty field), and `clientX()`, `clientY()`, `scrollTop()` return `f32`. Strings are valid for the current render; copy them with `Vapor.dupe` to keep them.
