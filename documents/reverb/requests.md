{#requests}
# Reading a Request

Everything about a request is in the `*Context` your function gets.

| What | How |
|---|---|
| The body | `ctx.body()` |
| JSON | `ctx.glue(T)` |
| A part of the path | `ctx.param("id")` |
| `?page=2` | `ctx.param("page")` |
| A form | `ctx.parseForm()` |
| A form with files | `ctx.parseMulti()` |
| A cookie | `ctx.getCookie("session")` |
| The method | `ctx.method` |
| The path, with the query | `ctx.route` |
| Headers | `ctx.http_header` |

`http_header` has a field for each header Reverb reads, such as `.authorization`, `.user_agent`, `.origin`, `.accept` and `.referer`.

All of it is gone when your function returns. Copy what you keep; see [Memory](/docs/reverb/concepts/memory).

{#json}
## JSON

```zig
const NewUser = struct {
    name: []const u8,
    age: u32 = 0,
};

fn create(ctx: *Context) !void {
    const user = ctx.glue(NewUser) catch return ctx.ERROR(400, "Send a name as JSON");
    try ctx.JSON(NewUser, user);
}
```

`ctx.bind(T, &value)` does the same with a variable you have. A field with a default may be missing. Fields your struct does not have are ignored.

Catch the error, as here. With `try`, a visitor who sends broken JSON gets a 500, which says that *your* server failed.

{#query}
## The Query String

```zig
fn search(ctx: *Context) !void {
    const q = ctx.param("q") orelse return ctx.ERROR(400, "Search for what?");

    // As sent: a space is %20 or +. Decode a copy.
    const text = try ctx.requestAllocator().dupe(u8, q.value);
    std.mem.replaceScalar(u8, text, '+', ' ');
    try ctx.STRING(std.Uri.percentDecodeInPlace(text));
}
```

- Every parameter needs a `=`. `/search?all` is a 404; write `/search?all=1`.
- **The query wins over the path.** With the route `/users/:id`, the request `/users/1?id=2` gives `"2"` for `ctx.param("id")`. So never check who may see `/users/1` by its path and then load the user that `ctx.param` names. Read the id once, and check that one.

{#forms}
## Forms

```zig
fn signUp(ctx: *Context) !void {
    ctx.parseForm() catch return ctx.ERROR(400, "Send a form");
    const email = ctx.form_params.get("email") orelse return ctx.ERROR(400, "Which email?");
    try ctx.STRING(email);
}
```

`parseForm` reads what a plain HTML form sends, and decodes the values.

{#files}
## Files

A form with `enctype="multipart/form-data"` can send files:

```zig
fn upload(ctx: *Context) !void {
    const form = ctx.parseMulti() catch return ctx.ERROR(400, "Send a form with a file");
    for (form.form_data.items) |part| {
        const filename = part.filename orelse continue; // not a file
        std.log.info("{s}: {s}, {d} bytes", .{ filename, part.content_type, part.content.len });
    }
    try ctx.STRING("ok");
}
```

Each part has `field_name`, `filename`, `content_type` and `content`. The name and the type are what the visitor says they are. Never use the name as a path on your disk.

{#cookies}
## Cookies

```zig
fn profile(ctx: *Context) !void {
    const session = ctx.getCookie("session") orelse return ctx.ERROR(401, "Sign in first");
    try ctx.STRING(session.value);
}
```

Setting one is in [Responding](/docs/reverb/concepts/responses).

{#limits}
## Limits

Reverb answers these itself, before your function runs:

| Answer | When |
|---|---|
| 400 | It is not HTTP |
| 411 | The body is sent in a way Reverb cannot read |
| 413 | The body is too large |
| 431 | The headers are too large |

Reverb reads 20 parameters and 20 cookies. With more parameters than that the answer is a 404, and more cookies are ignored.
