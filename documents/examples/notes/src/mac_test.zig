//! Uses the app in a Mac window that is never shown: `zig build test-mac`.
//! With VAPOR_SNAPSHOTS set to a folder, it writes pictures of the window there.

const std = @import("std");
const macos = @import("vapor-macos");
const assets = @import("assets");
const main = @import("main.zig");
const notes = @import("notes.zig");

const window = macos.testing;
const expect = std.testing.expect;
const expectEqualStrings = std.testing.expectEqualStrings;

fn open() !void {
    try macos.start(.{ .width = 960, .height = 640, .init = init, .files = &fonts });
}

fn init() void {
    main.init();
}

/// What `files` in build.zig puts in the app.
const fonts = files: {
    var list: [assets.file_paths.len]macos.File = undefined;
    for (&list, assets.file_paths, assets.file_data) |*file, path, data| file.* = .{ .path = path, .data = data };
    break :files list;
};

fn snapshot(comptime name: []const u8) !void {
    const folder = std.c.getenv("VAPOR_SNAPSHOTS") orelse return;
    var buffer: [1024]u8 = undefined;
    try window.snapshot(try std.fmt.bufPrint(&buffer, "{s}/" ++ name ++ ".png", .{std.mem.span(folder)}));
}

test "the notes are listed, and a click opens one" {
    try open();
    defer macos.stop();
    try expectEqualStrings("3", try window.text("count"));
    try snapshot("open");
    try window.click("note-2");
    try expect(std.mem.startsWith(u8, try window.text("text"), "Groceries"));
}

test "a new note takes what is typed" {
    try open();
    defer macos.stop();
    try window.click("new");
    try window.focus("text");
    for ("Packing\rSocks") |letter| try window.press(&.{letter}, .{});
    try expectEqualStrings("Packing", notes.current.?.title());
    try expectEqualStrings("2 WORDS", try window.text("words"));
    try expectEqualStrings("4", try window.text("count"));
    try snapshot("typed");
}

test "search, delete and undo" {
    try open();
    defer macos.stop();
    try window.enter("search", "rye");
    try expect(window.exists("note-2") and !window.exists("note-1"));
    try window.enter("search", "");
    try window.click("note-2");
    try window.click("delete");
    try expect(!window.exists("note-2"));
    try snapshot("deleted");
    try window.click("undo");
    try expect(window.exists("note-2"));
}

test "the theme switches" {
    try open();
    defer macos.stop();
    try window.click("theme");
    try snapshot("theme");
}
