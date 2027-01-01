{#testing}
# Testing

Test a real server with real requests. Port `0` takes any free port, so tests never get in each other's way:

```zig
const std = @import("std");
const reverb = @import("reverb");

const Config = struct {
    host: []const u8 = "127.0.0.1",
    port: u16 = 0,
    max: usize = 8,
    max_body_size: usize = 64 * 1024,
};
const Server = reverb.Server(Config);

fn ping(ctx: *reverb.Context) !void {
    try ctx.STRING("pong");
}

fn serve(server: *Server) void {
    server.listen() catch |err| std.debug.panic("server: {t}", .{err});
}

test "ping" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    var server: Server = undefined;
    try server.new(.{}, arena.allocator());
    defer server.deinit();
    try server.get("/ping", ping, &.{});

    try server.bindListener();
    const port = try server.boundPort();

    const thread = try std.Thread.spawn(.{}, serve, .{&server});
    defer {
        server.stop();
        thread.join();
    }

    var client: std.http.Client = .{ .allocator = std.testing.allocator, .io = std.testing.io };
    defer client.deinit();

    var url: [64]u8 = undefined;
    var answer: [64]u8 = undefined;
    var body: std.Io.Writer = .fixed(&answer);
    const result = try client.fetch(.{
        .location = .{ .url = try std.fmt.bufPrint(&url, "http://127.0.0.1:{d}/ping", .{port}) },
        .response_writer = &body,
    });

    try std.testing.expectEqual(.ok, result.status);
    try std.testing.expectEqualStrings("pong", body.buffered());
}
```

`bindListener` opens the port without serving yet. So `boundPort` is known, and a request that comes before `listen` runs just waits.

{#build-step}
## Running Them

%zig build test

A server from `metal reverb create` has this step, and a first test at the end of `src/main.zig`. Zig runs the tests in that file, and in files that it imports in a `test` block.

Without Metal, add this at the end of `build` in your `build.zig`:

```zig build in:reverb-build-step
const tests = b.addTest(.{ .root_module = exe.root_module });
const run_tests = b.addRunArtifact(tests);
b.step("test", "Run the tests").dependOn(&run_tests.step);
```
