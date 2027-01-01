//! `/docs/metal`, which shows `documents/metal_page.md`.

const Vapor = @import("vapor");
const Document = @import("../../../components/Document.zig");
const DocPage = @import("../../../components/DocPage.zig");

var document: Document = .{ .url = "/documents/metal_page.md" };

pub fn init() void {
    Vapor.Page(.{ .src = @src() }, render, null);
}

pub fn render() void {
    DocPage.render(&document);
}
