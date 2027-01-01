{#websockets}
# Websockets

Websockets are newer than the rest of Reverb, and have no tests yet. Try yours well before you rely on them.

```zig in:reverb-app
const WebSocket = reverb.WebSocket;

fn onConnection(ws: *WebSocket, _: *Context) !void {
    try ws.sendText("welcome");
}

fn onMessage(ws: *WebSocket, message: WebSocket.Message, _: *Context) !void {
    switch (message) {
        .Text => |text| try ws.sendText(text),
        .Binary => |bytes| try ws.sendBinary(bytes),
        .Ping => |data| try ws.sendPong(data),
        .Pong => {},
        .Close => |close| try ws.sendClose(close.code, ""),
    }
}

fn setUp(server: *Server) !void {
    try server.useWss(.{
        .max_body_size = 64 * 1024,
        .onConnection = onConnection,
        .onMessage = onMessage,
    });
}
```

`onConnection` runs once for each visitor who connects, and `onMessage` for every message.

{#good-to-know}
## Good to Know

- There is one pair of functions for the whole server. A websocket connects on **any** path, and [middleware](/docs/reverb/concepts/middleware) does not run.
- So check the visitor yourself in `onConnection`, where the context is still the request's: `ctx.getCookie("session")` and `ctx.http_header.origin`. Look at the origin, because any website can open a websocket to your server with your visitor's cookies.
- In `onMessage` the context is empty.
- The message is gone when `onMessage` returns. Copy what you keep.
- Do not wait in these functions. They run on the same thread as everything else.

{#proxy}
## Behind a Proxy

Reverb looks for a capital `U` in the `Connection` header. nginx is often set to send `upgrade`; write it with a capital:

```text
proxy_http_version 1.1;
proxy_set_header Upgrade $http_upgrade;
proxy_set_header Connection "Upgrade";
```
