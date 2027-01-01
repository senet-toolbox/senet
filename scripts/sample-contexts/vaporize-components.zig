const Vapor = @import("vapor");
const Vaporize = @import("vaporize");

var vaporizer: Vaporize.Compiler = undefined;

fn counter() void {
    Vapor.Text("0").end();
}

fn interactiveDemo() void {
    Vapor.Text("Demo").end();
}

//SAMPLE
