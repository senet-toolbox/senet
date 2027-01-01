{#routing}
# Routing

A route is a method, a path, a function, and a list of [middleware](/docs/reverb/concepts/middleware). Add your routes before `listen`.

```zig in:reverb-app
fn list(ctx: *Context) !void {
    try ctx.STRING("all users");
}

fn show(ctx: *Context) !void {
    const id = ctx.param("id") orelse return ctx.ERROR(400, "");
    try ctx.STRING(id.value);
}

fn create(ctx: *Context) !void {
    try ctx.SEND(201, "text/plain", "created");
}

fn addRoutes(server: *Server) !void {
    try server.get("/users", list, &.{});
    try server.get("/users/:id", show, &.{});
    try server.post("/users", create, &.{});
    try server.delete("/users/:id", show, &.{});
}
```

`Server` is `reverb.Server(Config)`, from the [Quickstart](/docs/reverb/concepts/quickstart). Call `addRoutes(&server)` after `server.new`.

{#parameters}
## Parameters in the Path

`:id` stands for one part of the path. `ctx.param("id")` gives it back, and its text is in `.value`. It is as the browser sent it, so a space is still `%20`; [Reading a Request](/docs/reverb/concepts/requests) shows how to decode it.

A path can have several: `/teams/:team/users/:user`. An exact path wins over a parameter: with `/users/new` and `/users/:id`, a request for `/users/new` gets the first.

{#groups}
## Groups

Routes that start with the same path can be added together:

```zig in:reverb-app
fn ping(ctx: *Context) !void {
    try ctx.STRING("pong");
}

fn addRoutes(server: *Server) !void {
    try server.groupRoutes("/api/v1", &.{
        .{ .path = "/ping", .method = .GET, .handler = ping, .middlewares = &.{} },
        .{ .path = "/ping", .method = .POST, .handler = ping, .middlewares = &.{} },
    });
}
```

These are `/api/v1/ping`, for GET and for POST.

{#methods}
## Methods

| Request | Goes to |
|---|---|
| GET | `server.get` |
| POST | `server.post` |
| PUT | `server.post` |
| PATCH | `server.post` |
| DELETE | `server.delete` |
| HEAD | `server.head` |
| OPTIONS | Reverb itself |

A `get` route does not answer HEAD. OPTIONS is what browsers ask for [CORS](/docs/reverb/concepts/cors).

There is no `put` or `patch`: both run the POST route of their path. Look at `ctx.method` to tell them apart:

```zig in:reverb-app
fn save(ctx: *Context) !void {
    if (std.mem.eql(u8, ctx.method, "PUT")) {
        return ctx.STRING("replaced");
    }
    try ctx.STRING("created");
}

fn addRoutes(server: *Server) !void {
    try server.post("/note", save, &.{});
}
```

{#static-files}
## A Folder of Files

```zig in:reverb-app
fn addRoutes(server: *Server) !void {
    try server.useStatic("assets");
}
```

Now `/assets/logo.svg` is the file `assets/logo.svg`, in the folder you start the server from. Folders inside it are not served; call `useStatic` for each one, as in `useStatic("assets/fonts")`. Everything in the folder is public.

{#not-found}
## When Nothing Fits

A path without a route gets an empty 404. `server.all(handler, &.{})` sends **every** GET request to one function, and your other GET routes are then not used.
