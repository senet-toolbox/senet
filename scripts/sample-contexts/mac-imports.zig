// The sample is some of the options of addMacApp.
const std = @import("std");

pub fn build(b: *std.Build) void {
    const build_options = b.addOptions();
    _ = @import("vapor").addMacApp(b, .{
        .name = "my_app",
        .root_source_file = b.path("src/main.zig"),
        .config = b.path("src/config.zig"),
        .theme = b.path("src/Theme.zig"),
        .optimize = .debug,
//SAMPLE
    });
}
