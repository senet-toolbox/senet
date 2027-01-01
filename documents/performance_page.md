{#performance}

# Performance

Performance is a major concern in all of Senet. It is one of the core reasons why I chose Zig, and why I built Senet.

{#memory-speed-runtime}

## Size, Speed, Memory

{#size}

### Size

What a visitor downloads is one WebAssembly file and the JS runtime. Measured with Vapor 4.6.0:

| File                                   | Hello World | This site |
| -------------------------------------- | ----------- | --------- |
| Debug wasm, while you develop          | 5.3 MB      | 11.1 MB   |
| Built with `-Doptimize=small`          | 388 KB      | 2.3 MB    |
| After `wasm-opt -Oz`                   | 315 KB      | 906 KB    |
| As sent with brotli                    | 111 KB      | 269 KB    |

Hello World is a page with one `Text`. The JS runtime is the same file for every app: 61 KB, or 17 KB with brotli. A second file of 20 KB loads only for apps that need it, such as those with audio, canvas or location.

`metal vapor release` does all these steps, if `wasm-opt` and `brotli` are installed. It also names the files by their contents, so a returning visitor downloads only what changed. See [Releasing](/docs/vapor/concepts/releasing).

Your own numbers depend almost entirely on what your app pulls in; icon sets and component libraries dominate. Measure your own binary rather than trusting a headline number.

{#speed-runtime}

### Speed, Runtime

These are the figures of Vapor's own test, a board of **2,000 rows**, which is 20,000 elements:

| What                        | Time     |
| --------------------------- | -------- |
| Move or delete a row        | 15-17 ms |
| The same, styled with a stylesheet | 12-13 ms |
| Add 1,000 rows              | 59-66 ms |

This is possible because Vapor's reconciliation runs in WASM
with linear memory. It marks what changed, and the JS runtime reads only those parts, straight from that memory.
Each style is worked out once a render, however many elements have it. See [Codex Engine](/docs/vapor/concepts/codex-engine).

{#memory}

### Memory

The same board with 4,000 rows takes 53 MB. Each render builds its tree in frame memory, which is kept and used again. See [Memory](/docs/vapor/concepts/memory).

{#your-app}

## Your App

- **Show fewer elements.** A long list costs for every row on the page. Show it in pages, or draw only the rows in view.
- **Give rows an `.id()`.** Then a moved row keeps its element, instead of every row after it changing.
- **Measure a release.** A debug build is much slower and larger.

{#default-mode}

## Nothing to Configure

Vapor will dedupe styles, reconcile nodes, and remove, update, and add them, without the need for
state management, external dependencies, configuration or build flags. The point of Vapor and Senet as a whole, is to focus on your
application, and not build systems or configuration.

{#quick-builds}

## Quick Builds

`metal vapor run` rebuilds only what you changed. It uses Zig's own backend for that, which makes a larger file than the debug size above. See [Releasing](/docs/vapor/concepts/releasing) for how to turn it on in an older app.

{#full-stack}

## The Full Stack

Senet isn't just a frontend framework.

- **Vapor** is the frontend.
- **Reverb** is the backend: an HTTP and WebSocket server in Zig. See [Reverb](/docs/reverb).
- **Metal** is the command that creates, runs and releases both. See [Metal](/docs/metal).
