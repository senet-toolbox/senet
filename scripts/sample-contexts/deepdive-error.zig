var broken = false;
fn someFunction() !u32 {
    if (broken) return error.Broken;
    return 1;
}

fn body() !void {
//SAMPLE
}
