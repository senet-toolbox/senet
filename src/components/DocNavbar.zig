const std = @import("std");
const Vapor = @import("vapor");
const Types = Vapor.Types;
const Kit = Vapor.Kit;
const println = Vapor.println;
const Binded = Vapor.Element;
const Search = @import("Search.zig");
const Row = Vapor.Row;
const Image = Vapor.Image;
const Text = Vapor.Text;
const Page = Vapor.Page;
const Graphic = Vapor.Graphic;
const Icon = Vapor.Icon;
const Button = Vapor.Button;
const Link = Vapor.Link;
const List = Vapor.List;
const ListItem = Vapor.ListItem;
const RedirectLink = Vapor.RedirectLink;
const Theme = @import("theme");
const IconTokens = Vapor.IconTokens;
const Hooks = Vapor.Hooks;
const Observer = Vapor.Kit.Observer;
const Stack = Vapor.Stack;
const Content = @import("../components/Content.zig");

const SideBar = @This();

const Tag = struct {
    keywords: Keywords = &.{},
    url: []const u8 = "",
    sub_title: []const u8 = "",
    description: []const u8 = "",
};
const Keywords = []const []const u8;
pub const MenuItem = struct {
    id: []const u8,
    title: []const u8,
    sections: []const *const struct { title: []const u8, link: []const u8 } = &.{},
    link: []const u8,
    icon: IconTokens,
    tags: []const Tag = &.{},
};

var current_doc: usize = 0;

const Docs = struct {
    title: []const u8,
    link: []const u8,
    items: []const MenuItem,
};

