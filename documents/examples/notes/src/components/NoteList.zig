//! The left side: the search field and a row for each note.

const std = @import("std");
const Vapor = @import("vapor");
const Theme = @import("theme");
const notes = @import("../notes.zig");
const Page = @import("../routes/Page.zig");
const IconButton = @import("IconButton.zig").IconButton;
const Stack = Vapor.Stack;
const Row = Vapor.Row;
const Text = Vapor.Text;
const TextFmt = Vapor.TextFmt;

pub fn render() void {
    const found = notes.found();

    Row().layout(.x_between_center).padding(.all(16)).width(.percent(100)).children({
        Row().layout(.left_center).spacing(10).children({
            Vapor.Heading(1, "Notes").font(26, 300, .palette(.text)).end();
            Text(notes.all.items.len).id("count").style(&label).end();
        });
        Row().spacing(8).children({
            IconButton(Vapor.lib.toggleTheme, .{ .id = "theme", .icon = .theme, .label = "Light or dark" });
            IconButton(Page.create, .{ .id = "new", .icon = .plus, .label = "New note", .filled = true });
        });
    });

    Row().width(.percent(100)).padding(.{ .left = 16, .right = 16, .bottom = 16 }).children({
        Vapor.TextField(.string)
            .id("search")
            .bind(&notes.query)
            .placeholder("Search")
            .ariaLabel("Search the notes")
            .width(.percent(100))
            .padding(.xy(12, 9))
            .font(15, 400, .palette(.text))
            .background(.palette(.background))
            .border(.sharp(.all(1), .palette(.line)))
            .focusRing(.palette(.tint))
            .end();
    });

    Stack()
        .id("list")
        .width(.percent(100))
        .height(.expand)
        .layout(.top_left)
        .scroll(.scrollY())
        .border(.top(1, .palette(.line)))
        .children({
        for (found) |note| row(note);
        if (found.len == 0) {
            Text(if (notes.query.len > 0) "No note has that in it." else "No notes yet.")
                .id("nothing")
                .font(15, 400, .palette(.muted))
                .padding(.all(16))
                .end();
        }
    });

    // In a box of its own, so that the rows above stay the same elements.
    Row().width(.percent(100)).shrink(false).children({
        if (notes.deleted) |note| undoBar(note);
    });
}

fn row(note: *notes.Note) void {
    const is_current = note == notes.current;
    Vapor.Button(Page.open, .{note})
        .id(Vapor.fmtln("note-{d}", .{note.id}))
        .ariaSelected(is_current)
        .width(.percent(100))
        .shrink(false)
        .direction(.column)
        .layout(.top_left)
        .spacing(4)
        .padding(.xy(16, 12))
        .background(if (is_current) .palette(.tint) else .transparent)
        .border(.bottom(1, .palette(.line)))
        .hoverBackground(if (is_current) .palette(.tint) else .palette(.background))
        .focusVisible(.{ .outline = .solid, .outline_width = 2, .outline_offset = -4, .outline_color = .palette(.text) })
        .pointer()
        .children({
        const color: Vapor.Types.Color = if (is_current) .palette(.on_tint) else .palette(.text);
        const quiet: Vapor.Types.Color = if (is_current) .palette(.on_tint) else .palette(.muted);
        Row().width(.percent(100)).layout(.x_between_center).spacing(12).children({
            Text(note.title()).font(16, 500, color).ellipsis(.dot).end();
            Text(ago(note.edited)).style(&label).textColor(quiet).shrink(false).end();
        });
        const preview = note.preview();
        Row().width(.percent(100)).layout(.left_center).children({
            Text(if (preview.len > 0) firstLine(preview) else "Nothing more").font(14, 400, quiet).layout(.left_center).ellipsis(.dot).end();
        });
    });
}

fn undoBar(note: *const notes.Note) void {
    Row()
        .id("undo-bar")
        .role(.status)
        .width(.percent(100))
        .layout(.x_between_center)
        .spacing(12)
        .padding(.xy(16, 10))
        .background(.palette(.text))
        .children({
        TextFmt("Deleted “{s}”", .{note.title()}).font(14, 400, .palette(.background)).ellipsis(.dot).end();
        Vapor.Button(Page.undoDelete, .{})
            .id("undo")
            .shrink(false)
            .padding(.xy(10, 5))
            .border(.sharp(.all(1), .palette(.background)))
            .focusRing(.palette(.tint))
            .pointer()
            .children({
            Text("Undo").style(&label).textColor(.palette(.background)).end();
        });
    });
}

/// Small capitals, for counts and times.
const label = Vapor.Style{
    .font_family = "JetBrains Mono, monospace",
    .visual = .{
        .font_size = 11,
        .text_color = .palette(.muted),
        .text_transform = .uppercase,
        .letter_spacing = 0.6,
    },
};

fn firstLine(text: []const u8) []const u8 {
    return text[0 .. std.mem.findAny(u8, text, "\r\n") orelse text.len];
}

/// How long ago `time` was: "now", "5 min", "3 h", "12 d".
fn ago(time: i64) []const u8 {
    const seconds = Vapor.Kit.timestamp() - time;
    if (seconds < 60) return "now";
    const minutes = @divFloor(seconds, 60);
    if (minutes < 60) return Vapor.fmtln("{d} min", .{minutes});
    const hours = @divFloor(minutes, 60);
    if (hours < 24) return Vapor.fmtln("{d} h", .{hours});
    return Vapor.fmtln("{d} d", .{@divFloor(hours, 24)});
}
