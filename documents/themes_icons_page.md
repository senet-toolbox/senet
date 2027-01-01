{#theme-and-icons}

# Theme and Icons

Vapor includes its own theming and icon system. You list the icons you use from an icon font, such as Bootstrap Icons, in your own icon set. It is passed during compilation, giving you auto-completion and type-safety benefits.

Each Vapor application comes with a `config.zig` file and a `Theme.zig` file. A new app has the color tokens `none`, `text`, `background` and `tint`, and the icon `motherboard`. This page's samples use more of them: those shown under [Defining Theme Colors](#theme-system) and [Defining Icons](#icon-system).

---

{#theme-system}

## Theme System

The theme system provides type-safe color tokens that can be referenced throughout your application. Colors are defined once and accessed via the `.palette()` function, ensuring consistency and making theme changes trivial.

### Defining Theme Colors

```zig
// Theme.zig
const std = @import("std");
const Vapor = @import("vapor");
const Color = Vapor.Types.Color;

pub const Mode = enum(u8) {
    light,
    dark,
};

pub const ThemeTokens = enum(u8) {
    tint,
    border_color,
    text_color,
    background,
    primary,
    secondary,
};

pub const Colors = struct {
    tint: Color,
    border_color: Color,
    text_color: Color,
    background: Color,
    primary: Color,
    secondary: Color,
};

pub const Light = Colors{
    .tint = .hex("#002bff"),
    .border_color = .hex("#262626"),
    .text_color = .hex("#212121"),
    .background = .white,
    .primary = .rgba(255, 255, 255, 1),
    .secondary = .rgba(0, 0, 0, 1),
};

pub const Dark = Colors{
    .tint = .hex("#F2FF00"),
    .border_color = .hex("#27272a"),
    .text_color = .hex("#EAEAEA"),
    .background = .hex("#0F0F0F"),
    .primary = .rgba(0, 0, 0, 1),
    .secondary = .rgba(255, 255, 255, 1),
};

pub var mode: Mode = .light;

pub export fn setTheme(new_mode: Mode) void {
    mode = new_mode;
}

pub fn toggleTheme() void {
    mode = switch (mode) {
        .dark => .light,
        .light => .dark,
    };
    Vapor.lib.store("theme", @tagName(mode));
    Vapor.lib.toggleTheme();
}
```

{#using-theme-colors}

### Using Theme Colors

Reference theme colors in your styles using `.palette()`:

```zig
pub fn render() void {
    Box()
        .background(.palette(.background))
        .border(.thin(.palette(.border_color)))
        .font(16, 500, .palette(.text_color))
        .children({
        Text("In the theme's colors").end();
    });
}
```

When the theme mode changes, all components using `.palette()` automatically update to reflect the new colors.

{#registering-themes}

### Registering Themes

Before using theme colors, you must register your themes globally using `Vapor.setGlobalStyleVariables()`. This is typically done in your application's entry point:

```zig
const Vapor = @import("vapor");
const Theme = @import("theme");

pub export fn init() void {
    Vapor.init(.{});
    // Global style variables
    Vapor.setGlobalStyleVariables(.{
        .themes = &[_]Vapor.ThemeDefinition{
            Vapor.ThemeDefinition{ .name = "light", .theme = Theme.Light, .default = true },
            Vapor.ThemeDefinition{ .name = "dark", .theme = Theme.Dark },
        },
    });

    // ... rest of your application
}
```

The `ThemeDefinition` struct takes:

- **`name`**: `"light"` or `"dark"`
- **`theme`**: The `Colors` struct containing your color definitions
- **`default`**: Set to `true` for the light theme, which is active unless the dark one is turned on

Register these two. `Vapor.lib.toggleTheme()` switches between the default theme and the one named `dark`; themes with other names are never shown.

On a first visit the theme follows the system: a visitor whose system is dark starts with `dark`. After that it is the one they chose last, which the browser remembers.

{#color-formats}

### Color Formats

Vapor supports multiple color formats. In `Theme.zig`, use the opaque ones: a theme color loses its alpha, and cannot be a `.palette` itself. To make one see-through, use `.transparentize` where you use the color.

```text
.hex("#FF5733")           // Hex string; also #rgb, #rgba and #rrggbbaa
.rgba(255, 87, 51, 1)     // Red, green, blue (0-255), alpha (0-1)
.rgb(255, 87, 51)         // Without alpha
.white                    // Named colors
.transparent              // Transparent
.palette(.text_color)     // Theme token reference
.transparentize(.palette(.tint), 0.5)   // A color at half strength
```

---

{#fonts}

## Fonts

List the font files of your app once, in `init`, after `Vapor.init`. `template.html` then needs no `@font-face`, Google Fonts link or icon stylesheet, and a Mac app uses the same list.

```zig
pub export fn init() void {
    Vapor.init(.{});
    Vapor.setFonts(.{
        // For texts without a `.fontFamily`
        .body = "Inter, sans-serif",
        // The font of icons with a `letter`
        .icons = "bootstrap-icons",
        .files = &.{
            // A variable font has all its weights in one file
            .{ .family = "Inter", .src = "/assets/fonts/Inter.woff2", .weight = 100, .max_weight = 900 },
            .{ .family = "Barlow", .src = "/assets/fonts/Barlow-Bold.woff2", .weight = 700 },
            .{ .family = "Barlow", .src = "/assets/fonts/Barlow-Italic.woff2", .italic = true },
            .{ .family = "bootstrap-icons", .src = "/assets/fonts/bootstrap-icons.woff2" },
        },
    });
}
```

Put the files in `assets/fonts/`. Each entry is one file:

- **`family`**: What `.fontFamily` calls it
- **`src`**: Its path on the site (`.woff2`, `.woff`, `.ttf` or `.otf`)
- **`weight`**: 100 to 900, 400 if left out. For a variable font, the lightest it has
- **`max_weight`**: The heaviest a variable font has
- **`italic`**: `true` for an italic file

Then use a family by its name:

```zig
Text("In Barlow").fontFamily("Barlow").fontWeight(700).end();
```

A browser loads a file when a text first uses it, and shows the next font of the family until then. To have one from the start, add this to the head of `template.html`:

```html
<link rel="preload" as="font" type="font/woff2" href="/assets/fonts/Inter.woff2" crossorigin>
```

A Mac app needs the files built in, with `.files = &.{"assets/fonts"}` in its build: see [Mac apps](/docs/vapor/concepts/mac-apps).

---

{#icon-system}

## Icon System

The icon system gives names to the icons of an icon font. The whole font is loaded, however few of its icons you use.

### Defining Icons

```zig
// config.zig
pub const IconTokens = struct {
    web: ?[]const u8 = null,
    letter: ?[]const u8 = null,

    pub const home = IconTokens{ .letter = "\u{f425}" };
    pub const search = IconTokens{ .letter = "\u{f52a}" };
    pub const check = IconTokens{ .web = "bi bi-check" };
};
```

Each icon token has one of these:

- **`letter`**: The icon's letter in the font given as `.icons` to [Vapor.setFonts](#fonts). It works on a site and in a [Mac app](/docs/vapor/concepts/mac-apps). The font's own stylesheet has its code, such as `f425` for `.bi-house`; write it as a Zig unicode escape, as above.
- **`web`**: The icon's CSS classes, for a font whose stylesheet is in `template.html`. A new app uses this, with Bootstrap Icons. A Mac app then needs the stylesheet too, as `icon_css`.

With both, `letter` is used.

### Using Icons

Display icons with `Icon()`:

```zig
Icon(.search).end();

Icon(.home).style(&.{
    .visual = .{ .font_size = 24 },
}).end();
```

### Styling Icons

Icons accept the same styling system as other components:

```zig
Icon(.check).style(&.{
    .visual = .{
        .font_size = 16,
        .text_color = .palette(.tint),
    },
    .margin = .all(8),
}).end();
```

---

{#complete-example}

## Complete Example

Here's an example App combining theme colors, fonts and icons:

```zig
const Vapor = @import("vapor");
const Theme = @import("theme");
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;
const Icon = Vapor.Icon;

pub export fn init() void {
    Vapor.init(.{});
    // Register themes
    Vapor.setGlobalStyleVariables(.{
        .themes = &[_]Vapor.ThemeDefinition{
            Vapor.ThemeDefinition{ .name = "light", .theme = Theme.Light, .default = true },
            Vapor.ThemeDefinition{ .name = "dark", .theme = Theme.Dark },
        },
    });
    // The font of the icons
    Vapor.setFonts(.{
        .icons = "bootstrap-icons",
        .files = &.{.{ .family = "bootstrap-icons", .src = "/assets/fonts/bootstrap-icons.woff2" }},
    });

    Vapor.Page(.{ .route = "/" }, App, null);
}

fn App() void {
    Box()
        .width(.percent(100))
        .height(.px(60))
        .padding(.all(16))
        .background(.palette(.background))
        .border(.round(.palette(.border_color), .all(8)))
        .layout(.x_between_center)
        .children({

        // Left side with icon and text
        Box()
            .layout(.left_center)
            .spacing(12)
            .children({
            Icon(.home)
                .font(20, 400, .palette(.tint))
                .end();
            Text("Welcome to Vapor")
                .font(18, 500, .palette(.text_color))
                .end();
        });

        // Theme toggle button
        Button(Theme.toggleTheme, .{})
            .padding(.xy(12, 8))
            .background(.palette(.primary))
            .border(.round(.palette(.border_color), .all(6)))
            .pointer()
            .children({
            Text("Light / dark")
                .font(16, 400, .palette(.text_color))
                .end();
        });
    });
}
```

---

{#benefits-over-external-libraries}

## Benefits Over External Libraries

| Feature         | External Libraries | Vapor Icons             |
| --------------- | ------------------ | ----------------------- |
| Type safety     | ❌ String-based    | ✅ Compile-time checked |
| Auto-completion | ❌ None            | ✅ Full IDE support     |
| Typo protection | ❌ Silent failures | ✅ Compile errors       |
| Cross-platform  | ❌ Web-only        | ✅ Web and Mac apps     |
