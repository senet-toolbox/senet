const std = @import("std");
const Vapor = @import("vapor");
const prepare = @import("../../../../../../components/Document.zig").prepare;
const Style = Vapor.Style;
const Pure = Vapor.Pure;
const Custom = @import("../../../../../../components/Custom.zig");
const Content = @import("../../../../../../components/Content.zig");
const reinit = @import("../../../../../../components/DocNavbar.zig").reinit;
const HtmlText = Custom.Chain.HtmlText;
const Row = Vapor.Row;
const Text = Vapor.Text;
const Link = Vapor.Link;
const Image = Vapor.Image;
const Svg = Vapor.Svg;
const Button = Vapor.Button;
const Center = Vapor.Center;
const List = Vapor.List;
const ListItem = Vapor.ListItem;
const Stack = Vapor.Stack;
const Vaporize = @import("vaporize");
const Compiler = @import("../../../../../../main.zig");
const Fetch = Vapor.Fetch.Request;
const Loader = @import("components").Loader;
const Error = @import("components").Error;

// Initialization
var content: Content.new("") = undefined;
var markdown: Compiler.vaporize.MarkDown(.{
    .{ .tag = "styling_samples", .function = samples },
}) = .{};
var page: []const u8 = "";
var f: ?*Fetch = null;
pub fn init() void {
    f = Fetch.fetch("/documents/styling_page.md", .{ .method = .GET });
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

pub fn Txt(text: []const u8) void {
    Text(text).style(&.{ .visual = .font(18, null, null) });
}

pub fn component() void {
    markdown.render() catch unreachable;
}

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

const common_style = Style{
    .layout = .top_right,
    .size = .{
        .height = .px(120),
    },
    .visual = .{
        .border = .round(.vapor_blue, .all(4)),
    },
    .padding = .all(8),
};

pub const pill_button_base = Style{
    .layout = .center,
    .size = .hw(.px(45), .px(160)),
    .visual = .pill(.hex("#000000")),
    .transition = .{ .duration = 100 },
    .interactive = .{ .hover = .{ .transform = .scale() } },
    .child_gap = 8,
};

fn mergedStyle() Style {
    var base = pill_button_base;
    return base.merge(Style{
        .visual = .{ .border = .thin(.hex("#E1E1E1")) },
    });
}

fn clicked() void {
    Vapor.alert("You clicked me!", .{});
}

fn samples() void {
    Stack().height(.grow).spacing(16).direction(.column).children({
        Row()
            .layer(.dot(0.5, 20, .white))
            .background(.vapor_blue)
            .width(.percent(100))
            .height(.auto)
            .layout(.center)
            .children({
            Text("I like Dots!")
                .font(48, 700, .white).fontFamily("Montserrat").end();
        });

        Row().style(&common_style).children({
            Text("Top right Text").fontSize(14).end();
        });

        // Here we use the baseStyle, now we can override the default style
        Row().style(&common_style).layout(.top_left).children({
            Text("Top left Text").fontSize(14).end();
        });

        Button(clicked, .{}).style(&pill_button_base).children({
            Text("Click Me").fontSize(18).end();
        });

        // Here we merge the pill style,
        Button(clicked, .{}).style(&mergedStyle()).children({
            Text("Click Me").fontSize(18).end();
        });
    });
}
