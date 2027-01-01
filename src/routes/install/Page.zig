const std = @import("std");
const Vapor = @import("vapor");
const NavBar = @import("../../components/Navbar.zig");
const Custom = @import("../../components/Custom.zig");
const code_snippet = Custom.code_snippet_single;
const Style = Vapor.Style;
const Center = Vapor.Center;
const Row = Vapor.Row;
const Image = Vapor.Image;
const Text = Vapor.Text;
const Page = Vapor.Page;
const Pure = Vapor.Pure;
const HtmlText = Custom.Chain.HtmlText;
const Graphic = Vapor.Graphic;
const Icon = Vapor.Icon;
const Button = Vapor.Button;
const CtxButton = Vapor.Button;

// Initialization
pub fn init() void {
    Page(.{ .src = @src() }, render, null);
}

const heading = &Style{
    .visual = .{
        .font_size = 32,
        .font_weight = 500,
        .text_color = .palette(.text_color),
    },
    .font_family = "IBM Plex Sans",
};

const subheading = &Style{
    .visual = .{
        .font_size = 32,
        .font_weight = 700,
        .text_color = .palette(.text_color),
    },
};

const body_text = &Style{
    .visual = .{
        .font_size = 24,
        .font_weight = 700,
        .text_color = .palette(.text_color),
    },
};

const muted_text = &Style{
    .visual = .{
        .font_size = 18,
        .text_color = .palette(.text_color),
    },
};

var copied: bool = false;
fn copy(text: []const u8) void {
    Vapor.Clipboard.copy(text);
    copied = true;
    Vapor.timeout(500, toggleIcon, .{});
}

fn toggleIcon() void {
    copied = !copied;
}

pub fn render() void {
    Center().style(&.{ .size = .hw(.percent(100), .percent(100)) }).children({
        Row().style(&.{
            .child_gap = 24,
            .direction = .column,
            .margin = .{ .bottom = 32 },
            .size = .w(.mobileDesktopPercent(100, 70)),
            .padding = .horizontal(12),
        }).children({
            Text("Install").style(heading).end();
            Image(.{ .src = "/assets/ZVM.png" }).style(&.{
                .position = .{ .type = .absolute, .top = .percent(10), .right = .percent(20) },
                .size = .w(if (Vapor.isMobile()) .percent(30) else .percent(10)),
            }).end();
            Image(.{ .src = "/assets/ZIG.svg" }).style(&.{
                .position = .{ .type = .absolute, .bottom = .percent(5), .left = .percent(20) },
                .size = .hw(.percent(30), .mobileDesktopPercent(40, 30)),
            }).end();
            Text("You need Zig 0.17.0. ZVM installs it, together with its editor support, ZLS:").font(16, null, .palette(.text_color)).end();
            code_snippet("zvm i --zls 0.17.0");
            Text("Then install metal, and create an app:").font(16, null, .palette(.text_color)).end();
            code_snippet("curl -sSL https://raw.githubusercontent.com/senet-toolbox/metal/main/install.sh | bash");
            code_snippet("metal vapor create my-app");
            code_snippet("cd my-app && metal vapor run");
        });
    });
}
