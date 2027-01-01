{#quickstart}
# Quickstart

You need Zig 0.17 and [Metal](/docs/metal), on macOS or Linux.

{#new-project}
## 1. Create It

%metal reverb create my-server

%cd my-server

%metal reverb run

Metal builds the server, starts it, and starts it again after each change you save.

{#try-it}
## 2. Try It

In another terminal:

%curl http://localhost:8080/greet/Ada

It answers `Hello Ada!`.

{#first-server}
## 3. The Code

This is `src/main.zig`:

```zig
const std = @import("std");
const reverb = @import("reverb");
const Context = reverb.Context;

const Config = struct {
    /// Only this computer can connect. For everyone who can reach it, use
    /// "0.0.0.0"; behind a proxy on the same computer, keep this.
    host: []const u8 = "127.0.0.1",
    port: u16 = 8080,
    /// How many connections can be open at once.
    max: usize = 1024,
    max_body_size: usize = 1024 * 1024,
};
const Server = reverb.Server(Config);

fn addRoutes(server: *Server) !void {
    try server.get("/", hello, &.{});
    try server.get("/greet/:name", greet, &.{});
}

fn hello(ctx: *Context) !void {
    try ctx.STRING("Hello from Reverb!");
}

fn greet(ctx: *Context) !void {
    const name = ctx.param("name") orelse return ctx.ERROR(400, "Who?");
    const text = try std.fmt.allocPrint(ctx.requestAllocator(), "Hello {s}!", .{name.value});
    try ctx.STRING(text);
}

pub fn main(init: std.process.Init) !void {
    var config: Config = .{};
    // `metal reverb run -p 3000` and many hosts say the port like this.
    if (init.environ_map.get("PORT")) |port| config.port = try std.fmt.parseInt(u16, port, 10);

    var arena: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena.deinit();

    var server: Server = undefined;
    try server.new(config, arena.allocator());
    defer server.deinit();

    try addRoutes(&server);
    try server.installSignalHandlers();
    try server.listen();
}
```

`Config` has the server's [settings](/docs/reverb/concepts/configuration). `listen` runs until you stop the program with Ctrl-C.

Below it in the file is a test, which sends the server a real request:

%zig build test

{#add-routes}
## 4. Add Routes

Write a function and a line in `addRoutes`, or let Metal write a file to start from:

%metal reverb gen crud Todos

This makes `src/handlers/Todos.zig`: a list you can read, add to, change and delete from, at `/todos`. Its first lines say what to add to `addRoutes`. Other types are `handler`, `middleware` and `websocket`.

Next: [Routing](/docs/reverb/concepts/routing).
