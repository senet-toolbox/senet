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

`to_path` is `Vapor.currentPath()` when the hook runs; on an in-app navigation hooks run before the URL changes, so there it is the page that the user is leaving. `params` and `query` both hold the URL's query parameters, and `from_path` is empty for now. For dynamic route segments use `Vapor.routeParam` in the page.

Vapor uses a explicit functional approach, you can register a hook anywhere in your codebase, usually in `init()` after `Vapor.init`.

{#register-hook}

### registerHook([]const u8, HookFn, HookType)

`HookFn` is a function `fn (Vapor.lib.HookContext) void`, called with the context when the hook runs.
`HookType` is an enum type, that is used to determine when the hook should be called:

- `.before` runs before a page under the path renders, including on the first page load.
- `.after` runs when a link or `Vapor.navigate` leaves a page under the path.

`registerHook` returns the hook's id (`?usize`, `null` outside the browser).

⚠️ A hook whose path contains a `-`, like `/sign-in`, never runs for it. Use the page's own functions there: `.onMount` when it opens, and the third argument of `Page` when the user leaves.

⚠️ A hook on `/` runs for the page `/` only, not for every page.

⚠️ With the browser's back and forward buttons, `.after` hooks run for the page that is entered, not for the one that is left.

{#lifecycle-hooks}

## Lifecycle Hooks

Lifecycle Hooks run your code when an element appears on the page, changes, or leaves it. They work similarly to other frameworks.

⚠️ No lifecycle hook rerenders by itself. If a callback changes what the page shows, call `Vapor.cycle()` at the end of it. See [Reactivity](/docs/vapor/concepts/reactivity).

{#component-hooks}

### Component Hooks

- **mounted** (`.onMount`) runs once the component is on the page, after the entire DOM has been rendered.

- **updated** (`.onUpdate`) runs when the component is created, and every time a render changes that element itself. A change to one of its children does not count.

- **destroy** (`.onDestroy`) runs when the component is removed from the page. It also runs when the user leaves the page, but not for elements of a layout, and not when only a route parameter changes (`/users/1` to `/users/2`).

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
        Text("Hooked").end();
    });
}
```

To hook a whole block rather than one element, wrap it in `Hooks`, which takes plain `fn () void` callbacks (`.created`, `.mounted`, `.updated`, `.destroy`; `created` fires with `mounted`, once the block is on the page):

```zig
fn mount() void {
    std.log.info("Mounted", .{});
}

fn destroy() void {
    std.log.info("Destroy", .{});
}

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

After the initial render, we query all the Intersection components (`Section()`), by type, measure them, and then render a numbered box at each position, like so:

```zig
pub var boxes: []Box = &.{};
const Box = struct {
    id: []const u8,
    number: usize,
    bounds: Vapor.Bounds = .{},
    active: bool = false,
};

pub fn reinitBoxes() void {
    const ids = Vapor.queryComponentIds(.Intersection) catch return;
    defer Vapor.lib.allocator_global.free(ids); // The slice is yours to free

    var count: usize = 0;
    for (ids) |id| {
        if (std.mem.startsWith(u8, id, "Inte_")) continue;
        count += 1;
    }
    const measured = Vapor.arena(.view).alloc(Box, count) catch |err| {
        std.log.err("{any}", .{err});
        return;
    };
    var i: usize = 0;
    for (ids) |id| {
        if (std.mem.startsWith(u8, id, "Inte_")) continue;
        const bounds = Vapor.getComponentBounds(id) orelse continue;
        const box_id = Vapor.view.fmt("box-{d}", .{i});
        measured[i] = .{ .id = box_id, .number = i, .bounds = bounds };
        i += 1;
    }
    boxes = measured[0..i]; // Only the ones that have bounds
    Vapor.cycle(); // onLayout does not rerender by itself
}

fn goto(url: []const u8) void {
    Vapor.navigate(url);
    Vapor.onLayout(reinitBoxes, .{}); // This will trigger at the end of the current cycle
}
```

{#oncommit}

### OnCommit

`Vapor.onCommit(callback)` takes a `fn () void` and calls it once the virtual tree has been built, before the DOM is updated. This is useful for querying and performing computation before final render.

This is useful for when we want to parse the virtual tree, and perform some action based on the state of the tree.

⚠️ Note: Sizes and positions are not known yet. Use `onLayout` for those.

A callback is called once, for the render it was registered in. Register it in the page's render function to have it called on every render. Elements that the callback creates are added at the end of the page:

```zig
const Vapor = @import("vapor");
const Section = Vapor.Section;
const Text = Vapor.Text;
const TextFmt = Vapor.TextFmt;

fn render() void {
    Vapor.onCommit(addSummary);

    Section().id("intro").children({
        Text("Introduction").end();
    });
    Section().id("usage").children({
        Text("Usage").end();
    });
}

fn addSummary() void {
    const ids = Vapor.queryComponentIds(.Intersection) catch return;
    defer Vapor.lib.allocator_global.free(ids);
    TextFmt("{d} sections on this page", .{ids.len}).end();
}
```

{#render-order}

### The order of a render

1. The layouts and the page's render function run, and build the new tree.
2. The `onCommit` callbacks run, in the order they were registered.
3. Vapor compares the new tree with the old one.
4. Elements that are gone leave the page, and their `.onDestroy` callbacks run.
5. The rest of the DOM is updated.
6. The `.onMount` and `.onUpdate` callbacks run.
7. The `onLayout` callbacks run.
