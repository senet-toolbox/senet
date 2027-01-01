{#reference}
# Reference

{#server}
## Server

`reverb.Server(Config)`. Everything except `stop` is for before or after `listen`.

| Call | What it does |
|---|---|
| `new(config, allocator)` | Sets the server up. Give it an arena |
| `deinit()` | Tears it down, once it has stopped |
| `get(path, handler, middleware)` | Adds a route |
| `addRoute(path, method, handler, middleware)` | The same for any method |
| `groupRoutes(path, routes)` | Adds several under one path |
| `all(handler, middleware)` | One function for every GET |
| `useStatic(folder)` | Serves a folder's files |
| `useCors(cors)` | Turns CORS on |
| `useWss(config)` | Turns websockets on |
| `installSignalHandlers()` | Ctrl-C and your host can stop the server |
| `listen()` | Serves until it is stopped |
| `bindListener()` | Opens the port without serving |
| `boundPort()` | The port it got |
| `stop()` | Stops the server; safe from any thread |

`post`, `delete`, `head`, `connect` and `trace` are like `get`. `addRoute` takes the method as `.GET`.

Reverb answers OPTIONS itself, so an `options` route never runs.

{#context}
## Context

| Call or field | What it is |
|---|---|
| `method` | The method |
| `route` | The path, with its query |
| `http_header` | The request's headers |
| `body()` | The body |
| `glue(T)` | The body as JSON |
| `bind(T, &value)` | The same, into a variable |
| `param(name)` | A value from the path or the query |
| `parseForm()` | Reads a form |
| `form_params` | What it read |
| `parseMulti()` | A form with files |
| `getCookie(name)` | A cookie the browser sent |
| `addCookie(cookie)` | Sets a cookie, with the answer |
| `removeCookie(name)` | Removes one |
| `deferReply()` | Takes over the answer, for later |
| `requestAllocator()` | Memory for this request |

The answers, such as `ctx.JSON`, are in [Responding](/docs/reverb/concepts/responses). There are two more: `ctx.STATUS(status, body)` is `SEND` with the request's content type, and `ctx.ARRAY(T, slice)` is the same as `JSON`.

{#cookie}
## Cookie

| Field | What it is |
|---|---|
| `name` | Text |
| `value` | Text |
| `expires` | Seconds from now; without it, until the browser closes |
| `http_only` | JavaScript cannot read it |
| `secure` | Only sent over HTTPS |
| `same_site` | If other sites can send it |

`http_only` and `secure` are `false` unless you set them. `same_site` is `.strict`, `.lax` or `.none`.

{#reply}
## Reply and Workers

| Call | What it does |
|---|---|
| `reply.send(status, type, body)` | Answers; call it once |
| `reply.sendWithCookies(status, type, body, cookies)` | Answers with cookies too |
| `reverb.Workers(Job, run)` | The type of a set of threads for one kind of job |
| `workers.init(allocator, io, options)` | Starts the threads |
| `workers.submit(job)` | Queues a job, or fails when it is busy |
| `workers.deinit()` | Finishes the jobs and stops |

{#missing}
## Not There Yet

- HTTPS, HTTP/2
- `put` and `patch` routes of their own
- Middleware for the whole server
- Websockets on a path of their own
- Files from folders inside a static folder
