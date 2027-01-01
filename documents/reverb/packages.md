{#packages}
# Companion Packages

Reverb is only the HTTP part. These are separate, so you take only what you use. Each explains itself in its README.

| Package | What it does |
|---|---|
| [reverb-auth](https://github.com/senet-toolbox/reverb-auth) | Sign-in with Google and GitHub, sessions, JWT |
| [pg-orm](https://github.com/senet-toolbox/pg-orm) | Postgres: queries and an ORM |
| [reverb-errors](https://github.com/senet-toolbox/reverb-errors) | Keeps crash reports from Vapor apps in your own Postgres |
| [claude-zig](https://github.com/senet-toolbox/claude-zig) | Talks to Claude |

Add one like any Zig package:

%zig fetch --save git+https://github.com/senet-toolbox/pg-orm.git

A question to a database or another server takes time, and everyone waits while your function waits. For anything that is not quick, use [Replying Later](/docs/reverb/concepts/replying-later).
