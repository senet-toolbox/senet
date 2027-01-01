{#responses}
# Responding

Send one response per request. These do everything: status, headers and body.

| Call | Sends |
|---|---|
| `ctx.JSON(T, value)` | JSON, with status 200 |
| `ctx.HTML(text)` | HTML, with status 200 |
| `ctx.STRING(text)` | Text, with status 200 |
| `ctx.SEND(status, content_type, body)` | Any status and type |
| `ctx.ERROR(status, body)` | An error, as HTML |
| `ctx.FILE(file)` | A file |
| `ctx.REDIRECT(url)` | A 302 to another page |
| `ctx.RAW(bytes)` | Exactly these bytes; you write the headers too |

{#json}
## JSON

```zig
const User = struct { id: u32, name: []const u8 };

fn user(ctx: *Context) !void {
    try ctx.JSON(User, .{ .id = 1, .name = "Ada" });
}

fn users(ctx: *Context) !void {
    try ctx.JSON([]const User, &.{
        .{ .id = 1, .name = "Ada" },
        .{ .id = 2, .name = "Alan" },
    });
}
```

JSON with another status: build the text, and use `SEND`.

```zig
const User = struct { id: u32, name: []const u8 };

fn created(ctx: *Context) !void {
    const user: User = .{ .id = 3, .name = "Grace" };
    const json = try std.json.Stringify.valueAlloc(ctx.requestAllocator(), user, .{});
    try ctx.SEND(201, "application/json", json);
}
```

{#errors}
## Errors

`ctx.ERROR` is for the answers you choose: a 404 for a user that does not exist, a 401 for a visitor who is not signed in. Return after it, so nothing else is sent:

```zig
fn account(ctx: *Context) !void {
    const id = ctx.param("id") orelse return ctx.ERROR(404, "No such account");
    try ctx.STRING(id.value);
}
```

If your function returns a Zig error, the visitor gets an empty 500, and the error is in the server's log. Nothing about it is sent.

Escape what a visitor wrote before you put it in `HTML` or `ERROR`: both are shown as HTML.

{#text}
## Text

After a request with a body, `STRING` answers with the *request's* content type: after a form, the answer says it is a form. Use `SEND(200, "text/plain", text)` where the type matters.

{#files}
## Files

```zig
fn report(ctx: *Context) !void {
    const io = ctx.client.?.io;
    const file = std.Io.Dir.cwd().openFile(io, "files/report.pdf", .{}) catch return ctx.ERROR(404, "");
    try ctx.FILE(file); // closes it too
}
```

The content type comes from the end of the *URL*, so give this route a path like `/report.pdf`. Without an ending it knows, it is HTML. For a whole folder there is [useStatic](/docs/reverb/concepts/routing).

{#cookies}
## Cookies

Set cookies before you send the response:

```zig
fn signIn(ctx: *Context) !void {
    try ctx.addCookie(.{
        .name = "session",
        .value = "a-long-random-value",
        .expires = 60 * 60 * 24 * 7, // seconds from now: a week
        .http_only = true, // JavaScript cannot read it
        .secure = true, // only over HTTPS
        .same_site = .lax,
    });
    try ctx.REDIRECT("/");
}

fn signOut(ctx: *Context) !void {
    try ctx.removeCookie("session");
    try ctx.REDIRECT("/");
}
```

Without `.expires`, the cookie is gone when the browser closes. For a session, always set `.http_only`, `.secure` and `.same_site`. The value must not have a `;` or a line break in it.

Only redirect to addresses you choose. A redirect to an address from the request can send your visitors anywhere.
