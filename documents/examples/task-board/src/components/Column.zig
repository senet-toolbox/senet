//! A column: its name, its cards, and the field that adds one.

const std = @import("std");
const Vapor = @import("vapor");
const board = @import("../board.zig");
const drag = @import("../drag.zig");
const Card = @import("Card.zig");
const IconButton = @import("IconButton.zig").IconButton;
const Row = Vapor.Row;
const Stack = Vapor.Stack;
const Text = Vapor.Text;

/// What is typed in the field of each column.
var drafts: std.EnumArray(board.Column, []const u8) = .initFill("");

fn add(column: board.Column) void {
    const draft = drafts.getPtr(column);
    const text = std.mem.trim(u8, draft.*, " \t");
    if (text.len == 0) return;
    board.add(column, text);
    draft.* = "";
}

fn keyPressed(column: board.Column, event: *Vapor.Event) void {
    if (std.mem.eql(u8, event.key(), "Enter")) add(column);
}

pub fn render(column: board.Column) void {
    const cards = board.in(column);
    const name = @tagName(column);
    const is_target = if (drag.target) |target| target.column == column else false;

    Stack()
        .id(name)
        .width(.growFrom(0))
        .height(.percent(100))
        .layout(.top_left)
        .border(.right(1, .palette(.line)))
        .background(if (is_target) .transparentize(.palette(.tint), 0.08) else .transparent)
        // On a phone the columns are below each other, as tall as their cards.
        .responsive(.mobile, .{
            .size = .{ .width = .percent(100), .height = .auto },
            .shrink = false,
            .visual = .{ .border = .bottom(1, .palette(.line)) },
        })
        .children({
        Row().width(.percent(100)).layout(.x_between_center).padding(.{ .left = 16, .right = 16, .top = 14, .bottom = 10 }).children({
            Vapor.Heading(2, column.title())
                .fontFamily("JetBrains Mono, monospace")
                .font(12, 400, .palette(.muted))
                .textTransform(.uppercase)
                .letterSpacing(0.6)
                .end();
            Text(cards.len).id(Vapor.fmtln("{s}-count", .{name})).fontFamily("Doto, monospace").font(28, 700, .palette(.text)).end();
        });

        Stack()
            .id(Vapor.fmtln("{s}-cards", .{name}))
            .width(.percent(100))
            .height(.expand)
            .layout(.top_left)
            .spacing(12)
            .padding(.{ .left = 16, .right = 16, .top = 6, .bottom = 12 })
            .scroll(.scrollY())
            .children({
            for (cards) |card| Card.render(card);
            Row().id(Vapor.fmtln("{s}-end", .{name})).width(.percent(100)).pos(.relative).children({
                if (is_target and drag.target.?.before == null) Card.dropLine();
            });
        });

        Row().width(.percent(100)).shrink(false).spacing(8).padding(.all(16)).children({
            Vapor.TextField(.string)
                .id(Vapor.fmtln("{s}-draft", .{name}))
                .bind(drafts.getPtr(column))
                .onEvent(.keydown, keyPressed, .{column})
                .placeholder("Add a card")
                .ariaLabel(Vapor.fmtln("Add a card to {s}", .{column.title()}))
                .attribute("enterkeyhint", "done")
                .width(.expand)
                .height(.px(34))
                .padding(.horizontal(10))
                .font(15, 400, .palette(.text))
                .background(.palette(.card))
                .border(.sharp(.all(1), .palette(.line)))
                .focusRing(.palette(.tint))
                .end();
            IconButton(add, .{column}, .{
                .id = Vapor.fmtln("{s}-add", .{name}),
                .icon = .plus,
                .label = Vapor.fmtln("Add to {s}", .{column.title()}),
            });
        });
    });
}
