const std = @import("std");
const Vapor = @import("vapor");

const animEnter = Vapor.Animation.init("a").prop(.opacity, 0, 1);
const animExit = Vapor.Animation.init("b").prop(.opacity, 1, 0);
var focus_states: std.StringHashMap(bool) = undefined;

//SAMPLE
