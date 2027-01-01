{#memory}

# Memory

### You Probably Don't Need This Section

**Seriously.** Look at the Tic-Tac-Toe tutorial—150 lines, zero memory management. For most Vapor apps:

```zig in:memory-types
// This is all you need
var counter: i32 = 0;
var items: [10]Item = undefined;
var text: []const u8 = "Hello";
```

Module-level variables live forever. Event handlers mutate them. Vapor re-renders. Done.

**When DO you need memory management?**

| Scenario                                         | Do you need arenas? |
| ------------------------------------------------ | ------------------- |
| Fixed-size state (counters, flags, small arrays) | ❌ No               |
| Strings known at compile time                    | ❌ No               |
| Dynamic lists that grow/shrink                   | ✅ Yes              |
| Formatted strings with runtime values            | ✅ Yes              |
| Data fetched from an API                         | ✅ Yes              |
| User-generated content                           | ✅ Yes              |

If your app is mostly static UI with simple state, skip to the next section.

---

### When You Need Dynamic Memory

Let's say you're building a todo app where users can add items:

```zig in:memory-types
// ❌ This won't work - can't grow a fixed array
var todos: [100]Todo = undefined;
var todo_count: usize = 0;

fn addTodo(text: []const u8) void {
    if (todo_count >= 100) return; // Stuck at 100!
    todos[todo_count] = .{ .text = text };
    todo_count += 1;
}
```

You need a dynamic array. This is where arenas come in.

---

### The Three Arenas (Mental Model)

Think of arenas as **buckets with different lifetimes**:

| Arena      | Lifetime       | Use Case             | Analogy                                   |
| ---------- | -------------- | -------------------- | ----------------------------------------- |
| `.frame`   | Two renders    | Temporary formatting | Whiteboard (erased after meeting)         |
| `.view`    | Current page   | Page-specific data   | Notebook (thrown out when you leave room) |
| `.persist` | Until you free it | App-wide state    | Filing cabinet (you decide what to shred) |

```text
┌─────────────────────────────────────────────────────┐
│ App Start                                           │
│  ┌─────────────────────────────────────────────┐    │
│  │ .persist (lives forever)                    │    │
│  │  - User settings                            │    │
│  │  - Auth state                               │    │
│  │  ┌─────────────────────────────────────┐    │    │
│  │  │ .view (cleared on navigation)       │    │    │
│  │  │  - Page-specific lists              │    │    │
│  │  │  - Form data                        │    │    │
│  │  │  ┌─────────────────────────────┐    │    │    │
│  │  │  │ .frame (two renders)        │    │    │    │
│  │  │  │  - Formatted strings        │    │    │    │
│  │  │  │  - Temporary calculations   │    │    │    │
│  │  │  └─────────────────────────────┘    │    │    │
│  │  └─────────────────────────────────────┘    │    │
│  └─────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────┘
```

---

### Practical Examples

**Example 1: Formatted text in UI**

```zig
var score: i32 = 0;

fn render() void {
    // ✅ fmtln uses .frame automatically - freed two renders later
    const label = Vapor.fmtln("Score: {d} points", .{score});
    Text(label).end();
}
```

**Example 2: Page-specific list**

Useful within `mount()` functions. Allocate `.view` memory from the page, and drop pointers to it in the page's deinit, which runs just before that memory is freed.

```zig
const Todo = struct { text: []const u8 };

// This list only matters on this page
var todos: ?Vapor.Array(Todo) = null;

pub fn init() void {
    Vapor.Page(.{ .route = "/todos" }, render, deinit);
}

fn mount() void {
    // ✅ .view - freed when user navigates away
    todos = Vapor.array(Todo, .view);
}

fn deinit() void {
    todos = null; // its memory goes with the page
}

fn addTodo() void {
    if (todos) |*list| list.append(.{ .text = "Walk the dog" }) catch return;
}

fn render() void {
    Box().onMount(mount, .{}).children({
        Button(addTodo, .{}).children({
            Text("Add").end();
        });
        if (todos) |list| {
            for (list.items) |todo| Text(todo.text).end();
        }
    });
}
```

**Example 3: App-wide state**

```zig
const User = struct { name: []const u8 };

// User stays logged in across all pages
var current_user: ?User = null;

fn loggedIn(name: []const u8) void {
    // ✅ .persist - lives until you free it
    current_user = .{ .name = Vapor.persist.dupe(name) };
}

fn logOut() void {
    if (current_user) |user| Vapor.persist.free(user.name);
    current_user = null;
}
```

---

### The Simple Rule

```zig in:memory-rule
// Ask yourself: "When should this data disappear?"

// "After this render" → .frame (or just use Vapor.fmtln)
const temp = Vapor.fmtln("{d}", .{x});

// "When leaving this page" → .view
const page_data = try Vapor.arena(.view).alloc(T, n);

// "Never (until refresh)" → .persist
const app_state = try Vapor.arena(.persist).create(T);

// "When I say so" → .persist, and free it yourself
const manual = try Vapor.arena(.persist).alloc(T, n);
// Later: Vapor.arena(.persist).free(manual);
```

---

### You Can Ignore This If...

- Your state is simple types (integers, bools, enums)
- Your strings are literals (`"hello"`) not runtime-generated
- Your arrays have fixed, known sizes
- You're not fetching data from APIs

The Tic-Tac-Toe game uses **zero** arena calls. Start simple, add memory management only when you need dynamic data.

In Vapor, the majority of memory is handled by the Vapor's engine _Codex_. If you haven't been exposed to memory management yet, it is recommended to read through the
New to Zig section first, and then come back here.

{#memory-is-not-scary}

### Memory is not Scary

I started writing Zig in 2024, and before that I was a web developer. Never touched memory or a low-level language. It took me just 1 week to start
writing Zig. Zig isn't C, C++ or Rust, it's **simple**, and **intuitive**, all thanks to _Andrew Kelley_, and the core Zig team.

Rust prioritizes safety guarantees; **Zig prioritizes explicitness and simplicity**.

Zig makes memory management easy.

#### Vapor, takes it one step further.

Vapor exposes 3 memory arenas

#### `arena(memory_type)`

The `arena` function takes a **memory_type** argument, and returns the corresponding allocator, which is used for all memory allocations.

1. **.frame** the frame allocator, is used for memory that only a render needs. It is freed two renders later, so a value made in one render is still valid while that render is applied. It works in your app's `init` too, before the first `Page`.
2. **.view** the view allocator, is used for memory that needs to be allocated and deallocated per page. It is freed when the app leaves the page on screen, after the page's deinit runs.
3. **.persist** the persist allocator, is used for memory that exists across your entire application. Vapor never frees it; you can, at any time you want, with `Vapor.arena(.persist).free(...)` or `Vapor.persist.free(...)`.

#### How they work in practice

```zig
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Text = Vapor.Text;

pub fn init() void {
    Page(.{ .src = @src() }, render, null);
}

var count: u32 = 0;

pub fn render() void {
    const label = Vapor.frame.fmt("{d} items", .{count});
    Text(label).end();
}
```

In the above example, we use the **frame** arena, to allocate memory for a formatted string. Since we are creating the string inside the `render()` function, this creates a new string,
every time the UI is updated. (Remember, Vapor is akin to a game engine, every time the UI changes, it re-runs the `render()` function)

We use the **frame** arena type here, since Vapor frees that memory by itself, two renders later. `Text` keeps a copy of its own, so the string only has to live until `.end()`.

![Diagram](/assets/vapor_arena_frame_example.svg)

#### Another example

Imagine, we have two pages, one for contacting support, and another for applying for a job.

On the contact page, we have a list of problems. The user can select the most relevant problem, and then click a button, to send the contact information to support.

On the job page, we have a list of jobs. The user can select the most relevant job, and then click a button, to send the contact information to the employer.

Each page, uses a different list. There is no point in having both lists in memory, at the same time. We aren't sharing the lists across pages.

In Vapor, we can use the **view** arena type, to allocate memory for the lists. This is because when we navigate to the job page, we want to create the jobs list,
and when we navigate away we want to free the memory that was allocated.

Vapor handles this automatically, it listens to the route changes, and frees all the memory from the **view** arena, when we navigate away.

```zig
// Contact page
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Hooks = Vapor.Hooks;
const Center = Vapor.Center;
const List = Vapor.List;
const ListItem = Vapor.ListItem;
const Text = Vapor.Text;

var problems: [][]const u8 = &.{};

pub fn init() void {
    Page(.{ .src = @src() }, render, deinit);
}

pub fn mount() void {
    const view_allocator = Vapor.arena(.view);
    problems = view_allocator.alloc([]const u8, 15) catch return;
    for (0..15) |i| {
        problems[i] = Vapor.view.fmt("Problem {d}", .{i});
    }
    Vapor.cycle(); // render the list we just filled
}

pub fn deinit() void {
    problems = &.{}; // the memory is freed after this
}

pub fn render() void {
    Hooks(.{ .mounted = mount })({
        Center().spacing(16).padding(.all(20)).children({
            Text("Contact").font(24, 700, .palette(.text)).end();
            List().direction(.column).layout(.{}).pos(.{}).children({
                for (problems) |problem| {
                    ListItem().children({
                        Text(problem).font(14, 700, .palette(.text)).end();
                    });
                }
            });
        });
    });
}
```

```zig
// Jobs page
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Hooks = Vapor.Hooks;
const Center = Vapor.Center;
const List = Vapor.List;
const ListItem = Vapor.ListItem;
const Text = Vapor.Text;

var jobs: [][]const u8 = &.{};

pub fn init() void {
    Page(.{ .src = @src() }, render, deinit);
}

pub fn mount() void {
    const view_allocator = Vapor.arena(.view);
    jobs = view_allocator.alloc([]const u8, 10) catch return;
    for (0..10) |i| {
        jobs[i] = Vapor.view.fmt("Job {d}", .{i});
    }
    Vapor.cycle(); // render the list we just filled
}

pub fn deinit() void {
    jobs = &.{}; // the memory is freed after this
}

pub fn render() void {
    Hooks(.{ .mounted = mount })({
        Center().spacing(16).padding(.all(20)).children({
            Text("Jobs").font(24, 700, .palette(.text)).end();
            List().direction(.column).layout(.{}).pos(.{}).children({
                for (jobs) |job| {
                    ListItem().children({
                        Text(job).font(14, 700, .palette(.text)).end();
                    });
                }
            });
        });
    });
}
```

### But that's not all!

Vapor includes a whole suite of memory management functions, that are used to allocate and free memory in a safe and efficient manner.
Some examples are shown below.

### `array(T, memory_type)`

- A growable array (`Vapor.Array(T)`, i.e. `std.array_list.Managed(T)`) allocated on the memory type specified.
  - This is useful, for creating arrays that live in a specific page, or frame, or should exist for the lifetime of the application.

```zig
fn mount() void {
    // Allocated on the page, and deallocated when navigated away from
    var list = Vapor.array(u32, .view);
    list.append(1) catch {};
    list.append(2) catch {};
    list.append(3) catch {};
}
```

### `dupe(value, memory_type)` and the arena namespaces

- `Vapor.dupe(text, .persist)` copies a string into the memory type you name; use it to keep something an event or `routeParam` gave you, which is only valid for the render.
- `Vapor.frame`, `Vapor.view` and `Vapor.persist` group helpers per lifetime: each has `.fmt(...)`, `.dupe(...)`, `.array(T)` and string helpers such as `.contains` and `.toLowerCase`; `frame` and `persist` also have `.alloc(T, n)`, `.free(...)` and `.join(...)`.

```zig in:memory-event
const name = Vapor.dupe(evt.text(), .persist);          // survives navigation
const title = Vapor.view.fmt("{s}'s profile", .{name}); // freed with the page
```

### `fmtln(comptime fmt: []const u8, args: anytype)`

- A function that is similar to `std.fmt.allocPrint`, but its string is frame memory, so you never free it.
  - This is useful, for creating strings within your UI.

```zig
const Section = struct { title: []const u8, link: []const u8 };
const sections = [_]Section{
    .{ .title = "Memory", .link = "memory" },
    .{ .title = "Arenas", .link = "arenas" },
};

pub fn SectionList() void {
    List().children({
        for (sections) |section| {
            // All normal Zig code in our UI!
            const title = section.title;

            // We create the url using fmtln. The string is freed two renders later
            const url = Vapor.fmtln("#{s}", .{section.link});
            ListItem().children({
                Link(.{ .url = url, .aria_label = title }).children({
                    Text(title).end();
                });
            });
        }
    });
}
```
