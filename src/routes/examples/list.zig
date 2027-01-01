//! The examples: complete apps from https://github.com/senet-toolbox/examples.
//!
//! `scripts/examples.py copy` takes the files named here from a checkout of it
//! to `documents/examples/`, so the pages show the code of the running apps.

const Example = @This();

/// Its folder in the repository, and the name for `metal vapor create`.
name: []const u8,
title: []const u8,
/// What the commands on its page call the new project.
folder: []const u8,
/// One sentence, for the list and under the title.
about: []const u8,
/// It also runs as a Mac app.
mac: bool = false,
files: []const File,

pub const File = struct {
    path: []const u8,
    about: []const u8,
};

pub const all = [_]Example{
    .{
        .name = "task-board",
        .title = "Task board",
        .folder = "my-board",
        .about = "Three columns of cards to add, change, drag and delete.",
        .files = &.{
            .{ .path = "src/main.zig", .about = "Starts the app: colours, fonts, the saved cards and the page." },
            .{ .path = "src/board.zig", .about = "The cards: add, edit, move, delete, save. Draws nothing." },
            .{ .path = "src/drag.zig", .about = "Dragging with the mouse, and where a card would land." },
            .{ .path = "src/routes/Page.zig", .about = "The page: a title and the three columns." },
            .{ .path = "src/components/Column.zig", .about = "A column, and the field that adds a card to it." },
            .{ .path = "src/components/Card.zig", .about = "A card: closed, open to change it, and while it is dragged." },
            .{ .path = "src/components/IconButton.zig", .about = "The square button the page and the cards use." },
            .{ .path = "src/Theme.zig", .about = "The colours, light and dark." },
        },
    },
    .{
        .name = "notes",
        .title = "Notes",
        .folder = "my-notes",
        .about = "A list of notes, search and an editor, in the browser and in a Mac window.",
        .mac = true,
        .files = &.{
            .{ .path = "src/main.zig", .about = "Starts the app: colours, fonts, the saved notes and the page." },
            .{ .path = "src/notes.zig", .about = "The notes: add, edit, search, delete, undo, save. Draws nothing." },
            .{ .path = "src/routes/Page.zig", .about = "The page, and what its buttons do." },
            .{ .path = "src/components/NoteList.zig", .about = "The search field and the list." },
            .{ .path = "src/components/Editor.zig", .about = "The open note." },
            .{ .path = "src/components/IconButton.zig", .about = "The square button the list and the editor use." },
            .{ .path = "src/Theme.zig", .about = "The colours, light and dark." },
            .{ .path = "src/mac_test.zig", .about = "Uses the app in a Mac window: zig build test-mac." },
        },
    },
};
