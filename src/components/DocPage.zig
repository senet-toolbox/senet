//! The frame around a `Document`: its width, and the space for the sidebars.

const Vapor = @import("vapor");
const Document = @import("Document.zig");
const Footer = @import("../routes/docs/vapor/Footer.zig");
const Row = Vapor.Row;
const Center = Vapor.Center;

pub fn render(document: *Document) void {
    Row().style(&.{
        .padding = .horizontal(12),
        .size = .w(.percent(100)),
    }).children({
        Center().style(&.{
            .size = .w(.percent(100)),
            .padding = .{ .top = 60, .bottom = 120 },
            .direction = .column,
        }).children({
            Row().style(&.{
                .size = .w(.mobileDesktopPercent(100, 50)),
                .child_gap = 32,
                .direction = .column,
                .padding = .{ .bottom = 80 },
                .margin = .vertical(32),
            }).children({
                document.render();
                Footer.render();
            });
        });
    });
}
