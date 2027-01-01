// The sample is an option of addMacApp's bundle.
const std = @import("std");

pub fn build(b: *std.Build) void {
    const server = b.addExecutable(.{
        .name = "my-server",
        .root_module = b.createModule(.{ .root_source_file = b.path("src/server.zig"), .target = b.graph.host, .optimize = .safe }),
    });
    _ = @import("vapor").addMacApp(b, .{
        .name = "my_app",
        .root_source_file = b.path("src/main.zig"),
        .config = b.path("src/config.zig"),
        .theme = b.path("src/Theme.zig"),
        .optimize = .safe,
        .bundle = .{
            .id = "com.example.my-app",
//SAMPLE
        },
    });
}
