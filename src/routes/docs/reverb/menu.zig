//! The Reverb documents: their order in the sidebar, and what search finds.
//! `scripts/check-doc-links.py` checks the sections against the documents.

const MenuItem = @import("../../../components/DocNavbar.zig").MenuItem;

pub const menu_items: []const MenuItem = &.{
    .{
        .id = "reverb-overview",
        .title = "Overview",
        .link = "/docs/reverb",
        .icon = .house,
        .sections = &.{
            &.{ .title = "Reverb", .link = "overview" },
            &.{ .title = "Reverb and Loom", .link = "loom" },
            &.{ .title = "Status", .link = "status" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "reverb", "http", "server", "backend", "loom" },
                .sub_title = "Reverb: Overview",
                .url = "/docs/reverb",
                .description = "What Reverb is, and how it works.",
            },
        },
    },
    .{
        .id = "reverb-quickstart",
        .title = "Quickstart",
        .link = "/docs/reverb/concepts/quickstart",
        .icon = .lightning_charge,
        .sections = &.{
            &.{ .title = "Quickstart", .link = "quickstart" },
            &.{ .title = "1. A New Project", .link = "new-project" },
            &.{ .title = "2. A Server", .link = "first-server" },
            &.{ .title = "3. Try It", .link = "try-it" },
            &.{ .title = "While You Develop", .link = "while-developing" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "install", "start", "zig fetch", "build.zig" },
                .sub_title = "Reverb: Quickstart",
                .url = "/docs/reverb/concepts/quickstart",
                .description = "A server in a new project.",
            },
        },
    },
    .{
        .id = "reverb-routing",
        .title = "Routing",
        .link = "/docs/reverb/concepts/routing",
        .icon = .signpost,
        .sections = &.{
            &.{ .title = "Routing", .link = "routing" },
            &.{ .title = "Parameters in the Path", .link = "parameters" },
            &.{ .title = "Groups", .link = "groups" },
            &.{ .title = "Methods", .link = "methods" },
            &.{ .title = "A Folder of Files", .link = "static-files" },
            &.{ .title = "When Nothing Fits", .link = "not-found" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "route", "get", "post", "put", "patch", "static files", "groups" },
                .sub_title = "Reverb: Routing",
                .url = "/docs/reverb/concepts/routing",
                .description = "Paths, methods, groups and static files.",
            },
        },
    },
    .{
        .id = "reverb-requests",
        .title = "Reading a Request",
        .link = "/docs/reverb/concepts/requests",
        .icon = .inbox,
        .sections = &.{
            &.{ .title = "Reading a Request", .link = "requests" },
            &.{ .title = "JSON", .link = "json" },
            &.{ .title = "The Query String", .link = "query" },
            &.{ .title = "Forms", .link = "forms" },
            &.{ .title = "Files", .link = "files" },
            &.{ .title = "Cookies", .link = "cookies" },
            &.{ .title = "Limits", .link = "limits" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "body", "json", "form", "upload", "multipart", "query", "cookie", "headers" },
                .sub_title = "Reverb: Reading a Request",
                .url = "/docs/reverb/concepts/requests",
                .description = "JSON, forms, files, cookies and the query.",
            },
        },
    },
    .{
        .id = "reverb-responses",
        .title = "Responding",
        .link = "/docs/reverb/concepts/responses",
        .icon = .send,
        .sections = &.{
            &.{ .title = "Responding", .link = "responses" },
            &.{ .title = "JSON", .link = "json" },
            &.{ .title = "Errors", .link = "errors" },
            &.{ .title = "Text", .link = "text" },
            &.{ .title = "Files", .link = "files" },
            &.{ .title = "Cookies", .link = "cookies" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "json", "html", "file", "redirect", "status", "set cookie", "error" },
                .sub_title = "Reverb: Responding",
                .url = "/docs/reverb/concepts/responses",
                .description = "JSON, HTML, files, redirects and cookies.",
            },
        },
    },
    .{
        .id = "reverb-middleware",
        .title = "Middleware",
        .link = "/docs/reverb/concepts/middleware",
        .icon = .funnel,
        .sections = &.{
            &.{ .title = "Middleware", .link = "middleware" },
            &.{ .title = "Order", .link = "order" },
            &.{ .title = "Only Before", .link = "before-only" },
            &.{ .title = "For Many Routes", .link = "shared" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "auth", "login", "before" },
                .sub_title = "Reverb: Middleware",
                .url = "/docs/reverb/concepts/middleware",
                .description = "Code that runs before a route.",
            },
        },
    },
    .{
        .id = "reverb-cors",
        .title = "CORS",
        .link = "/docs/reverb/concepts/cors",
        .icon = .share,
        .sections = &.{
            &.{ .title = "CORS", .link = "cors" },
            &.{ .title = "Settings", .link = "settings" },
            &.{ .title = "One Address", .link = "one-origin" },
            &.{ .title = "What It Is Not", .link = "not-protection" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "origin", "credentials", "preflight" },
                .sub_title = "Reverb: CORS",
                .url = "/docs/reverb/concepts/cors",
                .description = "Let a site on another address use your API.",
            },
        },
    },
    .{
        .id = "reverb-replying-later",
        .title = "Replying Later",
        .link = "/docs/reverb/concepts/replying-later",
        .icon = .hourglass_split,
        .sections = &.{
            &.{ .title = "Replying Later", .link = "replying-later" },
            &.{ .title = "The Rules", .link = "rules" },
            &.{ .title = "When It Is Busy", .link = "busy" },
            &.{ .title = "Details", .link = "details" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "defer", "slow", "workers", "threads", "blocking" },
                .sub_title = "Reverb: Replying Later",
                .url = "/docs/reverb/concepts/replying-later",
                .description = "Slow work on other threads.",
            },
        },
    },
    .{
        .id = "reverb-websockets",
        .title = "Websockets",
        .link = "/docs/reverb/concepts/websockets",
        .icon = .soundwave,
        .sections = &.{
            &.{ .title = "Websockets", .link = "websockets" },
            &.{ .title = "Good to Know", .link = "good-to-know" },
            &.{ .title = "Behind a Proxy", .link = "proxy" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "websocket", "wss", "realtime", "socket" },
                .sub_title = "Reverb: Websockets",
                .url = "/docs/reverb/concepts/websockets",
                .description = "Messages both ways.",
            },
        },
    },
    .{
        .id = "reverb-memory",
        .title = "Memory",
        .link = "/docs/reverb/concepts/memory",
        .icon = .memory,
        .sections = &.{
            &.{ .title = "Memory", .link = "memory" },
            &.{ .title = "For One Request", .link = "request" },
            &.{ .title = "For Longer", .link = "longer" },
            &.{ .title = "Not for Requests", .link = "arena" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "arena", "allocator", "leak" },
                .sub_title = "Reverb: Memory",
                .url = "/docs/reverb/concepts/memory",
                .description = "What lives how long.",
            },
        },
    },
    .{
        .id = "reverb-configuration",
        .title = "Configuration",
        .link = "/docs/reverb/concepts/configuration",
        .icon = .sliders2_vertical,
        .sections = &.{
            &.{ .title = "Configuration", .link = "configuration" },
            &.{ .title = "Settings", .link = "settings" },
            &.{ .title = "From the Environment", .link = "from-the-environment" },
            &.{ .title = "Quiet Connections", .link = "connections" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "port", "host", "max_body_size", "timeout", "environment" },
                .sub_title = "Reverb: Configuration",
                .url = "/docs/reverb/concepts/configuration",
                .description = "Port, host and limits.",
            },
        },
    },
    .{
        .id = "reverb-deploying",
        .title = "Deploying",
        .link = "/docs/reverb/concepts/deploying",
        .icon = .upload,
        .sections = &.{
            &.{ .title = "Deploying", .link = "deploying" },
            &.{ .title = "Stopping", .link = "stopping" },
            &.{ .title = "HTTPS", .link = "https" },
            &.{ .title = "If It Crashes", .link = "crashes" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "https", "proxy", "caddy", "nginx", "shutdown", "sigterm", "release" },
                .sub_title = "Reverb: Deploying",
                .url = "/docs/reverb/concepts/deploying",
                .description = "Build it, stop it, and HTTPS.",
            },
        },
    },
    .{
        .id = "reverb-testing",
        .title = "Testing",
        .link = "/docs/reverb/concepts/testing",
        .icon = .check2_all,
        .sections = &.{
            &.{ .title = "Testing", .link = "testing" },
            &.{ .title = "The Build Step", .link = "build-step" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "test", "zig build test" },
                .sub_title = "Reverb: Testing",
                .url = "/docs/reverb/concepts/testing",
                .description = "Real requests in zig build test.",
            },
        },
    },
    .{
        .id = "reverb-packages",
        .title = "Packages",
        .link = "/docs/reverb/concepts/packages",
        .icon = .box,
        .sections = &.{
            &.{ .title = "Companion Packages", .link = "packages" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "postgres", "database", "orm", "oauth", "sessions", "jwt", "claude" },
                .sub_title = "Reverb: Companion Packages",
                .url = "/docs/reverb/concepts/packages",
                .description = "Sign-in, Postgres and more.",
            },
        },
    },
    .{
        .id = "reverb-with-vapor",
        .title = "Using It with Vapor",
        .link = "/docs/reverb/concepts/with-vapor",
        .icon = .link_45deg,
        .sections = &.{
            &.{ .title = "Using It with Vapor", .link = "with-vapor" },
            &.{ .title = "The API", .link = "the-api" },
            &.{ .title = "The App", .link = "the-app" },
            &.{ .title = "Running Both", .link = "running-both" },
            &.{ .title = "Online", .link = "online" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "vapor", "fullstack", "fetch", "frontend" },
                .sub_title = "Reverb: Using It with Vapor",
                .url = "/docs/reverb/concepts/with-vapor",
                .description = "A Vapor app that talks to your server.",
            },
        },
    },
    .{
        .id = "reverb-reference",
        .title = "Reference",
        .link = "/docs/reverb/concepts/reference",
        .icon = .list_ul,
        .sections = &.{
            &.{ .title = "Reference", .link = "reference" },
            &.{ .title = "Server", .link = "server" },
            &.{ .title = "Context", .link = "context" },
            &.{ .title = "Cookie", .link = "cookie" },
            &.{ .title = "Reply and Workers", .link = "reply" },
            &.{ .title = "Not There Yet", .link = "missing" },
        },
        .tags = &.{
            .{
                .keywords = &.{ "api", "functions", "cheat sheet" },
                .sub_title = "Reverb: Reference",
                .url = "/docs/reverb/concepts/reference",
                .description = "Every call in one place.",
            },
        },
    },
};
