{#configuration}
# Configuration

The server's settings are a struct you write. `reverb.Server(Config)` makes the server's type from it, and `server.new` takes a value.

```zig
const Config = struct {
    port: u16 = 8080,
    max: usize = 1024,
    max_body_size: usize = 1024 * 1024,

    // These two may be left out.
    host: []const u8 = "127.0.0.1",
    reply_timeout_ms: i64 = 60_000,
};
const Server = reverb.Server(Config);

fn start(server: *Server, allocator: std.mem.Allocator) !void {
    try server.new(.{ .port = 3000 }, allocator);
}
```

{#settings}
## Settings

| Field | What it is |
|---|---|
| `port` | The port. With 0 it takes any free one |
| `max` | How many connections can be open at once. Memory for each is set aside at the start |
| `max_body_size` | The largest body, in bytes. A larger one gets a 413 |
| `host` | The address to listen on |
| `reply_timeout_ms` | How long a deferred reply may take, in milliseconds |

- **Set `max_body_size` in the struct**, as its default. Reverb also reads it from there, so a value given to `new` is not enough.
- Without `host`, the server listens on `0.0.0.0`: everyone who can reach the computer can connect.
- Without `reply_timeout_ms`, a [deferred reply](/docs/reverb/concepts/replying-later) has five minutes.

Set `host` to `127.0.0.1` while you develop, and behind a proxy on the same computer.

{#from-the-environment}
## From the Environment

Hosts often give the port as a variable, and so does `metal reverb run -p 3000`. A server from `metal reverb create` reads it:

```zig in:reverb-app
pub fn main(init: std.process.Init) !void {
    const port = if (init.environ_map.get("PORT")) |text|
        try std.fmt.parseInt(u16, text, 10)
    else
        8080;

    var server: Server = undefined;
    try server.new(.{ .port = port }, init.arena.allocator());
    defer server.deinit();

    try server.installSignalHandlers();
    try server.listen();
}
```

{#connections}
## Quiet Connections

A connection that sends and receives nothing for a minute is closed.