pub const docs: []const Docs = &.{
    .{
        .title = "Vapor",
        .link = "/docs/vapor",
        .items = menu_items,
    },
    .{
        .title = "Reverb",
        .link = "/docs/reverb",
        .items = @import("../routes/docs/reverb/menu.zig").menu_items,
    },
};
pub const menu_items: []const MenuItem = &.{
    MenuItem{
        .id = "overview",
        .title = "Overview",
        .link = "/docs/vapor",
        .sections = &.{
            &.{ .title = "What is Vapor?", .link = "what-is-vapor" },
            &.{ .title = "Quickstart", .link = "quickstart" },
            &.{ .title = "Vapor is simple", .link = "vapor-is-simple" },
            &.{ .title = "How it works", .link = "how-it-works" },
            &.{ .title = "Why Zig?", .link = "why-zig" },
        },
        .icon = .house, // Keep as is - perfect for home
        .tags = &.{
            Tag{
                .keywords = &.{ "vapor home", "vapor", "docs", "home" },
                .sub_title = "Vapor Docs",
                .url = "/docs/vapor",
                .description = "Vapor documentation...",
            },
        },
    },
    MenuItem{
        .id = "Ask an LLM",
        .title = "Learn via LLM",
        .link = "/docs/vapor/concepts/ask-an-llm",
        .sections = &.{
            &.{ .title = "Ask an LLM", .link = "ask-an-llm" },
        },
        .icon = .robot, // Keep as is - perfect for home
        .tags = &.{
            Tag{
                .keywords = &.{ "llm", "ai", "vapor llm", "vapor ai" },
                .sub_title = "Ask an LLM",
                .url = "/docs/vapor/concepts/ask-an-llm",
                .description = "Vapor LLM documentation...",
            },
        },
    },
    MenuItem{
        .id = "just-let-me-build",
        .title = "Just let me build!!!!",
        .link = "/docs/vapor/concepts/justletmebuild",
        .icon = .fire, // Keep as is - perfect for home
        .tags = &.{
            Tag{
                .keywords = &.{ "started", "installation", "vapor", "immediate", "create app", "metal", "zvm" },
                .sub_title = "Create an App",
                .url = "/docs/vapor/concepts/justletmebuild",
                .description = "Use metal to create and run an app.",
            },
        },
    },
    MenuItem{
        .id = "basics",
        .title = "Basics",
        .link = "/docs/vapor/concepts/basics",
        .sections = &.{
            &.{ .title = "Basics", .link = "basics" },
            &.{ .title = "Creating a Vapor App", .link = "creating-a-vapor-app" },
            &.{ .title = "Instantiate", .link = "instantiate" },
        },
        .icon = .mortarboard, // Graduation cap for learning basics
        .tags = &.{
            Tag{
                .keywords = &.{ "basics", "learning", "vapor", "docs", "reconciler", "rendering" },
                .sub_title = "Vapor Basics",
                .url = "/docs/vapor/concepts/basics/#basics",
                .description = "Introduction to Vapor, and how to use it...",
            },
        },
    },
    MenuItem{ // Components
        .id = "components",
        .title = "Components",
        .link = "/docs/vapor/concepts/components",
        .icon = .cubes_stacked,
        .tags = &.{
            Tag{
                .keywords = &.{ "components", "ui", "reusable", "state" },
                .sub_title = "Components",
                .url = "/docs/vapor/concepts/components/#components",
                .description = "Components are the building blocks of your application.",
            },
        },
        .sections = &.{
            &.{ .title = "Components", .link = "components" },
            &.{ .title = "Global Components", .link = "global-components" },
            &.{ .title = "Instance Components", .link = "instance-components" },
            &.{ .title = "Function Components", .link = "function-components" },
            &.{ .title = "Passing Props", .link = "passing-props" },
            &.{ .title = "Engine", .link = "engine" },
            &.{ .title = "Performance", .link = "performance" },
        },
    },

    MenuItem{ // New to Zig
        .id = "dont-know-zig",
        .title = "From JS to Zig",
        .link = "/docs/vapor/concepts/dont-know-zig",
        .icon = .filetype_js,
        .tags = &.{
            Tag{
                .keywords = &.{ "dont know zig", "zig", "installation", "getting started" },
                .sub_title = "New to Zig",
                .url = "/docs/vapor/concepts/dont-know-zig/#thats-ok",
                .description = "Don't worry, you can still use Vapor!",
            },
        },
        .sections = &.{
            &.{ .title = "That's ok", .link = "thats-ok" },
            &.{ .title = "Basic Variables", .link = "the-basics-variables" },
            &.{ .title = "Functions", .link = "functions" },
            &.{ .title = "The One Weird Type: Strings", .link = "the-one-weird-type-strings" },
            &.{ .title = "If Statements", .link = "if-statements" },
            &.{ .title = "Loops", .link = "loops" },
            &.{ .title = "Structs (Like Objects)", .link = "structs" },
            &.{ .title = "The Dot-Brace Pattern", .link = "the-dot-brace-pattern" },
            &.{ .title = "Printing / Debugging", .link = "printing-debugging" },
            &.{ .title = "You Can Ignore (For Now)", .link = "what-you-can-ignore" },
            &.{ .title = "A Complete Example", .link = "a-complete-example" },
            &.{ .title = "Quick Reference Card", .link = "quick-reference-card" },
            &.{ .title = "Next Steps", .link = "next-steps" },
        },
    },

    MenuItem{
        .id = "project-structure",
        .title = "Project Structure",
        .link = "/docs/vapor/concepts/project",
        .sections = &.{
            &.{ .title = "Project Structure", .link = "project-structure" },
            &.{ .title = "Adding Pages", .link = "adding-pages" },
            &.{ .title = "Working on It", .link = "working-on-it" },
            &.{ .title = "Testing Your App", .link = "testing" },
            &.{ .title = "Releasing", .link = "releasing" },
            &.{ .title = "A Mac App", .link = "other-systems" },
        },
        .icon = .diagram_3,
        .tags = &.{
            Tag{
                .keywords = &.{ "test", "tests", "testing", "zig build test" },
                .sub_title = "Testing Your App",
                .url = "/docs/vapor/concepts/project/#testing",
                .description = "Run your pages in zig build test, without a browser.",
            },
            Tag{
                .keywords = &.{ "update", "upgrade", "assets", "template.html", "build.zig" },
                .sub_title = "Working on an App",
                .url = "/docs/vapor/concepts/project/#working-on-it",
                .description = "Run, rebuild, and update an app.",
            },
        },
    },

    MenuItem{
        .id = "routing",
        .title = "Routing",
        .link = "/docs/vapor/concepts/routing",
        .sections = &.{
            &.{ .title = "Routing", .link = "routing" },
            &.{ .title = "Page()", .link = "page-sample" },
            &.{ .title = "Dynamic Routes", .link = "dynamic-routes" },
            &.{ .title = "Layouts", .link = "shared-layouts" },
            &.{ .title = "Moving Between Pages", .link = "navigation" },
            &.{ .title = "History and Scrolling", .link = "history-scrolling" },
            &.{ .title = "Not Found and /error", .link = "not-found" },
        },
        .icon = .signpost, // Signpost for navigation/routing
        .tags = &.{
            Tag{
                .keywords = &.{ "dynamic", "routes", "dynamic routes" },
                .sub_title = "Dynamic Routes",
                .url = "/docs/vapor/concepts/routing/#dynamic-routes",
                .description = "Dynamic Routes...",
            },
        },
    },

    MenuItem{
        .id = "styling",
        .title = "Styling",
        .link = "/docs/vapor/concepts/styling",
        .sections = &.{
            &.{ .title = "Styling", .link = "styling" },
            &.{ .title = "New Approach", .link = "new-approach" },
            &.{ .title = "Layout", .link = "layout" },
            &.{ .title = "Two types of styling", .link = "two-types-of-styling" },
            &.{ .title = "Builder functions", .link = "builder-functions" },
            &.{ .title = "Builder patterns", .link = "builder-patterns" },
            &.{ .title = "Style", .link = "style-struct" },
            &.{ .title = ".inlineStyle(fmt, .{})", .link = "inline-style" },
            &.{ .title = "Taking it further", .link = "taking-it-even-further" },
            &.{ .title = "Structs powerful!", .link = "structs-are-insanely-powerful" },
            &.{ .title = "Code Block", .link = "code-block" },
            &.{ .title = "Your own CSS classes", .link = "class-order" },
            &.{ .title = "Hover and Focus", .link = "hover-and-focus" },
            &.{ .title = "Screen Sizes", .link = "screen-sizes" },
            &.{ .title = "Other Attributes", .link = "attributes" },
        },
        .icon = .paint_bucket, // Circular arrows for reactive updates
        .tags = &.{
            Tag{
                .keywords = &.{ "class", "css", "style sheet", "tailwind", "style" },
                .sub_title = "Style Sheets and .class",
                .url = "/docs/vapor/concepts/styling/#class-order",
                .description = "Your own classes, next to Vapor's styles.",
            },
        },
    },

    MenuItem{
        .id = "reactivity",
        .title = "Reactivity",
        .link = "/docs/vapor/concepts/reactivity",
        .sections = &.{
            &.{ .title = "Reactivity", .link = "reactivity" },
            &.{ .title = "State Persists", .link = "state-persists" },
            &.{ .title = "One Rule", .link = "one-rule" },
            &.{ .title = "Using cycle()", .link = "using-cycle" },
            &.{ .title = "Timers", .link = "timers" },
            &.{ .title = "Its just Zig", .link = "its-just-zig" },
            &.{ .title = "Performance", .link = "performance" },
        },
        .icon = .arrow_repeat, // Circular arrows for reactive updates
    },

    MenuItem{
        .id = "common-patterns",
        .title = "Common Patterns",
        .link = "/docs/vapor/concepts/common-patterns",
        .icon = .filetype_js,
        .tags = &.{
            Tag{
                .keywords = &.{ "common", "patterns", "ui", "hooks", "mounted", "unmounted", "initialization", "custom", "components" },
                .sub_title = "Common Patterns",
                .url = "/docs/vapor/concepts/common-patterns/#common-patterns",
                .description = "Common Patterns",
            },
        },
        .sections = &.{
            &.{ .title = "Common Patterns", .link = "common-patterns" },
            &.{ .title = "Form Handling & User Input", .link = "form-handling" },
            &.{ .title = "Forms", .link = "forms" },
            &.{ .title = "Keyboard Events in Forms", .link = "keyboard-events-in-forms" },
            &.{ .title = "Todo List Example", .link = "todo-list-example" },
        },
    },

    MenuItem{
        .id = "gotchas",
        .title = "Gotchas",
        .link = "/docs/vapor/concepts/gotchas",
        .icon = .exclamation_circle,
        .tags = &.{
            Tag{
                .keywords = &.{ "gotchas", "common", "mistakes", "pitfalls", "avoid", "vapor" },
                .sub_title = "Gotchas",
                .url = "/docs/vapor/concepts/gotchas/#gotchas",
                .description = "Gotchas & Common Mistakes",
            },
        },
        .sections = &.{
            &.{ .title = "Gotchas", .link = "gotchas" },
            &.{ .title = "String Slices Are References, Not Copies", .link = "string-slice-gotcha" },
            &.{ .title = "Event Handler Signatures", .link = "event-handler-gotcha" },
            &.{ .title = "State Inside Render Functions", .link = "state-in-render-gotcha" },
            &.{ .title = "Moving Elements Need an .id()", .link = "moving-elements-gotcha" },
            &.{ .title = "Size Limits Take Only .px and .percent", .link = "size-limits-gotcha" },
            &.{ .title = "Which Style Wins", .link = "class-order-gotcha" },
            &.{ .title = "Lifecycle Callbacks Don't Rerender", .link = "lifecycle-gotcha" },
            &.{ .title = "Router Hooks Ignore Paths With a -", .link = "hook-path-gotcha" },
            &.{ .title = "Duration Doesn't Animate Size", .link = "duration-size-gotcha" },
            &.{ .title = "isMobile() When Prerendered", .link = "is-mobile-gotcha" },
        },
    },

    MenuItem{ // Vaporize
        .id = "Vaporize",
        .title = "Vaporize",
        .link = "/docs/vapor/concepts/vaporize",
        .sections = &.{
            &.{ .title = "Vaporize", .link = "vaporize" },
            &.{ .title = "Setup", .link = "vaporize-setup" },
            &.{ .title = "Rendering Forms", .link = "rendering-forms" },
            &.{ .title = "Rendering Markdown", .link = "vaporizing-markdown" },
        },
        .icon = .device_hdd_fill,
    },
    MenuItem{
        .id = "ui-components",
        .title = "UI Components",
        .link = "/docs/vapor/concepts/ui-components",
        .icon = .box,
        .tags = &.{
            Tag{
                .keywords = &.{ "opaque", "opaque-ui", "toast", "dialog", "select", "table", "tabs", "sheet", "date picker", "combobox" },
                .sub_title = "UI Components",
                .url = "/docs/vapor/concepts/ui-components",
                .description = "Ready-made components, from the opaque-ui package.",
            },
        },
        .sections = &.{
            &.{ .title = "Opaque UI Component Library", .link = "opaque-ui-guide" },
            &.{ .title = "Getting Started", .link = "getting-started" },
            &.{ .title = "Theme, Icons and Fonts", .link = "theme-icons-fonts" },
            &.{ .title = "Select Component", .link = "select-component" },
            &.{ .title = "Table Component", .link = "table-component" },
            &.{ .title = "Chart Component", .link = "chart-component" },
            &.{ .title = "Field Component", .link = "field-component" },
            &.{ .title = "Accordion Component", .link = "accordion-component" },
            &.{ .title = "Sheet (Drawer) Component", .link = "sheet-drawer" },
            &.{ .title = "Toast Component", .link = "toast-component" },
            &.{ .title = "Alert Component", .link = "alert-dialog" },
            &.{ .title = "ComboBox Component", .link = "combobox-component" },
            &.{ .title = "ComboBox Dialog Component", .link = "combobox-dialog" },
            &.{ .title = "Switch Component", .link = "switch-component" },
            &.{ .title = "Tabs Component", .link = "tabs-component" },
            &.{ .title = "Menu Component", .link = "menu-component" },
            &.{ .title = "Avatar Component", .link = "avatar-component" },
            &.{ .title = "Badge Component", .link = "badge-component" },
            &.{ .title = "Breadcrumb Component", .link = "breadcrumb-component" },
            &.{ .title = "Pagination Component", .link = "pagination-component" },
            &.{ .title = "Skeleton Component", .link = "skeleton-component" },
            &.{ .title = "Segmented Component", .link = "segmented-component" },
            &.{ .title = "CodeInput Component", .link = "codeinput-component" },
            &.{ .title = "Focus Ring", .link = "focus-ring" },
            &.{ .title = "More Components", .link = "more-components" },
            &.{ .title = "Vaporize Form Generation", .link = "vaporize-forms" },
            &.{ .title = "Building Custom Opaque Components", .link = "building-custom-components" },
            &.{ .title = "Overlay Management", .link = "overlay-management" },
            &.{ .title = "Styling Conventions", .link = "styling-conventions" },
            &.{ .title = "Best Practices", .link = "best-practices" },
            &.{ .title = "Animation Reference", .link = "animation-reference" },
        },
    },
    MenuItem{
        .id = "animation",
        .title = "Animation",
        .link = "/docs/vapor/concepts/animation",
        .sections = &.{
            &.{ .title = "Animation", .link = "animation" },
            &.{ .title = "Quick Start", .link = "quick-start" },
            &.{ .title = "Core Concepts", .link = "core-concepts" },
            &.{ .title = "Property Types", .link = "property-types" },
            &.{ .title = "Basic Animations", .link = "basic-animations" },
            &.{ .title = "Timing Controls", .link = "timing-controls" },
            &.{ .title = "Easing Functions", .link = "easing-functions" },
            &.{ .title = "Key Frames", .link = "keyframe-animations" },
            &.{ .title = "Units", .link = "units" },
            &.{ .title = "Presets", .link = "presets" },
            &.{ .title = "Exit Animations", .link = "exit-animations" },
            &.{ .title = "Transitions", .link = "transitions" },
            &.{ .title = "Opening and Closing", .link = "collapse" },
            &.{ .title = "In a Mac window", .link = "animations-on-the-mac" },
            &.{ .title = "Complete Example", .link = "complete-example" },
            &.{ .title = "API Reference", .link = "api-reference" },
            &.{ .title = "Best Practices", .link = "best-practices" },
        },
        .icon = .film, // Keep as is - perfect for home
        .tags = &.{
            Tag{
                .keywords = &.{"animation"},
                .sub_title = "Animation Docs",
                .url = "/docs/vapor/concepts/animation",
                .description = "Animation documentation...",
            },
        },
    },

    MenuItem{ // New to Zig
        .id = "deep-dive",
        .title = "Deep Dive",
        .link = "/docs/vapor/concepts/new-to-zig",
        .icon = .microscope,
        .tags = &.{
            Tag{
                .keywords = &.{ "new to zig", "zig", "installation", "getting started" },
                .sub_title = "New to Zig",
                .url = "/docs/vapor/concepts/new-to-zig/#new-to-zig",
                .description = "New to Zig...",
            },
        },
        .sections = &.{
            &.{ .title = "New to Zig", .link = "new-to-zig" },
            &.{ .title = "Memory", .link = "memory" },
        },
    },

    MenuItem{ // Memory
        .id = "memory",
        .title = "Memory",
        .link = "/docs/vapor/concepts/memory",
        .sections = &.{
            &.{ .title = "Memory", .link = "memory" },
            &.{ .title = "Memory is not scary", .link = "memory-is-not-scary" },
        },
        .icon = .memory,
    },
    MenuItem{
        .id = "layout",
        .title = "Layout",
        .link = "/docs/vapor/concepts/layout",
        .icon = .columns, // Circular arrows for reactive updates
        .sections = &.{
            &.{ .title = "Layouts", .link = "layouts" },
            &.{ .title = "Register Layouts", .link = "register-layout" },
        },
        .tags = &.{
            Tag{
                .keywords = &.{ "layout", "defaults", "navbar", "overlay" },
                .sub_title = "Layouts",
                .url = "/docs/vapor/concepts/layout/#layouts",
                .description = "How to use layouts...",
            },
        },
    },
    MenuItem{
        .id = "kit",
        .title = "Kit",
        .link = "/docs/vapor/concepts/kit",
        .icon = .tools, // Tools icon for toolkit/kit
        .sections = &.{
            &.{ .title = "Fetch", .link = "fetch" },
            &.{ .title = "Result", .link = "result" },
            &.{ .title = "Request", .link = "request-lifecycle" },
            &.{ .title = "Lifetime", .link = "lifetime" },
            &.{ .title = "Dedup", .link = "dedup" },
            &.{ .title = "Passing Context", .link = "passing-context" },
            &.{ .title = "Cancel", .link = "cancel-release" },
            &.{ .title = "Post", .link = "post" },
            &.{ .title = "Debugging & Mocking", .link = "debugging" },
            &.{ .title = "JSON", .link = "json" },
            &.{ .title = "Throttling", .link = "throttle" },
            &.{ .title = "URLs", .link = "urls" },
            &.{ .title = "Observers", .link = "observers" },
            &.{ .title = "Websockets", .link = "websockets" },
            &.{ .title = "Time", .link = "time" },
            &.{ .title = "Crash Reports", .link = "crash-reports" },
        },
    },
    MenuItem{
        .id = "events-and-handlers",
        .title = "Events & Handlers",
        .link = "/docs/vapor/concepts/events",
        .icon = .cursor,
        .sections = &.{
            &.{ .title = "Events and Handlers", .link = "events-and-handlers" },
            &.{ .title = "Basic event listener", .link = "basic-event-listener" },
            &.{ .title = "Binded event listener", .link = "binded-event-listener" },
            &.{ .title = "Listeners Outside Rendering", .link = "element-listeners" },
            &.{ .title = "Shortcuts", .link = "shortcuts" },
            &.{ .title = "Type safety", .link = "type-safety" },
            &.{ .title = "Field safety", .link = "field-saftey" },
            &.{ .title = "In a Mac window", .link = "events-on-the-mac" },
        },
    },
    MenuItem{
        .id = "lifecycle-hooks",
        .title = "Lifecycle Hooks",
        .link = "/docs/vapor/concepts/hooks",
        .sections = &.{
            &.{ .title = "Hooks", .link = "hooks-overview" },
            &.{ .title = "Router Hooks", .link = "router-hooks" },
            &.{ .title = "Hook Context", .link = "hook-context" },
            &.{ .title = "Register Hooks", .link = "register-hook" },
            &.{ .title = "Lifecycle Hooks", .link = "lifecycle-hooks" },
            &.{ .title = "Component Hooks", .link = "component-hooks" },
            &.{ .title = "Tree Hooks", .link = "tree-hooks" },
            &.{ .title = "OnEnd", .link = "onend" },
            &.{ .title = "OnCommit", .link = "oncommit" },
            &.{ .title = "The order of a render", .link = "render-order" },
        },
        .icon = .hourglass_split,
    },
    MenuItem{
        .id = "theme-and-icons",
        .title = "Theme and Icons",
        .link = "/docs/vapor/concepts/theme-and-icons",
        .icon = .palette,
        .tags = &.{
            Tag{
                .keywords = &.{ "theme", "icons", "colors", "dark mode" },
                .sub_title = "Theme and Icons",
                .url = "/docs/vapor/concepts/theme-and-icons",
                .description = "Theme and Icons",
            },
            Tag{
                .keywords = &.{ "fonts", "setFonts", "typeface" },
                .sub_title = "Fonts",
                .url = "/docs/vapor/concepts/theme-and-icons/#fonts",
                .description = "Your own fonts, on the web and the Mac.",
            },
        },
        .sections = &.{
            &.{ .title = "Theme and Icons", .link = "theme-and-icons" },
            &.{ .title = "Theme System", .link = "theme-system" },
            &.{ .title = "Using Theme Colors", .link = "using-theme-colors" },
            &.{ .title = "Registering Themes", .link = "registering-themes" },
            &.{ .title = "Color Formats", .link = "color-formats" },
            &.{ .title = "Fonts", .link = "fonts" },
            &.{ .title = "Icon System", .link = "icon-system" },
            &.{ .title = "Complete Example", .link = "complete-example" },
            &.{ .title = "Benefits Over External Libraries", .link = "benefits-over-external-libraries" },
        },
    },
    MenuItem{
        .id = "react-to-vapor",
        .title = "React to Vapor",
        .link = "/docs/vapor/concepts/react-to-vapor",
        .icon = .react,
        .tags = &.{
            Tag{
                .keywords = &.{ "react", "vapor", "ui", "javascript", "typescript", "react-to-vapor", "react-ui" },
                .sub_title = "React to Vapor",
                .url = "/docs/vapor/concepts/react-to-vapor",
                .description = "React to Vapor",
            },
        },
        .sections = &.{
            &.{ .title = "React to Vapor", .link = "react-to-vapor" },
            &.{ .title = "Conceptual Mapping", .link = "conceptual-mapping" },
            &.{ .title = "Reactivity & State", .link = "reactivity-and-state" },
            &.{ .title = "Lifecycle & Hooks", .link = "lifecycle-and-hooks" },
            &.{ .title = "Memory Management", .link = "memory-management" },
            &.{ .title = "Quick Syntax Reference", .link = "quick-syntax-reference" },
        },
    },
    MenuItem{
        .id = "Codex Engine",
        .title = "Codex Engine",
        .link = "/docs/vapor/concepts/codex-engine",
        .sections = &.{
            &.{ .title = "Codex Engine", .link = "codex-engine" },
            &.{ .title = "How it works", .link = "how-it-works" },
            &.{ .title = "An Example", .link = "example" },
            &.{ .title = "Finding What Changed", .link = "reconciling" },
            &.{ .title = "Comparison to Typical Frameworks", .link = "comparison-to-typical-frameworks" },
            &.{ .title = "Vapor Difference", .link = "vapor-difference" },
            &.{ .title = "Instructions vs Information", .link = "instructions-vs-information" },
        },
        .icon = .motherboard,
    },
    MenuItem{
        .id = "performance",
        .title = "Performance",
        .link = "/docs/vapor/concepts/performance",
        .icon = .ethernet,
        .sections = &.{
            &.{ .title = "Performance", .link = "performance" },
            &.{ .title = "Size, Speed, Memory", .link = "memory-speed-runtime" },
            &.{ .title = "Size", .link = "size" },
            &.{ .title = "Speed", .link = "speed-runtime" },
            &.{ .title = "Memory", .link = "memory" },
            &.{ .title = "Your App", .link = "your-app" },
            &.{ .title = "Default Mode", .link = "default-mode" },
            &.{ .title = "Quick Builds", .link = "quick-builds" },
            &.{ .title = "Fullstack", .link = "full-stack" },
        },
    },
    MenuItem{
        .id = "releasing",
        .title = "Releasing",
        .link = "/docs/vapor/concepts/releasing",
        .icon = .upload,
        .tags = &.{
            Tag{
                .keywords = &.{ "release", "deploy", "hosting", "prerender", "ssg", "seo", "brotli", "wasm-opt" },
                .sub_title = "Releasing",
                .url = "/docs/vapor/concepts/releasing",
                .description = "Build the site to upload, and set up its host.",
            },
        },
        .sections = &.{
            &.{ .title = "Releasing", .link = "releasing" },
            &.{ .title = "Making the Site", .link = "metal-vapor-release" },
            &.{ .title = "What Is in It", .link = "whats-in-release" },
            &.{ .title = "Writing Every Page as HTML", .link = "prerendering" },
            &.{ .title = "Setting Up the Host", .link = "the-host" },
            &.{ .title = "The Release Step", .link = "add-release" },
            &.{ .title = "Moving to a Newer Vapor", .link = "updating-vapor" },
            &.{ .title = "Quick Builds While You Work", .link = "quick-rebuilds" },
        },
    },
    MenuItem{
        .id = "mac-apps",
        .title = "Mac Apps",
        .link = "/docs/vapor/concepts/mac-apps",
        .icon = .apple,
        .tags = &.{
            Tag{
                .keywords = &.{ "mac", "macos", "native", "desktop", "appkit", "window", "menu bar" },
                .sub_title = "Mac Apps",
                .url = "/docs/vapor/concepts/mac-apps",
                .description = "Run the same app in a Mac window.",
            },
        },
        .sections = &.{
            &.{ .title = "Mac Apps", .link = "mac-apps" },
            &.{ .title = "Running It", .link = "run-it" },
            &.{ .title = "Adding It to an App", .link = "add-mac-app" },
            &.{ .title = "Files and the Server", .link = "files-and-server" },
            &.{ .title = "Other Packages", .link = "other-packages" },
            &.{ .title = "Making the App", .link = "making-the-app" },
            &.{ .title = "Helpers", .link = "helpers" },
            &.{ .title = "Sharing It with Others", .link = "signing" },
            &.{ .title = "What Works", .link = "what-works" },
            &.{ .title = "What Does Not Work Yet", .link = "not-yet" },
        },
    },
    MenuItem{
        .id = "tutorials",
        .title = "Tutorials",
        .link = "/docs/vapor/concepts/tutorials",
        .icon = .chart_steps,
        .tags = &.{
            Tag{
                .keywords = &.{ "tutorials", "tic-tac-toe", "tictactoe", "game", "example" },
                .sub_title = "Tic-Tac-Toe Tutorial",
                .url = "/docs/vapor/concepts/tutorials/#vapor-tictactoe-tutorial",
                .description = "Build a Tic-Tac-Toe game with Vapor.",
            },
        },
        .sections = &.{
            &.{ .title = "Tic-Tac-Toe Tutorial", .link = "vapor-tictactoe-tutorial" },
            &.{ .title = "Prerequisites", .link = "prerequisites" },
            &.{ .title = "Project Setup", .link = "project-setup" },
            &.{ .title = "Game State", .link = "game-state" },
            &.{ .title = "Render the Game Board", .link = "render-board" },
            &.{ .title = "Create the Board Grid", .link = "board-grid" },
            &.{ .title = "Game Logic", .link = "game-logic" },
            &.{ .title = "Display the winner & reset button", .link = "status-display" },
            &.{ .title = "Styling", .link = "styling" },
            &.{ .title = "Winning Animation", .link = "winning-animation" },
            &.{ .title = "Complete Source", .link = "complete-code" },
            &.{ .title = "The Same in React", .link = "react-version" },
            &.{ .title = "What's Next", .link = "whats-next" },
            &.{ .title = "Api Quick Reference", .link = "api-quick-reference" },
            &.{ .title = "Challenges", .link = "challenges" },
            &.{ .title = "Key Takeaway", .link = "key-takeaways" },
        },
    },
    MenuItem{
        .id = "api",
        .title = "API Cheat Sheet",
        .link = "/docs/vapor/concepts/api",
        .icon = .filetype_json,
        .tags = &.{
            Tag{
                .keywords = &.{ "api", "cheat", "sheet", "vapor" },
                .sub_title = "API Cheat Sheet",
                .url = "/docs/vapor/concepts/api",
                .description = "API Cheat Sheet",
            },
        },
        .sections = &.{
            &.{ .title = "Cheat-Sheet", .link = "vapor-api-cheatsheet" },
            &.{ .title = "Imports", .link = "imports-and-setup" },
            &.{ .title = "Application Initialization", .link = "application-initialization" },
            &.{ .title = "State Management", .link = "state-management" },
            &.{ .title = "Component Patterns", .link = "component-patterns" },
            &.{ .title = "Core Components", .link = "core-components" },
            &.{ .title = "Styling Reference", .link = "styling-reference" },
            &.{ .title = "Style Structs", .link = "style-structs" },
            &.{ .title = "Events and Handlers", .link = "events-and-handlers" },
            &.{ .title = "Lifecycle Hooks", .link = "lifecycle-hooks" },
            &.{ .title = "Memory Arenas", .link = "memory-arenas" },
            &.{ .title = "Dynamic Arrays", .link = "dynamic-arrays" },
            &.{ .title = "Routing", .link = "routing" },
            &.{ .title = "Animations", .link = "animations" },
            &.{ .title = "Element Handles", .link = "binded-elements" },
            &.{ .title = "Conditionals and Loops", .link = "conditionals-and-loops" },
            &.{ .title = "Utility Functions", .link = "utility-functions" },
            &.{ .title = "Quick Syntax Reference", .link = "quick-syntax-reference" },
            &.{ .title = "Common Patterns", .link = "common-patterns" },
            &.{ .title = "Text Persistence", .link = "persisted-text-and-unmanaged" },
            &.{ .title = "Component Method Categories", .link = "component-lifecycle-summary" },
        },
    },
    MenuItem{
        .id = "metal",
        .title = "Metal",
        .link = "/docs/metal",
        .icon = .screw_driver, // Graduation cap for learning basics
        .sections = &.{
            &.{ .title = "Metal", .link = "metal" },
            &.{ .title = "Install", .link = "install" },
            &.{ .title = "Quickstart", .link = "quickstart" },
            &.{ .title = "Commands", .link = "commands" },
            &.{ .title = "Running Your App", .link = "run" },
            &.{ .title = "Releasing a Site", .link = "release" },
            &.{ .title = "Updating Vapor", .link = "update" },
            &.{ .title = "Generating Files", .link = "gen" },
            &.{ .title = "Mac Apps", .link = "mac" },
            &.{ .title = "Reverb", .link = "reverb" },
            &.{ .title = "Settings", .link = "settings" },
            &.{ .title = "In Scripts", .link = "exit-codes" },
        },
        .tags = &.{
            Tag{
                .keywords = &.{ "metal", "cli", "create", "run", "release", "update", "upgrade", "doctor" },
                .sub_title = "Metal",
                .url = "/docs/metal",
                .description = "The command line tool: create, run, release, update.",
            },
        },
    },
};

