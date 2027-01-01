//! The cards: adding, changing, moving and deleting them, and keeping them in
//! the browser. Nothing in here draws anything.

const std = @import("std");
const Vapor = @import("vapor");

pub const Column = enum {
    todo,
    doing,
    done,

    pub fn title(column: Column) []const u8 {
        return switch (column) {
            .todo => "To do",
            .doing => "Doing",
            .done => "Done",
        };
    }

    /// The column `steps` to the right, or to the left when negative.
    fn next(column: Column, steps: i8) ?Column {
        return std.enums.fromInt(Column, @as(i8, @backingInt(column)) + steps);
    }
};

pub const Card = struct {
    id: u32,
    column: Column,
    text: []const u8,
};

pub const Direction = enum { left, up, down, right };

/// Every card. Those of one column are in the order they have on the board.
pub var cards: Vapor.Array(*Card) = undefined;

/// In the browser's localStorage.
const storage_key = "task-board";

const first_cards = [_]struct { Column, []const u8 }{
    .{ .todo, "Write the release notes" },
    .{ .todo, "Ask Ada about the printer" },
    .{ .todo, "Plan the summer trip: trains, a place to stay, who feeds the cat" },
    .{ .doing, "Drag this card to another column" },
    .{ .doing, "Open a card to change it, or to move it without a mouse" },
    .{ .done, "Pick a colour for the front door" },
};

pub fn init() void {
    cards = Vapor.array(*Card, .persist);
    if (Vapor.load([]const u8, storage_key)) |saved| {
        // Only needed until the cards are copied, so `.frame` will do.
        const list = Vapor.Kit.Json.parse([]Card, saved, .frame) catch &.{};
        for (list) |card| append(card) catch return;
    } else {
        for (first_cards, 1..) |card, id| {
            append(.{ .id = @intCast(id), .column = card[0], .text = card[1] }) catch return;
        }
    }
}

/// The cards of a column, until the next render.
pub fn in(column: Column) []const *Card {
    var list = Vapor.array(*Card, .frame);
    for (cards.items) |card| {
        if (card.column == column) list.append(card) catch break;
    }
    return list.items;
}

/// Adds a card at the end of a column.
pub fn add(column: Column, text: []const u8) void {
    var id: u32 = 1;
    for (cards.items) |card| id = @max(id, card.id + 1);
    append(.{ .id = id, .column = column, .text = text }) catch return;
    save();
}

pub fn edit(card: *Card, text: []const u8) void {
    const copy = Vapor.arena(.persist).dupe(u8, text) catch return;
    Vapor.arena(.persist).free(card.text);
    card.text = copy;
    save();
}

pub fn delete(card: *Card) void {
    _ = cards.orderedRemove(indexOf(card));
    Vapor.arena(.persist).free(card.text);
    Vapor.arena(.persist).destroy(card);
    save();
}

/// Puts a card in `column`, above the card `before`, or last if that is null.
pub fn place(card: *Card, column: Column, before: ?*Card) void {
    if (before == card) return;
    _ = cards.orderedRemove(indexOf(card));
    const index = if (before) |other| indexOf(other) else cards.items.len;
    // The place that `orderedRemove` just freed is there for it.
    cards.insert(index, card) catch unreachable;
    card.column = column;
    save();
}

pub fn canMove(card: *Card, direction: Direction) bool {
    const column = in(card.column);
    return switch (direction) {
        .left => card.column.next(-1) != null,
        .right => card.column.next(1) != null,
        .up => column[0] != card,
        .down => column[column.len - 1] != card,
    };
}

/// Moves a card by one place, or to the end of the column beside it.
pub fn move(card: *Card, direction: Direction) void {
    if (!canMove(card, direction)) return;
    const column = in(card.column);
    const index = std.mem.findScalar(*Card, column, card).?;
    switch (direction) {
        .left => place(card, card.column.next(-1).?, null),
        .right => place(card, card.column.next(1).?, null),
        .up => place(card, card.column, column[index - 1]),
        .down => place(card, card.column, if (index + 2 < column.len) column[index + 2] else null),
    }
}

/// Adds a copy of `card`.
fn append(card: Card) !void {
    const memory = Vapor.arena(.persist);
    const copy = try memory.create(Card);
    copy.* = .{ .id = card.id, .column = card.column, .text = try memory.dupe(u8, card.text) };
    try cards.append(copy);
}

fn indexOf(card: *const Card) usize {
    return std.mem.findScalar(*const Card, cards.items, card).?;
}

fn save() void {
    const text = std.json.Stringify.valueAlloc(Vapor.arena(.frame), cards.items, .{}) catch return;
    Vapor.store(storage_key, text);
}
