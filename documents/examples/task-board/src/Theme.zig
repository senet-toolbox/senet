//! The colours, for light and dark. `.palette(.tint)` uses one.

const Vapor = @import("vapor");
const Color = Vapor.Types.Color;

pub const ThemeTokens = enum(u8) {
    none,
    text,
    muted,
    line,
    background,
    card,
    tint,
    on_tint,
};

pub const Colors = struct {
    text: Color,
    /// Less important text.
    muted: Color,
    /// Borders and the shadows of cards.
    line: Color,
    background: Color,
    card: Color,
    tint: Color,
    /// Text on the tint.
    on_tint: Color,
};

pub const Light = Colors{
    .text = .hex("#111111"),
    .muted = .hex("#5f5f5a"),
    .line = .hex("#111111"),
    .background = .hex("#f1f0ec"),
    .card = .hex("#ffffff"),
    .tint = .hex("#1f3bff"),
    .on_tint = .hex("#ffffff"),
};

pub const Dark = Colors{
    .text = .hex("#ededea"),
    .muted = .hex("#a09f99"),
    .line = .hex("#4a4a47"),
    .background = .hex("#111111"),
    .card = .hex("#1e1e1d"),
    .tint = .hex("#8b9bff"),
    .on_tint = .hex("#111111"),
};
