//! A page whose text is a markdown file in `documents/`, fetched the first
//! time the page is shown.

const std = @import("std");
const Vapor = @import("vapor");
const Compiler = @import("../main.zig");
const Content = @import("Content.zig");
const reinit = @import("DocNavbar.zig").reinit;
const Loader = @import("components").Loader;
const Error = @import("components").Error;
const Fetch = Vapor.Fetch.Request;

const Document = @This();

url: []const u8,
markdown: Compiler.vaporize.MarkDown(.{}) = .{},
content: Content.new("") = .{},
request: ?*Fetch = null,

/// The one `content.content` is drawing: it takes a function without
/// arguments.
var shown: *Document = undefined;

fn load(self: *Document) void {
    const request = Fetch.fetch(self.url, .{ .method = .GET });
    self.request = request;
    request.handle(loaded, .{self});
}

fn loaded(result: Vapor.Fetch.Result, self: *Document) void {
    switch (result) {
        .ok => |response| {
            self.content.content_text = response.body;
            self.markdown.compile(response.body) catch |err| {
                std.log.err("Failed to compile {s}: {any}", .{ self.url, err });
                return;
            };
        },
        .err => |err| {
            std.log.err("Failed to fetch {s}: {s}", .{ self.url, err.message });
            return;
        },
    }
    Vapor.onLayout(reinit, .{});
}

pub fn render(self: *Document) void {
    if (self.request == null) self.load();
    switch (self.request.?.state()) {
        .idle => {},
        .loading => Loader.render(),
        .ok => {
            shown = self;
            self.content.content(renderShown);
        },
        .err => Error.render(),
    }
}

fn renderShown() void {
    shown.markdown.render() catch |err| {
        std.log.err("Failed to render {s}: {any}", .{ shown.url, err });
    };
}
