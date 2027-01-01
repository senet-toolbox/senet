const Select = @import("opaque-ui").Select;

const Status = enum { pending, success, err };
var status_select: Select(Status) = undefined;
var options = [_]Select(Status).Item{
    .{ .value = Status.pending, .label = "Pending" },
};

//SAMPLE
