{#codex-engine}

# Codex Engine

The Codex Engine refers to Vapor's core rendering engine, and is responsible for finding out what changed on the page.

**Vapor is a compiled instruction engine for the web.**

Traditional frameworks parse templates and manage heavy Javascript runtimes.
**Vapor** compiles native Zig functions into a compact binary.
Despite compiling to binary instructions, Vapor is fully inspectable: the page is normal HTML elements.

Vapor treats the browser like a graphics driver, you create the UI with simple functions, and then
Vapor & Zig work together to compile your UI into a compact, optimized set of instructions.
The DOM is only touched where something changed.
No templates, no parsing.

This gives Vapor the unique capability, of writing standard declarative UI code,
that compiles down to a fast, small runtime.

{#how-it-works}

## How it works

1. Write your UI.
2. Compile it to functions in a WebAssembly file.
3. Generate a Virtual Tree by calling these functions.
4. Reconcile the Virtual Tree against the old tree, and mark each node that is:
   - Changed
   - Added
   - Removed
5. Let the JS runtime walk the marked parts of the tree, straight from WebAssembly memory.
6. Update the page via native Web APIs.

A click, a typed character, a change or a submit does all of this as soon as its handler is done. Everything else, such as a timer or scrolling, waits for the browser's next frame.

We write our UI using the functions that Vapor exposes, like `Text`, `Button`, and `Box`.
These functions follow a unified builder pattern. This allows Zig to generate the
internal logic of every builder once, meaning we do not need to compile unique boilerplate for every component.

This is further optimized by how Vapor handles tree generation. In a typical React environment, the build turns every element you write (e.g.,
`<p>Hello</p>`) into a function call of its own, which makes an object that the runtime reads to generate a DOM element (`document.createElement("p").textContent = "Hello"`).

Vapor, conversely, uses the UI logic itself to generate the tree via a `LifeCycle` struct.

```zig in:codex-lifecycle
/// The LifeCycle struct
/// Allows control over a UI node in the tree.
/// Exposes open, configure, and close, which must be called in order.
pub const LifeCycle = struct {
    /// open takes an element decl and returns a *UINode
    /// This opens the element to allow for children.
    /// Within the tree, this newly opened node becomes the top of the stack;
    /// any subsequent children will reference this node as their parent.
    pub fn open(elem_decl: ElementDecl) ?*UINode {
        const ui_node = current_ctx.open(elem_decl) catch |err| {
            report.err("{any}", .{err});
            return null;
        };
        return ui_node;
    }
    /// close closes the current UINode
    pub fn close(_: void) void {
        _ = current_ctx.close();
        return;
    }
    /// configure is used internally to configure the UINode (e.g., adding text or hover props).
    /// If you gave the node an ID it is set here, otherwise it keeps the one open made.
    /// Any manipulation of the node after this point is considered undefined behavior.
    pub fn configure(elem_decl: ElementDecl) void {
        _ = current_ctx.configure(elem_decl);
    }
};
```

{#example}

## An Example

#### The Core Concept: Stack-Based Tree Building

Vapor does not build a virtual tree by allocating objects and linking them manually. Instead, it builds it via **side effects**
on a global stack.

This process relies on three functions: `open`, `configure`, and `close`.

1. `open` Pushes a node onto the global stack.
2. `configure` Applies styles and attributes to the current node.
3. `close` Pops the node off the stack.

### Step by Step Execution

```zig
Box().center().children({
    Text("Hello").end();
});
```

#### Box() The Constructor

Box() is called, which in turn calls the `open` function. This pushes the Box Node onto the global stack.
This Node is now the "Current Parent".

The returned `Self` struct is the Builder struct itself, and now contains a pointer to the open `ui_node`.

```zig in:codex-builder
pub fn Box() Self {
    const ui_node = Components.createNode(.{
        .state_type = Self._state_type,
        .elem_type = .FlexBox,
    });
    return Self{ ._ui_node = ui_node, ._elem_type = .FlexBox, ._returns_close = true };
}
```

`createNode` calls `open`, and stops the app if there is no memory left for the node.

#### center() The Style Function

The builder method .center() is called on the result of Box().
**Engine State**: No change. This is purely a local Zig memory operation.
It copies the Builder struct, modifies the \_layout field, and returns the new struct. The UI tree is untouched.

```zig in:codex-builder
pub fn center(self: *const Self) Self {
    var new_self: Self = self.*;
    new_self._layout = .center;
    return new_self;
}
```

Colours, borders, fonts, hover styles and the styles per screen size are too large to copy on each call. The Builder keeps them outside the struct and holds only a pointer. So start every element with its own `Box()` or `Text()`: two elements made from one saved builder share those styles.

#### Argument phase { Text("Hello") }

This is the most critical part. In Zig, function arguments are evaluated before the function is called.
Therefore, the block passed to .children(...) runs before .children executes.

Inside the block, we call Text("Hello"). This calls the `open` function, which pushes the Text Node onto the global stack.

#### Engine State:

1. The engine looks at the stack.
2. It sees the Box is at the top.
3. It attaches Text as a child of Box.
4. It pushes Text onto the stack.
5. Since Text is a leaf, `open` closes it again at once, popping it off the stack.

The returned `Self` struct is the Builder struct itself, and now contains a pointer to the `ui_node` which is the Text Node. `.end()` uses it to give the node its text and styles. Without `.end()`, the text does not show.

#### The Function Body: .children(...)

Now that the block (the argument `_: void`) has finished executing, the children function body finally runs.

The children function executes using the Self struct that `.center()` returned.

1. **Aggregation:** It gathers all the styles (layout, padding, visuals) from the Self struct into one resolved style. What you chained goes over what `.style()` set.
2. **Configuration:** It calls Vapor.LifeCycle.configure(elem_decl). This applies the "center" layout to the Box node (which is still sitting open on the stack).
3. **Closure:** It calls Vapor.LifeCycle.close({}).

The Box() node is popped off the stack, and we can now continue to the next function call.

```zig in:codex-builder
pub fn children(self: *const Self, _: void) void {
    // Simplified
    const resolved = self.resolveStyle(true, false);
    const elem_decl = self.makeElemDecl(null, &resolved, self._inlineStyle);
    Vapor.LifeCycle.configure(elem_decl);
    Vapor.LifeCycle.close({});
}
```

#### \_: void

The Syntax: \_: void means the function expects an argument of type void.

The Trick: A block in Zig { ... } evaluates to the value of its last statement. If the last statement is a semicolon or empty, it returns void.

The Purpose: It forces the developer to write a code block that executes prior to the configuration of the parent.

This architecture keeps memory use low.
The Self structs only live until the node is closed. The nodes themselves are in frame memory,
which Vapor uses again for later renders. See [Memory](/docs/vapor/concepts/memory).

Above `_: void` is a special trick in Zig, (some call it **cursed**). This allows us to call the inner function first, but only return after the void argument has run.

{#reconciling}

## Finding What Changed

After your page function has run, Vapor has two trees: the one of this render and the one before it. It compares the children of a node from both ends first, as most of them did not move. What is left in the middle is matched by key. Every node has a 64-bit key, made from its place in the tree or from the `.id()` you gave it.

So a list whose rows you move, insert or delete needs an `.id()` on each row, made from the row's data. Then a row keeps its element, its focus and its scroll position when it moves.

The runtime passes over every part of the tree that did not change. Each style is worked out once a render, however many elements have it.

{#comparison-to-typical-frameworks}

## Comparison to Typical Frameworks

### Compiler stage

The compiler stage is illustrated in the diagram below.
This is a simplified version of how compilers work, but since we use Zig, we inherit all its optimization and compilation benefits.
A release goes through LLVM, and through wasm-opt when that is installed. While you develop, `-Ddev` uses Zig's own backend instead, which is much faster to build with and makes a larger file.

The file gets much smaller on the way. For example, the debug version of this documentation site is 11.1MB, and the release version is 0.9MB, or 269KB as brotli sends it. See [Performance](/docs/vapor/concepts/performance).

@compiler_image

### Binary Deduplication

In the example below, we create 3 text elements in Svelte:

```svelte
<script>
	let step1 = 1;
	let step2 = 2;
	let step3 = 3;
</script>

<p>{step1}. Svelte</p>
<p>{step2}. Output</p>
<p>{step3}. Example</p>
```

#### Svelte Compiled result

When looking at the resulting compiled code,
we can see that multiple versions of the same elements are created.
Each is essentially the exact same code but with different arguments.
While the state management is compiled away, we are left with duplicated source code sent to the browser.

```js
import "svelte/internal/disclose-version";
import "svelte/internal/flags/legacy";
import "svelte/internal/flags/async";
import * as $ from "svelte/internal/client";

var root = $.from_html(`<p></p> <p></p> <p></p>`, 1);

export default function App($$anchor) {
  let step1 = 1;
  let step2 = 2;
  let step3 = 3;
  var fragment = root();
  var p = $.first_child(fragment);

  p.textContent = "1. Svelte";

  var p_1 = $.sibling(p, 2);

  p_1.textContent = "2. Output";

  var p_2 = $.sibling(p_1, 2);

  p_2.textContent = "3. Example";
  $.append($$anchor, fragment);
}
```

{#vapor-difference}

### Vapor Difference

You might argue that in Svelte you would use an {#each} loop to remove duplication.
However, not every element exists in a loop. Vapor dedupes all common elements at the core level, even across different pages.

In Svelte or React, you must manually extract common HTML elements into components to prevent code duplication.
In Vapor, there is only one single function call for each element type (like Text or Box) across the entire application.

#### The "Stamp" vs. "Sketch" Analogy

To understand why Vapor is so small, we have to look at how the machine code is generated.

In JavaScript frameworks that compile, a UI often acts like a Sketch. If you need three buttons, the compiler often writes
out the instructions to create Button A, then writes out the instructions to create Button B, and then Button C.
Even though they are similar, the specific "setup" code is repeated for every element in your application. As your app grows, your bundle size grows linearly.

Vapor acts like a Rubber Stamp. Because we compile to a binary (WASM), the logic for how to create a
Button exists in memory at exactly one address.

Compared to other frameworks, Vapor gains the benefit of running like a game engine. Svelte, React,
and others may differentiate in how they handle and reconcile state changes, but they implement similar concepts regarding UI creation.

When you write:

```zig
Box().children({
    Text("Step 1").end();
    Text("Step 2").end();
    Text("Step 3").end();
});
```

The compiler does not generate the code for `Text` three times.
Instead, it generates the `Text` function **once** in the binary.
The application then simply makes three lightweight function calls to it, passing different arguments
("Step 1", "Step 2", etc.) each time.

{#instructions-vs-information}

### Instructions vs Information

**Instructions (The Logic):** The machine code that knows how to build the DOM, handle styles, and manage layout. This is constant.

**Information (The Arguments):** The strings, colors, and integers you pass in.

In the Svelte example previously shown, the compiler generated unique setup lines for every paragraph `(p.textContent = ..., p_1.textContent = ...)`.

In Vapor, adding more text elements to your page adds almost nothing
to the logic of your binary. It only adds the strings themselves and the function calls.
This is why Vapor scales like a game engine rather than a web page.
