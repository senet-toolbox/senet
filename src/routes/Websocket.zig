const std = @import("std");
const reverb = @import("reverb");
const Context = reverb.Context;
const WebSocket = reverb.WebSocket;

const Config = struct {
    port: u16 = 8080,
    max: usize = 1024,
    max_body_size: usize = 1024 * 1024,
};

fn onConnection(ws: *WebSocket, _: *Context) !void {
    try ws.sendText("Hello from Reverb!");
}

fn onMessage(ws: *WebSocket, message: WebSocket.Message, _: *Context) !void {
    switch (message) {
        .Text => |text| {
            std.log.info("Text: {s}", .{text});
            try ws.sendText("Got it");
        },
        .Binary => |binary| {
            std.log.info("{d} bytes", .{binary.len});
        },
        .Close => std.log.info("Closed", .{}),
        else => {},
    }
}

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();

    var server: reverb.Server(Config) = undefined;
    try server.new(.{}, arena.allocator());
    defer server.deinit();

    try server.useWss(.{
        .onConnection = onConnection,
        .onMessage = onMessage,
        .max_body_size = 1024,
    });

    try server.listen();
}
