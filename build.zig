const std = @import("std");
const vapor_build = @import("vapor");

fn generateHtml(b: *std.Build, static: bool, atomic: bool) *std.Build.Step {
    const target = b.graph.host;

    const optimize = std.lang.Optimize.debug;

    // ---------------------
    //  Local modules
    // ---------------------
    const config_module = b.createModule(.{
        .root_source_file = b.path("src/config.zig"),
        .optimize = optimize,
    });

    // ---------------------
    //  Dependencies
    // ---------------------

    // Vapor — core framework
    const vapor_dep = b.dependency("vapor", .{
        .target = target,
        .optimize = optimize,
        .static = static,
        .atomic = atomic,
    });
    const vapor_module = vapor_dep.module("vapor");
    vapor_module.addImport("config", config_module);

    // Theme — styling layer (depends on vapor)
    const theme_module = b.createModule(.{
        .root_source_file = b.path("src/Theme.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "vapor", .module = vapor_module },
        },
    });
    vapor_module.addImport("theme", theme_module);

    // Vaporize — utility layer (depends on vapor)
    const vaporize_dep = b.dependency("vaporize", .{
        .target = target,
        .optimize = optimize,
    });
    const vaporize_module = vaporize_dep.module("vaporize");
    vaporize_module.addImport("vapor", vapor_module);

    // Opaque UI — component library (depends on vapor, theme, config)
    const opaque_ui_dep = b.dependency("opaque_ui", .{
        .target = target,
        .optimize = optimize,
    });
    const opaque_ui_module = opaque_ui_dep.module("opaque_ui");
    opaque_ui_module.addImport("vapor", vapor_module);
    opaque_ui_module.addImport("theme", theme_module);
    opaque_ui_module.addImport("config", config_module);

    const components_module = b.createModule(.{
        .root_source_file = b.path("src/components/root.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "vapor", .module = vapor_module },
        },
    });

    const generator_mod = b.createModule(.{
        .root_source_file = b.path("src/generator.zig"),
        .target = target,
        .optimize = .debug,
        .imports = &.{
            .{ .name = "vapor", .module = vapor_module },
            .{ .name = "theme", .module = theme_module }, // ADD THIS
            .{ .name = "config", .module = config_module },
            .{ .name = "vaporize", .module = vaporize_module },
            .{ .name = "opaque-ui", .module = opaque_ui_module },
            .{ .name = "components", .module = components_module },
        },
    });

    const generator_exe = b.addExecutable(.{
        .name = "generator",
        .root_module = generator_mod,
    });

    const run = b.addRunArtifact(generator_exe);
    return &run.step;
}

