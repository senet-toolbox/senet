const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.resolveTargetQuery(.{ .cpu_arch = .wasm32, .os_tag = .wasi });
    const generate = b.option(bool, "generate", "Generate HTML") orelse false;
    const vapor_dep = b.dependency("vapor", .{ .target = target, .optimize = .small });
    const release_exe = b.addExecutable(.{
        .name = "vapor",
        .root_module = b.createModule(.{ .root_source_file = b.path("src/main.zig"), .target = target, .optimize = .small }),
    });
    const generator_exe = b.addExecutable(.{
        .name = "generator",
        .root_module = b.createModule(.{ .root_source_file = b.path("src/generator.zig"), .target = b.graph.host, .optimize = .debug }),
    });
//SAMPLE
}
