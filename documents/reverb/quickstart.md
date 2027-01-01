{#quickstart}
# Quickstart

You need Zig 0.17, on macOS or Linux.

{#new-project}
## 1. A New Project

%mkdir my-server && cd my-server && zig init

%zig fetch --save git+https://github.com/senet-toolbox/reverb.git

Replace `build.zig` with this:

```zig build
const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const reverb = b.dependency("reverb", .{ .target = target, .optimize = optimize });

    const exe = b.addExecutable(.{
        .name = "my-server",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "reverb", .module = reverb.module("reverb") },
            },
        }),
    });
    b.installArtifact(exe);

    const run = b.addRunArtifact(exe);
    b.step("run", "Run the server").dependOn(&run.step);
}
```

{#first-server}
## 2. A Server

Put this in `src/main.zig`:

```zig
const std = @import("std");
const reverb = @import("reverb");
const Context = reverb.Context;

const Config = struct {
    port: u16 = 8080,
    max: usize = 1024,
    max_body_size: usize = 1024 * 1024,
};
const Server = reverb.Server(Config);

fn hello(ctx: *Context) !void {
    try ctx.STRING("Hello!");
}

fn greet(ctx: *Context) !void {
    const name = ctx.param("name") orelse return ctx.ERROR(400, "Who?");
    try ctx.STRING(name.value);
}

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();

    var server: Server = undefined;
    try server.new(.{}, arena.allocator());
    defer server.deinit();

    try server.installSignalHandlers();
    try server.get("/", hello, &.{});
    try server.get("/greet/:name", greet, &.{});
    try server.listen();
}
```

`listen` runs until you stop the program with Ctrl-C.

{#try-it}
## 3. Try It

%zig build run

And in another terminal:

%curl http://localhost:8080/greet/Ada

{#while-developing}
## While You Develop

[Metal](/docs/metal) builds the server, starts it, and restarts it after each change:

%metal reverb run

Next: [Routing](/docs/reverb/concepts/routing).
