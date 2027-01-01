{#packages}
# Companion Packages

Reverb is only the HTTP part. These are separate, so you take only what you use. Each explains itself in its README.

| Package | What it does |
|---|---|
| [reverb-auth](https://github.com/senet-toolbox/reverb-auth) | Sign-in with Google and GitHub, sessions, JWT |
| [pg-orm](https://github.com/senet-toolbox/pg-orm) | Postgres: queries and an ORM |
| [reverb-errors](https://github.com/senet-toolbox/reverb-errors) | Keeps crash reports from Vapor apps in your own Postgres |
| [claude-zig](https://github.com/senet-toolbox/claude-zig) | Talks to Claude |

%metal reverb add pg-orm

Metal adds it to `build.zig.zon`, and prints the two pieces that go in your `build.zig`. Then it is an `@import` like any other:

| Package | Import |
|---|---|
| `reverb-auth` | `@import("reverb_auth")` |
| `pg-orm` | `@import("pg_orm")` |
| `reverb-errors` | `@import("reverb_errors")` |
| `claude-zig` | `@import("claude")` |

`reverb-auth` and `reverb-errors` are made for one version of Reverb. After `metal reverb update`, add them again to get the newest.

A question to a database or another server takes time, and everyone waits while your function waits. For anything that is not quick, use [Replying Later](/docs/reverb/concepts/replying-later).
