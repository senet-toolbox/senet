const std = @import("std");
const reverb = @import("reverb");

const Config = struct {
    port: u16 = 8080,
    max: usize = 1024, // connections
    max_body_size: usize = 1024 * 1024,
};

fn ping(ctx: *reverb.Context) !void {
    try ctx.STRING("Hello World!");
}

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();

    var server: reverb.Server(Config) = undefined;
    try server.new(.{}, arena.allocator());
    defer server.deinit();

    try server.get("/", ping, &.{});

    try server.listen();
}
