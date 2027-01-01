{#what-is-vapor}

# What is Vapor?

#### A framework without all the ceremony.

_"Vapor isn't trying to be React in Zig. It's showing what's possible when your framework disappears at compile time."_

#### Vapor manages state for you

Vapor keeps state throughout the entire lifecycle—navigation, re-renders, everything. No _context_, no _stores_, no _prop drilling_. Just **functions** and **simple** programming.

```zig
// Vapor
var count: i32 = 0;
fn increment() void { count += 1; }

fn Counter() void {
    // callback, .{ ..args.. }
    Button(increment, .{}).children({
        Text(count).end();
    });
}
```

@counter

As opposed to the typical JS approach:

```jsx
// JSX Frameworks
function Counter() {
  // useState hooks, batching, and magic
  const [count, setCount] = useState(0);

  function increment() {
    setCount((c) => c + 1);
  }

  return <button onClick={() => increment()}>{count}</button>;
}
```

{#quickstart}

## Quickstart

#### Build small Blogs to full-blown production apps, without a single JavaScript dependency.

@video

You need [Zig 0.17.0](/install). Then install metal, Vapor's command line tool:

%curl -sSL https://raw.githubusercontent.com/senet-toolbox/metal/main/install.sh | bash

%metal vapor create my-app

%cd my-app && metal vapor run

The [examples](/examples) are complete apps to try, read and start from.

When it is ready for the world, `metal vapor release` makes the site to upload: see [Releasing](/docs/vapor/concepts/releasing).

> Vapor is young, and its API still moves. A change that breaks apps gets a new major version, with a note on how to move.

{#vapor-is-simple}

## Vapor is simple by nature

- **Small downloads** — With Vapor 4.6.0 and Brotli, a hello world is about **128KB**: 111KB of WASM and 17KB of JavaScript. This site, with its Markdown parser, syntax highlighter and forms, is **270KB** of WASM. Zero external dependencies for any of it.
- **Back to the Basics** - Your components are Zig functions. Your state is variables. Your events are function calls. That's the whole API.
- **Powerful Styling** - Styling is built into the component API, no CSS files or class strings needed. Have a style sheet already? `.class` works too.

{#how-it-works}

### How it works

**Server-Side Pre-rendering**
Built with `-Dgenerate`, Vapor compiles your Zig components into static HTML at build time. This is sent to the browser for an instant, SEO-friendly first paint.
Without it, the page is rendered in the browser.

**Client-Side Hydration**
The browser also receives your compact _`vapor.wasm`_ binary, and a thin JS glue bridge. This WASM binary runs and **hydrates** the static HTML,
seamlessly taking control of the page. These are both in sync, since they are generated from the same source code and engine.

**Native Performance Runtime**
From that point on, your logic, routing, and working out what changed all run in WebAssembly. Only the changes themselves go through the JS bridge, to the page.

**You write Zig, it compiles to WASM, it runs in the browser. That's it.**

The same app can also run in a Mac window, without a browser. That is experimental: see [Mac Apps](/docs/vapor/concepts/mac-apps).

{#why-zig}

### Why Zig?

Zig compiles to tiny, fast WebAssembly binaries.
No garbage collector means predictable performance. And unlike Rust, Zig's syntax is straightforward.

Vapor makes it easy to write performant, native-like UIs, with _minimal to no memory management._