var current_menu_item: ?MenuItem = null;
var current_section: []const u8 = "";
var sections: std.StringHashMap(bool) = undefined;
pub var section_indices: std.AutoHashMap(usize, void) = undefined;
pub fn init() void {
    sections = std.StringHashMap(bool).init(Vapor.lib.frame_arena.persistentAllocator());
    section_indices = std.AutoHashMap(usize, void).init(Vapor.lib.frame_arena.persistentAllocator());
    Content.initRowes();
    observer = Observer.new("menu-bar", handleSection, .{
        .threshold = 0.4,
    });
}

fn openDialog() void {
    Search.toggle();
}

fn toggleTheme() void {
    Theme.toggleTheme();
}

/// Shows the sidebar of the docs that `url` is in, with its page selected.
fn select(url: []const u8) void {
    sections.clearRetainingCapacity();
    for (docs, 0..) |doc, i| {
        for (doc.items) |item| {
            if (!std.mem.eql(u8, url, item.link)) continue;
            current_doc = i;
            current_menu_item = item;
            for (item.sections) |section| {
                sections.put(section.link, false) catch unreachable;
            }
            return;
        }
    }
}

pub fn goto(url: []const u8) void {
    select(url);
    if (Vapor.isMobile()) {
        menu = false;
    }
    Vapor.navigate(url);
    Vapor.scrollTo(0, 0);
    Vapor.onLayout(reinit, .{}); // This will triger at the end of the current cycle

}

