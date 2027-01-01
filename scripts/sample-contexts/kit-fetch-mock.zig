const Fetch = @import("vapor").Fetch;
var current_fetch: ?*Fetch.Request = null;
fn handleResponse(result: Fetch.Result) void {
    _ = result;
}
//SAMPLE
