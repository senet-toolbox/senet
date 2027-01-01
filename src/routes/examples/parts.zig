//! What the list of examples and the page of one have in common.

const Vapor = @import("vapor");
const Theme = @import("theme");
const Example = @import("list.zig");

pub const mono = "IBM Plex Mono, monospace";

/// A small line in capitals, such as "Web + Mac".
pub fn label(text: []const u8) void {
    Vapor.Text(text)
        .fontFamily(mono)
        .font(12, 500, .palette(.text_muted))
        .textTransform(.uppercase)
        .letterSpacing(0.6)
        .end();
}

pub fn platforms(example: *const Example) []const u8 {
    return if (example.mac) "Web + Mac" else "Web";
}

pub fn picture(comptime name: []const u8, alt: []const u8) void {
    const path = "/documents/examples/pictures/" ++ name;
    Vapor.Image(.{ .src = if (Theme.mode == .dark) path ++ "-dark.webp" else path ++ ".webp", .alt = alt })
        .width(.percent(100))
        .inlineStyle("aspect-ratio: 3 / 2", .{})
        .end();
}

var copied: []const u8 = "";

fn copy(text: []const u8) void {
    Vapor.Clipboard.copy(text);
    copied = text;
    Vapor.timeout("copied_command", 1000, forgetCopied, .{});
}

fn forgetCopied() void {
    copied = "";
}

/// A command to run. Pressing it copies it.
pub fn command(comptime text: []const u8) void {
    Vapor.Button(copy, .{@as([]const u8, text)})
        .ariaLabel("Copy: " ++ text)
        .width(.percent(100))
        .layout(.x_between_center)
        .spacing(12)
        .padding(.xy(12, 10))
        .background(.palette(.background))
        .border(.sharp(.all(1), .palette(.icon_color)))
        .hover(.{ .border = .sharp(.all(1), .palette(.tint)) })
        .cursor(.pointer)
        .children({
        Vapor.Text(text).fontFamily(mono).font(14, 500, .palette(.text_color)).layout(.left_center).lineHeight(20).end();
        Vapor.Icon(if (copied.ptr == text.ptr) .check else .clipboard).font(14, 400, .palette(.text_color)).end();
    });
}

/// The column both pages are in, below the menu.
pub fn page(content: *const fn () void) void {
    Vapor.Row().width(.percent(100)).layout(.top_center).children({
        Vapor.Stack()
            .width(.percent(100))
            .maxWidth(.px(1400))
            .layout(.top_left)
            .spacing(48)
            .padding(.{ .left = 24, .right = 24, .top = 120, .bottom = 120 })
            .responsive(.mobile, .{ .padding = .{ .left = 16, .right = 16, .top = 104, .bottom = 80 } })
            .children({
            content();
        });
    });
}
