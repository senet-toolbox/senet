# Kit

Vapor Kit is a utilities module: JSON, URLs, throttling, observers and websockets. HTTP requests live at the root as `Vapor.fetch` (types under `Vapor.Fetch`), and navigation as `Vapor.navigate` (see [Routing](/docs/vapor/concepts/routing)). This page describes fetching first, then the helpers in `Vapor.Kit`, and crash reports last.

{#fetch}

## Fetch

`Vapor.fetch` takes a URL and a `Fetch.Options`, dispatches the request, and returns a `*Fetch.Request` — a handle whose state and result the rest of your UI reads from. There's no separate "is it loading" boolean to keep in sync: the handle *is* the source of truth, and because a completed fetch is an [event into Vapor](/docs/vapor/concepts/reactivity), the UI reconciles on its own when the response lands.

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Fetch = Vapor.Fetch;

pub export fn init() void {
    Vapor.init(.{});

    Vapor.Page(.{ .route = "/" }, render, null);

    const f = Vapor.fetch("/documents/kit_page.md", .{ .method = .GET });
    f.handle(handleResponse, .{});
}

fn render() void {
    Vapor.Text("See the console").end();
}

fn handleResponse(result: Fetch.Result) void {
    switch (result) {
        .ok => |data| {
            std.log.info("Status: {d}", .{data.status});
            std.log.info("Body: {s}", .{data.body});
        },
        .err => |err| {
            std.log.err("{s}", .{err.message});
        },
    }
}
```

Two things to get right up front:

- **`fetch` returns a pointer, `*Fetch.Request`.** Store the pointer you get back; read `state()` and `response()` off it from render. How long that pointer stays valid depends on the request — see [Handle lifetime](#lifetime).
- **`handle` takes two arguments**: the callback and an args tuple. Pass `.{}` when the callback needs nothing extra; the tuple is how you hand it context without globals (see [Passing context](#passing-context)).

{#result}

### The Result

The callback receives a `Result`, a tagged union you must match on before touching any data. You can't reach the body without first acknowledging the error case — success and failure aren't representable at once.

```zig in:kit-types
pub const Result = union(enum) {
    ok: Response,
    err: ErrorResponse,
};
```

An answer with an error status, like 404 or 500, arrives as `.err` with the kind `.http`, and its `code` and `body` are filled in.

For the common cases there are helpers, so you don't always need a full `switch`:

```zig
fn handleResponse(result: Vapor.Fetch.Result) void {
    if (!result.isOk()) return; // bool

    // ?[]const u8, null on error
    if (result.body()) |body| std.log.info("{s}", .{body});

    // ?Response, null on error
    if (result.unwrap()) |response| std.log.info("{d}", .{response.status});
}
```

`Response` and `ErrorResponse` carry these fields:

| `Response` | Type | Notes |
|---|---|---|
| `status` | `u16` | HTTP status code |
| `body` | `[]const u8` | response body |
| `url` | `[]const u8` | final URL |
| `content_type` | `[]const u8` | |
| `content_length` | `usize` | |
| `elapsed_ms` | `u32` | round-trip time |
| `redirected` | `bool` | |
| `headers` | `?Headers` | **currently always `null`** — header parsing is not wired up yet |

| `ErrorResponse` | Type | Notes |
|---|---|---|
| `code` | `u16` | status code, where applicable |
| `message` | `[]const u8` | human-readable message |
| `body` | `[]const u8` | body, if any |
| `url` | `[]const u8` | |
| `elapsed_ms` | `u32` | |
| `kind` | `ErrorKind` | `.network`, `.timeout`, `.parse`, `.aborted`, `.http`, `.unknown` |

{#request-lifecycle}

### The request lifecycle

The callback model gives you a clean three-step flow. Because the `Fetch` handle is the single source of truth, the UI never tracks loading state separately — it reads `state()` and `response()` off the handle.

**1. Fire the request and keep the handle.**

```zig in:kit-handler
const Vapor = @import("vapor");
const Fetch = Vapor.Fetch;

var current_req: ?*Fetch.Request = null;

fn getTodo() void {
    const f = Vapor.fetch("https://some-api.com/todos/1", .{ .method = .GET });
    f.handle(handleResponse, .{});
    current_req = f;
}
```

**2. Handle the response.** You don't assign state or trigger a re-render here — when this callback returns, Vapor reconciles for you (a completed `fetch` is an event in, same [events-in, UI-out rule](/docs/vapor/concepts/reactivity) as a click). The handle already holds the last result; do whatever extra work you need.

```zig
fn handleResponse(result: Fetch.Result) void {
    switch (result) {
        .ok => |data| std.log.info("Took {d} ms", .{data.elapsed_ms}),
        .err => |err| std.log.err("{s}", .{err.message}),
    }
}
```

**3. Render from the handle.** Branch on `state()`, and read the actual fetched data back with `response()`. This is the half the loop depends on — `response()` returns the last `Result`, so you render what you fetched rather than a placeholder.

```zig in:kit-request
fn render() void {
    if (current_req) |f| {
        switch (f.state()) {
            .idle, .loading => {
                Text("Loading").end();
            },
            .ok => {
                if (f.response()) |result| {
                    if (result.body()) |b| {
                        Text(b).font(16, 400, .palette(.text)).end();
                    }
                }
            },
            .err => {
                if (f.response()) |result| switch (result) {
                    .err => |e| {
                        Text(e.message).font(14, 300, .palette(.text)).end();
                    },
                    else => {},
                };
            },
        }
    }
}
```

`state()` returns a `Fetch.State` (`.idle`, `.loading`, `.ok`, `.err`); `response()` returns `?Result` (the last result, or `null` before one arrives).

{#lifetime}

### Handle lifetime

How long a `*Fetch.Request` stays valid depends on how the request is keyed. This is the one thing about fetch that isn't "just a pointer," so it's worth understanding.

- **GET / OPTIONS, or any method given an explicit `key`** are *registered*. They live in a persistent registry and are never recycled, so the pointer is valid for the life of the app. Stash it in a store, read it from render forever — it stays correct. This is the common case, and it's why the lifecycle example above can hold `current_req` indefinitely.

- **Keyless mutations** (`POST`/`PUT`/`PATCH`/`DELETE`) are *pooled*. They're meant to be read soon after firing — spinner, then result, then done. The pointer stays valid until its pool slot is recycled, which only happens once many other mutations have been fired. A stale read isn't a crash; it would just surface a different request's state.

**The rule:** if you need to hold a request long-term and read it from render across many events, give it a `key`. A keyed request is registered, so its pointer is as stable as a GET. Keyless mutations are transient by design — fire, read, move on.

{#dedup}

### Deduplication and keys

A request is identified by `(url, method)`, plus an optional `key`. Calling `fetch` again with the same identity returns the **same** `*Fetch.Request` and shares its state and last result — you don't get a second independent request.

The default behavior is chosen per method, because the cost of getting it wrong is asymmetric — a redundant read is cheap, but a silently-dropped write is a real bug:

- **GET / OPTIONS** coalesce by `(url, method)`. Firing the same GET from two places shares one handle and one state — that's the point.
- **Mutations** (`POST`/`PUT`/`PATCH`/`DELETE`) are **independent per call** by default. A write is a discrete action, not shared state, so two rapid creates don't collide and clobber each other.

The `key` overrides both. It *is* the request's identity: give two calls the same key and they coalesce; give a read a unique key and it becomes distinct.

```zig in:kit-request-body
// Double-submit protection: repeated taps coalesce onto one in-flight request.
const f = Vapor.fetch("/todos", .{
    .method = .POST,
    .body = "{\"title\":\"Walk the dog\"}",
    .body_type = .json,
    .headers = .{ .content_type = "application/json" },
    .key = "create-todo",
});
f.handle(handleResponse, .{});
```

For the common double-click case you often don't even need a key: `handle()` sets `.loading` synchronously, so a button that disables on `.loading` closes the window before a second request can fire. Reach for `key` when you want request-level coalescing (programmatic retries, multiple components triggering the same save) or a stable long-lived handle.

{#passing-context}

### Passing context to the callback

The framework prepends the `Result` onto your args tuple: whatever you pass after the callback arrives *after* the result. So `handle(myFn, .{ &state, "extra" })` calls `myFn(result, &state, "extra")`. This lets a callback act on specific state without a global.

```zig
const Item = struct { id: u32, loaded: bool = false };
var item = Item{ .id = 1 };

fn getItem() void {
    const f = Vapor.fetch("https://some-api.com/items/1", .{ .method = .GET });
    f.handle(onItem, .{ &item }); // onItem receives (result, &item)
}

fn onItem(result: Fetch.Result, target: *Item) void {
    if (result.isOk()) target.loaded = true;
}
```

{#cancel-release}

### Canceling and releasing

`cancel()` drops the in-flight request and returns the handle to `.idle`; any pending callback is discarded rather than fired.

```zig in:kit-request-body
if (current_req) |f| f.cancel();
```

`release()` is an optional eager reclaim for a *pooled* mutation handle, for when you know the UI is done with the result. It's a no-op for registered (GET/keyed) requests, and never required — pooled slots are also reclaimed automatically when the pool is under pressure. Use it only as an optimization.

{#post}

### POST and other methods, with a body

`Fetch.Options` covers all standard methods and request options. For a body, set `body`, the matching `body_type`, and the content type:

```zig in:kit-request
fn createTodo() void {
    const f = Vapor.fetch("https://some-api.com/todos", .{
        .method = .POST,
        .body = "{\"title\":\"Walk the dog\",\"done\":false}",
        .body_type = .json,
        .headers = .{ .content_type = "application/json" },
    });
    f.handle(handleResponse, .{});
    current_req = f;
}
```

⚠️ `.body_type = .json` does not set the content type. If you set `.headers` without `.content_type`, it is `text/html`, so many servers refuse the request.

In an app's own Mac window, a URL like `/todos` needs to know the server: set `.base_url` in the app's window options. See [Mac Apps](/docs/vapor/concepts/mac-apps).

The full `Fetch.Options` shape:

| Field | Type | Default | |
|---|---|---|---|
| `method` | `Method` | `.GET` | `GET`, `POST`, `PATCH`, `DELETE`, `PUT`, `OPTIONS` |
| `body` | `?[]const u8` | `null` | |
| `body_type` | `BodyType` | `.string` | `.string` or `.json` |
| `key` | `?[]const u8` | `null` | dedup identity / stable-handle opt-in (see above) |
| `headers` | `?Headers` | `null` | |
| `extra_headers` | `[]const Header` | `&.{}` | |
| `mode` | `?[]const u8` | `null` | passthrough to the underlying fetch |
| `redirect` | `?[]const u8` | `null` | passthrough |
| `referrer_policy` | `?[]const u8` | `null` | passthrough |
| `integrity` | `?[]const u8` | `null` | passthrough |
| `use_credentials` | `bool` | `false` | |
| `credentials` | `?[]const u8` | `null` | |

{#debugging}

### Debugging and mocking

Two fields on the handle control debugging: `debug` for logging, and `mock` for simulating conditions. **Set both before calling `handle()`** — `handle` reads them when it dispatches, so setting them afterward has no effect.

`mock` is a single tagged union, so you can't combine contradictory states:

```zig in:kit-types
pub const Mock = union(enum) {
    none,                          // default — real request
    infinite_loading,              // stays in .loading forever
    error_response: ErrorResponse, // force an error
    ok_response: Response,         // force a success
    delay: Delay,                  // real request, sent after .{ .ms = n } or .{ .secs = n }
};
```

**Force an error.** Note `debug` and `mock` are set *before* `handle`:

```zig in:kit-handler
var current_fetch: ?*Fetch.Request = null;

fn getTodo() void {
    const f = Vapor.fetch("https://some-api.com/todos/1", .{ .method = .GET });
    f.debug = true;
    f.mock = .{ .error_response = .{
        .code = 404,
        .message = "Error Not Found",
        .body = "",
        .url = "https://some-api.com/todos/1",
        .elapsed_ms = 1000,
        .kind = .network,
    } };
    f.handle(handleResponse, .{});
    current_fetch = f;
}
```

With this set, `state()` is `.err` and the `.err` branch always renders.

**Force an infinite loading state**, useful for checking spinners:

```zig in:kit-fetch-mock
fn getTodo() void {
    const f = Vapor.fetch("https://some-api.com/todos/1", .{ .method = .GET });
    f.mock = .infinite_loading;
    f.handle(handleResponse, .{});
    current_fetch = f;
}
```

The handle stays in `.loading`, so the `.loading` branch always renders.

**Force a successful response**, to build UI before the endpoint exists:

```zig in:kit-fetch-mock
fn getTodo() void {
    const f = Vapor.fetch("https://some-api.com/todos/1", .{ .method = .GET });
    f.mock = .{ .ok_response = .{
        .status = 200,
        .body = "{\"id\":1,\"title\":\"Mocked todo\"}",
        .headers = null,
        .url = "https://some-api.com/todos/1",
        .content_type = "application/json",
        .content_length = 0,
        .elapsed_ms = 50,
        .redirected = false,
    } };
    f.handle(handleResponse, .{});
    current_fetch = f;
}
```

Mocked responses are delivered synchronously: the callback fires immediately during `handle`, and `state()` / `response()` reflect the mock right away.

**Delay a real request**, to see a slow network: `f.mock = .{ .delay = .{ .ms = 2000 } };` sends the request two seconds after `handle`.

{#json}

## JSON

`Kit.Json.parse(T, text, arena)` turns JSON into a struct. Fields that the struct doesn't have are ignored. Everything, strings too, is copied into the [arena](/docs/vapor/concepts/memory) you name, so the result stays valid as long as that arena does.

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Fetch = Vapor.Fetch;
const Kit = Vapor.Kit;
const Text = Vapor.Text;

const Todo = struct {
    id: u32,
    title: []const u8,
    done: bool = false,
};

var todo: ?Todo = null;

pub fn init() void {
    Vapor.Page(.{ .route = "/todo" }, render, forget);
}

fn load() void {
    Vapor.fetch("https://some-api.com/todos/1", .{}).handle(onTodo, .{});
}

fn onTodo(result: Fetch.Result) void {
    const body = result.body() orelse return;
    todo = Kit.Json.parse(Todo, body, .view) catch |err| {
        std.log.err("not a todo: {any}", .{err});
        return;
    };
}

// View memory is gone once the user leaves the page
fn forget() void {
    todo = null;
}

fn render() void {
    Vapor.Button(load, .{}).children({
        Text("Load").end();
    });
    if (todo) |t| Text(t.title).end();
}
```

{#throttle}

## Throttling

`Kit.throttle(ms)` returns `true` if less than `ms` milliseconds passed since it last returned `false`. Use it to skip work in handlers that run many times a second:

```zig
var x: f32 = 0;

fn onMove(evt: *Vapor.Event) void {
    if (Vapor.Kit.throttle(50)) return; // at most 20 times a second
    x = evt.clientX();
    Vapor.cycle(); // .pointermove does not rerender by itself
}

fn render() void {
    Box().size(.full).onEvent(.pointermove, onMove, .{}).children({
        Text(x).end();
    });
}
```

⚠️ There is one clock for the whole app. If two handlers use `throttle`, one can make the other skip.

{#urls}

## URLs

`Vapor.queryParams()` has the query parameters of the current page. For any other URL there is `Kit.parseParams(url, allocator)`, which decodes the names and values. It returns `null` for a URL without a `?`.

```zig
fn readPage(url: []const u8) void {
    const params = Vapor.Kit.parseParams(url, Vapor.arena(.frame)) catch |err| {
        std.log.err("bad query: {any}", .{err});
        return;
    };
    if (params) |map| {
        const page = map.get("page") orelse "1";
        std.log.info("page {s}", .{page});
    }
}
```

`Kit.QueryBuilder` goes the other way, and encodes what needs it:

```zig
fn searchUrl(words: []const u8) ![]const u8 {
    var query: Vapor.Kit.QueryBuilder = undefined;
    try query.init(Vapor.arena(.frame));

    try query.add("q", words);
    try query.add("sort", "new");
    try query.queryStrEncode(); // fills in query.str

    // searchUrl("zig & wasm") is "/search?q=zig%20%26%20wasm&sort=new"
    return query.generateUrl("/search", query.str);
}
```

`query.remove("sort")` takes a parameter out again. With frame memory there is nothing to free. With another allocator, call `query.deinit()`, and free the URL yourself.

{#observers}

## Observers

`Kit.Observer` tells you when an element scrolls into or out of view. Give it a name, a callback, and options, and then the ids of the elements to watch. The elements have to be on the page, so do it in `onMount`:

```zig
const Vapor = @import("vapor");
const Kit = Vapor.Kit;
const Section = Vapor.Section;
const Stack = Vapor.Stack;
const Text = Vapor.Text;

var observer: ?Kit.Observer = null;
var usage_in_view: bool = false;

fn onSight(target: Kit.Observer.Target) void {
    // target.url is the element's id, target.index the number given to observe
    if (target.index == 1) usage_in_view = target.is_in_view;
}

fn mount() void {
    observer = Kit.Observer.new("sections", onSight, .{ .rootMargin_top = -80 });
    if (observer) |*o| {
        o.observe(.{ .uuid = "intro" }, 0);
        o.observe(.{ .uuid = "usage" }, 1);
    }
}

fn destroy() void {
    if (observer) |*o| o.disconnect();
    observer = null;
}

pub fn render() void {
    Text(if (usage_in_view) "Reading: Usage" else "Reading: Introduction").end();
    Stack().onMount(mount, .{}).onDestroy(destroy, .{}).children({
        Section().id("intro").height(.px(900)).children({
            Text("Introduction").end();
        });
        Section().id("usage").height(.px(900)).children({
            Text("Usage").end();
        });
    });
}
```

The page rerenders after the callback. The `rootMargin_` options are in pixels and move the edges of the visible area; the one above starts 80px below the top.

⚠️ The option `.threshold` has no effect yet: the callback runs as soon as one pixel is visible.

To follow the size of an element, use `.onResize`. See [Events](/docs/vapor/concepts/events).

{#websockets}

## Websockets

`Kit.useWss` opens a websocket and calls you when it opens, when a message arrives, and when it closes. The page rerenders after each.

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Kit = Vapor.Kit;
const Text = Vapor.Text;

var socket: ?Kit.Wss = null;
var last_message: []const u8 = "";

fn connect() void {
    socket = Kit.useWss(.{
        .key = "chat",
        .query = "/chat?room=1", // the path and the query
        .port = 8080,
        .on_connection = onOpen,
        .on_message = onMessage,
        .on_close = onClose,
    }) catch |err| {
        std.log.err("no websocket: {any}", .{err});
        return;
    };
}

fn onOpen() void {
    if (socket) |*s| s.send("hello");
}

fn onMessage(message: []const u8) void {
    // The message is only valid for now, so copy it
    if (last_message.len > 0) Vapor.persist.free(last_message);
    last_message = Vapor.persist.dupe(message);
}

fn onClose() void {
    socket = null;
}

pub fn render() void {
    Vapor.Button(connect, .{}).children({
        Text("Connect").end();
    });
    Text(last_message).end();
}
```

⚠️ `useWss` always connects to `ws://localhost`, so for now it is for development only.

⚠️ Set all three callbacks, or set the ones you don't need to `null`. They have no safe default.

{#time}

## Time

`Kit.timestamp()` is the current time in seconds since 1970. `Kit.milliTimestamp()` counts milliseconds, to measure how long something takes.

```zig
fn secondsSince(then: i64) i64 {
    return Vapor.Kit.timestamp() - then;
}
```

{#crash-reports}

## Crash reports

`Vapor.reportErrors` has the runtime post a report when the app panics or traps. It is off until called; call it in `init`, after `Vapor.init`:

```zig
pub export fn init() void {
    Vapor.init(.{});
    Vapor.reportErrors(.{
        .url = "/errors/report",     // your backend's route, or a full URL
        .release = "3f2a1c9",        // a version or commit, kept with each report
        .environment = "production",
    });
    // Register the pages here.
}
```

The report is JSON in the shape [reverb-errors](https://github.com/senet-toolbox/reverb-errors) records: the error and its stack, a panic's message, the element whose callback crashed, the route and URL, the last 20 clicks, inputs and key presses (types and element ids only), and a session id per page load. The JS runtime builds and sends it, never the wasm that crashed. Each crash is sent once, and a page sends at most 10. The body is sent as `text/plain`, so a backend on another origin needs no CORS preflight.
