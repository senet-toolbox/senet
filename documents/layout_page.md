{#layouts}

# Layouts

Layouts are a powerful tool for building complex UIs.
They allow you to create a hierarchy of components that can be nested and positioned in a flexible way.
Components rendered within a layout, will render in every sub path of the origin route.

origin route: `/app`, then the navbar will render in `/app/about` and `/app/contact`.

```zig
fn registerLayouts() !void {
    try Vapor.registerLayout("/app", layout, .{});
    try Vapor.registerLayout("/docs", layoutDocs, .{ .reset = true });
}

pub fn layout(page: Vapor.PageFn) void {
    Text("Navbar").end();
    page();
}

pub fn layoutDocs(page: Vapor.PageFn) void {
    Text("Docs navbar").end();
    page();
    Text("Footer").end();
}
```

Every framework has its own way of defining layouts. Vapor uses an explicit functional approach, you can register a layout
anywhere in your codebase. Call your `registerLayouts` in `init`, after `Vapor.init`.

{#register-layout}

### registerLayout(string, LayoutFn, LayoutOptions)

`LayoutFn` is a function that takes a `page: PageFn` function as an argument, and renders the page within the layout.
`PageFn` is the same function that we use in `Page()` functions, it is nothing more than an alias for `*const fn () void`.

`.reset` is a field that is used to reset the layout hierarchy, this is useful for when you want to use a different layout in the same route path.

```zig
fn registerLayouts() !void {
    try Vapor.registerLayout("/app", layout, .{});
    try Vapor.registerLayout("/app/about", layoutAbout, .{ .reset = true });
}

pub fn layout(page: Vapor.PageFn) void {
    Text("Navbar").end();
    page();
}

pub fn layoutAbout(page: Vapor.PageFn) void {
    Text("About").end();
    page();
}
```

Now when we navigate to `/app/about`, the layout will be reset: "About" will render, and the navbar will not.
If we were to remove the `.reset` field, then "About" would render within the navbar layout.

A path no page matches still renders inside the layouts registered along it, around Vapor's built-in not-found page
(or your own `/error` page), so `/app/missing` keeps the navbar.

A layout on `/` wraps every page. A layout cannot be on a path with a parameter: one on `/users/:id` is never used. Put it on `/users` instead.

Going from one page to another inside a layout runs the page's destroy hooks, not the layout's.
