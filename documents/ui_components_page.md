{#opaque-ui-guide}

# Opaque UI Component Library

#### A comprehensive guide to using and building components with Vapor's Opaque UI library.

---

{#getting-started}

## Getting Started

### Installation

%zig fetch --save=opaque_ui "git+https://github.com/senet-toolbox/opaque#v0.1.30"

opaque-ui v0.1.30 needs Zig 0.17.0. In `build.zig`, give it your app's `vapor`, `theme` and `config` modules, then import it:

```zig build in:opaque-build
const opaque_ui = b.dependency("opaque_ui", .{
    .target = target,
    .optimize = optimize,
}).module("opaque_ui");
opaque_ui.addImport("vapor", vapor_module);
opaque_ui.addImport("theme", theme_module);
opaque_ui.addImport("config", config_module);

exe.root_module.addImport("opaque-ui", opaque_ui);
```

### Imports

```zig
const Opaque = @import("opaque-ui");

// Components
const Select = Opaque.Select;
const Table = Opaque.Table;
const Column = Opaque.Column;
const Action = Opaque.Action;
const Chart = Opaque.Chart;
const Field = Opaque.Field;
const Accordion = Opaque.Accordion;
const Alert = Opaque.Alert;
const Sheet = Opaque.Sheet;
const Toast = Opaque.Toast;
const ComboBox = Opaque.ComboBox;
const ComboBoxDialog = Opaque.ComboBoxDialog;
const Switch = Opaque.Switch;
const Tabs = Opaque.Tabs;
const Menu = Opaque.Menu;
const Avatar = Opaque.Avatar;
const Badge = Opaque.Badge;
const Breadcrumb = Opaque.Breadcrumb;
const Pagination = Opaque.Pagination;
const Skeleton = Opaque.Skeleton;
const Segmented = Opaque.Segmented;
const CodeInput = Opaque.CodeInput;
const Focus = Opaque.Focus;
```

The samples below also use Vapor's own `Box`, `Row`, `Stack`, `Text` and `Button`.

{#theme-icons-fonts}

### Theme, Icons and Fonts

The components take their colours and icons from your app. A new app has fewer than they need, so add these to `ThemeTokens` and `Colors` in `Theme.zig`:

```text
background          text                  text_color          text_muted
tint                border_color          border_color_light  highlight_color
icon_color          disabled              grid_color          alternate_background
code_*              (the code components: JsonEditor and others)
```

And add the icons to `IconTokens` in `config.zig`. The compiler names each token that is missing. Opaque's [check](https://github.com/senet-toolbox/opaque/tree/v0.1.30/check) folder has a `theme.zig` and a `config.zig` with all of them, to copy from. The icons in the samples below, such as `.trash`, must be in your `config.zig` too. See [Theme and Icons](/docs/vapor/concepts/theme-and-icons).

The fonts are Montserrat, IBM Plex Sans, IBM Plex Mono and DM Mono. Load them with `Vapor.setFonts`, or the browser shows its own font.

### Initialization

```zig
pub export fn init() void {
    Vapor.init(.{});

    // Initialize all Opaque components
    Opaque.new();
    Opaque.initAnimations();
    // Alert, ComboBoxDialog and Table take their keys through it
    Opaque.OverlayManager.init();

    // Or initialize specific components
    Opaque.Field.new();
    Opaque.Toast.new();
    // etc.
}
```

---

{#select-component}

## Select Component

Type-safe dropdown: pick one value from a list. For a list of actions, use a Menu.

### Basic Usage

```zig
const Select = Opaque.Select;

const Status = enum { pending, success, err };

var status_select: Select(Status) = undefined;

var options = [_]Select(Status).Item{
    .{ .value = Status.pending, .label = "Pending" },
    .{ .value = Status.success, .label = "Success" },
    .{ .value = Status.err, .label = "Error" },
};

fn init() void {
    status_select = .fromItems(&options);
    status_select.trigger = "Select Status";
    status_select.on_select = onStatusSelect;
}

fn onStatusSelect(_: *Select(Status), item: *Select(Status).Item) void {
    Vapor.print(.info, "Selected: {s}", .{item.label});
}

fn render() void {
    status_select.render();
}
```

### With Default Value

```zig in:opaque-select
fn init() void {
    status_select = .fromItems(&options);
    status_select.default(.{ .value = Status.pending, .label = "Pending" });
}
```

### Select Item Structure

```text
pub const Item = struct {
    value: T,                              // The actual value
    label: []const u8,                     // Display text
    icon: ?Vapor.IconTokens = null, // Optional icon
    is_selected: bool = false,             // Selection state
    _is_shown: bool = true,                // Visibility (for search)
};
```

### Select Methods

| Method                   | Description                                              |
| ------------------------ | -------------------------------------------------------- |
| `.fromItems(items)`      | Create from item array; the trigger reads "Select"       |
| `.init(trigger, groups)` | Create from titled `Group`s, with your placeholder       |
| `.render()`              | Render the select                                        |
| `.toggle()`              | Toggle dropdown                                          |
| `.close()`               | Close dropdown                                           |
| `.default(item)`         | Pick the item with that label, without calling on_select |
| `.selectedValue()`       | The picked value, or null                                |
| `.selectedItem()`        | The picked item, or null                                 |
| `.resetColumns(items)`   | Replace the items                                        |

Picking the chosen item again clears the choice, and `on_select` is called for that too. Check `.selectedValue()` there. `trigger_label` names the button for screen readers.

---

{#table-component}

## Table Component

Data table with sorting, filtering, pagination, and actions.

### Basic Table

```zig
const Table = Opaque.Table;
const Column = Opaque.Column;
const Action = Opaque.Action;

const Data = struct {
    id: usize,              // REQUIRED: Table needs an 'id' field
    status: Status,
    email: []const u8,
    amount: i32,
};

const Status = enum { pending, success, err };

const columns = [_]Column(Data){
    Column(Data){
        .title = "Status",
        .key = "status",
        .width = 100,
        .filter = true,     // Enable enum filtering
    },
    Column(Data){
        .title = "Email",
        .key = "email",
        .width = 100,
        .sort = .asc,       // Enable sorting, ascending first
        .search = true,     // Enable text search
    },
    Column(Data){
        .title = "Amount",
        .key = "amount",
        .width = 100,
    },
};

fn handleDelete(item: *Data) void {
    Vapor.print(.info, "Delete: {s}", .{item.email});
}

fn handleEdit(item: *Data) void {
    Vapor.print(.info, "Edit: {s}", .{item.email});
}

const MyTable = Table(Data, &columns, .{
    .actions = &[_]Action(Data){
        .{ .label = "Delete", .on_action = handleDelete, .icon = .trash },
        .{ .label = "Edit", .on_action = handleEdit, .icon = .pencil },
    },
});

var table: MyTable = undefined;
var data: []Data = &.{}; // your rows

fn init() void {
    table.init(data);
    table.on_select = onRowSelect;
}

fn onRowSelect(item: *Data) void {
    Vapor.print(.info, "Selected row: {d}", .{item.id});
}

fn render() void {
    table.render();
}
```

### Column Configuration

```text
pub const Column = struct {
    title: []const u8,                     // Column header
    key: []const u8,                       // Field name in struct
    width: ?f32 = null,                    // In px; null uses style.column_width
    alignment: ?Align = .none,             // Text alignment
    sort: ?Sort = null,                    // Order of the first click: .asc, .desc, or null
    render: ?*const fn (*T) void = null,   // Custom cell renderer
    search: bool = false,                  // Enable text search
    filter: bool = false,                  // Enable enum filtering
};
```

The rows keep the order of your slice until the first click on a heading.

### Table Methods

| Method         | Description                                   |
| -------------- | --------------------------------------------- |
| `.init(data)`  | Initialize with a `[]T` slice, once           |
| `.render()`    | Render the table                              |
| `.refresh()`   | Refresh after data change                     |
| `.delete(id)`  | Remove the row with that id; false if none    |

### Table Fields

Set them after `init`.

| Field           | Default       | Description                                                      |
| --------------- | ------------- | ---------------------------------------------------------------- |
| `display_mode`  | `.paginated`  | `.paginated`, `.virtual` (draws only rows in view) or `.all`     |
| `per_page`      | `10`          | Rows per page when paginated                                     |
| `on_select`     | `null`        | Called with a row when its checkbox is clicked                   |
| `on_select_all` | `null`        | Called when the heading's checkbox is clicked                    |
| `on_row_click`  | `null`        | Called with the active row when Enter is pressed                 |
| `file_name`     | `"content"`   | Names the table for screen readers                               |
| `style`         | `TableStyle`  | Fonts, colours, borders and sizes, per instance                  |

### Keyboard Navigation

The table is an ARIA grid with one active cell. Tab into it and the keys move that cell:

| Key                     | Action                                                     |
| ----------------------- | ---------------------------------------------------------- |
| Arrow keys              | Move the active cell                                       |
| Home / End              | First / last column; with Ctrl (Cmd), first / last row     |
| Page Up / Page Down     | Previous / next page; a page's worth of rows when not paginated |
| Space                   | Select or deselect the active row (calls `on_select`)      |
| Enter                   | Call `on_row_click` with the active row                    |

The active cell is marked when the focus came from the keyboard, not after a click.

---

{#chart-component}

## Chart Component

Bar, line, area, scatter, pie and donut charts, with legends, zoom and reference lines.

### Basic Chart

```zig
const Chart = Opaque.Chart;

var chart: Chart = undefined;

fn init() void {
    chart = Chart.init(Vapor.arena(.persist), .{
        .height = 300,
        .width = 600, // a starting width; the chart then follows its parent's width
        .palette = .{ .colors = &.{ "#3b82f6", "#ef4444" } },
    });

    const sales = [_]Chart.Point{
        .{ .x = 1, .y = 90 },
        .{ .x = 2, .y = 70 },
        .{ .x = 3, .y = 45 },
        .{ .x = 4, .y = 50 },
        .{ .x = 5, .y = 65 },
    };

    const costs = [_]Chart.Point{
        .{ .x = 1, .y = 20 },
        .{ .x = 2, .y = 35 },
        .{ .x = 3, .y = 30 },
        .{ .x = 4, .y = 50 },
        .{ .x = 5, .y = 45 },
    };

    chart.addSeries(.bar, "Sales", &sales, .{ .color = .palette(.text) }) catch unreachable;
    chart.addSeries(.line_smooth, "Costs", &costs, .{ .color = .palette(.tint) }) catch unreachable;

    chart.xAxis(.{ .label = "Month", .tick_count = 6 });
    chart.yAxis(.{ .label = "USD ($)", .tick_count = 5 });
    chart.legend(.{ .position = .top_left });
    chart.build() catch unreachable;
}

fn render() void {
    chart.render();
}
```

### Update Chart Data

```zig in:opaque-chart
fn updateData() void {
    const new_sales = [_]Chart.Point{
        .{ .x = 1, .y = 40 },
        .{ .x = 2, .y = 95 },
        // ...
    };

    const new_costs = [_]Chart.Point{
        .{ .x = 1, .y = 80 },
        .{ .x = 2, .y = 20 },
        // ...
    };

    chart.updateSeries(&.{
        Chart.SeriesData{ .name = "Sales", .data = &new_sales },
        Chart.SeriesData{ .name = "Costs", .data = &new_costs },
    });
}
```

### Reference Lines, Zoom and Labels

Add a line or a band before `build`:

```zig in:opaque-chart-init
chart = Chart.init(Vapor.arena(.persist), .{
    .zoom = .xy,                   // .x (default), .xy or .none
    .empty_text = "No sales yet",  // Shown when there are no points
    .tooltip_total = true,         // A Total row in the tooltip
    .animate = false,              // No fade when it first shows
});

// A line at 80, and a band from 20 to 40
try chart.reference(.{ .value = 80, .label = "Target" });
try chart.reference(.{ .value = 20, .to = 40, .label = "Normal" });

// Writes the labels of the axis, and the values in the tooltip
chart.yAxis(.{ .formatter = dollars });
```

```zig
fn dollars(value: f64, buf: []u8) []const u8 {
    return std.fmt.bufPrint(buf, "${d:.0}", .{value}) catch "";
}
```

Drag over the plot to zoom. `.axis = .x` puts a reference at an x value.

### Series Types

| Type           | Description           |
| -------------- | --------------------- |
| `.bar`         | Bar chart             |
| `.stacked_bar` | Stacked bar chart     |
| `.line`        | Line chart            |
| `.line_smooth` | Smooth line chart     |
| `.area`        | Area chart            |
| `.area_smooth` | Smooth area chart     |
| `.scatter`     | Scatter plot          |
| `.pie`         | Pie chart             |
| `.donut`       | Donut chart           |

---

{#field-component}

## Field Component

Form input field with floating labels and validation.

### Basic Usage

```zig
const Field = Opaque.Field;

var email: []const u8 = "";
var password: []const u8 = "";
var age: i32 = 0;

fn init() void {
    Field.new();
}

fn render() void {
    Stack().spacing(16).children({
        Field.render(.{
            .label = "Email",
            .value = .{ .email = &email },
        });

        Field.render(.{
            .label = "Password",
            .value = .{ .password = &password },
        });

        Field.render(.{
            .label = "Age",
            .value = .{ .number = &age },
        });
    });
}
```

### Field Types

```text
pub const Value = union(enum) {
    string: *[]const u8,
    password: *[]const u8,
    number: *i32,
    email: *[]const u8,
    credit_card: *[]const u8,
    telephone: *[]const u8,
    float: *f32,
    date: *Vapor.DateTime,
    int64: *i64,
};
```

For a `bool`, use a Switch or a Checkbox.

Each pointer must stay at one address: a module-level var, not a render-function local or an element of a growing array.

### Field Options

```zig
const Field = Opaque.Field;

var card_number: []const u8 = "";

fn handleChange(evt: *Vapor.Event) void {
    Vapor.print(.info, "Typed: {s}", .{evt.text()});
}

fn render() void {
    Field.render(.{
        .label = "Card Number",
        .value = .{ .credit_card = &card_number },
        .trans_label = true,           // Always show label above
        .placeholder = .{ .string = "1234 5678 9012 3456" },
        .on_change = handleChange,
        .id = "unique-id",             // Custom stable ID
    });
}
```

`on_focus`, `on_blur` and `on_enter` take the same kind of function.

### Auto-Formatting

The Field component automatically formats:

- **Credit cards**: `1234567890123456` → `1234 5678 9012 3456`
- **Phone numbers**: `1234567890` → `(123) 456-7890`

---

{#accordion-component}

## Accordion Component

Expandable content sections.

```zig
const Accordion = Opaque.Accordion;

var accordion: Accordion = undefined;

var items = [_]Accordion.AccordionItem{
    .{
        .title = "Section 1",
        .description = "Content for section 1...",
        .trigger = AccordionTrigger,
        .content = AccordionContent,
    },
    .{
        .title = "Section 2",
        .description = "Content for section 2...",
        .trigger = AccordionTrigger,
        .content = AccordionContent,
    },
};

fn AccordionTrigger(item: *Accordion.AccordionItem) void {
    Text(item.title).font(16, 700, .palette(.text_color)).end();
}

fn AccordionContent(item: *Accordion.AccordionItem) void {
    Text(item.description).font(14, 400, .palette(.text_color)).end();
}

fn init() void {
    accordion = Accordion.init(&items);
}

fn render() void {
    accordion.render();
}
```

Set `.is_open = true` on an item to start it open. A panel opens to its content's height, whatever it is; a closed panel is out of the tab order and hidden from screen readers.

---

{#sheet-drawer}

## Sheet (Drawer) Component

Slide-in panel from any edge.

```zig
const Sheet = Opaque.Sheet;

var sheet: Sheet = undefined;

fn sheetContent(_: *Sheet) void {
    Stack().padding(.all(24)).children({
        Text("Sheet Content").font(24, 700, .palette(.text_color)).end();
        Button(Sheet.close, .{&sheet}).children({
            Text("Close").end();
        });
    });
}

fn init() void {
    sheet = Sheet.init(.bottom);  // .top, .left, .right, .bottom
    sheet.label = "Example drawer"; // Names it for screen readers
    sheet.content = sheetContent;
}

fn render() void {
    Button(Sheet.open, .{&sheet})
        // Focus comes back here when the drawer closes.
        .ref(&sheet.trigger)
        .children({
        Text("Open Drawer").end();
    });
    sheet.render();
}
```

Drag the handle on its edge to resize it.

| Field       | Default | Description                                                   |
| ----------- | ------- | ------------------------------------------------------------- |
| `size`      | `384`   | Its width in px, or its height from the top or bottom         |
| `max_width` | `512`   | How far it can be dragged open, in px                         |
| `on_close`  | `null`  | Called with the sheet when it closes                          |

---

{#toast-component}

## Toast Component

Notification messages.

```zig
const Toast = Opaque.Toast;

fn init() void {
    Toast.new();
}

fn showToasts() void {
    Toast.success(.{ .title = "Success", .description = "Operation completed" });
    Toast.err(.{ .title = "Error", .description = "Something went wrong" });
    Toast.warning(.{ .title = "Warning", .description = "Please check input" });
    Toast.info(.{ .title = "Info", .description = "New update available" });
}

fn render() void {
    Button(showToasts, .{}).children({
        Text("Show Toast").end();
    });

    // Render toast stack (usually at root level)
    Toast.renderStack();
}
```

Toasts show at the top right. `Toast.setPosition(.bottom_left)` moves them; the others are `.top_left`, `.top_right` and `.bottom_right`. Colours are globals: `Toast.background`, `Toast.text_color`, `Toast.border_color`, and for one type `Toast.success_background`, `Toast.err_icon_color` and so on.

---

{#alert-dialog}

## Alert Component

Modal dialog for confirmations.

```zig
const Alert = Opaque.Alert;

var alert: Alert = undefined;

fn alertContent(_: *Alert) void {
    Stack().spacing(16).children({
        Text("Are you sure?").font(22, 700, .palette(.text_color)).end();
        Text("This action cannot be undone.").font(14, 400, .palette(.text_color)).end();

        Box().layout(.right_center).spacing(16).children({
            Button(Alert.close, .{&alert}).children({
                Text("Cancel").end();
            });
            Button(confirmAction, .{}).children({
                Text("Confirm").end();
            });
        });
    });
}

fn confirmAction() void {
    // Do action
    alert.close();
}

fn onDismiss() void {
    // Escape, or a click outside
}

fn init() void {
    alert = Alert.init(alertContent);
    alert.label = "Delete item"; // Names it for screen readers
    alert.on_close = onDismiss;
}

fn render() void {
    Button(Alert.open, .{&alert})
        // Focus comes back here when the alert closes.
        .ref(&alert.trigger)
        .children({
        Text("Delete Item").end();
    });
    alert.render();
}
```

### Alert Fields

| Field        | Default                                            | Description                                                         |
| ------------ | -------------------------------------------------- | ------------------------------------------------------------------- |
| `content`    | `null`                                             | Draws what's in the box; your buttons call `close`                  |
| `background` | `.palette(.background)`                            | The box's background                                                |
| `border`     | `.round(.palette(.border_color_light), .all(12))`  | The box's border and corners                                        |
| `padding`    | `.all(24)`                                         | Room around your content                                            |
| `max_width`  | `440`                                              | The box's widest, in px; on a narrow screen it keeps 16px from each edge |
| `backdrop`   | `.transparentize(.black, 0.4)`                     | Over the blurred page behind it                                     |
| `label`      | `"Alert"`                                          | Names it for screen readers                                         |
| `trigger`    | `.{}`                                              | Bind your open button with `.ref(&alert.trigger)`; focus returns to it on close |
| `on_enter`   | `null`                                             | Called on Enter while open; the alert stays open                    |
| `on_close`   | `null`                                             | Called when dismissed by Escape or a click outside, not by your `close` calls |

Opening it moves the focus into the box (role=alertdialog); Escape or a click outside closes it.

---

{#combobox-component}

## ComboBox Component

Searchable multi-select: a search box filters the list by label, and each item toggles a check. Escape or a click outside closes it.

```zig
const ComboBox = Opaque.ComboBox;

const Status = enum { pending, success, err };

var combobox: ComboBox(Status) = undefined;

var options = [_]ComboBox(Status).Item{
    .{ .value = Status.pending, .label = "Pending" },
    .{ .value = Status.success, .label = "Success" },
    .{ .value = Status.err, .label = "Error" },
};

fn init() void {
    combobox = .fromItems(&options);
    combobox.trigger = "Status";
    // Starts with Pending ticked.
    combobox.default(.{ .value = Status.pending, .label = "Pending" });
}

fn render() void {
    combobox.render();
}
```

---

{#combobox-dialog}

## ComboBox Dialog Component

Full-screen searchable command palette.

```zig
const ComboBoxDialog = Opaque.ComboBoxDialog;
const Item = Opaque.Item;
const Dialog = ComboBoxDialog([]const u8);

var dialog: Dialog = undefined;

fn onSelect(item: *Item([]const u8)) void {
    Vapor.navigate(item.value);
    dialog.close();
}

fn onDialogClose() void {
    // Called once it closes: Escape, a pick, or a click outside
}

fn init() void {
    dialog = .fromItems(&.{
        Item([]const u8){ .value = "/", .label = "Home", .icon = .house },
        Item([]const u8){ .value = "/settings", .label = "Settings", .icon = .gear },
        Item([]const u8){ .value = "/profile", .label = "Profile" },
    });
    dialog.on_select = onSelect;
    dialog.on_close = onDialogClose;
}

fn openDialog() void {
    dialog.clearAll();
    dialog.clearText();
    dialog.open();
}

fn render() void {
    Button(openDialog, .{}).children({
        Text("Open Command Palette").end();
    });
    dialog.render();
}
```

Items are `Opaque.Item(T)`: `value`, `label`, and optional `icon`, `description` and `link`. Up and Down move through the shown items, Enter picks, Escape closes.

---

{#switch-component}

## Switch Component

Toggle switch control. It keeps its own on/off state; your callback hears each flip.

```zig
const Switch = Opaque.Switch;

var enabled = false;

fn onToggle() void {
    enabled = !enabled;
}

fn init() void {
    Switch.new();
}

fn render() void {
    Box().layout(.x_between_center).children({
        Text("Enable Feature").end();
        // render(aria_label, on_change, args): the label names it for screen readers
        Switch.render("Enable feature", onToggle, .{});
    });
}
```

---

{#tabs-component}

## Tabs Component

Tabbed content navigation. `NavBar` draws the tabs and returns the selected index; the panels are yours to draw.

```zig
const Tabs = Opaque.Tabs;

fn init() void {
    Tabs.new();
}

fn render() void {
    // Tabs are kept under their tag, so the selection survives rerenders.
    const index = Tabs.NavBarLabelled("settings-tabs", &.{ "Account", "Password", "Notifications" }, "Account settings");
    switch (index) {
        0 => Text("Change your name, email and avatar.").end(),
        1 => Text("Update your password.").end(),
        2 => Text("Choose which emails you receive.").end(),
        else => {},
    }
}
```

### Controlled Tabs

```zig
const Tabs = Opaque.Tabs;

var selected: []const u8 = "Activity";

fn onTab(tabs: *Tabs) void {
    selected = tabs.active_tab orelse selected;
}

fn render() void {
    _ = Tabs.create("controlled-tabs", &.{ "Overview", "Activity", "Settings" })
        .default(selected)   // selects it on every render
        .onClick(onTab)      // after a click or a key
        .render();
}
```

| Function                                   | Description                                      |
| ------------------------------------------ | ------------------------------------------------ |
| `Tabs.NavBar(tag, names)`                  | Draw the tabs; returns the selected index        |
| `Tabs.NavBarLabelled(tag, names, label)`   | The same, with the tab list named for screen readers |
| `Tabs.create(tag, names)`                  | Configure first: `.default`, `.onClick`, `.ariaLabel`, then `.render()` or `.Trigger(fn)` |
| `Tabs.switchToTab(tag, index)`             | Select a tab from outside                        |

Tab reaches the selected tab; Left and Right move to the next one, Home and End to the first and last.

---

{#menu-component}

## Menu Component

A button that opens a list of actions (the ARIA menu button pattern). For a value that stays chosen, use a Select.

```zig
const Menu = Opaque.Menu;

const items = [_]Menu.Item{
    .{ .label = "Edit", .icon = .pencil, .shortcut = "E" },
    .{ .label = "Duplicate", .shortcut = "D" },
    .{ .label = "Archive", .disabled = true },
    // A line above it groups it apart.
    .{ .label = "Delete", .icon = .trash, .destructive = true, .separator_before = true },
};

var menu: Menu = undefined;

fn onPick(item: *const Menu.Item, index: usize) void {
    Vapor.print(.info, "Picked {s} ({d})", .{ item.label, index });
}

fn init() void {
    menu = Menu.init("Actions", &items, onPick);
}

fn render() void {
    menu.render();
}
```

### Custom Trigger

```zig in:opaque-menu
fn init() void {
    // The label names the icon-only button for screen readers.
    menu = Menu.init("Account menu", &items, null);
    menu.placement = .bottom_left;
}

fn dots() void {
    Vapor.Icon(.three_dots).font(16, 400, .palette(.text_color)).end();
}

fn render() void {
    menu.renderWith(dots, .{});
}
```

### Menu Item Structure

```text
pub const Item = struct {
    label: []const u8,
    icon: ?Vapor.IconTokens = null,
    shortcut: ?[]const u8 = null,   // Shown at the right; the menu doesn't bind the key
    destructive: bool = false,      // Coloured as a warning
    disabled: bool = false,         // Shown, can't be picked, the keys pass over it
    separator_before: bool = false, // A line above it
};
```

| Method / Field           | Description                                                        |
| ------------------------ | ------------------------------------------------------------------ |
| `Menu.init(label, items, on_select)` | Create, once                                           |
| `.render()`              | The standard button (label and chevron) with its menu              |
| `.renderWith(fn, args)`  | A button you draw; `label` still names it                          |
| `.open()` / `.close()` / `.toggle()` / `.isOpen()` | Control it yourself                      |
| `placement`              | Where the menu opens against its button; default `.bottom`         |

Colours are globals: `Menu.background`, `Menu.border_color`, `Menu.text_color`, `Menu.highlight`, `Menu.destructive_color`.

Opening it puts the focus on the first item (Down opens it there too, Up at the last). Up and Down move between items, wrapping round; Home and End go to the ends; a letter goes to the next item starting with it. Enter or Space picks. A pick, Escape, Tab or a click outside closes it, and the focus goes back to the button.

---

{#avatar-component}

## Avatar Component

A person's picture: their photo, or their initials on a colour picked from their name.

```zig
const Avatar = Opaque.Avatar;

fn render() void {
    Row().spacing(16).layout(.center).children({
        // A photo
        Avatar.render(.{ .name = "John Lennon", .src = "/assets/lenon.webp", .size = 48 });
        // No photo: initials, on a colour picked from the name
        Avatar.render(.{ .name = "Sarah Chen", .size = 48 });
        // A status dot, and a rounded square
        Avatar.render(.{ .name = "Alex Kim", .size = 48, .status = .busy, .shape = .rounded });
    });
}
```

### Avatar Group

```zig
const Avatar = Opaque.Avatar;

const team = [_]Avatar.Options{
    .{ .name = "Sarah Chen" },
    .{ .name = "Mike Johnson" },
    .{ .name = "Emily Davis" },
    .{ .name = "Alex Kim" },
    .{ .name = "Priya Patel" },
    .{ .name = "Tom Berg" },
};

fn render() void {
    // Four shown, then "+2" for the rest.
    Avatar.group(&team, 4);
}
```

### Avatar Options

```text
pub const Options = struct {
    name: []const u8,                      // Read by screen readers; the initials
    src: ?[]const u8 = null,               // Photo URL
    size: f32 = 40,                        // Width and height, in px
    shape: Shape = .circle,                // .circle or .rounded
    status: ?Status = null,                // .online, .away, .busy, .offline
    background: ?Vapor.Types.Color = null, // Behind the initials; unset, picked from the name
};
```

The photo is drawn over the initials, so one that fails to load leaves the initials showing. `Avatar.colors` holds the initials' backgrounds; `Avatar.initials` and `Avatar.colorFor` are there for your own drawing.

---

{#badge-component}

## Badge Component

A small label: a status, a tag, a count.

```zig
const Badge = Opaque.Badge;

fn render() void {
    Row().spacing(10).layout(.center).children({
        Badge.render(.{ .text = "Draft" });
        Badge.render(.{ .text = "New", .tone = .tint });
        Badge.render(.{ .text = "Active", .tone = .success, .dot = true });
        Badge.render(.{ .text = "Pending", .tone = .warning, .dot = true });
        Badge.render(.{ .text = "Failed", .tone = .danger, .icon = .x_lg });
        Badge.render(.{ .text = "v3.8.0", .tone = .outline });
    });
}
```

### Counts

```zig
const Badge = Opaque.Badge;

fn render() void {
    Row().spacing(8).layout(.center).children({
        Text("Alerts").end();
        // Past 99 it reads 99+; screen readers hear "150 alerts".
        Badge.count(150, "alerts");
    });
}
```

| Option / Global  | Default     | Description                                                     |
| ---------------- | ----------- | --------------------------------------------------------------- |
| `text`           |             | What it says                                                    |
| `tone`           | `.neutral`  | `.neutral`, `.tint`, `.success`, `.warning`, `.danger`, `.outline` |
| `icon`           | `null`      | Drawn before the text, in the tone's colour                     |
| `dot`            | `false`     | A dot before the text, in the tone's colour                     |
| `Badge.max_count`| `99`        | The largest count shown in full                                 |
| `Badge.success_color`, `warning_color`, `danger_color` | | The tones' colours                           |

---

{#breadcrumb-component}

## Breadcrumb Component

Where a page sits: links to the pages above it, then the page itself.

```zig
const Breadcrumb = Opaque.Breadcrumb;

fn render() void {
    Breadcrumb.render(&.{
        .{ .label = "Home", .url = "/", .icon = .home },
        .{ .label = "Components", .url = "/ui/components" },
        .{ .label = "Breadcrumb" },
    }, .{ .separator = .slash });
}
```

| Field / Global           | Default         | Description                                         |
| ------------------------ | --------------- | --------------------------------------------------- |
| Crumb `label`            |                 | What the crumb reads                                |
| Crumb `url`              | `null`          | Where it goes; the last crumb needs none            |
| Crumb `icon`             | `null`          | Drawn before the label                              |
| Options `label`          | `"Breadcrumb"`  | Names the trail for screen readers                  |
| Options `separator`      | `.chevron`      | `.chevron` (›) or `.slash` (/)                      |
| `Breadcrumb.muted_color` |                 | The links and separators                            |
| `Breadcrumb.current_color` |               | The current page, and a link under the pointer      |
| `Breadcrumb.font_size`   | `14`            | In px                                               |

The last crumb is the current page: text, not a link, marked `aria-current=page`. A trail too long for its row wraps.

---

{#pagination-component}

## Pagination Component

Page numbers for a long list: previous and next, the first and last pages, and those beside the current one.

```zig
const Pagination = Opaque.Pagination;

const rows = 1000;
const per_page = 20;

var page: usize = 0; // counts from 0; must outlive the render

fn fetch(new_page: usize) void {
    // Fetch the page's rows here
    _ = new_page;
}

fn render() void {
    Pagination.render(&page, rows / per_page, .{ .on_change = fetch });
}
```

| Option / Global                | Default         | Description                                      |
| ------------------------------ | --------------- | ------------------------------------------------ |
| `label`                        | `"Pagination"`  | Names the pages for screen readers               |
| `siblings`                     | `1`             | Pages shown on each side of the current one      |
| `on_change`                    | `null`          | Called with the new page, counted from 0         |
| `Pagination.current_background`|                 | The current page's fill; its number is `current_text` |
| `Pagination.hover_background`  |                 | A page under the pointer                         |
| `Pagination.size`              | `32`            | A button's width and height in px; at 32 the row fits a 375px phone |

Past `2 * siblings + 5` pages the row always has that many slots, so it never changes width. The previous and next arrows are disabled at the ends. `Pagination.slots(page, count, siblings, buf)` returns the row for your own drawing.

---

{#skeleton-component}

## Skeleton Component

Shapes where content will be while it loads, so the page keeps its layout.

```zig
const Skeleton = Opaque.Skeleton;

fn render() void {
    Stack().width(.percent(100)).spacing(16).children({
        Skeleton.render(.{ .height = 160, .radius = 12 });
        Row().width(.percent(100)).spacing(12).layout(.left_center).children({
            Skeleton.circle(40);          // an avatar
            Stack().width(.grow).spacing(8).children({
                Skeleton.render(.{ .width = .px(140), .height = 14 });
                Skeleton.text(2);         // two lines, the last one shorter
            });
        });
    });
}
```

| Option / Global   | Default                                        | Description        |
| ----------------- | ---------------------------------------------- | ------------------ |
| `width`           | `.percent(100)`                                | Its width          |
| `height`          | `16`                                           | In px              |
| `radius`          | `6`                                            | Corner radius, px  |
| `Skeleton.color`  | `.transparentize(.palette(.text_color), 0.12)` | Its fill           |

They pulse, and hold still when the system asks for less motion. Screen readers skip them: mark the region that is loading with `aria-busy`. `Opaque.new()` registers the pulse; call `Skeleton.new()` if you don't call that.

---

{#segmented-component}

## Segmented Component

A row of options, one of them chosen: a view, a period, a mode. For a choice that shows a different panel, use Tabs.

```zig
const Segmented = Opaque.Segmented;

const periods = [_][]const u8{ "Day", "Week", "Month", "Year" };
var period: usize = 1; // counts from 0; must outlive the render

fn render() void {
    Segmented.render(&period, &periods, .{ .label = "Period" });
}
```

| Option / Global          | Default  | Description                                           |
| ------------------------ | -------- | ----------------------------------------------------- |
| `label`                  |          | Names the group for screen readers (required)         |
| `on_change`              | `null`   | Called with the option chosen, counted from 0         |
| `full_width`             | `false`  | Stretches across its container, the options sharing the width |
| `Segmented.track_color`  |          | The track behind the options                          |
| `Segmented.chosen_color` |          | The chosen option's fill                              |
| `Segmented.muted_color`  |          | The other options' text                               |

A radio group to the keyboard and screen readers: one Tab stop, on the chosen option; the arrow keys move the choice and wrap round, Home and End go to the ends.

---

{#codeinput-component}

## CodeInput Component

A one-time code: a row of boxes, one character in each.

```zig
const CodeInput = Opaque.CodeInput;

var code: []const u8 = ""; // must outlive the render

fn verify(entered: []const u8) void {
    // Send it to your server
    _ = entered;
}

fn render() void {
    CodeInput.render(&code, .{ .label = "Verification code", .on_complete = verify });
}
```

| Option / Global          | Default                | Description                                          |
| ------------------------ | ---------------------- | ---------------------------------------------------- |
| `label`                  | `"Verification code"`  | Names the field for screen readers                   |
| `length`                 | `6`                    | How many characters the code has                     |
| `numeric`                | `true`                 | Digits only, on a phone's number pad; false takes letters and digits |
| `on_complete`            | `null`                 | Called with the code once every box is filled        |
| `CodeInput.border_color` |                        | The boxes' borders; the next box takes `text_color`  |
| `CodeInput.box_size`     | `44`                   | A box's width in px; its height is 8 more            |

One field lies over the boxes and takes the typing, so pasting, Backspace and a phone filling the code from a text message (`autocomplete=one-time-code`) all work. A pasted `123 456` becomes `123456`; anything past `length`, or not a digit when `numeric`, is dropped.

---

{#focus-ring}

## Focus Ring

Opaque's controls (buttons, select and menu items, tabs, checkboxes, radios, accordion triggers, table cells, pagination, segmented options, breadcrumb links and more) show one shared ring while they have keyboard focus. It shows on Tab, not on a mouse click (CSS `:focus-visible`).

```zig
pub export fn init() void {
    Vapor.init(.{});
    // The ring's colour; the text colour by default. Set it before the first render.
    Opaque.Focus.color = .palette(.tint);
}
```

| Function        | Description                                                                 |
| --------------- | --------------------------------------------------------------------------- |
| `Focus.ring()`  | 2px, 2px out from the control                                               |
| `Focus.inset()` | 2px, just inside the edge: for a control that fills a list, a menu or a table cell |

Give your own controls the same ring:

```zig
fn save() void {
    // Save it
}

fn render() void {
    Button(save, .{})
        .focusVisible(Opaque.Focus.ring())
        .children({
        Text("Save").end();
    });
}
```

---

{#more-components}

## More Components

These are in the package too. Each file in Opaque's [components](https://github.com/senet-toolbox/opaque/tree/v0.1.30/src/components) folder says how to use it.

| Component                       | What it is                                             |
| ------------------------------- | ------------------------------------------------------ |
| `Button`                        | Vapor's button with Opaque's look, same arguments      |
| `Checkbox`, `Radio`, `Slider`   | Form controls                                          |
| `TextField`, `TextArea`         | One line or more of text                               |
| `DatePicker`                    | A calendar to pick a day from                          |
| `StringSelect`                  | A Select of plain strings                              |
| `Group`                         | A field with an icon at either side                    |
| `FileUpload`                    | Takes an image and shows it                            |
| `Tooltip`, `TooltipLayer`       | A hint beside a control                                |
| `PopOver`                       | A box of your own beside a control                     |
| `CommandPalette`                | A button with a shortcut, Cmd+K on a Mac, to open a dialog with |
| `SideBar`                       | Navigation with groups of items                        |
| `ProgressBar`, `ProgressCircle` | How far something is                                   |
| `DynamicTable`                  | A table whose columns are known only when the app runs |
| `Sortable`                      | Lists to reorder by dragging                           |
| `Carousel`, `Marquee`           | Slides, and a row that keeps moving                    |
| `Snippet`, `Copy`               | Text with a copy button                                |
| `JsonEditor`                    | An editor for JSON                                     |
| `StackTrace`                    | A chart of a call stack                                |

---

{#vaporize-forms}

## Vaporize Form Generation

Generate forms automatically from Zig structs. [Vaporize](/docs/vapor/concepts/vaporize) has the details.

### Basic Form

```zig
const Vaporize = @import("vaporize");
const Validation = Vaporize.Validation;

const LoginForm = struct {
    email: []const u8 = "",
    password: []const u8 = "",

    pub const __validations = .{
        .email = Validation{ .field_type = .email },
        .password = Validation{ .field_type = .password },
    };
};

var vaporizer: Vaporize.Compiler = undefined;
var login_form: Vaporize.Form(LoginForm) = .{ .on_submit = onSubmit };

fn init() void {
    vaporizer = Vaporize.init(Vapor.arena(.persist), .{}) catch unreachable;
    login_form.compile() catch unreachable;
}

fn onSubmit(form: LoginForm) void {
    Vapor.print(.info, "Email: {s}", .{form.email});
}

fn render() void {
    login_form.render();
}
```

`onSubmit` also runs when a field failed its validation. [Vaporize](/docs/vapor/concepts/vaporize) shows how to check for that first.

### Complex Nested Form

```zig
const Validation = Vaporize.Validation;
const Select = Opaque.Select;

const CheckoutForm = struct {
    account: struct {
        email: []const u8 = "",
        password: []const u8 = "",
        confirm_password: []const u8 = "",
        phone: []const u8 = "",
    } = .{},

    payment: struct {
        method: []const u8 = "",
        card_number: []const u8 = "",
        expiry: []const u8 = "",
        cvv: []const u8 = "",
    } = .{},

    shipping: struct {
        address: []const u8 = "",
        city: []const u8 = "",
        country: []const u8 = "",
    } = .{},

    pub const __validations = .{
        .email = Validation{ .field_type = .email },
        .password = Validation{ .field_type = .password },
        .confirm_password = Validation{
            .field_type = .password,
            .target_field = "password",
            .match = true,
        },
        .phone = Validation{ .field_type = .telephone },
        .card_number = Validation{ .field_type = .credit_card },
        .expiry = Validation{
            .field_type = .expiry,
            .placeholder = "MM/YY",
        },
        .cvv = Validation{
            .field_type = .cvv,
            .placeholder = "123",
            .err = "CVV is required",
        },
        .address = Validation{ .field_type = .string, .required = true },
        .city = Validation{ .field_type = .string, .required = true },
    };

    // Custom components for specific fields
    pub const __components = .{
        .method = PaymentMethod,
    };
};

// Filled as in "Select Component"
var payment_method_select: Select([]const u8) = undefined;

fn PaymentMethod(form: *CheckoutForm, _: ?Vaporize.ValidationError) void {
    // A Select is no input the form can read, so pass its value on
    form.payment.method = payment_method_select.selectedValue() orelse "";
    payment_method_select.render();
}
```

Validation checks fields one struct deep, as here. It does not reach a struct inside a nested struct.

### Validation Options

```text
err: ?[]const u8 = null,            // Custom error message, for every check
field_type: ?FieldType = .string,   // Field input type
min: ?usize = null,                 // Min string length
max: ?usize = null,                 // Max string length
min_value: ?i64 = null,             // Min numeric value
max_value: ?i64 = null,             // Max numeric value
includes: ?[]const u8 = null,       // Text the value must have
excludes: ?[]const u8 = null,       // Text the value must not have
required: bool = false,             // Required field
trim: bool = true,                  // Ignore spaces around the value
match: bool = false,                // Must match target_field
target_field: []const u8 = "",      // Field of the same struct to match
placeholder: ?[]const u8 = null,    // Placeholder text
```

### Conditional Fields

```zig
const Form = struct {
    details: struct {
        ship_elsewhere: Vaporize.Condition(Form) = .{
            .callback = onShipElsewhere,
            .target_field = "shipping",  // Shown while the switch is on
        },
    } = .{},

    shipping: struct {
        address: []const u8 = "",
    } = .{},

    pub const __validations = .{};
};

fn onShipElsewhere(_: *Form) void {
    // Vaporize shows and hides the section; do anything else here
}
```

---

{#building-custom-components}

## Building Custom Opaque Components

### Component Structure Pattern

```zig file:MyComponent.zig
// MyComponent.zig
const std = @import("std");
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;
const Stack = Vapor.Stack;

// Animation definitions
pub const animEnter = Vapor.Animation.init("mycomponent-enter")
    .prop(.opacity, 0, 1)
    .prop(.scale, 0.9, 1)
    .duration(100)
    .easing(.easeInOut);

pub const animExit = Vapor.Animation.init("mycomponent-exit")
    .prop(.opacity, 1, 0)
    .prop(.scale, 1, 0.9)
    .duration(100)
    .easing(.easeInOut);

// Initialize function (call from main init)
pub fn new() void {
    animEnter.build();
    animExit.build();
}

// Generic component with type parameter
pub fn MySelect(comptime T: type) type {
    return struct {
        const Self = @This();

        // Item structure
        pub const Item = struct {
            value: T,
            label: []const u8,
            icon: ?Vapor.IconTokens = null,
            is_selected: bool = false,
        };

        // Component state
        items: []Item,
        _selected_item: ?*Item = null,
        _is_open: bool = false,
        trigger: []const u8 = "Select",

        // Callbacks
        on_select: ?*const fn (*Self, *Item) void = null,

        // Binded elements
        _binded: Vapor.Element = .{},

        // Factory method
        pub fn fromItems(items: []Item) Self {
            return Self{ .items = items };
        }

        // Toggle method
        pub fn toggle(self: *Self) void {
            self._is_open = !self._is_open;
        }

        pub fn open(self: *Self) void {
            self._is_open = true;
        }

        pub fn close(self: *Self) void {
            self._is_open = false;
        }

        // Select handler
        fn selectItem(self: *Self, item: *Item) void {
            // Deselect all
            for (self.items) |*i| {
                i.is_selected = false;
            }
            // Select this item
            item.is_selected = true;
            self._selected_item = item;
            self.close();

            // Call callback
            if (self.on_select) |callback| {
                callback(self, item);
            }
        }

        // Render trigger button
        fn renderTrigger(self: *Self) void {
            Button(toggle, .{self})
                .padding(.xy(16, 12))
                .border(.round(.palette(.border_color), .all(8)))
                .layout(.x_between_center)
                .cursor(.pointer)
                .children({
                    const label = if (self._selected_item) |item|
                        item.label
                    else
                        self.trigger;
                    Text(label).font(14, 400, .palette(.text_color)).end();
                    Vapor.Icon(.chevron_down)
                        .font(12, 400, .palette(.text_color))
                        .end();
                });
        }

        // Render dropdown
        fn renderDropdown(self: *Self) void {
            if (!self._is_open) return;

            Stack()
                .pos(.tl(.px(0), .percent(100), .absolute))
                .width(.percent(100))
                .background(.palette(.background))
                .border(.round(.palette(.border_color), .all(8)))
                .shadow(.card(.transparentize(.black, 0.1)))
                .animationEnter("mycomponent-enter")
                .animationExit("mycomponent-exit")
                .zIndex(100)
                .children({
                    for (self.items) |*item| {
                        Button(selectItem, .{ self, item })
                            .width(.percent(100))
                            .padding(.xy(16, 10))
                            .background(if (item.is_selected)
                                .palette(.tint)
                            else
                                .transparent)
                            .cursor(.pointer)
                            .hover(.{
                                .background = .transparentize(.palette(.tint), 0.1),
                            })
                            .children({
                                if (item.icon) |icon| {
                                    Vapor.Icon(icon)
                                        .font(14, 400, .palette(.text_color))
                                        .end();
                                }
                                Text(item.label)
                                    .font(14, 400, if (item.is_selected)
                                        .white
                                    else
                                        .palette(.text_color))
                                    .end();
                            });
                    }
                });
        }

        // Main render
        pub fn render(self: *Self) void {
            Box()
                .pos(.relative)
                .width(.px(200))
                .ref(&self._binded)
                .children({
                    self.renderTrigger();
                    self.renderDropdown();
                });
        }
    };
}
```

### Using Custom Component

```zig
const MyComponent = @import("MyComponent.zig");

const MySelect = MyComponent.MySelect(u32);

var my_items = [_]MySelect.Item{
    .{ .value = 1, .label = "Option 1" },
    .{ .value = 2, .label = "Option 2" },
    .{ .value = 3, .label = "Option 3" },
};

var my_select: MySelect = undefined;

fn init() void {
    MyComponent.new();

    my_select = .fromItems(&my_items);
    my_select.trigger = "Choose Option";
    my_select.on_select = onSelect;
}

fn onSelect(_: *MySelect, item: *MySelect.Item) void {
    Vapor.print(.info, "Selected: {s}", .{item.label});
}

fn render() void {
    my_select.render();
}
```

---

{#overlay-management}

## Overlay Management

Pattern for managing keyboard events across overlays.

```zig in:opaque-overlay
const OverlayManager = Opaque.OverlayManager;

var my_dialog_binded: Vapor.Element = .{};

fn mount() void {
    // The callback gets the args, then the event
    OverlayManager.register(.keydown, handleKeyPress, .{&my_dialog_binded});
}

fn destroy() void {
    OverlayManager.unregister(.keydown, &my_dialog_binded);
}

fn handleKeyPress(_: *Vapor.Element, evt: *Vapor.Event) void {
    evt.preventDefault();
    const key = evt.key();

    if (std.mem.eql(u8, key, "Escape")) {
        close();
    }

    if (std.mem.eql(u8, key, "ArrowDown")) {
        navigateDown();
    }

    if (std.mem.eql(u8, key, "ArrowUp")) {
        navigateUp();
    }

    if (std.mem.eql(u8, key, "Enter")) {
        selectCurrent();
    }
}

fn render() void {
    if (is_open) {
        Vapor.Hooks(.{ .mounted = mount, .destroy = destroy })({
            // Dialog content
        });
    }
}
```

`is_open`, `close`, `navigateDown` and the others are your dialog's own. Only the most recently registered handler hears keys, and only Escape, Enter, Tab, the digits, the arrow keys and Cmd+K / Cmd+X. `unregister` removes the most recent handler. Call `Opaque.OverlayManager.init()` once at startup.

---

{#styling-conventions}

## Styling Conventions

### Common Style Variables

```zig
// Define at module level for consistency
var background: Vapor.Types.Color = .palette(.background);
var border: Vapor.Types.Border = .round(.palette(.border_color_light), .all(6));
var border_color: Vapor.Types.Color = .palette(.border_color_light);
var text_color: Vapor.Types.Color = .palette(.text_color);
var tint: Vapor.Types.Color = .transparentize(.palette(.tint), 0.8);
var font_family: []const u8 = "IBM Plex Sans,monospace";
```

### Reusable Button Styles

```zig
fn CommonButton(func: anytype, args: anytype) Vapor.Builder(.pure) {
    return Button(func, args)
        .cursor(.pointer)
        .border(.round(.transparent, .all(4)))
        .padding(.all(4))
        .duration(100)
        .hover(.{
            .background = .palette(.tint),
            .text_color = .white,
        });
}

fn CheckBox(func: anytype, args: anytype) Vapor.Builder(.pure) {
    return Button(func, args)
        .width(.px(20))
        .height(.px(20))
        .cursor(.pointer)
        .duration(100)
        .hoverScale();
}
```

---

{#best-practices}

## Best Practices

### 1. Initialize in `new()` Function

```zig in:opaque-new
pub fn new() void {
    // Build animations
    animEnter.build();
    animExit.build();

    // Initialize state maps
    focus_states = std.StringHashMap(bool).init(Vapor.arena(.persist));
}
```

### 2. Use Appropriate Memory Arenas

```zig in:opaque-arenas
// Component items - persist
items = Vapor.arena(.persist).alloc(Item, count) catch unreachable;

// Temporary formatting - frame
const label = Vapor.fmtln("{d} items", .{count});

// Page-specific state - view
page_data = Vapor.arena(.view).create(PageData) catch unreachable;
```

### 3. Compile-Time Validation

```zig
pub fn Component(comptime T: type) type {
    comptime {
        if (!@hasField(T, "id")) {
            @compileError("Component requires a field named 'id'");
        }
        if (!@hasField(T, "label")) {
            @compileError("Component requires a field named 'label'");
        }
    }

    return struct {
        // ...
    };
}
```

### 4. Clean Lifecycle Management

```zig in:opaque-lifecycle
fn mount() void {
    // Register listeners
    OverlayManager.register(.keydown, handleKeys, .{&binded});
    // Focus input
    search_box.focus();
}

fn destroy() void {
    // Unregister listeners
    OverlayManager.unregister(.keydown, &binded);
    // Clean up state
    clearSelections();
}
```

### 5. Callback Patterns

```zig
fn Picker(comptime Item: type) type {
    return struct {
        const Self = @This();

        // Allow optional callbacks
        on_select: ?*const fn (*Self, *Item) void = null,
        on_close: ?*const fn () void = null,

        fn pick(self: *Self, item: *Item) void {
            // Safe callback invocation
            if (self.on_select) |callback| callback(self, item);
            if (self.on_close) |callback| callback();
        }
    };
}
```

---

{#animation-reference}

## Animation Reference

### Standard Animations

```zig
// Enter animation
pub const animEnter = Vapor.Animation.init("component-enter")
    .prop(.opacity, 0, 1)
    .prop(.scale, 0.9, 1)
    .duration(100)
    .easing(.easeInOut);

// Exit animation
pub const animExit = Vapor.Animation.init("component-exit")
    .prop(.opacity, 1, 0)
    .prop(.scale, 1, 0.9)
    .duration(100)
    .easing(.easeInOut);

// Glitch effect
pub const glitch = Vapor.Animation.init("glitch")
    .duration(200)
    .at(25).set(.translateX, -10).setColor(.backgroundColor, .red)
    .at(35).set(.translateX, 10).setColor(.backgroundColor, .green)
    .at(60).set(.opacity, 1).set(.translateX, -10).set(.blur, 5)
    .at(100).set(.blur, 5).setColor(.backgroundColor, .yellow);

// Blink effect
pub const blink = Vapor.Animation.init("blink")
    .duration(100)
    .infinite()
    .at(50).set(.opacity, 0);
```

### Applying Animations

```zig in:opaque-animate
Box()
    .animationEnter("component-enter")
    .animationExit("component-exit")
    .children({});

// Conditional animation
Text("Status")
    .animation(if (loading) "blink" else null)
    .end();

// Hover animation
Button(action, .{})
    .hover(.{ .animation = "glitch" })
    .children({});
```
