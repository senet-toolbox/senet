// All normal Zig code
const Vapor = @import("vapor");
const Button = Vapor.Button;
const Text = Vapor.Text;

// No useState gymnastics
var counter: i32 = 0;
fn increment() void {
    counter += 1;
}
fn decrement() void {
    counter -= 1;
}

// Render
pub fn ButtonComponent() void {
    Button(increment, .{}).children({
        Text("+").end();
    });

    Text(counter).font(24, 700, .blue).end();

    Button(decrement, .{}).hoverScale().border(.thin(.black)).children({
        Text("-").bold().end();
    });
}
