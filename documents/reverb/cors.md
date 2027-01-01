{#cors}
# CORS

A browser lets a page read an answer from another address only if that server allows it. You need this when your site and your API have different addresses. That is so while you develop: the site is at port 5173, and the API at 8080.

```zig in:reverb-app
fn setUp(server: *Server) !void {
    try server.useCors(.{ .cors_headers = .{
        .origin = .{ .override = "https://example.com" },
        .credentials = .{ .override = "true" },
    } });
}
```

Call it before `listen`. Every answer then has these headers, and Reverb answers the browser's OPTIONS questions by itself.

{#settings}
## Settings

| Setting | By default |
|---|---|
| `origin` | `http://localhost:5173` |
| `methods` | `GET, POST, PUT, DELETE, OPTIONS, PATCH` |
| `credentials` | `false` |
| `max_age` | `86400` |

The default `origin` is where Metal serves a Vapor app. Cookies need `credentials` to be `true`. `max_age` is how long the browser may remember the answer, in seconds.

Each is `.default`, `.omit`, which leaves the header out, or `.{ .override = "text" }`.

The headers a page wants to send are always allowed. The `headers` setting has no effect.

{#one-origin}
## One Address

`origin` is one address, without a `/` at the end. `localhost` and `127.0.0.1` are not the same to a browser: use in it what the address bar says.

{#not-protection}
## What It Is Not

CORS protects visitors' browsers, not your server. Anyone can still send you any request. Check who is asking in [middleware](/docs/reverb/concepts/middleware).
