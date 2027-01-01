{#components}

# Components

Components are reusable pieces of UI. In Vapor, a component is just a Zig file with a `render()` function—no special syntax, no decorators, no magic.

```zig file:components/Greeting.zig
// components/Greeting.zig
const Vapor = @import("vapor");
const Text = Vapor.Text;

pub fn render() void {
    Text("Hello from a component!").end();
}
```

```zig
// Use it anywhere, here in main.zig
const Greeting = @import("components/Greeting.zig");

fn render() void {
    Greeting.render();
}
```

| Pattern  | Use When                                 |
| -------- | ---------------------------------------- |
| Global   | Single instance, simple state            |
| Instance | Multiple instances, each needs own state |
| Function | Multiple instances with different types  |

Most of the time, you'll use Global components. Start there and reach for the others when you need independent state or type generics.

{#global-components}

### Global Components

These are the most common component type you will use in your applications. They declare their variables globally, but are only available within the file they are declared in.

Global Components take no reference to themselves, and instead just operate on their local variables.

⚠️ All instances of a Global Component share the same variables. If you need independent state, use Instance or Function components instead.

```zig file:components/Counter.zig
const std = @import("std");
const Vapor = @import("vapor");
const Row = Vapor.Row;
const Text = Vapor.Text;
const Button = Vapor.Button;

// Global state
var count: i32 = 0;

fn increment() void {
    count += 1;
}

fn decrement() void {
    count -= 1;
}

pub fn render() void {
    Row().layout(.center).spacing(16).padding(.all(20)).children({
        Button(decrement, .{}).children({
            Text("-").fontSize(18).end();
        });

        Text(count).font(24, 700, .palette(.text)).end();

        Button(increment, .{}).children({
            Text("+").fontSize(18).end();
        });
    });
}
```

```zig file:routes/about/Page.zig
// Render in /routes/about/Page.zig
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Counter = @import("../../components/Counter.zig");

pub fn init() void {
    Page(.{ .src = @src() }, render, null);
}

fn render() void {
    Counter.render();
}
```

```zig file:routes/contact/Page.zig
// Render in /routes/contact/Page.zig
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Counter = @import("../../components/Counter.zig");

pub fn init() void {
    Page(.{ .src = @src() }, render, null);
}

fn render() void {
    Counter.render();
}
```

Below we can see that both instances of `Counter` use the same local set of variables, and share the same `count` variable. Just like in a normal programming language, if you
call the same function in two different files, they will share the same variables.

@global_sample

@global_sample

{#instance-components}

### Instance Components

Instance components, do reference themselves, they are akin to classes in other languages. They have their own set of local variables. That are bound to the struct.

We use these when we want to create multiple instances of the same component, with different data. For example a counter component that has the same styling, but we want
to have separate `count` data.

```zig file:instance/components/Counter.zig
const std = @import("std");
const Vapor = @import("vapor");
const Allocator = std.mem.Allocator;
const Row = Vapor.Row;
const Text = Vapor.Text;
const Button = Vapor.Button;

/// Counter component
const Counter = @This();
count: i32 = 0,

// *Counter here is a reference to the instance,
// that we can operate on different instances
fn increment(counter: *Counter) void {
    counter.count += 1;
}

fn decrement(counter: *Counter) void {
    counter.count -= 1;
}

pub fn render(counter: *Counter) void {
    Row().layout(.center).spacing(16).padding(.all(20)).children({

        Button(decrement, .{counter}).children({
            Text("-").fontSize(18).end();
        });

        Text(counter.count).font(24, 700, .palette(.text)).end();

        Button(increment, .{counter}).children({
            Text("+").fontSize(18).end();
        });
    });
}
```

```zig file:instance/routes/about/Page.zig
// Render in /routes/about/Page.zig
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Counter = @import("../../components/Counter.zig");

var i32_counter: Counter = .{};
pub fn init() void {
    Page(.{ .src = @src() }, render, null);
}

fn render() void {
    i32_counter.render();
}
```

```zig file:instance/routes/contact/Page.zig
// Render in /routes/contact/Page.zig
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Counter = @import("../../components/Counter.zig");

var i32_counter: Counter = .{};
pub fn init() void {
    Page(.{ .src = @src() }, render, null);
}

fn render() void {
    i32_counter.render();
}
```

@instance_sample

@instance_sample2

##### Now they are different instances of the same component, with different data.

Incrementing one, will not affect the other.

⚠️ If you render a list of components, and items can be added, removed or reordered, give each one a stable id with `.id()`. See [Gotchas](/docs/vapor/concepts/gotchas).

If a component needs to set something up when it appears on the page, or clean up when it leaves, use the [lifecycle hooks](/docs/vapor/concepts/hooks).

{#function-components}

### Function Components

Vapor is just Zig, so you can structure the application however you want. There is no magic transpilation. What you see is what you get.

Zig has a special keyword called `comptime`.

`comptime` is an incredibly powerful tool, that is part of the language, and can be used to generate components of different types.

`comptime`: Code Generation at Compile Time
The `comptime` keyword tells Zig: "Run this function during compilation, not at runtime."

For example, we can use `comptime` to generate a `Counter` for various value types. The same `comptime` system powers the `DataTable` component in Vapor.

##### This is like function components in React, Solid, or other such frameworks.

A Function Component is a function that returns a `type`. Each distinct instantiation — a unique combination of arguments — produces its own type with its own local variables.

```zig file:function/components/Counter.zig
const Vapor = @import("vapor");
const Row = Vapor.Row;
const Text = Vapor.Text;
const Button = Vapor.Button;

pub fn Counter(comptime T: type, initial_value: T) type {
    return struct {
        var count: T = initial_value;

        fn increment() void {
            count += 1;
        }

        fn decrement() void {
            count -= 1;
        }

        pub fn render() void {
            Row().layout(.center).spacing(16).padding(.all(20)).children({
                Button(decrement, .{}).children({
                    Text("-").fontSize(18).end();
                });

                Text(count).font(24, 700, .palette(.text)).end();

                Button(increment, .{}).children({
                    Text("+").fontSize(18).end();
                });
            });
        }
    };
}
```

```zig file:function/routes/about/Page.zig
// Render in /routes/about/Page.zig
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Counter = @import("../../components/Counter.zig").Counter;

const i32_counter = Counter(i32, -1);
pub fn init() void {
    Page(.{ .src = @src() }, render, null);
}

fn render() void {
    i32_counter.render();
}
```

```zig file:function/routes/contact/Page.zig
// Render in /routes/contact/Page.zig
const Vapor = @import("vapor");
const Page = Vapor.Page;
const Counter = @import("../../components/Counter.zig").Counter;

const u32_counter = Counter(u32, 1);
pub fn init() void {
    Page(.{ .src = @src() }, render, null);
}

fn render() void {
    u32_counter.render();
}
```

@i32_sample

@u32_sample

##### Each instantiation has independent state — but only if the instantiation is distinct.

`Counter(i32, -1)` and `Counter(u32, 1)` are two different types, so each has its own `count`.

⚠️ Zig memoizes generic instantiation: calling `Counter(i32, 0)` in two different places returns the **same** type, which means both share a single `count`. The arguments are what make an instantiation unique, not the call site. If you need two counters of the same type and starting value to be independent, reach for an Instance Component instead — its state is bound to the struct value, so every `.{}` you create is genuinely separate.

{#passing-props}

## Passing Props

#### We can also pass props to the different components

```zig
const Vapor = @import("vapor");
const Row = Vapor.Row;
const Text = Vapor.Text;
const Button = Vapor.Button;

pub fn Counter(comptime T: type, initial_value: T, multiplier: T) type {
    return struct {
        var count: T = initial_value;

        fn multiPos(multi: T) void {
            count = count * multi;
        }

        fn multiNeg(multi: T) void {
            count = -1 * count * multi;
        }

        pub fn render() void {
            Row().layout(.center).spacing(16).padding(.all(20)).children({
                Button(multiNeg, .{multiplier}).children({
                    Text("-").fontSize(18).end();
                });

                Text(count).font(24, 700, .palette(.text)).end();

                Button(multiPos, .{multiplier}).children({
                    Text("+").fontSize(18).end();
                });
            });
        }
    };
}
```

#### Typescript Comparison

In typescript, you would need to use generics, and this would all occur at runtime. We also need to create a new class for each type, and therefore need to reference the class
inside all our functions. In the Zig version, above we can just treat the variable as a normal, akin to the global component, but with all the benefits of local bounded variables.

```ts
class Counter<T extends number> {
  private count: T;

  constructor(initialValue: T) {
    this.count = initialValue;
  }

  increment = () => {
    this.count += 1;
  }

  decrement = () => {
    this.count -= 1;
  }

  render() {
    return (
      <Row layout="center" spacing={16} padding={20}>
        <Button onPress={this.decrement}>
          <Text fontSize={18}>-</Text>
        </Button>
        <Text fontSize={24} fontWeight={700}>
          {this.count}
        </Text>
        <Button onPress={this.increment}>
          <Text fontSize={18}>+</Text>
        </Button>
      </Row>
    );
  }
}
```

{#engine}

## Engine

Vapor is akin to modern game engines, where the entire rendering is handled by the engine.

The rendering system uses a virtual DOM approach with the following features:

1. **Tree Construction**: Builds a UI tree representation in memory

2. **Diffing Algorithm**: Compares current and new tree states

3. **Dirty Tracking**: Marks nodes that require updates

4. **Additions**: Marks nodes that need to be added

5. **Removals**: Marks nodes that need to be removed

6. **Selective Updates**: Only updates nodes that have changed

![Diagram](/documents/images/tree.svg)

Vapor runs the entire render cycle, on every state change. Vapor generates a Virtual Tree (DOM),
and then reconciles the differences between the old and new tree.

This is fast, even with large trees. These are the numbers from the changelog of vapor 4.5.1, for a board of **2,000 rows** (20,000 elements):

- Moving or deleting a row takes **15-17 ms** when the page is styled with vapor's own styles, and **12-13 ms** with a stylesheet.
- Adding 1,000 rows takes **59-66 ms**.

##### During reconciliation, Vapor marks the nodes:

1. Nodes that need to be **removed**

2. Nodes that need to be **added**

3. Nodes that need to be **updated**

Only these are then applied to the DOM.

#### How it's different

This is different from React, where changing a parent's state triggers
re-renders of all children—even if their props didn't change. Vapor's
reconciliation is component-agnostic: it doesn't matter where the state lives,
only which elements display it.

{#performance}

## Performance

The JS runtime walks the new tree once, skips the parts that a render left alone, and touches the DOM only for the marked nodes.

This gives us the control of reconciliation, and the speed of native code.
