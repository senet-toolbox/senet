const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const generate = b.option(bool, "generate", "") orelse false;
    const vapor_dep = b.dependency("vapor", .{ .target = target, .optimize = optimize });
    const vapor_module = vapor_dep.module("vapor");
    const exe = b.addExecutable(.{ .name = "vapor", .root_module = vapor_module });
    const release_exe = exe;
    const generator_exe = exe;
    _ = .{ generate, release_exe, generator_exe };
//SAMPLE
}
