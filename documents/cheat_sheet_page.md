{#vapor-api-cheatsheet}

# Vapor API Cheat Sheet

#### Quick reference for building UIs with Vapor's Zig-powered WebAssembly framework.

The samples use the theme colors `.text`, `.background` and `.tint` and the icon `.motherboard`, which every new app has. Yours are in `Theme.zig` and `config.zig`: see [Theme and Icons](/docs/vapor/concepts/theme-and-icons). Blocks that list calls starting with a dot show what you can chain on an element.

---

{#imports-and-setup}

## Imports & Setup

```zig
const std = @import("std");
const Vapor = @import("vapor");

// Core Components
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;
const Stack = Vapor.Stack;
const Center = Vapor.Center;
const Icon = Vapor.Icon;
const TextField = Vapor.TextField;
const TextArea = Vapor.TextArea;
const Label = Vapor.Label;
const Link = Vapor.Link;
const Image = Vapor.Image;
const List = Vapor.List;
const ListItem = Vapor.ListItem;
const TextFmt = Vapor.TextFmt;
const Spacer = Vapor.Spacer;
const Row = Vapor.Row;
const Collapse = Vapor.Collapse;

// Builder(state) is kept for source compatibility: every state type
// returns the same builder as Box(), Text(), ...
const Static = Vapor.Builder(.static);

// Hooks
const HooksCtx = Vapor.Hooks;

// Utilities
const Animation = Vapor.Animation;
```

---

{#application-initialization}

## Application Initialization

```zig
// main.zig
export fn init() void {
    Vapor.init(.{});

    // Register routes
    Vapor.Page(.{ .route = "/" }, Home, null);
    Vapor.Page(.{ .route = "/about" }, About, deinit);
}

fn Home() void {
    Text("Hello Vapor!").end();
}

fn About() void {
    Text("About Page").end();
}

fn deinit() void {
    // Called when navigating away
}
```

---

{#state-management}

## State Management

### Basic State (Outside Render)

```zig
const Item = struct { name: []const u8 };

// State lives OUTSIDE render function
var counter: i32 = 0;
var text: []const u8 = "Hello";
var items: []const Item = &.{};

fn multiply(multiplier: i32) void {
    counter = counter * multiplier;
}

fn render() void {
    // UI declaration runs every update
    Text(counter).end();
    Button(multiply, .{2}).children({
        Text("Click").end();
    });
}
```

{#component-patterns}

## Component Patterns

### Global Component (Shared State)

```zig
// components/Counter.zig
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;

var count: i32 = 0;

fn increment() void { count += 1; }
fn decrement() void { count -= 1; }

pub fn render() void {
    Box().layout(.center).spacing(16).children({
        Button(decrement, .{}).children({ Text("-").end(); });
        Text(count).font(24, 700, .palette(.text)).end();
        Button(increment, .{}).children({ Text("+").end(); });
    });
}
```

### Instance Component (Independent State)

```zig file:Counter.zig
// components/Counter.zig
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;

const Counter = @This();
count: i32 = 0,

fn increment(counter: *Counter) void {
    counter.count += 1;
}

fn decrement(counter: *Counter) void {
    counter.count -= 1;
}

pub fn render(counter: *Counter) void {
    Box().layout(.center).spacing(16).children({
        Button(decrement, .{counter}).children({ Text("-").end(); });
        Text(counter.count).font(24, 700, .palette(.text)).end();
        Button(increment, .{counter}).children({ Text("+").end(); });
    });
}
```

```zig
// A page that uses it
const Counter = @import("Counter.zig");

var my_counter: Counter = .{};

fn render() void {
    my_counter.render();
}
```

### Function Component (Generic/Comptime)

```zig
pub fn Counter(comptime T: type, initial_value: T) type {
    return struct {
        var count: T = initial_value;

        fn increment() void { count += 1; }
        fn decrement() void { count -= 1; }

        pub fn render() void {
            Box().layout(.center).spacing(16).children({
                Button(decrement, .{}).children({ Text("-").end(); });
                Text(count).font(24, 700, .palette(.text)).end();
                Button(increment, .{}).children({ Text("+").end(); });
            });
        }
    };
}

// Usage
const i32_counter = Counter(i32, 0);
const u64_counter = Counter(u64, 100);
```

---

{#core-components}

## Core Components

### Text

```zig in:cheat_sheet-elements
Text("Hello World").end();
Text(counter).end();                           // Numbers, from a typed variable
Text(enum_value).end();                        // Enums
Text(text_variable).end();                     // Strings
Number(35).end();                              // A literal number

// Styled
Text("Styled")
    .font(18, 700, .palette(.text))            // size, weight, color
    .fontFamily("Montserrat")
    .ellipsis(.dot)                            // Truncation
    .end();
```

### TextFmt (Formatted Text)

```zig in:cheat_sheet-elements
TextFmt("Count: {d}", .{counter}).end();
TextFmt("Hello {s}!", .{name}).end();
TextFmt("Page {d}/{d}", .{ current, total }).end();
```

### Box (Container)

```zig
Box().children({
    Text("Child 1").end();
    Text("Child 2").end();
});

// Styled Box
Box()
    .layout(.center)
    .direction(.column)
    .spacing(16)
    .padding(.all(20))
    .background(.palette(.background))
    .border(.round(.palette(.text), .all(8)))
    .children({});

// Styled Box with style struct
Box()
    .style(&.{
        .visual = .{
            .background = .palette(.background),
            .border = .thin(.palette(.text)),
        },
    }).children({});
```

### Stack (Vertical Container)

```zig
Stack()
    .spacing(8)
    .width(.percent(100))
    .children({
        Text("Item 1").end();
        Text("Item 2").end();
    });
```

### Center

```zig
Center()
    .height(.percent(100))
    .children({
        Text("Centered Content").end();
    });
```

### Row

A flex container laid out as a row. Same as `Box`.

```zig
Row().spacing(8).children({
    Text("Left").end();
    Text("Right").end();
});
```

### Collapse

A box that animates open to its content's height and shut to nothing (150ms). Shut, its content leaves the tab order and screen readers. Builder calls style the content, so padding folds away too.

```zig in:cheat_sheet-elements
Collapse(question.is_open)
    .padding(.all(12))
    .children({
        Text(question.answer).end();
    });
```

### Button

```zig
var saved: bool = false;
var selected: usize = 0;

fn save() void {
    saved = true;
}

fn select(index: usize) void {
    selected = index;
}

fn render() void {
    // Simple button
    Button(save, .{}).children({
        Text("Click Me").end();
    });

    // Pass data to the handler
    Button(select, .{3}).children({
        Text("Third").end();
    });

    // Styled button
    Button(save, .{})
        .padding(.xy(24, 12))
        .background(.palette(.tint))
        .border(.round(.transparent, .all(8)))
        .cursor(.pointer)
        .hoverScale()
        .children({
            Text("Save").font(16, 600, .white).end();
        });
}
```

The second argument is a tuple of what the handler receives:

```text
Button(save, .{})              // save takes no arguments: pass an empty tuple
Button(select, .{index})       // select receives index
Button(move, .{ from, to })    // move receives both
SubmitButton()                 // submits the enclosing Form

Button(save)                   // ❌ does not compile: the tuple is required
```

### TextField

Bind it to a variable outside the render function:

```zig
var input_text: []const u8 = "";

fn render() void {
    TextField(.string)
        .bind(&input_text)
        .placeholder("Enter text...")
        .width(.percent(100))
        .padding(.all(12))
        .border(.round(.palette(.text), .all(8)))
        .end();
}
```

The input types:

```text
TextField(.string)     // Text
TextField(.int)        // Numbers
TextField(.float)      // Decimal numbers
TextField(.password)   // Password
TextField(.email)      // Email
TextField(.telephone)  // Phone number
TextField(.date)       // Date
TextField(.radio)      // Radio button
TextField(.file)       // File picker
```

### TextField Methods

A text field takes the usual styling calls (size, spacing, border, font, background), but not `.hover`, `.transition`, `.responsive`, `.showOn`, `.hidden`, `.minWidth`, `.maxWidth`, `.maxLines` or `.onDestroy`. Put those on a `Box` around it.

```text
.bind(&value)                         // Two-way binding
.val(&value)                          // Show a value, no write-back
.valStr("initial")                    // Initial text, not kept in sync
.placeholder("Search...")
.config(.{ .min = 2, .max = 64 })     // Length limits (.string, .int)
.required(true)                       // .radio only so far
.fieldName("email")                   // Name a Form submits it under
.attribute("inputmode", "numeric")    // Any HTML attribute
.attribute("autocomplete", "email")
.caret(.{ .type = .line, .color = .palette(.tint) })
.resize(.none)                        // .none, .both, .horizontal, .vertical
.focusRing(.palette(.tint))           // Ring while focused
.focus()                              // Focus once on the page
```

### TextField Events

```zig
var text: []const u8 = "";
var user_id: u32 = 7;

fn render() void {
    // Basic binding
    TextField(.string)
        .bind(&text)
        .end();

    // With change handler
    TextField(.string)
        .bind(&text)
        .onChange(handleChange, .{})
        .end();

    // With keyboard events (e.g., submit on Enter)
    TextField(.string)
        .bind(&text)
        .onEvent(.keydown, handleKeyDown, .{})
        .end();

    // With context: your arguments come first, the event last
    TextField(.string)
        .bind(&text)
        .onEvent(.keydown, handleKeyDownFor, .{user_id})
        .end();
}

fn handleChange(evt: *Vapor.Event) void {
    std.log.debug("Text changed to: {s}", .{evt.text()});
}

fn handleKeyDown(evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Enter")) {
        evt.preventDefault();
        std.log.debug("Submit {s}", .{text});
    }
}

fn handleKeyDownFor(id: u32, evt: *Vapor.Event) void {
    if (std.mem.eql(u8, evt.key(), "Enter")) {
        std.log.debug("Submit {s} for {d}", .{ text, id });
    }
}
```

### Common TextField Events

| Event                         | Trigger              | Use Case                   |
| ----------------------------- | -------------------- | -------------------------- |
| `.onChange(fn, .{})`          | Text content changes | Validation, live search    |
| `.onEvent(.keydown, fn, .{})` | Key pressed          | Submit on Enter, shortcuts |
| `.onKeyDown(fn)`              | Key pressed          | Same, without args         |
| `.onEvent(.focus, fn, .{})`   | Field gains focus    | Show suggestions           |
| `.onEvent(.blur, fn, .{})`    | Field loses focus    | Validate on blur           |
| `.onFocus(fn)`, `.onBlur(fn)` | Focus gained / lost  | Same, without args         |
| `.onScroll(fn, .{})`          | Field scrolls        | Sync a line-number gutter  |

### TextArea

```zig
TextArea()
    .width(.percent(100))
    .height(.px(200))
    .padding(.all(12))
    .border(.round(.palette(.text), .all(8)))
    .resize(.none)
    .end();
```

### Link

```zig
Link(.{ .url = "/about" }).children({
    Text("Go to About").end();
});

// External link
Link(.{ .url = "https://ziglang.org" })
    .textDecoration(.none)
    .children({
        Text("Visit Zig").end();
    });

// Accessible name (aria-label)
Link(.{ .url = "/", .aria_label = "Home" }).children({
    Icon(.motherboard).end();
});
```

### RedirectLink

A link that always loads the page from the server, also within your site. `Link` changes the route without a page load.

```zig
RedirectLink(.{ .url = "/about" }).children({
    Text("go to about").end();
});
```

### Image

```zig
Image(.{ .src = "/images/logo.png" })
    .width(.px(200))
    .height(.px(100))
    .border(.round(.transparent, .all(8)))
    .end();

// With alternative text
Image(.{ .src = "/images/logo.png", .alt = "Vapor logo" }).end();
```

### Icon

```zig
Icon(.motherboard).end();
Icon(.motherboard).font(24, 300, .palette(.tint)).end();
Icon(.motherboard).font(16, 700, .white).end();
```

### List & ListItem

```zig in:cheat_sheet-elements
List()
    .direction(.column)
    .spacing(8)
    .listStyle(.none)                          // .disc, .decimal, .square, ...
    .children({
        for (items) |item| {
            ListItem().children({
                Text(item.name).end();
            });
        }
    });
```

### Spacer

```zig
Spacer(32).end();
```

### Divider

A bar `w` pixels wide that fills the available height. It has no colour until you give it one.

```zig
Divider(1).background(.palette(.tint)).end();
```

### Svg

Svg embeds the svg string into the tree, this is useful for small svg elements, but is not recommended for large svg files.
You can use the `.override` flag to force the svg to be inserted into the tree.

```zig in:cheat_sheet-elements
Svg(.{ .svg = svg_string }).end();
Svg(.{ .svg = large_svg, .override = true }).end();   // Allow over 2 KB

// SVG colours
Svg(.{ .svg = svg_string })
    .fill(.palette(.tint))
    .stroke(.palette(.text))
    .end();
```

### Graphic

Graphic is essentially the same as Svg, except it will lazy load the svg, this is especially useful for large svg files.

```zig
Graphic(.{ .src = "/assets/logo.svg" }).end();
```

### Section

A `<section>`, laid out as a column.

```zig
Stack()
    .spacing(8)
    .width(.percent(100))
    .layout(.center)
    .children({
        Text("Section 1").font(24, 700, .palette(.text)).end();
        Section().children({
            Text("Section 2").font(24, 700, .palette(.text)).end();
            Text("Section 3").font(24, 700, .palette(.text)).end();
        });
    });
```

### Form

`evt.formData` copies the fields into a struct. Give it the fields' names, in the order they have on the page. `SubmitButton` submits the form; a plain `Button` does not.

```zig
const Login = struct {
    email: []const u8 = "",
    password: []const u8 = "",
};

fn onSubmit(evt: *Vapor.Event) void {
    const empty: Login = .{};
    if (evt.formData(&empty)) |login| {
        std.log.debug("Log in {s}", .{login.email});
    }
}

fn render() void {
    Form(onSubmit, .{}).children({
        TextField(.email)
            .fieldName("email")
            .placeholder("Email")
            .width(.percent(100))
            .end();
        TextField(.password)
            .fieldName("password")
            .placeholder("Password")
            .width(.percent(100))
            .end();
        SubmitButton().children({
            Text("Submit").end();
        });
    });
}
```

### Video

```zig
Video(&.{   // a pointer that outlives the render
    .src = "/assets/video.mp4",
    .autoplay = true,
    .muted = true,
    .loop = true,
    .lazy = true,
}).end();
```

### HTML

Embeds the html or text directly. Nothing is escaped, so never pass it text from a user.

```zig
Html(
    \\<strong style="color: rgb(var(--tint))">This</strong>
    \\is raw HTML.
).end();
```

### Anchor

Anchors allow you to position elements relative to other elements (tooltips, popovers, dropdowns). An anchor name links the source element (`.anchorSource`) to the positioned target (`Anchor`).

```zig
const anchor_name = "myAnchor";
var open: bool = false;

fn show(_: *Vapor.Event) void {
    open = true;
}

fn hide(_: *Vapor.Event) void {
    open = false;
}

fn render() void {
    // The source: what the other element is placed next to
    Box()
        .onEvent(.pointerenter, show, .{})
        .onEvent(.pointerleave, hide, .{})
        .anchorSource(anchor_name)
        .children({
            Text("Hover me").end();
        });

    // The target
    if (open) {
        Anchor(anchor_name)
            .placement(.top)
            .children({
                Text("My tooltip").end();
            });
    }
}
```

### Code

```zig in:cheat_sheet-elements
Code("const x = 42;").end();
Code(counter).end();           // A typed integer, not a literal number

// Styled
Code("npm install vapor")
    .padding(.xy(8, 4))
    .border(.round(.palette(.text), .all(4)))
    .fontSize(14)
    .end();
```

### Table

```zig in:cheat_sheet-elements
Table().children({
    TableHead().children({
        TableRow().children({
            TableHeader().children({ Text("Name").end(); });
        });
    });
    TableBody().children({
        for (items) |row| {
            TableRow().children({
                TableCell().children({ Text(row.name).end(); });
            });
        }
    });
});
```

### Layer

Renders a container into a top-level layer (`.tooltip`, `.popover`, `.modal`, `.toast`) so it stacks above the page. It moves into the page element with id `layer-<name>`; without one, it renders in place.

```zig
Layer(.modal).children({
    Text("Above everything").end();
});
```

### Iframe & FieldSet

```zig
var name: []const u8 = "";

fn render() void {
    Iframe("/playground.html").id("playground-frame").end();

    FieldSet().children({
        TextField(.string).bind(&name).fieldName("name").end();
    });
}
```

### Null

This inserts an element, but does not render it, for example if you want to conditionally render an element, since
the tree and identification of the element in the ui is depth and breadth based, removing the element will affect the ids
for example [A, B, C] will get [1,2,3] for ids, but if you remove B, the ids will be [1,2] and the tree will be [A,C]

so now it looks like every element has shifted positions, this means that all the elements will need to be rerendered.

Using Null will prevent this by substituting the element with a ghost element, so then it is [A, Null, C] and the ids will be [1,2,3].

A Null is not inserted into the DOM.

```zig
Null();   // Returns nothing: no .end()
```

`Null` is used in special circumstances, and is typically not needed. A simple solution to the above problem is to just have a wrapper element around the conditional element.

```zig in:cheat_sheet-elements
Box().children({
    if (is_ready) {
        Text("Hello").end();
    }
});

// Instead of
if (is_ready) {
    Text("Hello").end();
} else {
    Null();
}
```

---

{#styling-reference}

## Styling Reference

### Layout

```text
.layout(.center)              // Center both axes
.layout(.left_center)         // Left horizontal, center vertical
.layout(.right_center)        // Right horizontal, center vertical
.layout(.top_left)            // Top left corner
.layout(.top_right)           // Top right corner
.layout(.top_center)          // Top center
.layout(.bottom_left)         // Bottom left corner
.layout(.bottom_right)        // Bottom right corner
.layout(.bottom_center)       // Bottom center
.layout(.x_between_center)    // Space between, center vertical
.layout(.x_even_center)       // Space evenly, center vertical
.layout(.y_between)           // Vertical space between
.center()                     // Same as .layout(.center)
```

### Sizing

```text
.width(.px(200))              // Fixed pixels
.width(.percent(100))         // Percentage
.width(.fit)                  // Fit content
.width(.expand)               // Flex expand
.width(.full)                 // 100%
.height(.px(100))
.height(.percent(50))
.height(.auto)

// 240px, and a share of the room left over
.width(.growFrom(240))
.width(.growShare(2, 220))    // 2 parts of it, from 220px
.width(.growFromContent)      // From the content's width
.shrink(false)                // Never smaller than its size

// Limits (.px and .percent only), beside .width and .height
.minWidth(.px(200))
.maxWidth(.percent(100))
.minHeight(.px(100))
.maxHeight(.percent(50))

// Shorthand
.hw(.px(100), .px(200))       // height, width
.size(.full)                  // width & height 100%
.size(.squarePx(100))         // Square 100x100
.size(.hw(.px(100), .percent(100)))
```

### Spacing & Padding

```text
.spacing(16)                  // Gap between children
.padding(.all(20))            // All sides
.padding(.horizontal(16))     // Left & right
.padding(.vertical(12))       // Top & bottom
.padding(.xy(20, 10))         // left & right 20, top & bottom 10
.padding(.{ .left = 12, .top = 4 })   // Named sides
.margin(.all(8))
.margin(.{ .bottom = 16 })            // Bottom only
.margin(.{ .top = 16 })               // Top only
.margin(.{ .left = 8 })               // Left only
.margin(.{ .right = 8 })              // Right only

// One side, keeping the others (set after .padding/.margin)
.pl(8)  .pr(8)  .pt(8)  .pb(8)        // Padding left/right/top/bottom
.padX(16)  .padY(8)                   // Padding left & right / top & bottom
.mt(8)  .mb(8)  .ml(8)  .mr(8)        // Margin (negative allowed)
.mx(16)  .my(8)                       // Margin left & right / top & bottom
```

### Direction & Wrapping

```text
.direction(.row)              // Horizontal (default)
.direction(.column)           // Vertical
.wrap(.wrap)                  // Allow wrapping
.wrap(.nowrap)                // No wrapping
```

### Colors & Backgrounds

```text
// Colors
.palette(.text)               // Theme color
.palette(.tint)
.palette(.background)
.hex("#FF5733")               // Hex color
.rgba(255, 87, 51, 1)         // RGBA, alpha 0 to 1
.rgb(255, 87, 51)             // RGB
.white
.black
.transparent
.transparentize(.palette(.tint), 0.5)  // Semi-transparent

// Backgrounds
.background(.palette(.background))
.background(.hex("#F5F5F5"))
.background(.transparent)
.background(.transparentize(.palette(.tint), 0.5))  // Semi-transparent
.layer(.grid(14, 1, .palette(.tint)))
.layer(.dot(0.5, 20, .white))
```

### Borders

```text
.border(.none)
.border(.thin(.palette(.text)))
.border(.round(.palette(.text), .all(8)))
.border(.solid(.all(2), .palette(.tint), .all(12)))
.border(.bottom(1, .palette(.text)))           // thickness, color
.border(.top(1, .palette(.text)))
.borderStyle(.dashed)                          // keeps thickness & color
.radius(.all(8))                               // keeps the other settings
```

### Shadows

```text
.shadow(.card(.hex("#00000033")))
.shadow(.glow(30, .transparentize(.black, 0.1)))
.shadow(.dropShadow(0, 4, 6, 2, .transparentize(.black, 0.05)))  // x, y, blur, spread
```

### Typography

Load your fonts with `Vapor.setFonts`: see [Fonts](/docs/vapor/concepts/theme-and-icons#fonts).

```text
.font(16, 400, .palette(.text))        // size, weight, color
.font(24, 700, null)                   // Inherit color
.fontSize(18)
.fontWeight(700)
.fontFamily("Montserrat")
.textDecoration(.none)
.textDecoration(.underline)
.noDecoration()                        // Same as .textDecoration(.none)
.bold()                                // Weight 700
.fontStyle(.italic)
.textColor(.white)
.textTransform(.uppercase)
.letterSpacing(-0.5)                   // Pixels
.lineHeight(22.5)                      // Pixels
.overflowWrap(.anywhere)               // Where a long word may break
.maxLines(3)                           // Cut off after 3 lines, with an ellipsis
```

### Positioning

```text
.pos(.relative)
.pos(.absolute)
.pos(.fixed)
.pos(.tl(.px(0), .px(0), .absolute))   // top, left, position
.pos(.tr(.px(0), .px(0), .absolute))   // top, right, position
.pos(.full(.fixed))                    // All four sides at 0
.pos(.{ .type = .absolute, .top = .px(0), .right = .px(0) })
.zIndex(100)                           // 1 or more; 0 and below are ignored
```

### Interactivity

```text
.cursor(.pointer)
.cursor(.default)
.pointer()                             // Same as .cursor(.pointer)
.hoverScale()
.hoverBackground(.palette(.tint))
.hoverText(.white)
.hover(.{
    .background = .palette(.tint),
    .text_color = .white,
    .transform = .scaleDecimal(1.1),
})
.hoverTarget("icon", .{ .text_color = .white })  // Styles descendants with .class("icon")
.focusVisible(.{ .background = .palette(.tint) })  // Keyboard focus (:focus-visible)
.focusRing(.palette(.tint))            // .focusVisible(.ring(color)): 2px ring, 2px out
.duration(200)                         // Transition duration (ms); animates the look only
```

### Transitions

`.duration(ms)`, or a `.transition(...)` that names no property, animates how an element looks (colours, opacity, shadow, corners, transform, filters), not its size, position or spacing. Name what should animate:

```text
.transition(.{ .properties = &.{ .look, .width }, .duration = 200 })   // looks, and width
.transition(.{ .properties = &.{ .opacity, .border_radius }, .duration = 200 })
.transition(.{ .properties = &.{.layout}, .duration = 200 })   // size, spacing and place
.transition(.{ .properties = &.{.all}, .duration = 200, .timing = .easeOut, .delay = 50 })
.morph(true)                            // Animate style changes when the element is reused
```

| Property                                      | Animates                                                      |
| --------------------------------------------- | ------------------------------------------------------------- |
| `.look`                                       | Colours, opacity, shadow, corners, transform, filters (default) |
| `.layout`                                     | Width/height and limits, padding, margin, gap, border width, top/right/bottom/left |
| `.all`                                        | Every property                                                |
| `.border_radius`, `.box_shadow`, `.translate`, `.rotate`, ... | The CSS property of that name in snake_case     |

Deprecated (still work): `.none` → `.look`, `.linear` → `.all`, `.x_position` / `.y_position` → `.translate`, `.rotation` → `.rotate`, `TransitionProperty.css()` → `names()`.

### Scroll

```text
.scroll(.scrollY())                   // Vertical scroll
.scroll(.scrollX())                   // Horizontal scroll
.scroll(.none())                       // No scroll
.scroll(.{ .x = .scroll, .y = .hidden }) // x scroll, y hidden
.showScrollBar(false)                  // Hide the scroll bar
```

---

{#style-structs}

## Style Structs

Calls chained on an element override its `.style(...)`. Put `.style` first: then `.pl`, `.width`, `.zIndex`, `.radius`, `.duration` and others that set one part keep the rest of the style's value.

`.merge` returns a new style. It replaces whole fields: a `.visual` in the second style takes the place of the first one's, with its border, font and colors. See [Styling](/docs/vapor/concepts/styling#style-struct).

```zig
const button_style = Vapor.Style{
    .layout = .center,
    .size = .hw(.px(48), .px(160)),
    .padding = .xy(24, 12),
    .visual = .{
        .background = .palette(.tint),
        .border = .round(.transparent, .all(8)),
        .font_size = 16,
        .font_weight = 600,
        .text_color = .white,
    },
    .transition = .{ .duration = 200 },
    .interactive = .{
        .hover = .{ .transform = .scale() },
        .focus_visible = .ring(.palette(.tint)),   // Keyboard focus
    },
};

// A merged style: button_style, wider and with more padding
const wide_style = button_style.merge(.{
    .size = .hw(.px(48), .px(320)),
    .padding = .xy(48, 12),
});

fn save() void {}

fn render() void {
    // Apply with .style()
    Button(save, .{}).style(&button_style).children({
        Text("Click").end();
    });

    // Chained methods override the shared style
    Button(save, .{}).style(&button_style).padding(.all(32)).children({
        Text("Roomy").end();
    });

    // .pl, .width, .radius and the like change one part and keep the rest
    Button(save, .{}).style(&button_style).width(.px(240)).children({
        Text("As high, but wider").end();
    });

    Button(save, .{}).style(&wide_style).children({
        Text("Merged").end();
    });
}
```

## Element IDs & CSS Classes

### Custom IDs

Use `.id()` to assign a unique identifier to an element. This is used for `ariaControls`, `scrollIntoView`, and DOM queries. It must be unique on the page.

An id also keeps an element's identity. Give one to each item of a list that can change order, and to elements that come after something conditional; otherwise they can lose focus and scroll position.

```zig
fn jumpToMain() void {
    Vapor.scrollIntoView("main-content", .{ .block = .start });
}

fn render() void {
    Box()
        .id("main-content")
        .children({
            Text("Main").end();
        });

    Button(jumpToMain, .{}).children({ Text("Back to the top").end(); });

    // Id from a source location
    Box().src(@src()).children({});

    // Read an element's id: the one set with .id, or the generated one
    const panel = Box();
    const uuid = panel.getUUID();
    panel.children({
        Text(uuid).end();
    });
}
```

### CSS Classes

Use `.class()` or `.classFmt()` to give an element classes from your own stylesheet. Your rules win over Vapor's defaults; what the element sets itself wins over your rules. See [Your own CSS classes](/docs/vapor/concepts/styling#class-order).

```zig in:cheat_sheet-elements
Box()
    .class("card")
    .children({});

// Several names
Box()
    .class("card wide")
    .children({});

// Dynamic class name
Box()
    .classFmt("item-{d}", .{index})
    .children({});
```

### Attributes

Use `.attribute(name, value)` for an HTML attribute Vapor has no call for (`data-*`, `title`, `inputmode`, ...). Written in prerendered pages too; one a render leaves out is removed. Not for `on*`, `id`, `class`, `style`, `href` or `src`; roles and `aria-*` go in `.a11y`. On element builders and `TextField`.

```zig
var open: bool = false;
var email: []const u8 = "";

fn render() void {
    Box()
        .attribute("data-state", if (open) "open" else "closed")
        .attribute("title", "Drag to reorder")
        .children({});

    // Form field name (name attribute)
    TextField(.email).bind(&email).fieldName("email").end();
}
```

### Accessibility

```zig
var open: bool = false;
var selected: bool = false;
var active_id: ?[]const u8 = null;

fn render() void {
    Box()
        .role(.dialog)
        .ariaLabel("Settings")
        .ariaExpanded(open)
        .ariaSelected(selected)
        .ariaControls("menu-panel")             // id of the element it controls
        .ariaActiveDescendant(active_id)        // null clears it
        .ariaHidden(true)
        .tabIndex(0)                            // -1: focusable only from code
        .children({});

    // All at once
    Box()
        .a11y(.{ .role = .navigation, .label = "Main", .expanded = false })
        .children({});
}
```

---

## Inline Styles

For cases where you need to emit raw CSS (e.g., CSS properties not yet in Vapor's type system), use `.inlineStyle(fmt, args)`. It is a format string, so write a literal `{` or `}` in the CSS as `{{` or `}}`.

```zig in:cheat_sheet-elements
// Formatted inline style
Box()
    .inlineStyle("display: grid; grid-template-columns: repeat({d}, 1fr)", .{column_count})
    .children({});

// Static inline style string
Box()
    .inlineStyle("clip-path: circle(50%)", .{})
    .children({});
```

> **Note:** Prefer Vapor's typed style API when possible. Inline styles have no effect in a [Mac app](/docs/vapor/concepts/mac-apps).

---

## Style Inheritance

### inherit

Use `.inherit()` to specify which style fields should be inherited from the parent's computed style.

> **Note:** Not implemented yet: the fields are recorded but nothing applies them. See `.inheritHover()`.

```zig
Text("Inherited color")
    .inherit(&.{ .text_color, .font_size })
    .end();
```

### inheritHover

While the parent is hovered, the element takes the listed fields (border, colour, ...) from the parent's `.hover(...)` style.

```zig
Box()
    .inheritHover(&.{ .background, .text_color })
    .children({});
```

---

## Visual Effects

### Opacity

```zig
var disabled: bool = false;

fn save() void {}

fn render() void {
    Box()
        .opacity(0.5)
        .children({});

    // Disabled state pattern
    Button(save, .{})
        .opacity(if (disabled) 0.4 else 1.0)
        .cursor(if (disabled) .default else .pointer)
        .children({
            Text("Submit").end();
        });
}
```

### Blur

```zig
// Frosted glass effect
Box()
    .blur(10)
    .background(.transparentize(.white, 0.2))
    .children({});
```

### Transform & Scale

```zig
// Static scale
Icon(.motherboard)
    .scale(1.5)
    .end();

// Arbitrary transform
Box()
    .transform(.scaleDecimal(0.95))
    .children({});

// Transform origin for animations
Box()
    .transformOrigin(.top)   // .top, .bottom, .left, .right, .top_center, .center_left, ...
    .children({});
```

### Outline

```zig
var text: []const u8 = "";

fn save() void {}

fn render() void {
    // Outline style and colour; unlike a border, it takes no space
    TextField(.string)
        .bind(&text)
        .outline(.solid, .palette(.tint))
        .end();

    // Focus ring pattern: shown only while the element has keyboard focus
    TextField(.string)
        .bind(&text)
        .focusRing(.palette(.tint))
        .end();

    // Custom focus style; width and offset in pixels
    Button(save, .{})
        .focusVisible(.{ .outline = .dashed, .outline_color = .palette(.tint), .outline_width = 3, .outline_offset = 1 })
        .children({});
}
```

---

## Multi-Column Layout

Use `.columns()` to lay children out `n` to a row: a child with a percentage width takes that share of the row, less its part of the `spacing`. A child without one keeps its own width.

```zig
const Article = struct { title: []const u8, excerpt: []const u8 };
var articles: []const Article = &.{};

fn render() void {
    Box()
        .columns(3)
        .spacing(16)
        .wrap(.wrap)
        .children({
            for (articles) |article| {
                Box().width(.percent(33)).padding(.all(12)).children({
                    Text(article.title).bold().end();
                    Text(article.excerpt).end();
                });
            }
        });
}
```

---

## Aspect Ratio

Lock an element to a specific aspect ratio: `.square` (1 / 1), `.portrait` (3 / 4), `.landscape` (16 / 9) or `.none`.

```zig
Image(.{ .src = "/hero.jpg" })
    .aspectRatio(.landscape)
    .width(.percent(100))
    .end();

// Square
Box()
    .aspectRatio(.square)
    .width(.px(200))
    .background(.palette(.background))
    .children({});
```

---

## Edges

The `.edges()` method draws the edge lines registered under a tag with `Vapor.Edges`. `null` leaves the element unchanged.

```zig
pub fn init() void {
    // Lines above and below, registered once
    Vapor.Edges.box("card-edges").horizontal().thickness(1).color(.palette(.tint)).build();
}

fn render() void {
    Box()
        .edges("card-edges")
        .children({});
}
```

---

## Conditional Visibility

Use `.hidden()` to set `display: none` on an element based on a condition. Unlike conditional rendering with `if`, `.hidden()` keeps the element in the tree (preserving sibling IDs).

```zig in:cheat_sheet-elements
Box()
    .hidden(!is_ready)
    .children({
        Text("This may be hidden").end();
    });
```

Compare with:

```zig in:cheat_sheet-elements
// Conditional rendering — removes element from tree
if (is_ready) {
    Box().children({
        Text("Conditionally rendered").end();
    });
}
```

---

## Screen Sizes

`.mobile` is narrower than 768px, `.tablet` 768px and wider, `.desktop` 1024px and wider. These are CSS, so prerendered pages are right on every screen and they follow rotation and resizing. Prefer them to branching on `Vapor.isMobile()`, which the static generator always answers false.

```zig
fn openMenu() void {}

fn render() void {
    // Show or hide by screen size
    Button(openMenu, .{}).showOn(.mobile).children({});   // phones only
    Row().showOn(.tablet).children({});                   // the full nav
    Box().hideOn(.mobile).children({});

    // Style overrides for one screen size (call once per platform)
    Stack()
        .width(.percent(50))
        .responsive(.mobile, .{ .size = .w(.percent(100)) })     // full width on phones
        .responsive(.tablet, .{ .padding = .all(24), .direction = .row })
        .children({});
}
```

An override can change size, padding, margin, direction, gap, wrapping, scrolling, layout and visual styles such as font size; it writes only what it sets.

---

## White Space Control

Control how whitespace is handled in text elements.

```zig in:cheat_sheet-elements
Text(code_snippet)
    .whiteSpace(.pre)
    .fontFamily("monospace")
    .end();

Text(long_paragraph)
    .whiteSpace(.normal)
    .end();
```

| Value       | Behavior                                       |
| ----------- | ---------------------------------------------- |
| `.normal`   | Collapses whitespace, wraps text (default)     |
| `.nowrap`   | Collapses whitespace, no wrapping              |
| `.pre`      | Preserves whitespace and line breaks           |
| `.pre_wrap` | Preserves whitespace, allows wrapping          |
| `.pre_line` | Collapses spaces, preserves line breaks, wraps |

---

## Background Layers

For complex backgrounds with multiple visual layers (grids, dots, gradients stacked together):

### Single Layer

```zig
Box()
    .layer(.grid(14, 1, .palette(.tint)))
    .children({});

Box()
    .layer(.dot(0.5, 20, .white))
    .children({});

Box()
    .layer(.gradient(.linear, .to_bottom, &.{ .palette(.tint), .transparent }))  // or .radial, .deg(45)
    .children({});

Box()
    .layer(.line(1, 10, .diagonal_up, .palette(.tint)))  // thickness, spacing, direction, color
    .children({});
```

### Multiple Layers

```zig
Box()
    .layers(&.{
        .grid(14, 1, .palette(.tint)),
        .dot(0.5, 20, .transparentize(.white, 0.3)),
    })
    .background(.palette(.background))
    .children({});
```

---

{#events-and-handlers}

## Events & Handlers

### Element Events

```zig
const Item = struct { name: []const u8 };

var hovered: bool = false;
var current_item: ?*Item = null;
var item: Item = .{ .name = "First" };

fn render() void {
    // On change (TextField)
    TextField(.string)
        .onChange(handleChange, .{})
        .end();

    // Hover events
    Box()
        .onHover(handleHover, .{})
        .onLeave(handleLeave, .{})
        .children({});

    // Context events
    Box()
        .onEvent(.pointerenter, handleHoverItem, .{&item})
        .children({});

    // Focus/Blur
    TextField(.string)
        .onEvent(.focus, handleFocus, .{item.name})
        .onBlur(handleBlur)                       // without arguments
        .end();

    // Shorthands
    Box()
        .onHoverCtx(handleHoverItem, .{&item})    // mouseenter, with args
        .ifMouseOver(handleOver, .{})             // mouseover and mouseout
        .children({});

    // Handlers that change no state: skip the rerender
    Box()
        .onEvent(.pointermove, trackPointer, .{})
        .cycle(false)
        .children({});
}

fn handleChange(evt: *Vapor.Event) void {
    std.log.debug("Now: {s}", .{evt.text()});
}

fn handleHover(_: *Vapor.Event) void {
    hovered = true;
}

fn handleLeave(_: *Vapor.Event) void {
    hovered = false;
}

fn handleHoverItem(hovered_item: *Item, _: *Vapor.Event) void {
    current_item = hovered_item;
}

fn handleFocus(name: []const u8, _: *Vapor.Event) void {
    std.log.debug("Focus on {s}", .{name});
}

fn handleBlur(_: *Vapor.Event) void {
    std.log.debug("Focus left", .{});
}

fn handleOver(_: *Vapor.Event) void {}

fn trackPointer(evt: *Vapor.Event) void {
    std.log.debug("{d}, {d}", .{ evt.clientX(), evt.clientY() });
}
```

After a handler runs, Vapor rerenders the page (unless `.cycle(false)`); call `Vapor.cycle()` to rerender from elsewhere.

### Draggable Elements

Vapor includes a Draggable system for building drag-and-drop interactions. You bind a Draggable instance to a component, and it handles pointer events and position tracking.

```zig
const Draggable = Vapor.Draggable;

var drag_handle: Draggable = .{};

fn render() void {
    Box()
        .createDraggable(&drag_handle)    // drag_handle must outlive the element
        .width(.px(100))
        .height(.px(100))
        .background(.palette(.tint))
        .cursor(.grab)
        .children({
            Text("Drag me").end();
        });

    Box()
        .onDragStart(handleDragStart)
        .children({
            Text("Draggable item").end();
        });
}

fn handleDragStart(_: *Vapor.Event) void {
    // Pointer down — drag initiated
    std.log.debug("Drag started", .{});
}
```

### Global Events

```zig
var key_listener: ?u32 = null;
var menu_open: bool = false;

fn mount() void {
    key_listener = Vapor.addGlobalListener(.keydown, handleKeyPress);
    // With args: Vapor.addGlobalListenerCtx(.keydown, handleKeyCtx, .{&state})
}

fn unmount() void {
    if (key_listener) |id| _ = Vapor.removeGlobalListener(.keydown, id);
}

fn handleKeyPress(evt: *Vapor.Event) void {
    const key = evt.key();

    if (std.mem.eql(u8, key, "Escape")) {
        evt.preventDefault();
        menu_open = false;
    }

    if (std.mem.eql(u8, key, "k") and evt.metaKey()) {
        evt.preventDefault();
        menu_open = true;
    }
}
```

### Event Methods

| Method                 | Description               |
| ---------------------- | ------------------------- |
| `evt.key()`            | Get pressed key name      |
| `evt.text()`           | Get input text value      |
| `evt.number()`         | Input value as `!i32`; an error if it is empty or no number |
| `evt.metaKey()`        | Check if meta/cmd pressed |
| `evt.shiftKey()`       | Check if shift pressed    |
| `evt.ctrlKey()`        | Check if ctrl pressed     |
| `evt.preventDefault()` | Prevent default action    |
| `evt.altKey()`         | Check if alt pressed      |
| `evt.float()`          | Input value as `!f32`; an error if it is empty or no number |
| `evt.stopPropagation()` | Stop the event bubbling  |
| `evt.clientX()`, `evt.clientY()` | Pointer position in the window |
| `evt.formData(&form)`  | A `Form`'s fields: see [Form](#core-components) |

### Element Listeners

For listeners not tied to rendering (`scroll`, `pointermove` on one element). They stay across renders until removed or the element leaves the page, and do not rerender; call `Vapor.cycle()` when the page should change.

```zig
var panel: Vapor.Element = .{};          // bound with .ref(&panel)
var scroll_listener: ?Vapor.Listener = null;

fn mounted() void {
    scroll_listener = panel.listen(.scroll, onScroll, .{});
}

fn onScroll(_: *Vapor.Event) void {
    std.log.debug("Scrolled", .{});
}
// later: if (scroll_listener) |l| l.remove();
```

---

{#lifecycle-hooks}

## Lifecycle Hooks

### Component Hooks

```zig
fn mount() void {
    // Called after component is mounted
    std.log.debug("Mounted", .{});
}

fn destroy() void {
    // Called when component is removed
    std.log.debug("Destroyed", .{});
}

fn render() void {
    Vapor.Hooks(.{ .mounted = mount, .destroy = destroy })({
        // Component content
        Text("Hello").end();
    });
}
```

### Element Hooks

```zig
var first_field: Vapor.Element = .{};
var width: f32 = 0;

fn render() void {
    Box()
        .onMount(focusFirst, .{})          // once the element is on the page
        .onUpdate(onChanged, .{})          // when a render changes the element
        .onDestroy(cleanup, .{})           // when it leaves the page
        .onResize(onResize, .{})           // ResizeObserver
        .children({
            TextField(.string).ref(&first_field).end();
        });
}

fn focusFirst() void {
    first_field.focus();
}

fn onChanged() void {}

fn cleanup() void {}

fn onResize(entry: Vapor.Kit.ResizeEntry) void {
    width = entry.width;
}
```

### Tree Hooks

```zig in:cheat_sheet-hooks
// Called after the virtual DOM is generated
Vapor.onCommit(callback);

// Once the current render is on the page
Vapor.onMount(callback, .{});
Vapor.onLayout(callback, .{});

// Manual update cycle
Vapor.cycle();
```

---

{#memory-arenas}

## Memory Arenas

```zig in:cheat_sheet-memory
// Frame arena - freed two renders later
const frame_alloc = Vapor.arena(.frame);
const scratch = try frame_alloc.alloc(u8, 64);
const temp_string = Vapor.fmtln("Count: {d}", .{counter});

// View arena - freed when the app leaves the page
const view_alloc = Vapor.arena(.view);
const page_items = try view_alloc.alloc(Item, 100);

// Persist arena - lives entire session
const persist_alloc = Vapor.arena(.persist);
const app_state = try persist_alloc.create(AppState);

// Shorthands
const label = Vapor.frame.fmt("{d} items", .{count});   // frame arena
const name = Vapor.dupe(user.name, .persist);           // copy into an arena
const msg = Vapor.fmtArena("Hi {s}", .{name}, .view);

// Dynamic arrays
var items = Vapor.array(Item, .persist);
try items.append(.{});
items.clearRetainingCapacity();
```

{#dynamic-arrays}

## Dynamic Arrays

Vapor provides a convenient wrapper around Zig's `std.array_list.Managed` that automatically uses the correct arena allocator.

### Creating Arrays

```zig in:cheat_sheet-memory
// A dynamic array with the lifetime of an arena
var todos = Vapor.array(TodoItem, .persist);      // Lives entire session
var search_results = Vapor.array(Result, .view);  // Lives until the app leaves the page
var temp_items = Vapor.array(Item, .frame);       // Freed two renders later

// The type annotation (optional but helpful)
var favorites: Vapor.Array(TodoItem) = Vapor.array(TodoItem, .persist);

try todos.append(.{ .text = "Write docs" });
try search_results.append(.{});
try temp_items.append(.{});
try favorites.append(todos.items[0]);
```

### Array Methods

`Vapor.Array(T)` is an alias for `std.array_list.Managed(T)`, so you get all standard ArrayList methods:

```zig in:cheat_sheet-memory
var items = Vapor.array(Item, .persist);

// Adding items
items.append(item1) catch return;                   // Add single item
items.appendSlice(&.{ item2, item3 }) catch return; // Add multiple items

// Accessing items
const first = items.items[0];           // Direct index access
const all = items.items;                // Get underlying slice
const len = items.items.len;            // Get count

// Iteration
for (items.items, 0..) |item, i| {
    std.log.debug("{d}: {s}", .{ i, item.name });
}

// Removing items
_ = items.orderedRemove(0);             // Remove at index, preserve order
_ = items.swapRemove(0);                // Remove at index, swap with last (faster)
items.clearRetainingCapacity();         // Remove all, keep memory allocated
items.clearAndFree();                   // Remove all, free memory
```

### Choosing the Right Arena

| Arena      | Array Lifetime     | Use Case                                 |
| ---------- | ------------------ | ---------------------------------------- |
| `.persist` | Entire session     | User data, app state, settings           |
| `.view`    | Until the app leaves the page | Page-specific lists, search results |
| `.frame`   | Freed two renders later | Temporary filtering, sorting for display |

### Complete Example: Todo List with Dynamic Array

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;
const TextField = Vapor.TextField;
const TextFmt = Vapor.TextFmt;

const TodoItem = struct {
    text: []const u8,
    completed: bool = false,
};

// Dynamic array that persists across navigations
var todos: Vapor.Array(TodoItem) = undefined;
var input_text: []const u8 = "";

pub fn init() void {
    // Initialize with persist arena - todos survive page navigation
    todos = Vapor.array(TodoItem, .persist);
    Vapor.Page(.{ .src = @src() }, render, null);
}

fn addTodo() void {
    if (input_text.len == 0) return;

    // Copy text to same arena as the array
    const text_copy = Vapor.arena(.persist).dupe(u8, input_text) catch return;

    todos.append(.{
        .text = text_copy,
        .completed = false,
    }) catch return;

    input_text = "";
}

fn deleteTodo(index: usize) void {
    if (index >= todos.items.len) return;
    _ = todos.orderedRemove(index);
}

fn toggleTodo(index: usize) void {
    if (index >= todos.items.len) return;
    todos.items[index].completed = !todos.items[index].completed;
}

fn render() void {
    Box().direction(.column).spacing(16).padding(.all(20)).children({
        // Input
        TextField(.string)
            .bind(&input_text)
            .placeholder("New todo...")
            .end();

        Button(addTodo, .{}).children({
            Text("Add").end();
        });

        // List - iterate with index for delete/toggle operations
        for (todos.items, 0..) |todo, i| {
            Box().layout(.x_between_center).children({
                Text(todo.text)
                    .textDecoration(if (todo.completed) .line_through else .none)
                    .end();

                Button(toggleTodo, .{i}).children({
                    Text(if (todo.completed) "Undo" else "Done").end();
                });

                Button(deleteTodo, .{i}).children({
                    Text("Delete").end();
                });
            });
        }

        // Count display
        TextFmt("{d} items", .{todos.items.len}).end();
    });
}
```

### Why Use Vapor.array() Instead of std.ArrayList Directly?

1. **Automatic allocator selection** - No need to manually get the allocator
2. **Consistent lifetime semantics** - Arena type clearly indicates data lifetime
3. **Less boilerplate** - One line instead of three

```zig in:cheat_sheet-memory
// Without Vapor.array()
const allocator = Vapor.arena(.persist);
var by_hand = std.array_list.Managed(TodoItem).init(allocator);
try by_hand.append(.{ .text = "One" });

// With Vapor.array()
var todos = Vapor.array(TodoItem, .persist);
try todos.append(.{ .text = "One" });
```

### Common Patterns

**Filtering for display (use .frame):**

```zig
const TodoItem = struct { text: []const u8, completed: bool = false };
var todos: []const TodoItem = &.{};

fn render() void {
    // Create temporary filtered list just for this render
    var active_todos = Vapor.array(TodoItem, .frame);

    for (todos) |todo| {
        if (!todo.completed) {
            active_todos.append(todo) catch continue;
        }
    }

    // Render only active todos
    for (active_todos.items) |todo| {
        Text(todo.text).end();
    }
    // active_todos is freed by itself, two renders later
}
```

**Page-specific data (use .view):**

View memory is freed when the app leaves the page. Allocate it on the page, not in `init`, and drop your pointers to it in the page's deinit.

```zig
const SearchResult = struct { title: []const u8 };

var search_results: ?Vapor.Array(SearchResult) = null;

pub fn init() void {
    Vapor.Page(.{ .route = "/search" }, render, deinit);
}

// The page is left: its .view memory goes, so drop what points to it
fn deinit() void {
    search_results = null;
}

fn performSearch() void {
    // Made on the page, not in init: every visit starts with new memory
    if (search_results == null) search_results = Vapor.array(SearchResult, .view);
    const results = &search_results.?;
    results.clearRetainingCapacity();
    results.append(.{ .title = "First hit" }) catch return;
}

fn render() void {
    Button(performSearch, .{}).children({ Text("Search").end(); });
    if (search_results) |results| {
        for (results.items) |result| {
            Text(result.title).end();
        }
    }
}
```

**Persistent app state (use .persist):**

```zig
const FavoriteItem = struct { name: []const u8 };
const CartItem = struct { name: []const u8, price: u32 };

var user_favorites: Vapor.Array(FavoriteItem) = undefined;
var cart_items: Vapor.Array(CartItem) = undefined;

pub fn init() void {
    // These survive the entire session
    user_favorites = Vapor.array(FavoriteItem, .persist);
    cart_items = Vapor.array(CartItem, .persist);
}
```

### ⚠️ Important: Match Array and Item Arenas

When storing strings or allocated data in an array, use the **same arena** for both:

```zig in:cheat_sheet-memory
var todos = Vapor.array(TodoItem, .persist);

// ✅ Correct - both use .persist
const kept = Vapor.arena(.persist).dupe(u8, input) catch return;
todos.append(.{ .text = kept }) catch return;

// ❌ Wrong - the array lives forever, its text only for two renders
const lost = Vapor.arena(.frame).dupe(u8, input) catch return;
todos.append(.{ .text = lost }) catch return;  // Dangling pointer!
```

### Practical Example: When to Use Each Arena

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Text = Vapor.Text;

// ============================================
// PERSIST ARENA - Lives entire session
// ============================================
// Use for: User data, app state, anything that survives navigation

var user_todos: [100][]const u8 = undefined;
var todo_count: usize = 0;

fn addTodo(input: []const u8) void {
    if (todo_count == user_todos.len) return;
    // Copy string to persistent memory
    const copied = Vapor.arena(.persist).dupe(u8, input) catch return;
    user_todos[todo_count] = copied;
    todo_count += 1;
}

// ============================================
// VIEW ARENA - Lives until the app leaves the page
// ============================================
// Use for: Page-specific state, form data, temporary lists

const SearchResult = struct { title: []const u8 };
var page_search_results: []SearchResult = &.{};

fn loadPageData() void {
    const view_alloc = Vapor.arena(.view);
    page_search_results = view_alloc.alloc(SearchResult, 50) catch return;
}

// The page's deinit, the third argument of Vapor.Page: the memory goes
// after it, so drop what points to it
fn deinit() void {
    page_search_results = &.{};
}

// ============================================
// FRAME ARENA - Freed two renders later
// ============================================
// Use for: Formatted strings, temporary display values

var current_page: u32 = 1;
var total_pages: u32 = 9;

fn render() void {
    // fmtln uses frame arena internally - perfect for display
    Text(Vapor.fmtln("You have {d} todos", .{todo_count})).end();

    // This string only needs to exist during render
    const status = Vapor.fmtln("Page {d} of {d}", .{ current_page, total_pages });
    Text(status).end();
}
```

### Arena Decision Flowchart

```
Is this data needed after the next render?
├── No → Use .frame (or Vapor.fmtln)
└── Yes → Is this data needed after leaving the page?
    ├── No → Use .view
    └── Yes → Use .persist
```

---

{#routing}

## Routing

### Route Registration

```zig in:cheat_sheet-routes
export fn init() void {
    Vapor.init(.{});

    // Static routes
    Vapor.Page(.{ .route = "/" }, Home, null);
    Vapor.Page(.{ .route = "/about" }, About, aboutDeinit);

    // Dynamic routes
    Vapor.Page(.{ .route = "/user/:id" }, UserPage, null);

    // Rendered for any path no page matches. Without one, Vapor shows a
    // built-in "Page not found" page (inside your layouts) with Go back and Home.
    Vapor.Page(.{ .route = "/error" }, NotFoundPage, null);
}

fn UserPage() void {
    const id = Vapor.routeParam("id") orelse "";   // "42" on /user/42
    TextFmt("User {s}", .{id}).end();
}
```

File-based routing: in a file under `src/routes/`, `@src()` gives the route its folder's name. Call its `init` from your app's.

```zig
// src/routes/about/Page.zig, served at /about
const Vapor = @import("vapor");

pub fn init() void {
    Vapor.Page(.{ .src = @src() }, render, null);
}

fn render() void {
    Vapor.Text("About").end();
}
```

### Navigation

```zig
fn goHome() void {
    Vapor.navigate("/");
}

fn beforeNavigate(ctx: Vapor.lib.HookContext) void {
    std.log.debug("{s} -> {s}", .{ ctx.from_path, ctx.to_path });
}

fn init() void {
    // Run before or after navigating to a route
    _ = Vapor.registerHook("/docs", beforeNavigate, .before);
}

fn render() void {
    Button(goHome, .{}).children({ Text("Home").end(); });
}
```

```zig
Vapor.back();                          // Back one history entry
Vapor.pushPath("/docs/intro");         // Add to history without navigating
Vapor.redirect("https://example.com"); // Leave the app (full page load)
Vapor.openTab("https://example.com");  // New tab
Vapor.scrollTo(0, 0);                  // Scroll the window

// Location
const path = Vapor.currentPath();      // "/users/42", no trailing slash
const query = Vapor.queryString();     // "?q=zig" or null
const params = Vapor.queryParams();    // ?std.StringHashMap([]const u8)
const here = Vapor.origin();           // "https://example.com"
```

### Layouts

```zig
fn registerLayouts() !void {
    try Vapor.registerLayout("/app", appLayout, .{});
    try Vapor.registerLayout("/docs", docsLayout, .{ .reset = true });
}

fn appLayout(page: Vapor.PageFn) void {
    Text("Navbar").end();
    page();
    Text("Footer").end();
}

fn docsLayout(page: Vapor.PageFn) void {
    Text("Docs").end();
    page();
}
```

---

{#animations}

## Animations

### Define Animation

```zig
const Animation = Vapor.Animation;

const fadeIn = Animation.init("fadeIn")
    .prop(.opacity, 0, 1)
    .duration(300)
    .easing(.easeOut)
    .fill(.forwards);

const slideIn = Animation.init("slideIn")
    .prop(.translateY, -20, 0)
    .prop(.opacity, 0, 1)
    .duration(200)
    .easing(.easeOutBack);

const spin = Animation.init("spin")
    .prop(.rotate, 0, 360)
    .duration(1000)
    .easing(.linear)
    .infinite();

// Build in init, after Vapor.init
fn init() void {
    Vapor.init(.{});
    fadeIn.build();
    slideIn.build();
    spin.build();
}
```

### Apply Animation

```zig
var loading: bool = true;

fn save() void {}

fn render() void {
    Box()
        .animationEnter("fadeIn")
        .animationExit("slideOut")
        .children({});

    // Hover animation
    Button(save, .{})
        .hover(.{ .animation = "pulse" })
        .children({});

    // Conditional
    Text("Loading")
        .animation(if (loading) "spin" else null)
        .end();
}
```

### Animation Properties

For `.prop(property, from, to)`. A color such as `.backgroundColor` is set per key frame, with `.setColor`: see [Animation](/docs/vapor/concepts/animation).

| Property                       | Description  |
| ------------------------------ | ------------ |
| `.translateX`, `.translateY`   | Position     |
| `.scale`, `.scaleX`, `.scaleY` | Scaling      |
| `.rotate`                      | Rotation     |
| `.opacity`                     | Transparency |
| `.blur`                        | Blur filter  |

### Easing Functions

| Function         | Description        |
| ---------------- | ------------------ |
| `.linear`        | Constant speed     |
| `.ease`          | Default            |
| `.easeIn`        | Start slow         |
| `.easeOut`       | End slow           |
| `.easeInOut`     | Slow start and end |
| `.easeOutBack`   | Overshoot          |

---

{#binded-elements}

## Element Handles

```zig
var bound_box: Vapor.Element = .{};
var search_box: Vapor.Element = .{};

fn mount() void {
    search_box.focus();
}

fn render() void {
    Box()
        .ref(&bound_box)
        .children({});

    TextField(.string)
        .ref(&search_box)
        .val(&search_box.text)
        .end();
}

// Get bounds
fn logPosition() void {
    if (bound_box.getBoundingClientRect()) |bounds| {
        std.log.debug("{d}, {d}: {d} x {d}", .{ bounds.left, bounds.top, bounds.width, bounds.height });
    }
}

// Scroll
fn scroll() void {
    bound_box.scrollToTop(100);
    bound_box.scrollIntoView(.{ .block = .nearest });
}
```

---

{#conditionals-and-loops}

## Conditionals & Loops

### Conditionals

```zig
var show_modal: bool = false;
var active: bool = false;
var hovered: bool = false;
var loading: bool = false;

fn render() void {
    if (show_modal) {
        Text("A modal").end();
    }

    // Ternary in styles
    Text("Status")
        .font(16, 400, if (active) .palette(.tint) else .palette(.text))
        .end();

    // Conditional rendering
    Box()
        .background(if (hovered) .palette(.tint) else .transparent)
        .children({
            if (loading) {
                Text("Loading...").end();
            } else {
                Text("Content").end();
            }
        });
}
```

### Loops

```zig
const Item = struct { id: []const u8, name: []const u8 };
var items: []const Item = &.{};

fn render() void {
    Stack().children({
        for (items) |item| {
            // An id of its own, as the list can change order
            Row().id(item.id).children({
                Text(item.name).end();
            });
        }
    });

    // With index
    List().children({
        for (items, 0..) |item, i| {
            ListItem().children({
                TextFmt("{d}. {s}", .{ i + 1, item.name }).end();
            });
        }
    });

    // Range
    Box().children({
        for (0..5) |i| {
            Text(i).end();
        }
    });
}
```

---

{#utility-functions}

## Utility Functions

### Formatting

```zig in:cheat_sheet-memory
// Frame-scoped formatted string
const text = Vapor.fmtln("Count: {d}", .{counter});

// Print to console
std.log.debug("Debug: {s}", .{message});
std.log.err("Error: {any}", .{err});
Vapor.print(.info, "Loaded {d} items", .{count});   // Debug builds only
```

### DOM Utilities

```zig in:cheat_sheet-elements
// Alert
Vapor.alert("Say {s}", .{"Hi"});

// Scroll into view
Vapor.scrollIntoView(element_id, .{ .block = .nearest });

// Get bounds
if (Vapor.getComponentBounds(element_id)) |bounds| {
    std.log.debug("{d} wide", .{bounds.width});
}

// Query components
const heading_ids = Vapor.queryComponentIds(.Heading) catch &.{};

// Run once after a delay; arming the same name again replaces it
Vapor.timeout("autosave", 1000, save, .{});

// Screen size in the browser (the static generator always answers false)
if (Vapor.isMobile()) {
    Text("On a phone").end();
}
```

### Crash Reports

When the app panics or traps, the runtime posts a JSON crash report (error and stack, element, route, the last 20 clicks/inputs/keys) to `url`. Off until called; call it in `init`, after `Vapor.init`. Each crash is sent once, at most 10 per page.

```zig
Vapor.reportErrors(.{
    .url = "/errors/report",
    .release = "1.4.2",          // optional
    .environment = "production", // optional
});
```

### File Operations

```zig
const File = Vapor.FileReader;

// Download file
fn download() void {
    File.downloadFile("data.json", "{\"items\": []}", .@"application/json");
}
```

### Release Build (build.zig)

`addRelease` builds the site to deploy into `release/`, with the wasm, runtime and CSS named by their contents under `release/_vapor/`. `metal vapor release` runs this step; a new app has it. Prerendering and caching: see [Releasing](/docs/vapor/concepts/releasing).

```zig build
// In build.zig. release_exe is your app, built with .optimize = .small
const std = @import("std");
const vapor = @import("vapor");

fn addReleaseStep(b: *std.Build, vapor_dep: *std.Build.Dependency, release_exe: *std.Build.Step.Compile) void {
    const release = b.step("release", "Build the site to deploy");
    release.dependOn(vapor.addRelease(b, vapor_dep, .{
        .wasm = release_exe,
        .copy = &.{"robots.txt"},
    }));
}
```

### Playground Frames

A page with `<html data-vapor-boot="playground">` runs the wasm its parent posts instead of fetching it, renders the build's `/` page, and reports `playground-loaded` or `playground-error` to its parent.

```zig in:cheat_sheet-elements
// Host
Iframe("/playground.html").id("playground-frame").end();
Vapor.Wasm.runPlaygroundWasm(url.ptr, url.len);
```

---

{#quick-syntax-reference}

## Quick Syntax Reference

| Pattern                                              | Description                      |
| ---------------------------------------------------- | -------------------------------- |
| `Component().children({});`                          | Container with children          |
| `Component().end();`                                 | Leaf element (no children)       |
| `Component().style(&style).children({});`            | Apply style struct with children |
| `.children({})`                                      | Block for child elements         |
| `Button(fn, .{args})`                             | Button with context arguments    |
| `.onEvent(.event, fn, .{args})`                   | Event handler with context       |
| `Vapor.Hooks(.{ .mounted = fn })({});` | Lifecycle hook                   |
| `for (items) \|item\| {}`                            | Loop over items                  |
| `if (cond) {}`                                       | Conditional render               |

---

{#common-patterns}

## Common Patterns

### Modal/Overlay

```zig
var show_modal: bool = false;

fn closeModal() void {
    show_modal = false;
}

fn render() void {
    if (show_modal) {
        // Backdrop
        Box()
            .pos(.full(.fixed))
            .zIndex(999)
            .background(.transparentize(.black, 0.5))
            .children({});

        // Modal content, and a click beside it closes
        Center()
            .pos(.full(.fixed))
            .zIndex(1000)
            .children({
                Button(closeModal, .{}).pos(.full(.absolute)).ariaLabel("Close").children({});
                Box()
                    .pos(.relative)
                    .width(.px(400))
                    .padding(.all(24))
                    .background(.palette(.background))
                    .border(.round(.palette(.text), .all(12)))
                    .children({
                        Text("Modal Content").end();
                    });
            });
    }
}
```

### Dropdown/Select

```zig
const Option = struct { label: []const u8 };
const options = [_]Option{ .{ .label = "One" }, .{ .label = "Two" } };

var show_dropdown: bool = false;
var selected: usize = 0;

fn toggleDropdown() void {
    show_dropdown = !show_dropdown;
}

fn selectOption(index: usize) void {
    selected = index;
    show_dropdown = false;
}

fn render() void {
    Box().pos(.relative).children({
        Button(toggleDropdown, .{}).children({
            Text(options[selected].label).end();
        });

        if (show_dropdown) {
            Stack()
                .pos(.tl(.percent(100), .px(0), .absolute))   // right below the button
                .zIndex(100)
                .background(.palette(.background))
                .border(.round(.palette(.text), .all(8)))
                .shadow(.card(.transparentize(.black, 0.1)))
                .children({
                    for (options, 0..) |option, i| {
                        Button(selectOption, .{i}).children({
                            Text(option.label).end();
                        });
                    }
                });
        }
    });
}
```

### Form with Validation

```zig
var email: []const u8 = "";
var error_message: ?[]const u8 = null;

fn validateEmail() bool {
    if (email.len == 0) {
        error_message = "Email is required";
        return false;
    }
    if (std.mem.indexOf(u8, email, "@") == null) {
        error_message = "Invalid email format";
        return false;
    }
    error_message = null;
    return true;
}

fn submit() void {
    if (validateEmail()) {
        // Submit form
    }
}

fn render() void {
    Stack().spacing(8).children({
        Label("Email").end();
        TextField(.email)
            .bind(&email)
            .border(.round(
                if (error_message != null) .hex("#FF0000") else .palette(.text),
                .all(8)
            ))
            .end();
        if (error_message) |err| {
            Text(err).font(12, 400, .hex("#FF0000")).end();
        }
        Button(submit, .{}).children({
            Text("Submit").end();
        });
    });
}
```

---

{#persisted-text-and-unmanaged}

## Text Persistence

By default, `Text()` with slice values persists the string across frames using an internal string table. This prevents dangling pointers when the source data changes.

### Unmanaged Text

If you know the text source is stable (e.g., a comptime string literal), you can opt out of persistence for performance:

```zig
Text("Static string that never changes")
    .unmanaged()
    .end();
```

> **Warning:** Only use `.unmanaged()` when you're certain the text pointer remains valid across render frames.

---

{#component-lifecycle-summary}

## Component Method Categories

### Constructors (Create a new component)

| Method                         | Returns Children? | Description                   |
| ------------------------------ | ----------------- | ----------------------------- |
| `Box()`                        | Yes               | Generic flex container        |
| `Stack()`                      | Yes               | Vertical flex container       |
| `Center()`                     | Yes               | Centered flex container       |
| `Row()`                        | Yes               | Row flex container (as `Box`) |
| `Collapse(open)`               | Yes               | Animated open/shut container  |
| `Layer(layer_type)`            | Yes               | Container in a top-level layer |
| `Text(value)`                  | No                | Text display                  |
| `TextFmt(fmt, args)`           | No                | Formatted text                |
| `Number(value)`                | No                | Numeric display               |
| `Label(text)`                  | No                | Static label text             |
| `Code(value)`                  | No                | Monospace code text           |
| `Html(text)`                   | No                | Raw HTML insertion            |
| `Heading(level, text)`         | No                | Semantic heading (h1–h6)      |
| `Button(callback, .{})`        | Yes               | Button with handler           |
| `Button(callback, .{args})` | Yes               | Button with handler, and args |
| `SubmitButton()`               | Yes               | Submit button for a `Form`    |
| `TextField(field_type)`        | No                | Text field with type          |
| `TextArea()`                   | No                | Text area                     |
| `Image(opts)`                  | No                | Image element                 |
| `Icon(token)`                  | No                | Icon from icon token set      |
| `Svg(opts)`                    | No                | Inline SVG                    |
| `Graphic(opts)`                | No                | Lazy-loaded SVG               |
| `Divider(width (px))`          | No                | Bar that fills the height     |
| `Iframe(src)`                  | No                | Iframe element                |
| `Spacer(val)`                  | No                | Fixed-height spacer           |
| `Link(opts)`                   | Yes               | Internal navigation link      |
| `RedirectLink(opts)`           | Yes               | Link that always loads the page |
| `List()`                       | Yes               | List container                |
| `ListItem()`                   | Yes               | List item                     |
| `Section()`                    | Yes               | `<section>`, a column         |
| `Form(fn, args)`               | Yes               | Form with submit handler      |
| `FieldSet()`                   | Yes               | Groups form controls          |
| `Table()`                      | Yes               | Table; nest `TableHead`/`TableBody` |
| `TableHead()`, `TableBody()`   | Yes               | `<thead>`, `<tbody>`          |
| `TableRow()`                   | Yes               | Table row                     |
| `TableHeader()`, `TableCell()` | Yes               | `<th>`, `<td>`                |
| `Anchor(name)`                 | Yes               | Placed next to the element with `.anchorSource(name)` |
| `Video(opts)`                  | No                | Video element                 |
| `Null()`                       | No                | Ghost placeholder (no `.end()`) |

### Terminators (Finalize the component)

| Method           | Description                                            |
| ---------------- | ------------------------------------------------------ |
| `.end()`         | Finalize a component without children                  |
| `.children({ })` | Finalize with child block (containers only)            |
| `.style(&s)`     | Apply style struct, then use `.children()` or `.end()` |
| `.items(tuple)`  | Finalize with inline child tuple                       |
| `.child(item)`   | Finalize with exactly one child builder                |
| `.close()`       | Finalize without children, same as `.children({})`     |
| `.clone()`       | Render a copy of this built element and its subtree    |
