//! Dragging a card with the mouse. The card stays in its column until it is
//! dropped, and a copy of it follows the mouse.
//!
//! These are mouse events, and not pointer events, so that a finger on a card
//! scrolls the page. On a phone a card moves with the buttons it has when open.

const std = @import("std");
const Vapor = @import("vapor");
const board = @import("board.zig");
const Card = board.Card;
const Column = board.Column;

/// The card in the air.
pub var dragged: ?*Card = null;
/// Where its copy is on the screen, and how wide.
pub var left: f32 = 0;
pub var top: f32 = 0;
pub var width: f32 = 0;
/// Where it would land; null outside the columns.
pub var target: ?Target = null;

pub const Target = struct {
    column: Column,
    /// The card it would be above; null for the end of the column.
    before: ?*Card,
};

/// The card the button went down on. It may turn out to be a click.
var pressed: ?*Card = null;
var start_x: f32 = 0;
var start_y: f32 = 0;
var on_move: ?u32 = null;
var on_up: ?u32 = null;
/// The browser sends a click after a drag too, which should not open the card.
var ignore_click = false;

/// Further than this, in pixels, and it is not a click.
const threshold = 5;

/// For `mousedown` on a card.
pub fn press(card: *Card, event: *Vapor.Event) void {
    // Or the browser selects text while the mouse moves.
    event.preventDefault();
    release();
    ignore_click = false;
    pressed = card;
    start_x = event.clientX();
    start_y = event.clientY();
    // On the whole page, as the mouse leaves the card.
    on_move = Vapor.addGlobalListener(.mousemove, move);
    on_up = Vapor.addGlobalListener(.mouseup, drop);
}

/// For `rightclick`: its menu keeps the `mouseup` to itself.
pub fn cancel(_: *Vapor.Event) void {
    release();
}

/// Whether a click on a card is one, and not the end of a drag.
pub fn isClick() bool {
    return !ignore_click;
}

fn move(event: *Vapor.Event) void {
    const card = pressed orelse return;
    const x = event.clientX() - start_x;
    const y = event.clientY() - start_y;
    if (dragged == null and @abs(x) + @abs(y) < threshold) return;
    dragged = card;
    const place = boundsOf(card) orelse return;
    left = place.left + x;
    top = place.top + y;
    width = place.width;
    target = targetAt(card, event.clientX(), event.clientY());
}

fn drop(event: *Vapor.Event) void {
    if (dragged) |card| {
        if (targetAt(card, event.clientX(), event.clientY())) |to| board.place(card, to.column, to.before);
        ignore_click = true;
        Vapor.timeout("after-drag", 0, acceptClicks, .{});
    }
    release();
}

fn acceptClicks() void {
    ignore_click = false;
}

fn release() void {
    if (on_move) |id| _ = Vapor.removeGlobalListener(.mousemove, id);
    if (on_up) |id| _ = Vapor.removeGlobalListener(.mouseup, id);
    on_move = null;
    on_up = null;
    pressed = null;
    dragged = null;
    target = null;
}

/// The place under the mouse: above the first card whose middle is below it.
fn targetAt(card: *Card, x: f32, y: f32) ?Target {
    for (std.enums.values(Column)) |column| {
        const box = Vapor.getComponentBounds(@tagName(column)) orelse continue;
        if (x < box.left or x > box.right or y < box.top or y > box.bottom) continue;
        for (board.in(column)) |other| {
            if (other == card) continue;
            const place = boundsOf(other) orelse continue;
            if (y < place.top + place.height / 2) return .{ .column = column, .before = other };
        }
        return .{ .column = column, .before = null };
    }
    return null;
}

fn boundsOf(card: *const Card) ?Vapor.Bounds {
    return Vapor.getComponentBounds(Vapor.fmtln("card-{d}", .{card.id}));
}
