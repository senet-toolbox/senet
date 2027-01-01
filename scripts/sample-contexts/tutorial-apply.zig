const Vapor = @import("vapor");
const Button = Vapor.Button;
const Text = Vapor.Text;

fn press() void {}

fn body(is_winning: bool, is_x: bool) void {
    var cell = Button(press, .{});
//SAMPLE
    cell.children({});
}
