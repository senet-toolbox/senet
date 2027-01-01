{#styling}

# Styling

Vapor treats styling like Zig itself: you write no scoping, namespacing or css classes. Just pure Zig code. Vapor generates the classes.

In Vapor, we reconcile the styles, and so everything is deduped and consolidated: elements with the same style share its generated classes.

### Three approaches to styling

1. Builder Pattern
2. Style Structs
3. Inline String Styles

You can also give an element a class of [your own](#class-order).

{#new-approach}

## New approach

Vapor has taken a completely new approach. In the very early stages of Vapor's creation, an entire ui layout algorithm
was built from scratch. The aim of this was to design an ergonomic, simple styling system for developers to work
with. Today, the browser lays out a site, and Vapor's own layout engine lays out a [Mac app](/docs/vapor/concepts/mac-apps). Both use the same styling api.

To center any element in Vapor (including "text")

`.layout = .center` or `.layout(.center)`

Vapor, even exposes it own center element type, `Center()`, which will center any child elements within it.

No more justify-content, or align-items, or text-align. Now instead _.x = .start_,
_.y = .center_ or _.layout = .top_left_.

These are also direction independent, adding _direction = .row_
or _direction = .column_, will still layout elements in y and x axis, correctly, unlike justify-content, and align-items.

{#layout}

### Layout:

- `.center`

- `.left_center`

- `.right_center`

- `.top_left`

- `.top_right`

- `.bottom_left`

- `.bottom_right`

- `.top_center`

- `.bottom_center`

- `.x_even_center`

- `.y_between`

- `.and much more...`

{#two-types-of-styling}

### 3 types of styling in vapor

- **Builder Pattern**

- **Style Structs**

- **Inline String Styles**

{#builder-functions}

## Builder Pattern

For those coming from ios development, builder functions will be familiar to you.

```zig
const Vapor = @import("vapor");
const Box = Vapor.Box;
pub fn render() void {
    Box().layout(.center).spacing(16).padding(.all(20)).children({
        Text("hello there!")
            .hoverScale()
            .font(24, 700, .blue)
            .end();
        Text("...")
            .font(18, 700, .black)
            .end();
        Text("general kenobi")
            .fontStyle(.italic)
            .font(24, 700, .red)
            .end();
    });
}
```

Builder functions are a powerful tool, for creating quick styles, that do not need to be shared across the application.
Keep in mind, Vapor by default does **not support duplicate styles**, the above common styles while instantiated multiple times, during tree
rendering. Will be deduplicated. Instead a reference will be kept for the common styles.

_Think of it as a set of css classes, all being combined optimally, into multiple smaller classes, which are shared across each component._

{#builder-patterns}

### Builder Patterns

- `.layout(Layout)`

- `.spacing(u8)`

- `.padding(Padding)`

- `.direction(Direction)`

- `.font(u8, ?u16, ?Color)`

- `.letterSpacing(f32)`, `.lineHeight(f32)`, in pixels

- `.textTransform(TextTransform)`

- `.overflowWrap(OverflowWrap)`

- `.maxLines(u8)`

- `.pos(Position)`

- `.size(Size)`

- `.width(Sizing)`

- `.height(Sizing)`

- `.minWidth(Sizing)`, `.maxWidth(Sizing)`, `.minHeight(Sizing)`, `.maxHeight(Sizing)`, in `.px` or `.percent`

- `.shrink(bool)`

- `.zIndex(i16)`, 1 or more

- `.blur(u8)`

- `.background(Color)`

- `.border(Border)`

- `.wrap(FlexWrap)`

- `.cursor(Cursor)`

- `.hoverScale()`

- `.hoverText(Color)`

- `.hoverBackground(Color)`

- `.hover(Visual)`

- `.focusVisible(Visual)`

- `.focusRing(Color)`

- `.margin(Margin)`

- `.radius(BorderRadius)`

- `.duration(u32)`

- `.transition(Transition)`

- `.listStyle(ListStyle)`

- `.outline(Outline, ?Color)`

- `.fontStyle(FontStyle)`

- `.resize(Resize)` (TextField, TextArea)

- `.hw(Sizing, Sizing)`

- `.responsive(Platform, ResponsiveStyle)`

- `.hideOn(Platform)`, `.showOn(Platform)`

- `.attribute([]const u8, []const u8)`

- `.ariaLabel([]const u8)`

- `etc...`, see the [API cheat sheet](/docs/vapor/concepts/api#styling-reference)

{#style-struct}

## const Style = struct

The second type of styling in Vapor is the `Style` struct. It contains all the styling properties, and is passed to the
components via the `style(*const Style)` function. This is handy when we have a common style, shared across the application.

### what about .style(&style)?

when using a Style struct, the syntax changes slightly:

```zig
const button_style = Vapor.Style{
    .layout = .center,
    .size = .hw(.px(48), .px(160)),
    .padding = .all(8),
    .visual = .{ .border = .thin(.black), .background = .white },
};

var selected: u32 = 0;

fn select(number: u32) void {
    selected = number;
}

fn render() void {
    // builder chain
    Button(select, .{1}).padding(.all(8)).children({
        Text("one").end();
    });

    // style struct
    Button(select, .{2}).style(&button_style).children({
        Text("two").end();
    });
}
```

we are taking a reference to the `button_style` variable, and passing it to the `.style()` function.

### Overriding a style

Calls chained on the element override its style. Put `.style()` first. Then a call that sets one part of a value, such as `.pl`, `.width`, `.zIndex`, `.radius` or `.duration`, keeps the rest of the style's:

```zig
const card = Vapor.Style{
    .padding = .all(8),
    .size = .hw(.px(120), .px(200)),
    .visual = .{ .background = .white, .border = .thin(.black) },
};

fn render() void {
    Box().style(&card)
        .pl(32)            // 32 on the left, still 8 on the other sides
        .width(.px(320))   // wider, still 120 high
        .radius(.all(8))   // round corners, still a thin black border
        .children({
            Text("hello").end();
        });
}
```

### quick reference

```zig
var text: []const u8 = "";

fn select(_: usize) void {}

fn render() void {
    // leaf elements - use .end()
    Text("hello").end();
    Number(35).end();
    Icon(.motherboard).end();
    Image(.{ .src = "photo.jpg" }).end();
    TextField(.string).bind(&text).end();

    // containers - use .children({})
    Box().children({});
    Center().children({});
    Stack().children({});
    List().children({});
    Button(select, .{3}).children({});
    Link(.{ .url = "/" }).children({});
}
```

```zig
pub fn render() void {
    const text_style: *const Vapor.Style = &.{
        .visual = .{
            .font_size = 24,
            .font_weight = 700,
            .text_color = .red,
        },
    };

    Box().style(text_style).children({
        Text("hello there!").style(text_style).end();
        Text("...").style(&.{
            .visual = .{
                .font_size = 18,
                .font_weight = 700,
                .text_color = .black,
            },
        }).end();
        Text("general kenobi").style(text_style).end();
    });
}
```

{#inline-style}

## .inlineStyle(fmt, .{})

The `.inlineStyle()` function allows you to pass a string of CSS, and apply it to the element. It has no effect in a [Mac app](/docs/vapor/concepts/mac-apps).

```zig
var font_size: u32 = 24;
var font_weight: u32 = 700;
var color: []const u8 = "--tint";
// the format string is comptime, like std.fmt; the arguments can be runtime values
const text_style = "font-size: {d}px; font-weight: {d}; color: rgb(var({s}));";

fn render() void {
    Box().inlineStyle("display: flex; justify-content: center; align-items: center; border-radius: 8px; border: 1px solid rgb(var(--tint)); background: transparent;", .{})
        .children({
        Text("hello there!").end();
    });

    Box().inlineStyle(text_style, .{ font_size, font_weight, color })
        .children({
        Text("hello there!").end();
    });
}
```

{#taking-it-even-further}

### Taking it even further

A Typical CSS styled button requires the following styling

```css
style="display: flex; justify-content: center; align-items: center; border-radius: 8px; border: 1px solid rgb(var(--tint)); background: transparent;"
```

While in Vapor we can do the following,

```zig
const button_style = Vapor.Style{ .layout = .center, .visual = .{ .border = .round(.palette(.tint), .all(8)) } };
```

or...

```text
.layout(.center).border(.round(.palette(.tint), .all(8)))
```

{#structs-are-insanely-powerful}

### Structs are insanely powerful!

As you may have noticed, `Style` is a struct, and has fields, which means it also has methods.
These are some of the methods on it and on the values in it:

- visual `.font(size: u8, weight: ?u16, color: ?Color)`

- visual `.pill(color: Color)`, a thin border with round ends

- visual `.bg(background: Color)`

- visual `.ring(color: Color)`, a 2px focus ring (see [Hover and focus](#hover-and-focus))

- color `.hex(hex_str: []const u8)`

- style `.merge(base: *const Style, override: Style) Style`

- style `.extend(self: *Style, target: Style)`

- padding `.all(n)`, `.xy(x, y)`, `.vertical(n)`, `.horizontal(n)`, or a literal `.{ .top = 8, .left = 12 }`

- size `.hw(height: Sizing, width: Sizing)`

- size `.squarePercent(size: f32)`

- width `.mobileDesktopPercent(mobile: f32, desktop: f32)`

- layer, for `.layer()` and `.layers()`, `.grid(size: u8, thickness: u8, color: Color)`

- layer `.gradient(gradient_type: GradientType, dir: GradientDirection, colors: []const Color)`

- border `.thin(color: Color)`

- border `.round(color: Color, radius: BorderRadius)`

- border `.solid(thickness: BorderThickness, color: Color, radius: BorderRadius)`

- border `.sharp(thickness: BorderThickness, color: Color)`

- and much more...

{#code-block}

### code block

below is a sample code block of various styling options.

```zig
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Button = Vapor.Button;
const Text = Vapor.Text;
const Style = Vapor.Style;

pub fn init() void {
    Vapor.Page(.{ .src = @src() }, samples, null);
}

const common_style = Style{
    .layout = .top_right,
    .size = .{
        .height = .px(120),
    },
    .visual = .{
        .border = .round(.vapor_blue, .all(4)),
    },
    .padding = .all(8),
};

pub const pill_button_base = Style{
    .layout = .center,
    .size = .hw(.px(45), .px(160)),
    .visual = .pill(.hex("#000000")),
    .transition = .{ .duration = 100 },
    .interactive = .{ .hover = .{ .transform = .scale() } },
    .child_gap = 8,
};

// the same pill, with a light border
const light_pill = pill_button_base.merge(.{
    .visual = .pill(.hex("#e1e1e1")),
});

fn clicked() void {
    Vapor.alert("you clicked me!", .{});
}

fn samples() void {
    Box()
        .layer(.dot(0.5, 20, .white))
        .background(.vapor_blue)
        .width(.percent(100))
        .height(.auto)
        .layout(.center)
        .children({
        Text("i like dots!")
            .font(48, 700, .white).fontFamily("montserrat").end();
    });

    Box().style(&common_style).children({
        Text("top right text").fontSize(14).end();
    });

    // the same style, but the chained layout overrides the one in it
    Box().style(&common_style).layout(.top_left).children({
        Text("top left text").fontSize(14).end();
    });

    Button(clicked, .{}).style(&pill_button_base).children({
        Text("click me").fontSize(18).end();
    });

    Button(clicked, .{}).style(&light_pill).children({
        Text("click me").fontSize(18).end();
    });
}
```

@styling_samples

#### extend

The extend function allows you to extend a style with another style. It copies the fields the other style sets onto the original, mutating it in place; it returns nothing.

#### merge

The merge function allows you to merge a style with another style. This creates an entirely new style, and returns the new style.

Both work on whole fields. If the other style has a `.visual`, it replaces the first one's `.visual`, with its background, border and font. Repeat what you want to keep, or chain the change on the element.

Neither copies `aspect_ratio`, `responsive`, `placement`, `anchor`, `target_visual` or `exit_animation`. Both take `show_scrollbar` from the other style unless it is `true` there, so set that one on the element.

{#class-order}

## Your own CSS classes

`.class(name)` gives an element classes from your own stylesheet, and `.classFmt(fmt, args)` formats the name. Separate several with a space.

```zig
Box().class("card").children({
    Text("as card says").end();
});

Box().class("card").padding(.all(8)).children({
    Text("padding 8, whatever card says").end();
});
```

With this in your stylesheet, the first box has a padding of 24px and the second of 8px:

```css
.card { display: grid; padding: 24px; }
```

What wins, from strongest to weakest:

1. `.inlineStyle()`
2. What the element sets itself, chained or in its `.style()`
3. Your class
4. Vapor's defaults: a box is a flex row, nothing has padding or margin, a button has no background or border, and a link no underline

So a class can change a default, such as `display`, without `!important`. It cannot change what the element sets in Zig.

Your classes have no effect in a [Mac app](/docs/vapor/concepts/mac-apps).

{#hover-and-focus}

## Hover and focus

Hover styles are set with `.hover(Visual)`, or the shortcuts `.hoverScale()`, `.hoverBackground(Color)` and `.hoverText(Color)`.

`.focusVisible(Visual)` styles an element while it has keyboard focus (CSS `:focus-visible`). Tabbing to a button shows it, a mouse click does not; a text field shows it however it gets focus.
`.focusRing(color)` is short for `.focusVisible(.ring(color))`: a 2px solid outline, 2px out from the element.

```zig
var query: []const u8 = "";

fn save() void {}

fn render() void {
    Button(save, .{})
        .padding(.all(8))
        .radius(.all(8))
        .hoverBackground(.hex("#e1e1e1"))
        .focusRing(.vapor_blue)
        .children({
            Text("save").end();
        });

    TextField(.string)
        .bind(&query)
        .border(.thin(.hex("#e1e1e1")))
        .focusVisible(.{ .border = .{ .color = .vapor_blue } })
        .end();
}
```

In a `Style`, both live under `.interactive`:

```zig
const link_style = Vapor.Style{
    .interactive = .{
        .hover = .{ .text_color = .vapor_blue },
        .focus_visible = .ring(.vapor_blue),
    },
};
```

For a ring of your own, `Visual` has `.outline`, `.outline_color`, `.outline_width` and `.outline_offset` (in pixels; a negative offset draws it inside).

{#screen-sizes}

## Screen sizes

`.responsive(platform, ResponsiveStyle)` overrides styles on one screen size: `.mobile` is narrower than 768px, `.tablet` 768px and wider, `.desktop` 1024px and wider.
Where they overlap, the wider size's rule wins. An override writes only what it sets: size, padding, margin, layout, direction, gap, wrapping, shrinking, scrolling, aspect ratio and visual styles such as font size.

`.hideOn(platform)` and `.showOn(platform)` hide or show an element by screen size.

```zig
fn openMenu() void {}

fn render() void {
    Button(openMenu, .{}).showOn(.mobile).children({}); // phones only
    Row().showOn(.tablet).children({});                 // the full nav, tablet and wider
    Stack()
        .width(.percent(50))
        .responsive(.mobile, .{ .size = .w(.percent(100)) }) // full width on phones
        .children({});
}
```

These are CSS, so they follow rotation and resizing, and a prerendered page is right on every screen before the app loads.
Prefer them to branching on `Vapor.isMobile()` or `.mobileDesktopPercent(...)`: the static generator always answers those as desktop.

{#attributes}

## Other attributes

`.attribute(name, value)` sets an HTML attribute Vapor has no call for, such as `data-*`, `title` or `inputmode`. It works on every element and on `TextField`, is written in prerendered pages, follows state, and is removed when a render leaves it out.
Call it once per attribute; both strings must last the render (literals, or frame allocations).

```zig
var open: bool = false;
var code: []const u8 = "";

fn render() void {
    Box()
        .attribute("data-state", if (open) "open" else "closed")
        .attribute("title", "Drag to reorder")
        .children({});

    TextField(.string)
        .bind(&code)
        .attribute("inputmode", "numeric")
        .attribute("autocomplete", "one-time-code")
        .end();
}
```

Roles and `aria-*` belong in `.a11y(...)`, which checks them. Event handlers (`on*`), `id`, `class`, `style`, `href` and `src` are refused, as they have their own calls.