pub fn build(b: *std.Build) void {
    // ---------------------
    //  Build options
    // ---------------------
    const generate = b.option(bool, "generate", "Generate HTML") orelse false;
    const static = b.option(bool, "static", "Statically link the wasm module") orelse false;
    const atomic = b.option(bool, "atomic", "Atomically link the wasm module") orelse false;
    const optimize = b.standardOptimizeOption(.{});

    const wasm_target = b.standardTargetOptions(.{
        .default_target = .{ .cpu_arch = .wasm32, .os_tag = .wasi },
        // .default_target = .{ .cpu_arch = .x86, .os_tag = .macos },
    });

    // ---------------------
    //  Local modules
    // ---------------------
    const config_module = b.addModule("config", .{
        .root_source_file = b.path("src/config.zig"),
        .target = wasm_target,
        .optimize = optimize,
    });

    // ---------------------
    //  Dependencies
    // ---------------------

    // Vapor — core framework
    const vapor_dep = b.dependency("vapor", .{
        .target = wasm_target,
        .optimize = optimize,
        .static = static,
        .atomic = atomic,
    });
    const vapor_module = vapor_dep.module("vapor");
    vapor_module.addImport("config", config_module);

    // Theme — styling layer (depends on vapor)
    const theme_module = b.addModule("theme", .{
        .root_source_file = b.path("src/Theme.zig"),
        .target = wasm_target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "vapor", .module = vapor_module },
        },
    });
    vapor_module.addImport("theme", theme_module);

    // Vaporize — utility layer (depends on vapor)
    const vaporize_dep = b.dependency("vaporize", .{
        .target = wasm_target,
        .optimize = optimize,
    });
    const vaporize_module = vaporize_dep.module("vaporize");
    vaporize_module.addImport("vapor", vapor_module);

    // Opaque UI — component library (depends on vapor, theme, config)
    const opaque_ui_dep = b.dependency("opaque_ui", .{
        .target = wasm_target,
        .optimize = optimize,
    });
    const opaque_ui_module = opaque_ui_dep.module("opaque_ui");
    opaque_ui_module.addImport("vapor", vapor_module);
    opaque_ui_module.addImport("theme", theme_module);
    opaque_ui_module.addImport("config", config_module);

    const components_module = b.addModule("components", .{
        .root_source_file = b.path("src/components/root.zig"),
        .target = wasm_target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "vapor", .module = vapor_module },
        },
    });

    // ---------------------
    //  Executable
    // ---------------------
    const exe_mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = wasm_target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "vapor", .module = vapor_module },
            .{ .name = "theme", .module = theme_module },
            .{ .name = "config", .module = config_module },
            .{ .name = "vaporize", .module = vaporize_module },
            .{ .name = "opaque-ui", .module = opaque_ui_module },
            .{ .name = "components", .module = components_module },
        },
    });

    const exe = b.addExecutable(.{
        .name = "vapor",
        .root_module = exe_mod,
    });

    // ---------------------
    //  Memory stack size
    // ---------------------
    // exe.stack_size = 4 * 1024 * 1024;

    // ---------------------
    //  Disabling main entry point
    // ---------------------
    exe.entry = .disabled;

    // ---------------------
    //  Export all extern functions
    // ---------------------
    exe.rdynamic = true;

    // `-Ddev`, for quick builds while developing; `metal vapor run` uses it.
    vapor_build.addDevOption(b, exe);

    b.installArtifact(exe);
    b.getInstallStep().dependOn(&b.addInstallBinFile(vapor_dep.namedLazyPath("runtime"), "bundle.min.js").step);
    b.getInstallStep().dependOn(&b.addInstallBinFile(vapor_dep.namedLazyPath("runtime-browser"), "browser.min.js").step);

    // ---------------------
    //  Run step
    // ---------------------
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());

    run_cmd.addPassthruArgs();

    const run_step = b.step("run", "Run the app");
    run_step.dependOn(&run_cmd.step);

    // ---------------------
    //  Samples in documents/
    // ---------------------
    const samples_step = b.step("check-samples", "Used by scripts/check-samples.py");
    const SamplesKind = enum { web, native, build };
    const samples_kind = b.option(SamplesKind, "samples-kind", "What the samples run on") orelse .web;
    if (b.option([]const u8, "samples", "The file that imports the samples to compile")) |samples| {
        const target = if (samples_kind == .web) wasm_target else b.graph.host;
        // For a build.zig, `@import("vapor")` is the package's build.zig.
        const dep = b.dependency("vapor", .{ .target = target, .optimize = .debug });
        const sample_vapor = switch (samples_kind) {
            .web => vapor_module,
            .native => dep.module("vapor"),
            .build => b.createModule(.{ .root_source_file = dep.path("build.zig"), .target = target }),
        };
        const sample_theme = if (samples_kind == .native) b.createModule(.{
            .root_source_file = b.path("src/Theme.zig"),
            .target = target,
            .imports = &.{.{ .name = "vapor", .module = sample_vapor }},
        }) else theme_module;
        if (samples_kind == .native) {
            sample_vapor.addImport("config", config_module);
            sample_vapor.addImport("theme", sample_theme);
        }
        const samples_module = b.createModule(.{
            .root_source_file = .{ .cwd_relative = samples },
            .target = target,
            .optimize = .debug,
            .imports = &.{
                .{ .name = "vapor", .module = sample_vapor },
                .{ .name = "theme", .module = sample_theme },
                .{ .name = "config", .module = config_module },
                .{ .name = "vaporize", .module = vaporize_module },
                .{ .name = "opaque-ui", .module = opaque_ui_module },
            },
        });
        const compiled = switch (samples_kind) {
            .native => b.addTest(.{ .name = "samples", .root_module = samples_module }),
            .web, .build => b.addObject(.{ .name = "samples", .root_module = samples_module }),
        };
        samples_step.dependOn(&compiled.step);
    }

    // Optional: wire up the HTML generator before compilation
    if (generate) {
        const gen_step = generateHtml(b, static, atomic);
        exe.step.dependOn(gen_step);
    }
}
