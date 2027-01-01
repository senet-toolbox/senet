const std = @import("std");
const vapor_build = @import("vapor");

const AppOptions = struct {
    static: bool,
    atomic: bool,
};

const App = struct {
    vapor_dep: *std.Build.Dependency,
    imports: []const std.Build.Module.Import,

    fn module(app: App, name: []const u8) *std.Build.Module {
        for (app.imports) |import| {
            if (std.mem.eql(u8, import.name, name)) return import.module;
        }
        unreachable;
    }
};

/// Each kind of build that is set up already: vapor is the same module for
/// the same target and optimize mode, and gets its theme and config once.
var apps: std.ArrayList(struct { arch: std.Target.Cpu.Arch, optimize: std.builtin.OptimizeMode, app: App }) = .empty;

/// The modules the app is made of. To use another package in the app, add it
/// to `imports` at the end.
fn appFor(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode, options: AppOptions) App {
    const arch = target.result.cpu.arch;
    for (apps.items) |made| {
        if (made.arch == arch and made.optimize == optimize) return made.app;
    }

    const config_module = b.createModule(.{
        .root_source_file = b.path("src/config.zig"),
        .target = target,
        .optimize = optimize,
    });

    // Vapor — core framework
    const vapor_dep = b.dependency("vapor", .{
        .target = target,
        .optimize = optimize,
        .static = options.static,
        .atomic = options.atomic,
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
    const vaporize_module = b.dependency("vaporize", .{
        .target = target,
        .optimize = optimize,
    }).module("vaporize");
    vaporize_module.addImport("vapor", vapor_module);

    // Opaque UI — component library (depends on vapor, theme, config)
    const opaque_ui_module = b.dependency("opaque_ui", .{
        .target = target,
        .optimize = optimize,
    }).module("opaque_ui");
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

    const app: App = .{
        .vapor_dep = vapor_dep,
        .imports = b.allocator.dupe(std.Build.Module.Import, &.{
            .{ .name = "vapor", .module = vapor_module },
            .{ .name = "theme", .module = theme_module },
            .{ .name = "config", .module = config_module },
            .{ .name = "vaporize", .module = vaporize_module },
            .{ .name = "opaque-ui", .module = opaque_ui_module },
            .{ .name = "components", .module = components_module },
        }) catch @panic("OOM"),
    };
    apps.append(b.allocator, .{ .arch = arch, .optimize = optimize, .app = app }) catch @panic("OOM");
    return app;
}

/// The app as wasm, the way the JS runtime loads it.
fn wasmExe(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode, options: AppOptions) *std.Build.Step.Compile {
    const exe = b.addExecutable(.{
        .name = "vapor",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = appFor(b, target, optimize, options).imports,
        }),
    });
    // No main, and every `export fn` stays, for the runtime to call.
    exe.entry = .disabled;
    exe.rdynamic = true;
    return exe;
}

/// Runs src/generator.zig, which writes every page as HTML into release/.
fn generatePages(b: *std.Build, options: AppOptions) *std.Build.Step.Run {
    return b.addRunArtifact(b.addExecutable(.{
        .name = "generator",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/generator.zig"),
            .target = b.graph.host,
            .optimize = .debug,
            // The generator runs natively and vapor's SSR path uses the C
            // allocator. macOS links libc implicitly; Linux does not.
            .link_libc = true,
            .imports = appFor(b, b.graph.host, .debug, options).imports,
        }),
    }));
}

pub fn build(b: *std.Build) void {
    // ---------------------
    //  Build options
    // ---------------------
    const generate = b.option(bool, "generate", "Write every page as HTML") orelse false;
    const static = b.option(bool, "static", "Statically link the wasm module") orelse false;
    const atomic = b.option(bool, "atomic", "Atomically link the wasm module") orelse false;
    const optimize = b.standardOptimizeOption(.{});
    const options: AppOptions = .{ .static = static, .atomic = atomic };

    const wasm_target = b.standardTargetOptions(.{
        .default_target = .{ .cpu_arch = .wasm32, .os_tag = .wasi },
    });

    // ---------------------
    //  The site, while developing
    // ---------------------
    const app = appFor(b, wasm_target, optimize, options);
    const exe = wasmExe(b, wasm_target, optimize, options);

    // `-Ddev`, for quick builds while developing; `metal vapor run` uses it.
    vapor_build.addDevOption(b, exe);

    b.installArtifact(exe);
    b.getInstallStep().dependOn(&b.addInstallBinFile(app.vapor_dep.namedLazyPath("runtime"), "bundle.min.js").step);
    b.getInstallStep().dependOn(&b.addInstallBinFile(app.vapor_dep.namedLazyPath("runtime-browser"), "browser.min.js").step);

    // ---------------------
    //  The site to deploy
    // ---------------------
    // `metal vapor release -g` makes it in release/: every page as HTML, the
    // wasm built small, and the files the pages load under names that change
    // with their contents, for a browser to keep.
    // What the pages fetch, next to assets/.
    const copy_files = b.addSystemCommand(&.{ "sh", "-c", "mkdir release/src && cp -R src/assets release/src && cp -R documents tsx release" });
    copy_files.setCwd(b.path("."));
    copy_files.has_side_effects = true;
    copy_files.step.dependOn(vapor_build.addRelease(b, app.vapor_dep, .{
        .wasm = wasmExe(b, wasm_target, .small, options),
        .generate = if (generate) generatePages(b, options) else null,
        .copy = &.{"robots.txt"},
    }));
    const release = b.step("release", "Build the site to deploy, in release/");
    release.dependOn(&copy_files.step);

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
            .web => app.module("vapor"),
            .native => dep.module("vapor"),
            .build => b.createModule(.{ .root_source_file = dep.path("build.zig"), .target = target }),
        };
        const sample_theme = if (samples_kind == .native) b.createModule(.{
            .root_source_file = b.path("src/Theme.zig"),
            .target = target,
            .imports = &.{.{ .name = "vapor", .module = sample_vapor }},
        }) else app.module("theme");
        if (samples_kind == .native) {
            sample_vapor.addImport("config", app.module("config"));
            sample_vapor.addImport("theme", sample_theme);
        }
        const samples_module = b.createModule(.{
            .root_source_file = .{ .cwd_relative = samples },
            .target = target,
            .optimize = .debug,
            // vapor uses the C allocator on a computer. macOS links
            // libc by itself.
            .link_libc = if (samples_kind == .native) true else null,
            .imports = &.{
                .{ .name = "vapor", .module = sample_vapor },
                .{ .name = "theme", .module = sample_theme },
                .{ .name = "config", .module = app.module("config") },
                .{ .name = "vaporize", .module = app.module("vaporize") },
                .{ .name = "opaque-ui", .module = app.module("opaque-ui") },
            },
        });
        const compiled = switch (samples_kind) {
            .native => b.addTest(.{ .name = "samples", .root_module = samples_module }),
            .web, .build => b.addObject(.{ .name = "samples", .root_module = samples_module }),
        };
        samples_step.dependOn(&compiled.step);
    }
}
