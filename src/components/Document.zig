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
            self.markdown.compile(prepare(response.body)) catch |err| {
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

/// Works around two things in vaporize; remove each once it is fixed there.
///
/// - `\` is an escape in code too, so `"\n"` would be shown as `"n"`. This
///   doubles them for as often as vaporize removes one: once in a fenced
///   block, and for `code` in a line once in headings and lists, and twice in
///   paragraphs and tables. Not the one in `\|` in a table, which is an
///   escape there.
/// - In a table, the space between text and `code` is lost. A no-break space
///   is not.
pub fn prepare(text: []const u8) []const u8 {
    return prepareAlloc(Vapor.persist.arena(), text) catch text;
}

fn prepareAlloc(gpa: std.mem.Allocator, text: []const u8) ![]const u8 {
    var out: std.ArrayList(u8) = try .initCapacity(gpa, text.len + text.len / 16);
    var fenced = false;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        const trimmed = std.mem.trimStart(u8, line, " \t");
        if (std.mem.startsWith(u8, trimmed, "```")) fenced = !fenced;
        const table = !fenced and std.mem.startsWith(u8, trimmed, "|");
        const once = fenced or std.mem.startsWith(u8, trimmed, "- ") or
            std.mem.startsWith(u8, trimmed, "#") or
            (trimmed.len > 0 and std.ascii.isDigit(trimmed[0]));
        const copies: usize = if (once) 2 else 4;

        var in_code = fenced;
        for (line, 0..) |char, i| {
            if (char == '`' and !fenced) in_code = !in_code;
            const escapes_bar = table and i + 1 < line.len and line[i + 1] == '|';
            if (char == '\\' and in_code and !escapes_bar) {
                try out.appendNTimes(gpa, char, copies);
            } else if (table and char == ' ' and !in_code and besideCode(line, i)) {
                try out.appendSlice(gpa, "\u{a0}");
            } else {
                try out.append(gpa, char);
            }
        }
        if (lines.peek() != null) try out.append(gpa, '\n');
    }
    return out.items;
}

/// Whether the space at `i` is between `code` and text in the same cell.
fn besideCode(line: []const u8, i: usize) bool {
    if (i == 0 or i + 1 == line.len) return false;
    const before = line[i - 1];
    const after = line[i + 1];
    return (before == '`' and after != '|' and after != ' ') or
        (after == '`' and before != '|' and before != ' ');
}

test prepare {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const given =
        \\a `\n` \| b
        \\- `\n`
        \\| `a` | in `b` or c |
        \\| `\|x\|` | `\n` |
        \\```
        \\"\n" | `
        \\```
    ;
    const expected = "a `\\\\\\\\n` \\| b\n- `\\\\n`\n| `a` | in\u{a0}`b`\u{a0}or c |\n| `\\|x\\|` | `\\\\\\\\n` |\n```\n\"\\\\n\" | `\n```";
    try std.testing.expectEqualStrings(expected, try prepareAlloc(arena.allocator(), given));
}
