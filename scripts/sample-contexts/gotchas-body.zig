const Tab = enum { home, settings };
var active_tab: Tab = .home;
var expanded = false;
var show_details = false;
fn save() void {}
fn submit(_: *@import("vapor").Event) void {}
const MobileNav = struct {
    fn render() void {}
};
const DesktopNav = struct {
    fn render() void {}
};
fn sampleBody() void {
//SAMPLE
}