/// Back and forward change the page without `goto`.
fn follow(path: []const u8) void {
    if (!mounted) return;
    if (current_menu_item) |item| if (std.mem.eql(u8, item.link, path)) return;
    current_menu_item = null;
    select(path);
    if (current_menu_item != null) Vapor.onLayout(reinit, .{});
}

fn handleSection(target: Observer.Target) void {
    if (Content.boxes.len == 0) return;
    if (current_menu_item.?.sections.len <= target.index) return;

    if (Content.boxes.len > target.index) {
        if (target.is_in_view) {
            sections.put(current_menu_item.?.sections[target.index].link, true) catch |err| {
                Vapor.print(.err, "{any}", .{err});
                return;
            };
            Content.boxes[target.index].active = true;
        } else {
            _ = sections.remove(current_menu_item.?.sections[target.index].link);
            Content.boxes[target.index].active = false;
        }
    }
}

pub fn reinit() void {
    if (!Vapor.getStatus().valid_url) return;
    observer.disconnect();
    Content.reinitRowes(); // This creates the boxes after the page is mounted
    Vapor.cycle();
    reinitObserver(); // This will triger at the end of the current cycle

}
var mounted: bool = false;

var observer: Observer = undefined;
fn createObserver() void {
    if (!Vapor.getStatus().valid_url) return;
    Content.reinitRowes(); // This creates the boxes after the page is mounted

    if (current_menu_item) |item| {
        for (item.sections, 0..) |section, i| {
            observer.observe(.{ .uuid = section.link }, i);
        }
    }
}

