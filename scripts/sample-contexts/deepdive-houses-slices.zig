const std = @import("std");
const House = struct {
    color: []const u8,
    number: i32,

    pub fn forSale(self: *const House) bool {
        return std.mem.eql(u8, self.color, "red");
    }
};
const houses: [100]House = @splat(.{ .color = "red", .number = 1 });
const blue_houses = houses[10..20];

fn body() void {
//SAMPLE
}
