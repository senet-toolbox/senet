//! Starts the app: colours, fonts, the saved notes and the page.

const std = @import("std");
const Vapor = @import("vapor");
const Theme = @import("theme");

pub export fn init() void {
    Vapor.init(.{});
    Vapor.setGlobalStyleVariables(.{
        .themes = &.{
            .{ .name = "light", .theme = Theme.Light, .default = true },
            .{ .name = "dark", .theme = Theme.Dark },
        },
    });
    // The site and the Mac window both take their fonts from here.
    Vapor.setFonts(.{
        .body = "Barlow, sans-serif",
        .icons = "bootstrap-icons",
        .files = &.{
            .{ .family = "Barlow", .src = "/assets/fonts/Barlow-300.woff2", .weight = 300 },
            .{ .family = "Barlow", .src = "/assets/fonts/Barlow-400.woff2", .weight = 400 },
            .{ .family = "Barlow", .src = "/assets/fonts/Barlow-500.woff2", .weight = 500 },
            .{ .family = "JetBrains Mono", .src = "/assets/fonts/JetBrainsMono-400.woff2" },
            .{ .family = "bootstrap-icons", .src = "/assets/fonts/bootstrap-icons.woff2" },
        },
    });

    @import("notes.zig").init();
    @import("routes/Page.zig").init();
}

pub const std_options = std.Options{
    .log_level = .info,
    .logFn = Vapor.lib.log,
};
