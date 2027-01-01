const std = @import("std");
const Vapor = @import("vapor");
const prepare = @import("../../../../../../components/Document.zig").prepare;
const Compiler = @import("../../../../../../main.zig");
const Fetch = Vapor.Fetch.Request;
const Loader = @import("components").Loader;
const Error = @import("components").Error;
const Content = @import("../../../../../../components/Content.zig");
const reinit = @import("../../../../../../components/DocNavbar.zig").reinit;
const Vaporize = @import("vaporize");
const Stack = Vapor.Stack;
const Text = Vapor.Text;
const Page = Vapor.Page;
const Row = Vapor.Row;

var markdown: Compiler.vaporize.MarkDown(.{}) = .{};
var page: []const u8 = "";
var f: ?*Fetch = null;
var content: Content.new("") = undefined;

var generated_markdown: Compiler.vaporize.MarkDown(.{}) = .{};

pub fn init() void {
    Page(.{ .route = "/react-to-vapor" }, renderOld, null);

    f = Fetch.fetch("/documents/react_to_vapor_page.md", .{ .method = .GET });
    f.?.handle(handlePage, .{});
    content.init();
}

fn handlePage(resp: Vapor.Fetch.Result) void {
    switch (resp) {
        .ok => |data| {
            content.content_text = data.body;
            page = data.body;
            markdown.compile(prepare(page)) catch |err| {
                std.log.err("Failed to compile markdown: {any}", .{err});
                return;
            };
        },
        .err => |err| {
            std.log.err("Failed to fetch: {s}", .{err.message});
            return;
        },
    }
    Vapor.onLayout(reinit, .{});
}

fn component() void {
    markdown.render() catch unreachable;
}

// Render
pub fn render() void {
    if (f) |h| {
        switch (h.state()) {
            .idle => {},
            .loading => {
                Loader.render();
            },
            .ok => {
                content.content(component);
            },
            .err => {
                Error.render();
            },
        }
    }
}

/// The page at its old address, outside /docs and so without the sidebar.
fn renderOld() void {
    Vapor.Center().width(.percent(100)).padding(.{ .top = 120, .bottom = 80 }).children({
        Row().width(.mobileDesktopPercent(100, 60)).children({
            render();
        });
    });
}
