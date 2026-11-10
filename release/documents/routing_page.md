{#routing}

# Routing

Routing in vapor works off of the directory structure of your project using `@src()`, or hardcoded strings `/app/about`.
to use dynamic routes, you have to either set the directory to `:slug` or use a static string, like `/app/about/:slug`.

When using the `@src()` union tag, the `.zig` file must be located within `routes/` directory, for example `routes/app/about/page.zig`.

![diagram](/src/assets/routes.svg)

{#page-sample}

## Using Page()

Routes should be declared once, it is common convention to either put them in the `init()` function of main.zig, or in an `init()` function within the
`....zig` file, you are working on.
by using the `Page` function, you can easily define your routes.

```zig
// /main.zig
const std = @import("std");
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Text = Vapor.Text;

// Page initialization
pub fn init() void {
    Page(.{ .src = @src() }, render, deinit); // this will refer to "/" since we are in main.zig
    // or
    Page(.{ .route = "/app/about" }, render, deinit); // this will refer to "/app/about"
}

// page deinitialization
pub fn deinit() void {
    std.log.debug("I get called when you navigate away from this page", .{});
}

pub fn render() void {
    Text("I get rendered when you navigate to this page").end();
}
```

Or within the `.zig` file level _("/routes/app/about/page.zig")_

```zig
// /routes/app/about/page.zig
const std = @import("std");
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Text = Vapor.Text;

// page initialization
pub fn init() void {
    Page(.{ .src = @src() }, render, deinit); // this will refer to "/app/about" since we are in /routes/app/about/page.zig
}

// page deinitialization
pub fn deinit() void {
    std.log.debug("i get called when you navigate away from this page", .{});
}

pub fn render() void {
    Text("I get rendered when you navigate to this page").end();
}
```

`Page()` is the entry point for your routes render and deinit functions, these are called when you navigate to and from routes.
it takes 3 arguments,

- either `.{ .src = @src() }` or `.{ .route = "/..." }`

- `renderfn`

- `deinitfn`, or `null`. It runs when the app navigates away from the page, before that page's `.view` memory is freed.

`@src()` is a builtin function that returns the current source location.

Vapor takes a function approach, you need to call `Vapor.Page()` to declare your routes. or the corresponding functions within the `.zig` file.

With the above example, we call our `Page(...)` function, within the `init()` function of `main.zig`. like this:

#### routes/app/about/page.zig

```zig
// 📁 /routes/app/about/page.zig
const Vapor = @import("vapor");
const Page = Vapor.Page;

// page initialization
pub fn init() void {
    Page(.{ .src = @src() }, render, deinit); // this will refer to "/app/about" since we are in /routes/app/about/page.zig
}
```

#### main.zig

```zig
// /main.zig
const Vapor = @import("vapor");
const AboutPage = @import("routes/app/about/page.zig");

// page initialization
pub export fn init() void {
    Vapor.init(.{});
    AboutPage.init();
}
```

**Note:** Don't forget to mark functions as `pub` if you want to call them from other files.

{#dynamic-routes}

## Dynamic routes

A `:name` segment matches any value. Read it with `Vapor.routeParam("name")` while the page renders; it returns `?[]const u8`, valid for that render, so copy it with `Vapor.dupe` to keep it longer.
Static routes win over dynamic ones at the same position (`/users/new` before `/users/:id`), and routes can nest under a dynamic segment.

```zig
pub fn init() void {
    Vapor.Page(.{ .route = "/users/new" }, NewUserPage, null);
    Vapor.Page(.{ .route = "/users/:id" }, UserPage, null);
    Vapor.Page(.{ .route = "/users/:id/edit" }, EditUserPage, null);
}

fn UserPage() void {
    const id = Vapor.routeParam("id") orelse return; // "42" on /users/42
    Vapor.TextFmt("User {s}", .{id}).end();
}
```

{#navigation}

## Moving between pages

A `Link(.{ .url = "/docs", .aria_label = "Docs" })` moves to another page without a page load; external URLs and modified clicks (new tab) behave as normal links. From code, use the navigation functions at the root of `Vapor`:

| Function | Does |
| --- | --- |
| `navigate(path)` | goes to `path` within the app, without a page load |
| `back()` | goes back one entry in the browser history |
| `pushPath(path)` | adds `path` to the history without navigating |
| `redirect(url)` | leaves the app for `url`, with a full page load |
| `openTab(url)` | opens `url` in a new tab |
| `currentPath()` | the current path, e.g. `"/users/42"` |
| `queryString()` | the query string with its leading `?`, or `null` |
| `queryParams()` | the decoded query parameters (`?std.StringHashMap([]const u8)`, frame memory), or `null` |
| `origin()` | the page's origin, e.g. `"https://example.com"` |
| `scrollTo(x, y)` | scrolls the window to `x`, `y` pixels |

```zig
fn openUser(id: u32) void {
    Vapor.navigate(Vapor.fmtln("/users/{d}", .{id}));
}

fn NavItem(url: []const u8, label: []const u8) void {
    const active = std.mem.eql(u8, Vapor.currentPath(), url);
    Vapor.Link(.{ .url = url, .aria_label = label }).children({
        Vapor.Text(label).font(14, if (active) 700 else 400, null).end();
    });
}
```

`currentPath()` drops a trailing slash, so on a host that redirects `/docs/intro` to `/docs/intro/` it still compares equal to the route's path. `Vapor.lib.getWindowPath()` gives the URL's path as it is.

{#history-scrolling}

### History and scrolling

- A link or `navigate` to another page pushes one history entry and opens the page at the top, as a page load does. A `#hash` in the path still scrolls to the element with that id.
- The browser's back and forward buttons, and `Vapor.back()`, add no entry, so Forward keeps working, and vapor does not scroll to the top for them.
- `Vapor.onPopState(callback)` runs `callback` after the browser's back or forward button changes the page.

{#not-found}

## Not-found and /error

A path no page matches renders a built-in not-found page: "Page not found", the path, and Go back and Home buttons. It renders inside your layouts and takes their text colour, and its elements have ids for tests (`vapor-not-found`, `vapor-not-found-back`, `vapor-not-found-home`, ...). The console gets a warning, `No page matches ...`.

To replace it, register a page at `/error`. It renders for every unmatched path:

```zig
Vapor.Page(.{ .route = "/error" }, NotFoundPage, null);

fn NotFoundPage() void {
    Vapor.Center().size(.full).children({
        Vapor.TextFmt("Nothing at {s}", .{Vapor.currentPath()}).end();
    });
}
```

With `.src = @src()`, a file whose name starts with `Error` (`routes/ErrorPage.zig`) registers at `/error`.
