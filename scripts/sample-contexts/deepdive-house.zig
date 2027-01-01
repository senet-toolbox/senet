const std = @import("std");
const House = struct {
    color: []const u8,
    number: i32,

    pub fn forSale(self: *const House) bool {
        return std.mem.eql(u8, self.color, "red");
    }
};
const house: House = .{ .color = "red", .number = 1234 };

fn body() void {
//SAMPLE
}
