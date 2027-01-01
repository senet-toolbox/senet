const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.resolveTargetQuery(.{ .cpu_arch = .wasm32, .os_tag = .wasi });
    const optimize = b.standardOptimizeOption(.{});
    const vapor_module = b.dependency("vapor", .{ .target = target, .optimize = optimize }).module("vapor");
    const config_module = b.createModule(.{ .root_source_file = b.path("src/config.zig") });
    const theme_module = b.createModule(.{ .root_source_file = b.path("src/Theme.zig") });
    const exe = b.addExecutable(.{
        .name = "vapor",
        .root_module = b.createModule(.{ .root_source_file = b.path("src/main.zig"), .target = target, .optimize = optimize }),
    });
//SAMPLE
}
