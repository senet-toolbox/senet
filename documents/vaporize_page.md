{#vaporize}

# Vaporize

#### Turn structs into forms. Turn markdown into UI. No templates, no JSX, just Zig.

Vaporize compiles markup and data structures into the same component tree as hand-written Vapor code. The result is identical to what you'd write manually - same function calls, same memory model, same performance.

Two main use cases:

- **Forms from structs** - Define a struct, get a form with inputs, validation and error messages.
- **UI from Markdown** - Write content in markdown, embed interactive Vapor components.

{#vaporize-setup}

## Setup

Vaporize is a package of its own. It needs Zig 0.17.0.

%zig fetch --save=vaporize "git+https://github.com/senet-toolbox/vaporize#zig-0.17"

It renders with your app's vapor, so your `build.zig` hands it over:

```zig build in:vaporize-build
const vaporize_dep = b.dependency("vaporize", .{ .target = target, .optimize = optimize });
const vaporize_module = vaporize_dep.module("vaporize");
vaporize_module.addImport("vapor", vapor_module);
exe.root_module.addImport("vaporize", vaporize_module);
```

{#rendering-forms}

## Rendering Forms

This is where Vaporize shines. Define a struct, and Vaporize generates a complete form with inputs, validation, error handling, and submission.

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Vaporize = @import("vaporize");

const Form = struct {
    email: []const u8 = "",
    password: []const u8 = "",

    // Needed for submitting, even when there is nothing to check
    pub const __validations = .{};
};

var vaporizer: Vaporize.Compiler = undefined;
var form: Vaporize.Form(Form) = .{};

pub fn init() void {
    // Initialize the vaporize compiler
    vaporizer = Vaporize.init(Vapor.arena(.persist), .{}) catch |err| {
        std.log.err("Failed to initialize vaporizer: {any}", .{err});
        return;
    };

    // Compile the form
    form.compile() catch |err| {
        std.log.err("Failed to compile form: {any}", .{err});
        return;
    };

    Vapor.Page(.{ .route = "/signup" }, render, null);
}

fn render() void {
    form.render();
}
```

That's it. Two fields in a struct, and you have a form. Call `init` from your app's `init`, after `Vapor.init`.

Every field needs a default value. Without `__validations` the form shows, but submitting it only logs an error.

@simple_form

### Type-Driven Field Generation

Vaporize inspects your struct types and generates the appropriate input:

| Zig Type                  | Generated Input                                      |
| ------------------------- | ---------------------------------------------------- |
| `[]const u8`              | TextField                                            |
| `[]const []const u8`      | TextArea, only inside a nested struct                |
| `i32`, `u32`, etc.        | Number TextField, which starts at 0                  |
| `Vaporize.Condition(Form)` | Switch that shows a section                          |
| `enum`                    | Radio buttons, but the choice is not in the result   |
| A struct                  | A section with its own fields                        |

Other types, such as `bool` and floats, get no input.

Your types _are_ your schema. No duplication, no drift between data and UI.

### The Order of Fields

The values of a submitted form go to the fields of your struct **by position**, and to the fields inside a nested struct **by name**. So:

- Put plain fields first and nested structs last.
- Leave out fields without an input. They shift the values of the fields after them.
- Do not use the same field name in two nested structs.
- Have at least as many inputs on the page as the struct has fields. Otherwise the last sections stay empty. This happens when a section has nothing but a switch.

### Adding Validation

Add a `__validations` field to your struct for field-level validation:

```zig
const Validation = Vaporize.Validation;

const Form = struct {
    username: []const u8 = "",
    email: []const u8 = "",
    phonenumber: []const u8 = "",
    password: []const u8 = "",
    age: u8 = 0,

    pub const __validations = .{
        .username = Validation{ .min = 3, .max = 10, .err = "Username must be between 3 and 10 characters" },
        .email = Validation{ .field_type = .email },
        .phonenumber = Validation{ .field_type = .telephone },
        .password = Validation{ .field_type = .password },
        .age = Validation{
            .min_value = 18,
            .max_value = 120,
            .err = "Age must be between 18 and 120",
        },
    };
};
```

Validation field names must match struct field names. The `__` prefix is a convention to indicate "framework metadata" - these are read at comptime, not included in your form data.

`.field_type` also picks the input: `.password` hides what is typed, and with `.email` the browser checks the address as well.

@form

### Type Boundaries as Validation

Notice `age: u8` above. A `u8` can only hold values 0-255. Vaporize gives the input that range, and the browser does not submit a number outside it. The lowest value is always 0, also for signed types such as `i32`.

For strings, set `.max` in `__validations`: `.max = 16` shows an error when the input is longer than 16 characters.

### Custom Components

Override any field's rendering with `__components`:

```zig
const Validation = Vaporize.Validation;
const ValidationError = Vaporize.ValidationError;

const CheckoutForm = struct {
    payment_method: []const u8 = "",
    country: []const u8 = "",

    pub const __validations = .{
        .payment_method = Validation{ .required = true },
    };

    pub const __components = .{
        .payment_method = PaymentMethod,
    };
};

fn PaymentMethod(_: *CheckoutForm, err: ?ValidationError) void {
    // One element around it all, so the message does not push the next field aside
    Stack().children({
        TextField(.string)
            .fieldName("payment_method")
            .placeholder("Card or invoice")
            .end();

        if (err) |e| Text(e.message).end();
    });
}
```

The form reads its values from the inputs on the page. So your component needs an input with the field's name, set with `.fieldName`. For a field of a nested struct it can also set the value itself, through the first argument: `form.payment.method = "invoice";`.

You get full control when you need it, automatic generation when you don't.

### Nested Structs and Conditionals

Forms can have sections via nested structs, and sections that show on a condition:

```zig
const CheckoutForm = struct {
    account: struct {
        email: []const u8 = "",
        password: []const u8 = "",
    } = .{},

    details: struct {
        ship_elsewhere: Vaporize.Condition(CheckoutForm) = .{
            .callback = onShipElsewhere,
            .target_field = "shipping",
        },
    } = .{},

    shipping: struct {
        address: []const u8 = "",
        city: []const u8 = "",
    } = .{},

    pub const __validations = .{
        .email = Vaporize.Validation{ .field_type = .email },
    };
};

fn onShipElsewhere(_: *CheckoutForm) void {
    std.log.info("The switch was used", .{});
}
```

Nested structs become form sections. `Vaporize.Condition` is a switch for the section named in `.target_field`: hidden at first, shown while the switch is on. The target must be a nested struct, not a single field.

The callback fires when the switch changes. Vaporize shows and hides the section itself, so the callback is only for what else you want to do. The switch's `.value` is always `false` there.

Validation checks top-level fields and fields one struct deep, by the field's own name. It does not reach a struct inside a nested struct.

@complex_form

### Handling Submission

```zig
const Form = struct {
    email: []const u8 = "",

    pub const __validations = .{
        .email = Vaporize.Validation{ .field_type = .email },
    };
};

var form: Vaporize.Form(Form) = .{
    .on_submit = onSubmit,
};

fn onSubmit(data: Form) void {
    if (hasErrors()) return;

    // data is your struct, fully typed
    std.log.info("Submitted: {s}", .{data.email});
}

fn hasErrors() bool {
    const inner = form.inner_form orelse return true;
    const result = inner.validation_error orelse return true;
    // Fields that passed are in the list too, with an empty message
    for (result.errors.items) |e| {
        if (e.message.len > 0) return true;
    }
    return false;
}
```

Your submit handler receives the actual struct type. Not a hashmap of strings - your struct, with your types.

> **Check for errors first.** Vaporize calls `on_submit` after validating, **also when a field failed**. The messages show beside the fields, but your handler still runs. Do not use `result.valid` for the check: it stays `false` after the first failed submit.

Set `.on_submit` before `form.compile()`. The form keeps the handler it had then. And check the data again on your server: anyone can send it a request without your form.

---

{#vaporizing-markdown}

## Vaporizing Markdown

Vaporize also converts markdown into native Vapor components. Same rendering pipeline as hand-written UI.

```zig
const std = @import("std");
const Vapor = @import("vapor");
const Vaporize = @import("vaporize");

var vaporizer: Vaporize.Compiler = undefined;
var markdown: vaporizer.MarkDown(.{}) = .{};

const markdown_text =
    \\# Main Heading
    \\
    \\- Item 1
    \\  - Nested item 1
    \\  - Nested item 2
    \\- Item 2
    \\
    \\This is the second paragraph.
;

pub export fn init() void {
    Vapor.init(.{});
    vaporizer = Vaporize.init(Vapor.arena(.persist), .{}) catch |err| {
        std.log.err("Failed to initialize vaporizer: {any}", .{err});
        return;
    };

    markdown.compile(markdown_text) catch |err| {
        std.log.err("Failed to compile markdown: {any}", .{err});
        return;
    };

    Vapor.Page(.{ .route = "/" }, render, null);
}

fn render() void {
    markdown.render() catch |err| {
        Vapor.TextFmt("Failed to render markdown: {any}", .{err}).end();
    };
}
```

Vaporize compiles markdown while your app runs, so it also works for dynamic content (user-generated markdown, live editors). For static content (docs, blog posts) you can prerender the pages when you build the site, see [Releasing](/docs/vapor/concepts/releasing).

`.deinit()` frees a compiled document.

### What Markdown It Knows

Headings, paragraphs, lists, links, code, tables and `>` quotes, and a few things of its own:

- `{#name}` on a line above a heading makes an anchor to link to.
- `>>>` before a text aligns it to the right.
- `:::` opens and closes a container.
- `@tag` shows one of your components.

### Embedding Components in Markdown

Pass Vapor components as arguments, reference them with `@tag`:

```zig in:vaporize-components
var markdown: vaporizer.MarkDown(.{
    .{ .tag = "counter", .function = counter },
    .{ .tag = "demo", .function = interactiveDemo },
}) = .{};

const markdown_text =
    \\# Interactive Documentation
    \\
    \\Here's a live counter:
    \\
    \\@counter
    \\
    \\And a more complex demo:
    \\
    \\@demo
;
```

`counter` and `interactiveDemo` are functions of yours, `fn () void`. This is how the Vapor documentation site works. Markdown for prose, `@component` tags for interactive examples. Best of both worlds.

@text_area

@realtime_markdown

### One Vaporizer Instance

Initialize once, use everywhere:

```zig file:instances.zig
// instances.zig
pub var vaporizer: Vaporize.Compiler = undefined;

pub fn init() void {
    Vapor.init(.{});
    vaporizer = Vaporize.init(Vapor.arena(.persist), .{}) catch unreachable;
}
```

```zig
// any other file
const Instances = @import("instances.zig");

var markdown: Instances.vaporizer.MarkDown(.{}) = .{};
```

Since we compile to a single WASM binary, all vaporized content shares the same `Text`, `Row`, `ListItem` code. Each document still takes memory for its own text and nodes.

The second argument of `Vaporize.init` is a `Vaporize.StyleConfig`. Each field is a vapor style and has a default:

```zig in:vaporize-style
vaporizer = Vaporize.init(Vapor.arena(.persist), .{
    .text_style = .{ .visual = .{ .text_color = .palette(.text) } },
    .heading_style = .{ .visual = .{ .text_color = .palette(.tint) } },
}) catch unreachable;
```

The others are `code_style`, `link_style`, `list_style`, `button_style`, `switch_style`, `text_field_style`, `submit_style`, `struct_style`, and `table_style` with `table_header_style`, `table_row_style` and `table_cell_style`. Forms use the styles of the first `Vaporize.init` in your app, another reason to call it once.

---

### Vaporize API Reference

**Markdown**

- `vaporizer.MarkDown(.{})` - Create a markdown type, optionally with component tags
- `.compile(string)` - Parse and compile markdown to component tree
- `.render()` - Render the compiled tree, returns an error if it cannot
- `.deinit()` - Free the compiled tree

**Forms**

- `Vaporize.Form(StructType)` - Create a form type from a struct
- `.compile()` - Compile struct to form components
- `.render()` - Render the form
- `.on_submit` - Called with your struct on every submit, also when validation failed
- `__validations` - Field validation rules (field names must match struct), required for submitting
- `__components` - Custom component overrides

**Validation Options**

- `.field_type` - `.string`, `.number`, `.email`, `.password`, `.telephone`, `.credit_card`, `.expiry`, `.cvv`, `.radio`. A `.password` needs 8 characters or more, with an uppercase letter, a lowercase letter and a number
- `.min`, `.max` - String length constraints
- `.min_value`, `.max_value` - Numeric constraints
- `.includes`, `.excludes` - Text that must, or must not, be in the value
- `.required` - Field cannot be empty
- `.match` - Must match another field of the same struct (with `.target_field`)
- `.trim` - Ignore spaces around the value when checking it, on by default
- `.placeholder` - Input placeholder text
- `.err` - Custom error message, for every check of the field
