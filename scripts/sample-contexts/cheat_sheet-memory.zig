const Item = struct { name: []const u8 = "" };
const Result = struct { title: []const u8 = "" };
const TodoItem = struct { text: []const u8, completed: bool = false };
const AppState = struct { visits: u32 = 0 };
var counter: i32 = 0;
var count: usize = 0;
var user: struct { name: []const u8 = "" } = .{};
var message: []const u8 = "";
var input: []const u8 = "";
var err: anyerror = error.Example;
var item1: Item = .{};
var item2: Item = .{};
var item3: Item = .{};
fn sampleBody() !void {
//SAMPLE
}
