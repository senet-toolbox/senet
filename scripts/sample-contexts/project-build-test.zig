// What the sample uses of metal's build.zig template. The real `appFor` calls
// `b.dependency`, which does not compile outside `zig build`.
const std = @import("std");
const AppOptions = struct { static: bool, atomic: bool };
const App = struct { vapor_dep: *std.Build.Dependency, imports: []const std.Build.Module.Import };
fn appFor(_: *std.Build, _: std.Build.ResolvedTarget, _: std.builtin.OptimizeMode, _: AppOptions) App {
    unreachable;
}

pub fn build(b: *std.Build) void {
    const options: AppOptions = .{ .static = false, .atomic = false };
//SAMPLE
}
