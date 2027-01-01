//! `/docs/reverb` and `/docs/reverb/concepts/:concept`: one document for each
//! item in `menu.zig`. The page `/docs/reverb/concepts/replying-later` shows
//! `documents/reverb/replying_later.md`.

const std = @import("std");
const Vapor = @import("vapor");
const Document = @import("../../../components/Document.zig");
const DocPage = @import("../../../components/DocPage.zig");
const menu_items = @import("menu.zig").menu_items;

var documents: [menu_items.len]Document = blk: {
    var list: [menu_items.len]Document = undefined;
    for (menu_items, &list) |item, *document| {
        document.* = .{ .url = "/documents/reverb/" ++ fileName(item.link) ++ ".md" };
    }
    break :blk list;
};

fn fileName(comptime link: []const u8) []const u8 {
    if (std.mem.eql(u8, link, "/docs/reverb")) return "overview";
    var name = link["/docs/reverb/concepts/".len..].*;
    std.mem.replaceScalar(u8, &name, '-', '_');
    const final = name;
    return &final;
}

pub fn init() void {
    Vapor.Page(.{ .route = "/docs/reverb" }, render, null);
    Vapor.Page(.{ .route = "/docs/reverb/concepts/:concept" }, render, null);
}

pub fn render() void {
    const path = std.mem.trimEnd(u8, Vapor.currentPath(), "/");
    for (menu_items, &documents) |item, *document| {
        if (std.mem.eql(u8, item.link, path)) return DocPage.render(document);
    }
    Vapor.Center().size(.full).children({
        Vapor.Text("There is no such page").end();
    });
}
