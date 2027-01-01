//! `/examples`: the apps, each with a picture. Their own pages are in
//! `Example.zig`.

const Vapor = @import("vapor");
const Example = @import("list.zig");
const parts = @import("parts.zig");
const Row = Vapor.Row;
const Stack = Vapor.Stack;
const Text = Vapor.Text;

pub fn init() void {
    Vapor.Page(.{ .route = "/examples" }, render, null);
    inline for (&Example.all) |*example| @import("Example.zig").Of(example).init();
}

fn render() void {
    parts.page(content);
}

fn content() void {
    Stack().width(.percent(100)).layout(.top_left).spacing(16).children({
        Vapor.Heading(1, "Examples").font(44, 700, .palette(.text_color)).end();
        Text("Small, complete apps. Try one here, read its code, then start your own from it.")
            .font(18, 400, .palette(.text_color))
            .lineHeight(28)
            .end();
    });

    Row().width(.percent(100)).layout(.top_left).wrap(.wrap).spacing(32).children({
        inline for (&Example.all) |*example| card(example);
    });

    Row().width(.percent(100)).layout(.left_center).wrap(.wrap).spacing(8).children({
        Text("Looking for a button, a form or a single screen?").font(16, 400, .palette(.text_color)).end();
        Vapor.RedirectLink(.{ .url = "https://vapor-ui.com", .aria_label = "Vapor UI" }).noDecoration().children({
            Text("Those are on Vapor UI").font(16, 600, .palette(.tint)).hover(.{ .text_decoration = .underline }).end();
        });
    });
}

fn card(comptime example: *const Example) void {
    Vapor.Link(.{ .url = "/examples/" ++ example.name, .aria_label = example.title })
        .id(example.name)
        .width(.growFrom(400))
        .maxWidth(.px(660))
        .direction(.column)
        .layout(.top_left)
        .noDecoration()
        .background(.palette(.background))
        .border(.sharp(.all(1), .palette(.text_color)))
        .hover(.{ .border = .sharp(.all(1), .palette(.tint)), .new_shadow = .dropShadow(6, 6, 0, 0, .palette(.tint)) })
        .responsive(.mobile, .{ .size = .w(.percent(100)) })
        .children({
        parts.picture(example.name, "");
        Stack()
            .width(.percent(100))
            .layout(.top_left)
            .spacing(8)
            .padding(.all(20))
            .border(.top(1, .palette(.text_color)))
            .children({
            Row().width(.percent(100)).layout(.x_between_center).children({
                Vapor.Heading(2, example.title).font(22, 600, .palette(.text_color)).end();
                parts.label(parts.platforms(example));
            });
            Text(example.about).font(16, 400, .palette(.text_color)).lineHeight(24).end();
        });
    });
}
