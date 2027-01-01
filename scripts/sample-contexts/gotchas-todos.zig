const Todo = struct { id: []const u8, title: []const u8 };
var todos = @import("vapor").persist.array(Todo);
fn sampleBody() void {
//SAMPLE
}
