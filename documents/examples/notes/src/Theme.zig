//! The colours, for light and dark. `.palette(.tint)` uses one.

const Vapor = @import("vapor");
const Color = Vapor.Types.Color;

pub const ThemeTokens = enum(u8) {
    none,
    text,
    muted,
    line,
    background,
    panel,
    tint,
    on_tint,
};

pub const Colors = struct {
    text: Color,
    /// Less important text.
    muted: Color,
    /// Borders.
    line: Color,
    background: Color,
    /// Behind the list.
    panel: Color,
    tint: Color,
    /// Text on the tint.
    on_tint: Color,
};

pub const Light = Colors{
    .text = .hex("#111111"),
    .muted = .hex("#5f5f5a"),
    .line = .hex("#111111"),
    .background = .hex("#ffffff"),
    .panel = .hex("#f1f0ec"),
    .tint = .hex("#ff5a1f"),
    .on_tint = .hex("#111111"),
};

pub const Dark = Colors{
    .text = .hex("#ededea"),
    .muted = .hex("#a09f99"),
    .line = .hex("#4a4a47"),
    .background = .hex("#111111"),
    .panel = .hex("#1a1a19"),
    .tint = .hex("#ff6a33"),
    .on_tint = .hex("#111111"),
};
