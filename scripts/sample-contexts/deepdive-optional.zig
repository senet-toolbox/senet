const std = @import("std");
const House = struct {
    color: []const u8,
    number: i32,

    pub fn forSale(self: *const House) bool {
        return std.mem.eql(u8, self.color, "red");
    }
};
const default_house: House = .{ .color = "blue", .number = 1 };

fn body() void {
//SAMPLE
}
