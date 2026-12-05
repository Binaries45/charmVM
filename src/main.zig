const std = @import("std");
const Io = std.Io;

const charmVM = @import("charmVM");
const VM = charmVM.VM;
const Assembler = charmVM.Assembler;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;

    var vm: VM = try .init(gpa);
    defer vm.deinit(gpa);

    // TODO : read and assemble bytecode

    const src = try std.Io.Dir.cwd().readFileAllocOptions(
        io, "test.cvm", gpa, 
        .unlimited, .@"1", 0
    );
    defer gpa.free(src);

    var assembler: Assembler = try .init(gpa, src);
    defer assembler.deinit();
    const instructions = try assembler.assemble();
    defer gpa.free(instructions); 

    vm.run(instructions);
}