fn reinitObserver() void {
    if (current_menu_item) |item| {
        for (item.sections, 0..) |section, i| {
            observer.observe(.{ .uuid = section.link }, i);
        }
    }
}

fn mount() void {
    mounted = true;
    Vapor.scrollTo(0, 0);
    // this runs after the vaporize is mounter
    const current_path = Vapor.currentPath();
    current_menu_item = null;
    select(current_path);

    if (current_menu_item == null) {
        Vapor.cycle();
        return;
    }
    const uuid = Vapor.fmtln("menu-{s}", .{current_menu_item.?.link});
    Vapor.scrollIntoView(uuid, .{ .block = .start });
    if (!Vapor.getStatus().valid_url) return;
    Vapor.onLayout(Vapor.timeout, .{ "mount-content", 60, createObserver, .{} });
}

fn home() void {
    Vapor.navigate("/");
    Vapor.scrollTo(0, 0);
}

var menu: bool = false;

fn toggleMenu() void {
    menu = !menu;
}

fn isSvg(item: MenuItem) bool {
    const react = std.mem.eql(u8, item.id, "react-to-vapor");
    const components = std.mem.eql(u8, item.id, "components");
    const deep = std.mem.eql(u8, item.id, "deep-dive");
    if (react or components or deep) {
        return true;
    }
    return false;
}

