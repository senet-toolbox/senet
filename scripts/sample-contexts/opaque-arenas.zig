const Vapor = @import("vapor");

const Item = struct { id: u32 };
const PageData = struct { id: u32 };
var items: []Item = &.{};
var page_data: *PageData = undefined;
var count: usize = 3;

fn body() void {
//SAMPLE
}
