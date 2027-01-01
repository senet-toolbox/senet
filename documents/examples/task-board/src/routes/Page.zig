//! The only page: the columns beside each other, or below each other on a
//! phone.

const std = @import("std");
const Vapor = @import("vapor");
const board = @import("../board.zig");
const Card = @import("../components/Card.zig");
const Column = @import("../components/Column.zig");
const IconButton = @import("../components/IconButton.zig").IconButton;
const Row = Vapor.Row;

pub fn init() void {
    Vapor.Page(.{ .route = "/" }, render, null);
}

fn render() void {
    Vapor.Stack()
        .size(.full)
        .background(.palette(.background))
        .responsive(.mobile, .{ .size = .{ .width = .percent(100), .height = .auto } })
        .children({
        Row()
            .width(.percent(100))
            .shrink(false)
            .layout(.x_between_center)
            .padding(.all(16))
            .border(.bottom(1, .palette(.line)))
            .children({
            Vapor.Heading(1, "Task board").font(26, 300, .palette(.text)).end();
            IconButton(Vapor.lib.toggleTheme, .{}, .{ .id = "theme", .icon = .theme, .label = "Light or dark" });
        });
        Row()
            .id("columns")
            .width(.percent(100))
            .height(.expand)
            .layout(.top_left)
            .responsive(.mobile, .{ .direction = .column })
            .children({
            for (std.enums.values(board.Column)) |column| Column.render(column);
        });
        Card.renderDragged();
    });
}
