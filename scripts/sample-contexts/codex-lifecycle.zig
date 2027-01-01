// What vapor's own file has around its LifeCycle.
const Vapor = @import("vapor");
const ElementDecl = Vapor.ElementDecl;
const UINode = @typeInfo(@typeInfo(@typeInfo(@TypeOf(Vapor.LifeCycle.open)).@"fn".return_type.?).optional.child).pointer.child;
const report = @import("std").log;
const current_ctx = &Vapor.lib.current_ctx;

//SAMPLE
