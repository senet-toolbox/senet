//! A square button with an icon. `label` says what it does to people who do
//! not see the icon.

const Vapor = @import("vapor");

const Options = struct {
    id: []const u8,
    icon: Vapor.IconTokens,
    label: []const u8,
    filled: bool = false,
};

pub fn IconButton(onPress: fn () void, options: Options) void {
    Vapor.Button(onPress, .{})
        .id(options.id)
        .ariaLabel(options.label)
        .size(.squarePx(36))
        .shrink(false)
        .layout(.center)
        .border(.sharp(.all(1), .palette(.line)))
        .background(if (options.filled) .palette(.tint) else .transparent)
        .textColor(if (options.filled) .palette(.on_tint) else .palette(.text))
        .hover(.{ .background = .palette(.text), .text_color = .palette(.background) })
        .focusRing(.palette(.tint))
        .pointer()
        .children({
        Vapor.Icon(options.icon).fontSize(15).end();
    });
}
