const std = @import("std");
const Io = std.Io;

const charmVM = @import("charmVM");
const VM = charmVM.VM;
const Assembler = charmVM.Assembler;

// BIG TODO:
// - ensure valid memory access
// - traps for bad ops like dividing by zero
// - review parsing float immediates in the assembler, 
//   this might not be a good idea, maybe floats will have to 
//   loaded in a more convoluted way idk. since the smallest floats
//   we can do reasonably are 32 bit which is a full instruction wide.

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;

    var vm: VM = try .init(gpa);
    defer vm.deinit(gpa);

    const src = try std.Io.Dir.cwd().readFileAllocOptions(
        io, "test.cvm", gpa, 
        .unlimited, .@"1", 0
    );
    defer gpa.free(src);

    var assembler: Assembler = try .init(gpa, src);
    defer assembler.deinit();
    const instructions = try assembler.assemble();
    defer gpa.free(instructions); 

    vm.runWithLogger(instructions, VM.Logger.Default{});
}
