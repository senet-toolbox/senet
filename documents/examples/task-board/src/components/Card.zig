//! A card. Press it and it opens: then its text can be changed, and it has
//! buttons to move and delete it.

const std = @import("std");
const Vapor = @import("vapor");
const board = @import("../board.zig");
const drag = @import("../drag.zig");
const IconButton = @import("IconButton.zig").IconButton;
const Row = Vapor.Row;
const Text = Vapor.Text;

/// The open card.
var current: ?*board.Card = null;
/// Its text as it is being changed. Closing the card keeps it.
var draft: []const u8 = "";

fn open(card: *board.Card) void {
    if (!drag.isClick()) return;
    close();
    current = card;
    draft = card.text;
    focus("card-text");
}

fn close() void {
    const card = current orelse return;
    const changed = std.mem.trim(u8, draft, " \t\r\n");
    if (changed.len > 0 and !std.mem.eql(u8, changed, card.text)) board.edit(card, changed);
    current = null;
}

/// Closes the card from inside it, and gives its button the keyboard back.
fn finish() void {
    const card = current orelse return;
    close();
    Vapor.onLayout(focusCard, .{card.id});
}

fn keyPressed(event: *Vapor.Event) void {
    const key = event.key();
    if (std.mem.eql(u8, key, "Enter") and !event.shiftKey()) {
        event.preventDefault();
        finish();
    } else if (std.mem.eql(u8, key, "Escape")) {
        // As it was.
        if (current) |card| draft = card.text;
        finish();
    }
}

fn move(card: *board.Card, direction: board.Direction) void {
    board.move(card, direction);
    // A card in a new place has lost the keyboard.
    switch (direction) {
        inline else => |pressed| focus(@tagName(pressed)),
    }
}

fn delete(card: *board.Card) void {
    current = null;
    board.delete(card);
}

/// Gives an element the keyboard, once the page shows what just changed.
fn focus(comptime id: []const u8) void {
    Vapor.onLayout(Vapor.lib.focus, .{@as([]const u8, id)});
}

fn focusCard(id: u32) void {
    Vapor.lib.focus(Vapor.fmtln("card-{d}", .{id}));
}

pub fn render(card: *board.Card) void {
    Row()
        .id(Vapor.fmtln("place-{d}", .{card.id}))
        .width(.percent(100))
        .shrink(false)
        .pos(.relative)
        .children({
        if (drag.target) |target| {
            if (target.before == card) dropLine();
        }
        if (current == card) opened(card) else closed(card);
    });
}

fn closed(card: *board.Card) void {
    Vapor.Button(open, .{card})
        .id(Vapor.fmtln("card-{d}", .{card.id}))
        .onEvent(.mousedown, drag.press, .{card})
        .onEvent(.rightclick, drag.cancel, .{})
        .style(&paper)
        .opacity(if (drag.dragged == card) 0.35 else 1)
        .focusRing(.palette(.tint))
        .cursor(if (drag.dragged == card) .grabbing else .grab)
        .children({
        text(card);
    });
}

/// The copy of the dragged card that follows the mouse. The page draws it last,
/// over everything, as a column would cut off what sticks out of it.
pub fn renderDragged() void {
    const card = drag.dragged orelse return;
    Row()
        .id("dragged")
        .style(&paper)
        .shadow(.dropShadow(8, 8, 0, 0, .palette(.line)))
        .pos(.fixed)
        .zIndex(10)
        // Not `.pos(.tl(...))`: that makes a CSS class for every place it has been.
        .inlineStyle("left: {d}px; top: {d}px; width: {d}px; pointer-events: none", .{ drag.left, drag.top, drag.width })
        .children({
        text(card);
    });
}

fn text(card: *const board.Card) void {
    Text(card.text).font(16, 400, .palette(.text)).layout(.left_center).overflowWrap(.anywhere).end();
}

const paper = Vapor.Style{
    .size = .w(.percent(100)),
    .layout = .left_center,
    .padding = .xy(14, 12),
    .visual = .{
        .background = .palette(.card),
        .border = .sharp(.all(1), .palette(.line)),
        .new_shadow = .dropShadow(3, 3, 0, 0, .palette(.line)),
    },
};

fn opened(card: *board.Card) void {
    Vapor.Stack()
        .id("open-card")
        .width(.percent(100))
        .background(.palette(.card))
        .border(.sharp(.all(1), .palette(.tint)))
        .shadow(.dropShadow(3, 3, 0, 0, .palette(.tint)))
        .children({
        Vapor.TextArea()
            .id("card-text")
            .bind(&draft)
            .onEvent(.keydown, keyPressed, .{})
            .ariaLabel("The card's text")
            .attribute("rows", "3")
            .width(.percent(100))
            .padding(.xy(14, 12))
            .font(16, 400, .palette(.text))
            .background(.transparent)
            .border(.none)
            // The cursor shows that it has the keyboard.
            .focusVisible(.{ .outline = .none })
            .resize(.none)
            .caret(.{ .type = .line, .color = .palette(.tint) })
            .end();
        Row().width(.percent(100)).layout(.x_between_center).wrap(.wrap).spacing(8).padding(.all(10)).children({
            Row().spacing(4).children({
                moveButton(card, .left, "Move to the column on the left");
                moveButton(card, .up, "Move up");
                moveButton(card, .down, "Move down");
                moveButton(card, .right, "Move to the column on the right");
            });
            Row().spacing(4).children({
                IconButton(delete, .{card}, .{ .id = "delete", .icon = .trash, .label = "Delete this card" });
                IconButton(finish, .{}, .{ .id = "finish", .icon = .check, .label = "Done", .filled = true });
            });
        });
    });
}

fn moveButton(card: *board.Card, comptime direction: board.Direction, label: []const u8) void {
    IconButton(move, .{ card, direction }, .{
        .id = @tagName(direction),
        // Each direction has an icon of the same name in config.zig.
        .icon = @field(Vapor.IconTokens, @tagName(direction)),
        .label = label,
        .disabled = !board.canMove(card, direction),
    });
}

/// Where the dragged card would land: in the gap above what it is in.
pub fn dropLine() void {
    Vapor.Box()
        .id("drop-line")
        .pos(.{ .type = .absolute, .top = .px(-8), .left = .px(0) })
        .width(.percent(100))
        .height(.px(3))
        .background(.palette(.tint))
        .children({});
}
