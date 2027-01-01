//! The only page: the list on the left, the open note on the right. A phone
//! shows one of them at a time.

const Vapor = @import("vapor");
const notes = @import("../notes.zig");
const NoteList = @import("../components/NoteList.zig");
const Editor = @import("../components/Editor.zig");

/// On a phone: the note is on screen, and not the list.
var reading = false;

pub fn init() void {
    Editor.show(notes.current, false);
    tick();
    Vapor.Page(.{ .route = "/" }, render, null);
}

/// Once a minute, as the list says how long ago a note was changed. Vapor draws
/// the page again after every timeout, so all this does is ask for the next.
fn tick() void {
    Vapor.timeout("tick", 60_000, tick, .{});
}

pub fn open(note: *notes.Note) void {
    notes.current = note;
    reading = true;
    Editor.show(note, false);
}

pub fn close() void {
    reading = false;
}

pub fn create() void {
    notes.create();
    reading = true;
    Editor.show(notes.current, true);
}

pub fn delete() void {
    notes.delete();
    reading = false;
    Editor.show(notes.current, false);
}

pub fn undoDelete() void {
    notes.undoDelete();
    Editor.show(notes.current, false);
}

fn render() void {
    Vapor.Row().size(.full).background(.palette(.background)).children({
        const list = Vapor.Stack()
            .id("sidebar")
            .width(.px(320))
            .height(.percent(100))
            .shrink(false)
            .layout(.top_left)
            .background(.palette(.panel))
            .border(.right(1, .palette(.line)))
            .responsive(.mobile, .{
            .size = .w(.percent(100)),
            .visual = .{ .border = .none },
        });
        (if (reading) list.hideOn(.mobile) else list).children({
            NoteList.render();
        });

        const note = Vapor.Stack().id("note").width(.expand).height(.percent(100)).layout(.top_left);
        (if (reading) note else note.hideOn(.mobile)).children({
            Editor.render();
        });
    });
}
