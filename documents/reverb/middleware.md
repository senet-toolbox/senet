{#middleware}
# Middleware

Middleware runs before your function, for the routes you give it to. It returns the function that runs next: the one it was given, or another one instead.

```zig in:reverb-app
fn needsLogin(ctx: *Context) !void {
    try ctx.ERROR(401, "Sign in first");
}

fn auth(next: Server.Next, ctx: *Context) !Server.Next {
    if (ctx.getCookie("session") == null) return needsLogin;
    return next;
}

fn account(ctx: *Context) !void {
    try ctx.STRING("your account");
}

fn addRoutes(server: *Server) !void {
    try server.get("/account", account, &.{auth});
}
```

A visitor without the cookie gets the 401, and `account` does not run. Real middleware must look the session up too: anyone can send a cookie with that name.

{#order}
## Order

Middleware runs from left to right: `&.{ log, auth }` runs `log`, then `auth`, then the route's function.

The next middleware runs even after one has returned another function. It gets that function as `next`, so let it return `next`, and the answer stays the one that was chosen.

{#before-only}
## Only Before

Middleware returns before your function runs, so it cannot see the response or measure how long it took. Do not answer in it: return a function that does, as `needsLogin` does here. If you answer and return `next`, two responses are sent.

An error in middleware gives the visitor a 500.

{#shared}
## For Many Routes

There is no middleware for the whole server. Put the list in a constant:

```zig in:reverb-app
fn log(next: Server.Next, ctx: *Context) !Server.Next {
    std.log.info("{s} {s}", .{ ctx.method, ctx.route });
    return next;
}

fn page(ctx: *Context) !void {
    try ctx.STRING("hi");
}

const common = &.{log};

fn addRoutes(server: *Server) !void {
    try server.get("/a", page, common);
    try server.get("/b", page, common);
}
```
