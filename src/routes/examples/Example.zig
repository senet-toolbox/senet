//! `/examples/notes` and the like: the running app, how to get it, its code.

const std = @import("std");
const Vapor = @import("vapor");
const Example = @import("list.zig");
const CodeFile = @import("CodeFile.zig");
const parts = @import("parts.zig");
const Row = Vapor.Row;
const Stack = Vapor.Stack;
const Text = Vapor.Text;

/// The port of `scripts/examples.py serve`.
const local_port = "5180";

pub fn Of(comptime example: *const Example) type {
    return struct {
        var files: [example.files.len]CodeFile = blk: {
            var list: [example.files.len]CodeFile = undefined;
            for (example.files, &list) |file, *one| {
                one.* = .{ .url = "/documents/examples/" ++ example.name ++ "/" ++ file.path };
            }
            break :blk list;
        };
        var shown: usize = 0;

        pub fn init() void {
            Vapor.Page(.{ .route = "/examples/" ++ example.name }, render, null);
        }

        fn render() void {
            parts.page(content);
        }

        fn show(index: usize) void {
            shown = index;
            // On a phone the code is below the list, and may be off the screen.
            if (Vapor.isMobile()) Vapor.onLayout(showCode, .{});
        }

        fn showCode() void {
            Vapor.scrollIntoView(files[shown].url, .{ .block = .start });
        }

        fn content() void {
            Stack().width(.percent(100)).layout(.top_left).spacing(12).children({
                Vapor.Link(.{ .url = "/examples", .aria_label = "All examples" }).noDecoration().children({
                    parts.label("← Examples");
                });
                Row().width(.percent(100)).layout(.left_center).wrap(.wrap).spacing(16).children({
                    Vapor.Heading(1, example.title).font(44, 700, .palette(.text_color)).end();
                    parts.label(parts.platforms(example));
                });
                Text(example.about).font(18, 400, .palette(.text_color)).lineHeight(28).end();
            });

            // Next to each other when the app has the width of a computer, or
            // else below each other.
            Row().width(.percent(100)).layout(.top_left).wrap(.wrap).spacing(32).children({
                app();
                Stack()
                    .width(.growFrom(340))
                    .layout(.top_left)
                    .spacing(32)
                    .responsive(.mobile, .{ .size = .w(.percent(100)) })
                    .children({
                    if (example.mac) macWindow();
                    get();
                });
            });

            code();
        }

        fn app() void {
            const url = address();
            Stack()
                .id("app")
                .width(.growFrom(780))
                .layout(.top_left)
                .border(.sharp(.all(1), .palette(.text_color)))
                .responsive(.mobile, .{ .size = .w(.percent(100)) })
                .children({
                Row()
                    .width(.percent(100))
                    .layout(.x_between_center)
                    .padding(.xy(16, 10))
                    .border(.bottom(1, .palette(.text_color)))
                    .children({
                    parts.label("In your browser");
                    Vapor.RedirectLink(.{ .url = url, .aria_label = "Open the app in a page of its own" }).noDecoration().children({
                        Text("Open in a tab").fontFamily(parts.mono).font(12, 500, .palette(.tint)).hover(.{ .text_decoration = .underline }).end();
                    });
                });
                Vapor.Iframe(url)
                    .id("running-app")
                    .ariaLabel(example.title ++ ", running")
                    .width(.percent(100))
                    .height(.px(620))
                    .border(.none)
                    .end();
            });
        }

        fn address() []const u8 {
            // On this computer, the apps are what `scripts/examples.py serve`
            // has: every name that ends in `.localhost` is this computer.
            const origin = Vapor.origin();
            if (std.mem.startsWith(u8, origin, "http://127.0.0.1") or std.mem.startsWith(u8, origin, "http://localhost")) {
                return "http://" ++ example.name ++ ".localhost:" ++ local_port;
            }
            return "https://" ++ example.name ++ ".examples.senet.run";
        }

        fn macWindow() void {
            Stack()
                .id("mac")
                .width(.percent(100))
                .layout(.top_left)
                .border(.sharp(.all(1), .palette(.text_color)))
                .children({
                Row().width(.percent(100)).layout(.left_center).padding(.xy(16, 10)).border(.bottom(1, .palette(.text_color))).children({
                    parts.label("The same code, in a Mac window");
                });
                parts.picture(example.name ++ "-mac", example.title ++ " in a window on a Mac");
            });
        }

        fn get() void {
            Stack().id("get").width(.percent(100)).layout(.top_left).spacing(12).children({
                Vapor.Heading(2, "Get it").font(24, 600, .palette(.text_color)).end();
                parts.command("metal vapor create " ++ example.folder ++ " --example " ++ example.name);
                parts.command("cd " ++ example.folder);
                parts.command("metal vapor run --open");
                if (example.mac) {
                    Text("Or in a Mac window:").font(16, 400, .palette(.text_color)).end();
                    parts.command("metal vapor run --mac");
                }
                Row().layout(.left_center).wrap(.wrap).spacing(6).children({
                    Text("No metal yet?").font(16, 400, .palette(.text_color)).end();
                    Vapor.Link(.{ .url = "/docs/metal", .aria_label = "Install metal" }).noDecoration().children({
                        Text("Install it").font(16, 600, .palette(.tint)).hover(.{ .text_decoration = .underline }).end();
                    });
                });
            });
        }

        fn code() void {
            Stack().id("code").width(.percent(100)).layout(.top_left).spacing(16).children({
                Row().width(.percent(100)).layout(.x_between_center).wrap(.wrap).spacing(12).children({
                    Vapor.Heading(2, "The code").font(24, 600, .palette(.text_color)).end();
                    Vapor.RedirectLink(.{
                        .url = "https://github.com/senet-toolbox/examples/tree/main/" ++ example.name,
                        .aria_label = "All files of " ++ example.title ++ " on GitHub",
                    }).noDecoration().children({
                        Text("All files on GitHub").font(16, 600, .palette(.tint)).hover(.{ .text_decoration = .underline }).end();
                    });
                });
                Row()
                    .width(.percent(100))
                    .layout(.top_left)
                    .border(.sharp(.all(1), .palette(.text_color)))
                    .responsive(.mobile, .{ .direction = .column })
                    .children({
                    Stack()
                        .width(.px(340))
                        .shrink(false)
                        .layout(.top_left)
                        .responsive(.mobile, .{ .size = .w(.percent(100)) })
                        .children({
                        for (example.files, 0..) |file, i| fileButton(file, i);
                    });
                    files[shown].render(example.files[shown].path);
                });
            });
        }

        fn fileButton(file: Example.File, index: usize) void {
            const is_shown = index == shown;
            Vapor.Button(show, .{index})
                .id(Vapor.fmtln("file-{d}", .{index}))
                .attribute("aria-pressed", if (is_shown) "true" else "false")
                .width(.percent(100))
                .direction(.column)
                .layout(.top_left)
                .spacing(4)
                .padding(.xy(16, 12))
                .background(if (is_shown) .palette(.tint) else .transparent)
                .border(.bottom(1, .palette(.border_color_light)))
                .cursor(.pointer)
                .children({
                const color: Vapor.Types.Color = if (is_shown) .palette(.alternate_text_color) else .palette(.text_color);
                Text(file.path).fontFamily(parts.mono).font(14, 600, color).layout(.left_center).end();
                Text(file.about).font(14, 400, color).layout(.left_center).lineHeight(20).end();
            });
        }
    };
}
