const std = @import("std");
const reverb = @import("reverb");
const Context = reverb.Context;

const Config = struct {
    port: u16 = 8080,
    max: usize = 1024,
    max_body_size: usize = 1024 * 1024,
};
const Server = reverb.Server(Config);

const User = struct {
    id: []const u8 = "",
    name: []const u8,
};

// Get a user by ID
fn getUser(ctx: *Context) !void {
    const id = ctx.param("id") orelse return ctx.ERROR(400, "No id");
    try ctx.JSON(User, .{ .id = id.value, .name = "Ziggy" });
}

// Create a new user, from the JSON in the body
fn createUser(ctx: *Context) !void {
    var user: User = undefined;
    try ctx.bind(User, &user);
    try ctx.STRING("User created!");
}

// Middleware: returns what runs next
fn logger(next: Server.Next, ctx: *Context) !Server.Next {
    std.log.info("{s}", .{ctx.route});
    return next;
}

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();

    var server: Server = undefined;
    try server.new(.{}, arena.allocator());
    defer server.deinit();

    try server.get("/users/:id", getUser, &.{logger});
    try server.post("/users", createUser, &.{logger});

    try server.listen();
}
