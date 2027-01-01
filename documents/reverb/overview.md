{#overview}
# Reverb

Reverb is an HTTP server library for Zig. You write functions that answer requests, give each one a path, and get a single program that runs on Linux and macOS.

```zig
const std = @import("std");
const reverb = @import("reverb");

const Config = struct {
    port: u16 = 8080,
    max: usize = 1024,
    max_body_size: usize = 1024 * 1024,
};

fn hello(ctx: *reverb.Context) !void {
    try ctx.STRING("Hello!");
}

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();

    var server: reverb.Server(Config) = undefined;
    try server.new(.{}, arena.allocator());
    defer server.deinit();

    try server.installSignalHandlers();
    try server.get("/", hello, &.{});
    try server.listen();
}
```

{#loom}
## Reverb and Loom

Reverb stands on [Loom](https://github.com/tether-labs/Loom), an event loop for TCP.

- **Loom** has the sockets: it accepts connections, reads and sends bytes, and closes connections that stall.
- **Reverb** has everything above that: it turns bytes into requests, finds the route, runs your function and writes the response.

You only talk to Reverb. What matters to you is this: **one thread serves every connection**. Your code never runs twice at the same time, so you need no locks. But while your function waits, everyone waits. [Replying Later](/docs/reverb/concepts/replying-later) is for slow work.

{#status}
## Status

Reverb is before 1.0, and its API can still change. The HTTP part has tests that run against a real server. Websockets have no tests yet.

It has no HTTPS. Put a proxy that does in front of it; see [Deploying](/docs/reverb/concepts/deploying).

Start with the [Quickstart](/docs/reverb/concepts/quickstart).
