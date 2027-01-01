{#with-vapor}
# Using It with Vapor

A Vapor app runs in the browser, and asks your server for data. They are two programs: a static site, and an API.

{#the-api}
## The API

```zig in:reverb-app
const Note = struct { id: u32, text: []const u8 };

fn notes(ctx: *Context) !void {
    try ctx.JSON([]const Note, &.{.{ .id = 1, .text = "Buy milk" }});
}

fn setUp(server: *Server) !void {
    try server.useCors(.{ .cors_headers = .{} }); // allows localhost:5173
    try server.get("/notes", notes, &.{});
}
```

{#the-app}
## The App

```zig web
const std = @import("std");
const Vapor = @import("vapor");

const Note = struct { id: u32, text: []const u8 };

var notes: []const Note = &.{};
var failed = false;

pub fn init() void {
    Vapor.Page(.{ .route = "/" }, render, null);
    const request = Vapor.Fetch.Request.fetch("http://localhost:8080/notes", .{ .method = .GET });
    request.handle(loaded, .{});
}

fn loaded(result: Vapor.Fetch.Result) void {
    switch (result) {
        .ok => |response| {
            notes = Vapor.Kit.Json.parse([]const Note, response.body, .persist) catch {
                failed = true;
                return;
            };
        },
        .err => failed = true,
    }
}

fn render() void {
    Vapor.Stack().children({
        if (failed) Vapor.Text("Could not load the notes").end();
        for (notes) |note| {
            Vapor.Text(note.text).id(Vapor.fmtln("note-{d}", .{note.id})).end();
        }
    });
}
```

More about requests is in [Kit](/docs/vapor/concepts/kit).

{#running-both}
## Running Both

Two terminals, one in each folder:

%metal reverb run

%metal vapor run --open

Open the page at `http://localhost:5173`, not `127.0.0.1`: the API allows the first.

{#online}
## Online

The easiest is one address for both: let the proxy send `/api` to Reverb, and everything else to the site's files. Then you need no CORS, and cookies just work. With Caddy, and the site from [metal vapor release](/docs/vapor/concepts/releasing):

```text
example.com {
    handle_path /api/* {
        reverse_proxy 127.0.0.1:8080
    }
    handle {
        root * /srv/site/release
        try_files {path} {path}.html {path}/index.html /app.html
        file_server
    }
}
```

`handle_path` takes `/api` off the path, so the server still sees `/notes`.