fn list() void {
    const current_path = Vapor.currentPath();
    follow(current_path);
    Row()
        .onMount(mount, .{})
        .style(&.{
            .layout = .x_between_center,
            .child_gap = 8,
            .padding = .xy(12, 8),
            .position = .{ .type = .fixed, .top = .px(0), .left = .mobileDesktopPercent(0, 8), .right = .percent(0), .z_index = 400 },
            .size = .hw(.mobileDesktopPercent(8, 6), .mobileDesktopPercent(100, 100 - 8)),
            .visual = .{
                .blur = 3,
            },
        }).children({
        Row().style(&.{
            .layout = .x_between_center,
            .child_gap = 8,
            .size = .h(.percent(100)),
        }).children({
            Button(home, .{})
                // Link(.{ .url = "/", .aria_label = "home page of tether" })
                .style(&.{
                    .visual = .{ .text_decoration = .none, .cursor = .pointer },
                }).children({
                Image(.{ .src = "/assets/circlelogo.webp", .alt = "tether logo" }).style(&.{
                    .layout = .center,
                    .size = .squarePx(42),
                }).end();
            });
            Text("Senet").style(&.{
                .visual = .{ .font_weight = 500, .font_size = 18 },
            }).end();
            Row().style(&.{
                .visual = .{ .border = .left(1, .rgb(0, 0, 0)) },
                .size = .{ .height = .px(24) },
            }).children({});
            Text("Docs").style(&.{
                .visual = .{ .font_weight = 700, .font_size = 18 },
            }).end();
        });
        if (Vapor.isMobile()) {
            Row()
                .width(.expand)
                .layout(.right_center)
                .children({
                Button(toggleMenu, .{})
                    .layout(.center)
                    .children({
                    Icon(.list)
                        .layout(.center)
                        .fontSize(24)
                        .end();
                });
            });
        }
        if (!Vapor.isMobile()) {
            Button(openDialog, .{})
                .ariaLabel("search-dialog")
                .style(&.{
                    .layout = .x_between_center,
                    .size = .hw(.px(38), .percent(50)),
                    .padding = .xy(8, 4),
                    .visual = .{ .border = .thin(.hex("#E1E1E1")), .background = .transparent, .cursor = .pointer },
                    .interactive = .{ .hover = .{
                        .border = .thin(.palette(.tint)),
                    } },
                }).background(.palette(.background)).children({
                Row().style(&.{ .layout = .left_center, .child_gap = 24 }).children({
                    Icon(.search).style(&.{
                        .visual = .{ .font_size = 16, .text_color = .palette(.icon_color) },
                    }).end();
                    Text("Search...").style(&.{
                        .visual = .{ .font_size = 16, .text_color = .palette(.icon_color) },
                        .font_family = "Montserrat, sans-serif",
                    }).end();
                });
                Icon(.command).style(&.{
                    .visual = .{ .font_size = 16, .text_color = .palette(.icon_color) },
                }).end();
            });
            // Row().plain();
            Row().style(&.{
                .size = .{ .width = .percent(20), .height = .percent(100) },
                .layout = .right_center,
                .padding = .horizontal(12),
                .child_gap = 24,
            }).children({
                Button(toggleTheme, .{})
                    .ariaLabel("toggle theme")
                    .style(&.{
                        .visual = .{ .background = .transparent, .cursor = .pointer },
                    }).children({
                    Icon(.cloud_moon).style(&.{
                        .visual = .{ .font_size = 24, .text_color = .palette(.icon_color) },
                        .interactive = .{ .hover = .{ .text_color = .palette(.tint) } },
                    }).end();
                });
            });
        }
    });
    if (menu or Vapor.isDesktop()) {
        Row()
            .pos(.tl(.mobileDesktopPercent(8, 8), .mobileDesktopPercent(0, 8), .fixed))
            .zIndex(999)
            .width(.mobileDesktopPercent(100, 14))
            .height(.percent(100))
            .background(.palette(.background))
            .children({
            List().style(&.{
                .list_style = .none,
                .direction = .column,
                .padding = .{ .top = 16, .bottom = 64, .left = 8, .right = 8 },
                .child_gap = 12,
                .size = .hw(.percent(95), .percent(100)),
                .scroll = .scrollY(),
                .show_scrollbar = false,
                .layout = .{},
            }).children({
                Row().style(&.{
                    .size = .w(.percent(100)),
                    .child_gap = 8,
                    .padding = .horizontal(8),
                }).children({
                    for (docs, 0..) |doc, i| {
                        const active = i == current_doc;
                        Button(goto, .{doc.link}).style(&.{
                            .size = .hw(.px(32), .percent(50)),
                            .layout = .center,
                            .visual = .{
                                .cursor = .pointer,
                                .background = .transparent,
                                .border = .thin(if (active) .palette(.tint) else .palette(.border_color_light)),
                                .text_color = if (active) .palette(.tint) else .palette(.text_color),
                            },
                        }).children({
                            Text(doc.title).font(14, 500, if (active) .palette(.tint) else .palette(.text_color)).end();
                        });
                    }
                });
                for (docs[current_doc].items) |item| {
                    const uuid = Vapor.fmtln("menu-{s}", .{item.link});
                    ListItem()
                        .id(uuid)
                        .style(&.{
                            .size = .hw(.fit, .percent(100)),
                            .visual = .{
                                .background = if (std.mem.eql(u8, current_path, item.link)) .transparentize(.palette(.tint), 0.1) else .transparent,
                                .border = .right(1, if (std.mem.eql(u8, current_path, item.link)) .palette(.tint) else .transparent),
                                .layer = if (std.mem.eql(u8, current_path, item.link)) .dot(0.5, 6, .transparentize(.palette(.tint), 0.3)) else null,
                            },
                            .interactive = .{
                                .hover = .{
                                    .background = if (std.mem.eql(u8, current_path, item.link)) .transparentize(.palette(.tint), 0.1) else .palette(.highlight_color),
                                },
                            },
                        }).children({
                        Button(goto, .{item.link}).style(&.{
                            .visual = .{
                                .text_decoration = .none,
                                .cursor = .pointer,
                                .background = .transparent,
                            },
                            .size = .w(.percent(100)),
                            .layout = .left_center,
                            .child_gap = 12,
                            .padding = .xy(8, 10),
                        }).children({
                            if (isSvg(item)) {
                                Vapor.Svg(.{ .svg = item.icon.svg.?, .override = true }).style(&.{
                                    .size = .{ .width = .px(16), .height = .px(16) },
                                    .visual = .{
                                        .fill = if (std.mem.eql(u8, current_path, item.link)) .palette(.tint) else .palette(.text_color),
                                    },
                                }).end();
                            } else {
                                Icon(item.icon).style(&.{
                                    .visual = .{ .text_color = if (std.mem.eql(u8, current_path, item.link)) .palette(.tint) else .palette(.text_color) },
                                }).end();
                            }
                            Text(item.title).style(&.{
                                .visual = .{
                                    .text_color = if (std.mem.eql(u8, current_path, item.link)) .palette(.tint) else .palette(.text_color),
                                    .font_size = 14,
                                },
                                .font_family = "Montserrat",
                            }).end();
                        });
                    });
                }
            });
        });
    } else {
        Vapor.Null();
    }
    if (Vapor.isDesktop()) {
        Stack().style(&.{
            .position = .{ .type = .fixed, .top = if (Vapor.isMobile()) .percent(8) else .percent(8), .right = .percent(2), .z_index = 999 },
            .size = .hw(.percent(100), .mobileDesktopPercent(100, 14)),
        }).children({
            Row().style(&.{
                .layout = .left_center,
                .child_gap = 8,
            }).children({
                Icon(.list_task).font(20, 500, .palette(.text_color)).end();
                Text("On this page").font(16, 500, .palette(.text_color)).end();
            });
            List().style(&.{
                .list_style = .none,
                .direction = .column,
                .padding = .{ .top = 16, .bottom = 64 },
                .child_gap = 8,
                .size = .hw(.percent(95), .percent(100)),
                .scroll = .scrollY(),
                .show_scrollbar = false,
                .layout = .{},
            }).children({
                if (current_menu_item) |current| {
                    for (current.sections) |section| {
                        const url = Vapor.fmtln("#{s}", .{section.link});
                        const active_section = sections.get(section.link) orelse false;
                        const title = section.title;
                        const text_color: Vapor.Types.Color = if (active_section) .palette(.tint) else .palette(.text_color);
                        ListItem().hw(.fit, .percent(100))
                            .children({
                            Link(.{ .url = url, .aria_label = title })
                                .pointer()
                                .noDecoration()
                                .cursor(.pointer)
                                .border(.left(2, if (active_section) .palette(.tint) else .transparent))
                                .pl(6)
                                .width(.full)
                                .layout(.left_center)
                                .children({
                                Text(title)
                                    .font(14, 300, text_color)
                                    .end();
                            });
                        });
                    }
                }
            });
        });
    }

    Search.render();
}

pub fn render() void {
    Row().style(&.{
        .position = .nav,
        .size = .hw(.mobileDesktop(.fit, .percent(100)), .mobileDesktopPercent(100, 14)),
        // .padding = .{ .bottom = 128 },
    }).children({
        list();
    });
}
