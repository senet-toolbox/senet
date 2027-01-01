{#react-to-vapor}

# Web-Dev to Vapor Cheat Sheet

This guide helps developers transition from **React**, **Vue**, or **Svelte** to the high-performance world of **Vapor**. While traditional frameworks manage heavy JavaScript runtimes, Vapor acts as a compiled instruction engine that treats the browser like a graphics driver.

{#conceptual-mapping}

## 1. Conceptual Mapping

| Feature | React / Vue / Svelte Habit | Vapor Paradigm | Mental Shift |
| :--- | :--- | :--- | :--- |
| **Component Body** | Re-runs on every change (React) or uses Observers (Vue/Svelte). | The `render()` function runs as a native instruction pass. | From "Component Instance" to "Render Loop Instruction". |
| **State Persistence** | `useState`, `ref`, or `$state`. | normal variables living **outside** `render()`. | Data and UI are separate; no "rescuing" variables is needed. |
| **Side Effects** | `useEffect`, `watch`, or `$effect`. | Procedural logic within Event Handlers or functional triggers. | Move away from implicit subscriptions to explicit Zig logic. |
| **Conditional UI** | `{cond && <UI />}`, `v-if`, or `{#if}`. | Standard Zig `if` or `switch` statements. | Use native programming control flow instead of template syntax. |
| **List Rendering** | `.map()`, `v-for`, or `{#each}`. | Standard Zig `for` and `while` loops iterating over arrays or slices. | Direct iteration over memory-contiguous data. |
| **List Keys** | `key={item.id}`. | `.id(item.id)` | Needed when items move, or are added or removed anywhere but the end. |
| **Sharing State** | Props, context, stores. | The same variable, imported where you need it. | No provider, nothing to drill through. |


{#reactivity-and-state}

## 2. Reactivity & State Logic

In JavaScript frameworks, state is often "reactive" via proxies or setters. In Vapor, the **UI is reactive**, not the variables.

| Task | React (useState) | Vue (ref) | Svelte ($state) | **Vapor (Zig)** |
| :--- | :--- | :--- | :--- | :--- |
| **Declare State** | `const [val, setVal] = useState(0);` | `const val = ref(0);` | `let val = $state(0);` | `var val: u32 = 0;` |
| **Update State** | `setVal(v => v + 1);` | `val.value++;` | `val += 1;` | `val += 1;` |
| **Derived State** | `useMemo(() => val * 2, [val])` | `computed(() => val.value * 2)` | `let double = $derived(val * 2)` | Zig function or variable. |

> **Note:** Vapor's **Atomic Mode** detects these direct mutations during events and performs fine-grained updates to the DOM only where necessary.

{#lifecycle-and-hooks}

## 3. Lifecycle & Hooks

Vapor replaces the complex hook system with predictable Zig entry points.

| Lifecycle Event | React Hook | **Vapor Lifecycle / Hook** |
| :--- | :--- | :--- |
| **App Start** | `createRoot` | `init()` |
| **Component Mount**| `useEffect(fn, [])` | `.onMount(func, .{})` |
| **Cleanup** | `return () => cleanup` | `.onDestroy(func, .{})` |
| **Leaving a Page** | Cleanup in the page component | `Vapor.Page(.{ .route = "/a" }, render, deinit)` |
| **Loading Data** | TanStack Query | `Vapor.fetch(url, .{})` |
| **Route Navigation**| `useNavigate` | `Vapor.navigate("/url")`. |

`.onMount` and `.onDestroy` go on any element. [Lifecycle Hooks](/docs/vapor/concepts/hooks) and [Kit](/docs/vapor/concepts/kit) have the rest.

{#memory-management}

## 4. Memory Management: The "Web Dev Hack"

Zig has no garbage collector, so somebody has to free memory. Vapor simplifies this using **Arenas**: you say how long something has to live, and Vapor frees it.

| Arena Type | Equivalent JS Concept | When to use it in Vapor |
| :--- | :--- | :--- |
| **`.frame`** | Local variables in a function. | Text you make while rendering (e.g., formatting strings). It is freed two renders later. |
| **`.view`** | Data scoped to a specific URL/Page. | Large datasets or lists specific to the current page (automatically freed when you leave it). |
| **`.persist`** | Global variables / Redux store. | Core application state that must exist for the entire session. |


A good rule of thumb is to use `.persist` for anything in `init()`, `.view` for what a page loads while it is on screen, and `.frame` for anything in `render`.

A component that comes and goes can have an arena of its own: a `std.heap.ArenaAllocator` that you free in its `.onDestroy`. [Memory](/docs/vapor/concepts/memory) has the details.

For ready-made components, take a look at [Opaque UI](https://vapor-ui.com).

{#quick-syntax-reference}

## 5. Quick Syntax Reference

### Styling & Layout
If you are coming from a framework that requires wrapping everything in `<div>` or `<span>`, Vapor's builder pattern will feel much cleaner.

**React (Tailwind):**

```jsx
<div className="flex justify-center p-4">
  <p className="text-lg font-bold">Hello World</p>
</div>
```

**Vapor (Auto Complete and Type Safe):**

```zig
Box().layout(.center).padding(.all(16)).children({
    Text("Hello World").font(18, 700, .black).end();
});
```

A style sheet still works: `.class("card")` puts your class on the element. Your class's rules override Vapor's defaults, and what you set on the element itself, such as `.padding(...)`, overrides the class. See [Styling](/docs/vapor/concepts/styling).
