//! A file of an example, fetched the first time it is shown.

const std = @import("std");
const Vapor = @import("vapor");
const Highlighter = @import("vaporize").SyntaxHighlighter;
const mono = @import("parts.zig").mono;
const Fetch = Vapor.Fetch.Request;

const CodeFile = @This();

url: []const u8,
request: ?*Fetch = null,
code: ?Highlighter = null,
copied: bool = false,

fn load(self: *CodeFile) void {
    const request = Fetch.fetch(self.url, .{ .method = .GET });
    self.request = request;
    request.handle(loaded, .{self});
}

fn loaded(result: Vapor.Fetch.Result, self: *CodeFile) void {
    switch (result) {
        .ok => |response| {
            self.code = .init(Vapor.persist.arena());
            self.code.?.scrolling_enabled = true;
            self.code.?.parse(response.body) catch |err| {
                std.log.err("Could not read {s}: {t}", .{ self.url, err });
                self.code = null;
            };
        },
        .err => |err| std.log.err("Could not fetch {s}: {s}", .{ self.url, err.message }),
    }
}

fn copy(self: *CodeFile) void {
    const code = self.code orelse return;
    Vapor.Clipboard.copy(code.local_copy_code);
    self.copied = true;
    Vapor.timeout("copied_code", 1000, forgetCopied, .{self});
}

fn forgetCopied(self: *CodeFile) void {
    self.copied = false;
}

pub fn render(self: *CodeFile, path: []const u8) void {
    if (self.request == null) self.load();
    Vapor.Stack()
        // Each file scrolls for itself.
        .id(self.url)
        .width(.growFrom(0))
        .height(.px(680))
        .layout(.top_left)
        // Dark in both themes, as are the samples in the docs.
        .background(.hex("#111110"))
        // Below the menu, when a phone scrolls to it.
        .inlineStyle("scroll-margin-top: 88px", .{})
        .responsive(.mobile, .{ .size = .hw(.px(520), .percent(100)) })
        .children({
        Vapor.Row()
            .width(.percent(100))
            .shrink(false)
            .layout(.x_between_center)
            .padding(.{ .left = 16, .right = 8, .top = 6, .bottom = 6 })
            .border(.bottom(1, .hex("#3a3a38")))
            .children({
            Vapor.Text(path).fontFamily(mono).font(13, 500, .hex("#A9A9A9")).end();
            Vapor.Button(copy, .{self})
                .ariaLabel("Copy this file")
                .size(.squarePx(32))
                .layout(.center)
                .cursor(.pointer)
                .background(.transparent)
                .border(.none)
                .children({
                Vapor.Icon(if (self.copied) .check else .clipboard).font(14, 400, .white).end();
            });
        });
        Vapor.Row().width(.percent(100)).height(.expand).children({
            if (self.code) |*code| {
                code.render() catch |err| std.log.err("Could not show {s}: {t}", .{ self.url, err });
            } else if (self.request.?.state() == .err) {
                Vapor.Text("This file could not be fetched").font(16, 400, .white).padding(.all(24)).end();
            }
        });
    });
}
