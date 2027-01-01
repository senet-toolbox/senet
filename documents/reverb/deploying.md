{#deploying}
# Deploying

`zig build` makes one program. Copy it to your server and start it; there is nothing else to install.

%zig build -Doptimize=safe

`safe` is fast, and still stops at a mistake such as reading past the end of a list. `fast` leaves those checks out. For a server on the internet, use `safe`.

To build for Linux on a Mac:

%zig build -Doptimize=safe -Dtarget=x86_64-linux-musl

{#stopping}
## Stopping

```zig in:reverb-app
fn run(server: *Server) !void {
    try server.installSignalHandlers();
    try server.listen();
    std.log.info("stopped", .{});
}
```

With `installSignalHandlers`, Ctrl-C and the signal a host sends to stop a program (`SIGTERM`) make `listen` return. Your `defer`s then run. Without it, the program just ends, in the middle of whatever it was doing.

`server.stop()` does the same from your own code, on any thread.

{#https}
## HTTPS

Reverb speaks only plain HTTP. Put a proxy in front that does HTTPS, such as Caddy or nginx, and let Reverb listen on `127.0.0.1`. With Caddy this is all:

```text
example.com {
    reverse_proxy 127.0.0.1:8080
}
```

Cookies with `.secure` work like this, because the visitor's side is HTTPS. For websockets behind nginx, see [Websockets](/docs/reverb/concepts/websockets).

{#crashes}
## If It Crashes

A panic stops the whole server, for everyone. Let something start it again: systemd with `Restart=always`, or your host's own setting.
