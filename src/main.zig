const std = @import("std");
const Io = std.Io;

const charmVM = @import("charmVM");
const VM = charmVM.VM;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var vm = try VM.init(gpa);
    defer vm.deinit(gpa);

    vm.run();
}
