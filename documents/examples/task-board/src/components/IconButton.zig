//! A square button with an icon. `label` says what it does to people who do
//! not see the icon.

const Vapor = @import("vapor");

const Options = struct {
    id: []const u8,
    icon: Vapor.IconTokens,
    label: []const u8,
    filled: bool = false,
    /// Looks as if it does nothing. It can still have the keyboard, so that it
    /// does not lose it when a card reaches the edge of the board.
    disabled: bool = false,
};

/// Calls `onPress` with `args`.
pub fn IconButton(onPress: anytype, args: anytype, options: Options) void {
    Vapor.Button(onPress, args)
        .id(options.id)
        .a11y(Vapor.Accessibility.init().setLabel(options.label).setDisabled(options.disabled))
        .size(.squarePx(34))
        .shrink(false)
        .layout(.center)
        .border(.sharp(.all(1), .palette(.line)))
        .background(if (options.filled) .palette(.tint) else .palette(.card))
        .textColor(if (options.filled) .palette(.on_tint) else .palette(.text))
        .opacity(if (options.disabled) 0.35 else 1)
        .hover(if (options.disabled) .{} else .{ .background = .palette(.text), .text_color = .palette(.background) })
        .focusRing(.palette(.tint))
        .cursor(if (options.disabled) .default else .pointer)
        .children({
        Vapor.Icon(options.icon).fontSize(14).end();
    });
}
