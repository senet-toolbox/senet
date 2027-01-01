// What vapor's own builder files have around their functions.
const Vapor = @import("vapor");
const UINode = @typeInfo(@typeInfo(@typeInfo(@TypeOf(Vapor.LifeCycle.open)).@"fn".return_type.?).optional.child).pointer.child;
const Self = Vapor.Builder(.pure);
const Components = struct {
    fn createNode(elem_decl: Vapor.ElementDecl) *UINode {
        return Vapor.LifeCycle.open(elem_decl).?;
    }
};

//SAMPLE
