//! The notes themselves: adding, changing, finding and deleting them, and
//! keeping them on the device. Nothing in here draws anything.

const std = @import("std");
const Vapor = @import("vapor");

pub const Note = struct {
    id: u32,
    /// Seconds since 1970.
    edited: i64,
    text: []const u8,

    /// The first line that has something on it.
    pub fn title(note: *const Note) []const u8 {
        var lines = std.mem.tokenizeAny(u8, note.text, "\r\n");
        while (lines.next()) |line| {
            const trimmed = std.mem.trim(u8, line, " \t");
            if (trimmed.len > 0) return trimmed;
        }
        return "New note";
    }

    /// What comes after the title.
    pub fn preview(note: *const Note) []const u8 {
        const name = note.title();
        const start = (std.mem.indexOf(u8, note.text, name) orelse return "") + name.len;
        return std.mem.trim(u8, note.text[start..], " \t\r\n");
    }

    fn matches(note: *const Note, words: []const u8) bool {
        return words.len == 0 or std.ascii.findIgnoreCase(note.text, words) != null;
    }
};

/// The newest first.
pub var all: Vapor.Array(*Note) = undefined;
/// The one in the editor.
pub var current: ?*Note = null;
/// What is in the search field.
pub var query: []const u8 = "";
/// The last deleted note, for as long as it can be brought back.
pub var deleted: ?*Note = null;

/// Where the notes are kept: localStorage in a browser, the app's settings on
/// a Mac.
const storage_key = "notes";

const first_notes = [_][]const u8{
    \\Welcome to Notes
    \\
    \\The first line of a note is its title. Everything you type is saved on this device as you type it.
    \\
    \\This app is written once, in Zig. It runs in a browser and in a Mac window.
    ,
    \\Groceries
    \\
    \\Rye bread
    \\Butter
    \\Six eggs
    \\Coffee
    ,
    \\Ideas for the weekend
    \\
    \\Fix the bike. Swim, if it is warm enough. Call Grandma.
    ,
};

pub fn init() void {
    all = Vapor.array(*Note, .persist);
    if (Vapor.load([]const u8, storage_key)) |saved| {
        // Only needed until the notes are copied, so `.frame` will do.
        const notes = Vapor.Kit.Json.parse([]Note, saved, .frame) catch &.{};
        for (notes) |note| insert(all.items.len, note) catch return;
    } else {
        const now = Vapor.Kit.timestamp();
        for (first_notes, 1..) |text, id| {
            insert(all.items.len, .{ .id = @intCast(id), .edited = now, .text = text }) catch return;
        }
    }
    if (all.items.len > 0) current = all.items[0];
}

/// The notes that have the search text in them, until the next render.
pub fn found() []const *Note {
    var list = Vapor.array(*Note, .frame);
    for (all.items) |note| {
        if (note.matches(query)) list.append(note) catch break;
    }
    return list.items;
}

/// Adds an empty note and opens it. An open note that is still empty is used
/// instead.
pub fn create() void {
    query = "";
    if (current) |note| if (note.text.len == 0) return;
    insert(0, .{ .id = nextId(), .edited = Vapor.Kit.timestamp(), .text = "" }) catch return;
    current = all.items[0];
    save();
}

/// Changes the text of the open note, and moves it to the top.
pub fn edit(text: []const u8) void {
    const note = current orelse return;
    // `text` belongs to the field and changes with the next key.
    const copy = Vapor.arena(.persist).dupe(u8, text) catch return;
    Vapor.arena(.persist).free(note.text);
    note.text = copy;
    note.edited = Vapor.Kit.timestamp();

    const from = indexOf(note) orelse return;
    std.mem.copyBackwards(*Note, all.items[1 .. from + 1], all.items[0..from]);
    all.items[0] = note;
    save();
}

/// Deletes the open note and opens the one that takes its place.
pub fn delete() void {
    const note = current orelse return;
    const index = indexOf(note) orelse return;
    _ = all.orderedRemove(index);
    current = if (all.items.len == 0) null else all.items[@min(index, all.items.len - 1)];
    forgetDeleted();
    if (note.text.len == 0) {
        destroy(note);
    } else {
        deleted = note;
        Vapor.timeout("forget-deleted", 8000, forgetDeleted, .{});
    }
    save();
}

/// Brings the last deleted note back.
pub fn undoDelete() void {
    const note = deleted orelse return;
    var index: usize = 0;
    while (index < all.items.len and all.items[index].edited > note.edited) index += 1;
    all.insert(index, note) catch return;
    deleted = null;
    current = note;
    save();
}

fn forgetDeleted() void {
    if (deleted) |note| destroy(note);
    deleted = null;
}

/// Puts a copy of `note` in the list.
fn insert(index: usize, note: Note) !void {
    const memory = Vapor.arena(.persist);
    const copy = try memory.create(Note);
    copy.* = .{ .id = note.id, .edited = note.edited, .text = try memory.dupe(u8, note.text) };
    try all.insert(index, copy);
}

fn destroy(note: *Note) void {
    Vapor.arena(.persist).free(note.text);
    Vapor.arena(.persist).destroy(note);
}

fn indexOf(note: *const Note) ?usize {
    return std.mem.findScalar(*const Note, all.items, note);
}

fn nextId() u32 {
    var id: u32 = 1;
    for (all.items) |note| id = @max(id, note.id + 1);
    // A deleted one can still come back.
    if (deleted) |note| id = @max(id, note.id + 1);
    return id;
}

fn save() void {
    const text = std.json.Stringify.valueAlloc(Vapor.arena(.frame), all.items, .{}) catch return;
    Vapor.store(storage_key, text);
}
