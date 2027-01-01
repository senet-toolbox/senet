{#memory}
# Memory

Two places for memory, and one question: does it outlive the request?

{#request}
## For One Request

`ctx.requestAllocator()` is freed for you when the request is done. Use it for everything you build for an answer, and never free it:

```zig
fn hello(ctx: *Context) !void {
    const name = ctx.param("name") orelse return ctx.ERROR(400, "");
    const text = try std.fmt.allocPrint(ctx.requestAllocator(), "Hello {s}!", .{name.value});
    try ctx.STRING(text);
}
```

All you read from the context is also only there for this request: the body, parameters, cookies, and the strings in what `glue` and `bind` give you.

{#longer}
## For Longer

Copy what you keep with an allocator of your own, and free it when you replace it:

```zig
const gpa = std.heap.smp_allocator;
var last_message: []u8 = &.{};

fn save(ctx: *Context) !void {
    const copy = try gpa.dupe(u8, ctx.body());
    gpa.free(last_message);
    last_message = copy;
    try ctx.STRING("saved");
}
```

One thread runs all your functions, so a plain variable like this needs no lock. If [workers](/docs/reverb/concepts/replying-later) use it too, it does.

{#arena}
## Not for Requests

`ctx.arena` is the allocator you gave to `server.new`. It lives as long as the server, so what you take from it for a request is never given back, and your server grows until it is stopped.
