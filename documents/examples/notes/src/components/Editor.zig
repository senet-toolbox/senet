//! The right side: the open note, in one large text field.

const std = @import("std");
const Vapor = @import("vapor");
const notes = @import("../notes.zig");
const Page = @import("../routes/Page.zig");
const IconButton = @import("IconButton.zig").IconButton;
const Row = Vapor.Row;
const Text = Vapor.Text;
const TextFmt = Vapor.TextFmt;

/// What the field shows. The note keeps a copy of its own.
var draft: []const u8 = "";
var field: Vapor.Element = .{};

/// Shows `note` in the field. With `focus`, ready to type in.
pub fn show(note: ?*const notes.Note, focus: bool) void {
    draft = if (note) |n| n.text else "";
    // The field is not there until the page is drawn again.
    if (note != null and focus) Vapor.onLayout(focusField, .{});
}

fn focusField() void {
    field.focus();
}

fn typed(_: *Vapor.Event) void {
    notes.edit(draft);
}

pub fn render() void {
    const note = notes.current orelse {
        Vapor.Center().id("empty").size(.full).children({
            Text("Press + to write a note.").font(18, 300, .palette(.muted)).end();
        });
        return;
    };

    Row()
        .id("toolbar")
        .width(.percent(100))
        .layout(.x_between_center)
        .padding(.xy(28, 16))
        .border(.bottom(1, .palette(.line)))
        .children({
        Row().layout(.left_center).spacing(14).children({
            // Only a phone shows the list and the note one at a time.
            Row().showOn(.mobile).hideOn(.tablet).children({
                IconButton(Page.close, .{ .id = "back", .icon = .back, .label = "Back to the list" });
            });
            TextFmt("{d} words", .{countWords(note.text)})
                .id("words")
                .fontFamily("JetBrains Mono, monospace")
                .font(11, 400, .palette(.muted))
                .textTransform(.uppercase)
                .letterSpacing(0.6)
                .end();
        });
        IconButton(Page.delete, .{ .id = "delete", .icon = .trash, .label = "Delete this note" });
    });

    Row().width(.percent(100)).maxWidth(.px(780)).height(.expand).children({
        Vapor.TextArea()
            .id("text")
            .ref(&field)
            .bind(&draft)
            .onChange(typed, .{})
            .placeholder("Write something")
            .ariaLabel("The note")
            .width(.percent(100))
            .height(.percent(100))
            .padding(.all(28))
            .font(19, 400, .palette(.text))
            .lineHeight(30)
            .background(.transparent)
            .border(.none)
            // The cursor shows that it has the keyboard.
            .focusVisible(.{ .outline = .none })
            .resize(.none)
            .caret(.{ .type = .line, .color = .palette(.tint) })
            .end();
    });
}

fn countWords(text: []const u8) usize {
    var words = std.mem.tokenizeAny(u8, text, " \t\r\n");
    var count: usize = 0;
    while (words.next() != null) count += 1;
    return count;
}
