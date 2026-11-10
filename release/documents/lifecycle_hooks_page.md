{#hooks-overview}

# Hooks

There are two variations of Hooks in Vapor, one is based on the router, and the other is based on the lifecycle of components or pages.

- Router Hooks

- Lifecycle Hooks

{#router-hooks}

## Router Hooks

Router Hooks are a powerful tool for handling complex route management. They work similarly to Layouts in Vapor.

Hooks allow you to create a hierarchy of routes that can be nested and called in a flexible way.
Each Hook is a function that receives a HookContext struct, which contains the current route path, and the URL's query parameters.
A hook registered for `/app` runs for `/app` and every path under it (`/app/about`).

```zig
const std = @import("std");
const Vapor = @import("vapor");

pub fn registerHooks() void {
    _ = Vapor.registerHook("/app", appHook, .before);
    _ = Vapor.registerHook("/app/about", aboutHookAfter, .after);
}

pub fn appHook(ctx: Vapor.lib.HookContext) void {
    std.log.info("App Hook called BEFORE page load ({s})", .{ctx.to_path});
}
pub fn aboutHookAfter(ctx: Vapor.lib.HookContext) void {
    std.log.info("App About Hook called AFTER the page, on route LEAVE ({s})", .{ctx.to_path});
}
```

The above will be called in the following order:

![Hooks](/assets/hooks.svg)

{#hook-context}

### HookContext

`HookContext` is a struct that contains the current route path, and the URL's query parameters.

```zig
pub const HookContext = struct {
    from_path: []const u8,
    to_path: []const u8,
    params: std.StringHashMap([]const u8),
    query: std.StringHashMap([]const u8),
};
```

`to_path` is `Vapor.currentPath()` when the hook runs; on an in-app navigation hooks run before the URL changes. `params` and `query` both hold the URL's query parameters, and `from_path` is empty for now. For dynamic route segments use `Vapor.routeParam` in the page.

Vapor uses a explicit functional approach, you can register a hook anywhere in your codebase, usually in `init()` after `Vapor.init`.

{#register-hook}

### registerHook([]const u8, HookFn, HookType)

`HookFn` is a function `fn (Vapor.lib.HookContext) void`, called with the context when the hook runs.
`HookType` is an enum type, that is used to determine when the hook should be called:

- `.before` runs before a page under the path renders, including on the first page load.
- `.after` runs when a link or `Vapor.navigate` leaves a page under the path.

`registerHook` returns the hook's id (`?usize`, `null` outside the browser).

{#lifecycle-hooks}

## Lifecycle Hooks

Lifecycle Hooks are a powerful tool for handling lifecycle components or pages. They work similarly to other frameworks, but are more flexible.

{#component-hooks}

### Component Hooks

- **mounted** (`.onMount`) runs once the component is on the page, after the entire DOM has been rendered.

- **updated** (`.onUpdate`) runs every time a render changes the component.

- **destroy** (`.onDestroy`) runs when the component is removed from the page.

Each builder method takes a callback and an arguments tuple, `.onMount(mount, .{})`.

```zig
fn mount() void {
    std.log.info("Mounted", .{});
}

fn destroy() void {
    std.log.info("Destroy", .{});
}

fn update() void {
    std.log.info("Updated", .{});
}

fn render() void {
    Row()
        .onMount(mount, .{})
        .onDestroy(destroy, .{})
        .onUpdate(update, .{})
        .children({
        // ...
    });
}
```

To hook a whole block rather than one element, wrap it in `Hooks`, which takes plain `fn () void` callbacks (`.created`, `.mounted`, `.updated`, `.destroy`; `created` fires with `mounted`, once the block is on the page):

```zig
fn render() void {
    Vapor.Hooks(.{ .mounted = mount, .destroy = destroy })({
        Text("Hooked").end();
    });
}
```

{#tree-hooks}

### Tree Hooks

- onLayout

- onCommit

{#onend}

### OnLayout

`Vapor.onLayout(callback, args)` calls `callback` with `args` once, after the current render has been applied to the page, when element sizes are known. This is useful for querying and performing computation after render.
It runs even when the render it waits for changes nothing (as when a chart measures the size it already had).

onLayout is useful in scenarios in which you want to inject components, or mutate the DOM after the initial tree has been rendered. As you may
have noticed, every documentation page, has a set of Numbered Boxes on the right side. These are injected after generating the initial content page.

After the initial render, we query all the Intersection components, by type, and then inject a Box component at the Heading positions, like so:

```zig
pub var boxes: []Box = undefined;
const Box = struct {
    id: []const u8,
    number: usize,
    bounds: Vapor.Bounds = .{},
    active: bool = false,
};

pub fn reinitBoxes() void {
    const ids = Vapor.queryComponentIds(.Intersection) catch return;
    var count: usize = 0;
    for (ids) |id| {
        if (std.mem.startsWith(u8, id, "Inte_")) continue;
        count += 1;
    }
    boxes = Vapor.arena(.view).alloc(Box, count) catch |err| {
        std.log.err("{any}", .{err});
        return;
    };
    var i: usize = 0;
    for (ids) |id| {
        if (std.mem.startsWith(u8, id, "Inte_")) continue;
        const bounds = Vapor.getComponentBounds(id) orelse continue;
        const box_id = Vapor.view.fmt("box-{d}", .{i});
        boxes[i] = .{ .id = box_id, .number = i, .bounds = bounds };
        i += 1;
    }
    if (ids.len == 0) {
        std.log.warn("No Sections", .{});
    }
}


fn goto(url: []const u8) void {
    Vapor.navigate(url);
    Vapor.onLayout(reinitBoxes, .{}); // This will triger at the end of the current cycle
}
```
{#oncommit}

### OnCommit

`Vapor.onCommit(callback)` takes a `fn () void` and calls it once the virtual tree has been built, before the DOM is updated. This is useful for querying and performing computation before final render.

This is useful for when we want to parse the virtual tree, and perform some action based on the state of the tree.

⚠️ Note: In the future, Vapor will use it's own layout system, and so offsets, positions and styles will be avaible before the DOM is rendered.

The commit callbacks will only be called once, per render cycle, this means you cannot recursivley call `onCommit` from within the callback.

```zig
const Vapor = @import("vapor");

fn mount() void {
    Vapor.onCommit(addTextComponent);
}

fn addTextComponent() void {
    Text("Hello World").font(24, 700, .red).end();
    Vapor.cycle();
}
```

There are 4 stages of Vapor's lifecycle.

- Idle

- Generating

- Commiting

- Applying

During the commiting stage, the onCommit callbacks will be called in the order they were registered.
