const std = @import("std");
const Io = std.Io;

const charmVM = @import("charmVM");
const VM = charmVM.VM;

pub fn main(init: std.process.Init) !void {
    _ = init;
    std.debug.print("Hello, World!", .{});
}
