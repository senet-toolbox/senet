{#replying-later}
# Replying Later

One thread serves everyone. If your function waits a second for another server, every visitor waits that second.

So give slow work to other threads, and answer when it is done:

```zig in:reverb-app
const gpa = std.heap.smp_allocator;

const Job = struct {
    reply: *reverb.Reply,
    text: []u8, // the job's own copy
};

fn run(job: Job) void {
    defer gpa.free(job.text);
    // The slow part goes here: a request to another server, a program, ...
    job.reply.send(200, "text/plain", job.text);
}

var workers: reverb.Workers(Job, run) = undefined;

fn slow(ctx: *Context) !void {
    const text = try gpa.dupe(u8, ctx.body());
    errdefer gpa.free(text);

    const reply = try ctx.deferReply(); // the last thing that can fail
    workers.submit(.{ .reply = reply, .text = text }) catch {
        gpa.free(text);
        reply.send(503, "text/plain", "Busy, try again");
    };
}

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();

    var server: Server = undefined;
    try server.new(.{}, arena.allocator());
    defer server.deinit();

    var threaded: std.Io.Threaded = .init_single_threaded;
    try workers.init(gpa, threaded.io(), .{ .threads = 2, .queue = 16 });
    defer workers.deinit();

    try server.installSignalHandlers();
    try server.post("/slow", slow, &.{});
    try server.listen();
}
```

{#rules}
## The Rules

- **Copy first.** The context is used for another request as soon as your function returns. The job must own all it needs.
- **`deferReply` comes last.** After it, an error from your function is only logged: nobody gets an answer.
- **Call `send` exactly once**, also when the work failed. It copies what you give it, and any thread may call it.
- **Keep the order of the `defer`s.** The workers must stop before the server is torn down, and `defer` runs from the bottom up.

{#busy}
## When It Is Busy

`submit` never waits. With `threads` jobs running and `queue` waiting, it returns `error.Busy`, and you answer 503. Use one `Workers` for each kind of work, so that slow work of one kind does not hold up another.

{#details}
## Details

- Cookies you set before `deferReply` are sent with the reply. `reply.sendWithCookies(status, type, body, cookies)` adds more, such as the session of a sign-in.
- A reply has five minutes. Change it with `reply_timeout_ms` in your [Config](/docs/reverb/concepts/configuration).
- If the visitor leaves first, the reply is dropped.
- A reply's memory comes from `server.reply_allocator`. If you change it, it must be safe to use from several threads.
