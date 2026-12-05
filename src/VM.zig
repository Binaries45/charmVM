
const std = @import("std");
const Allocator = std.mem.Allocator;

const instruction = @import("instruction.zig");
const Instruction = instruction.Instruction;

const VM = @This();

/// stack size in bytes
pub const STACK_SIZE: usize = 8 * 1024 * 1024;
/// the numer of registers allocated that fit in the stack
pub const N_REGS: usize = STACK_SIZE / @sizeOf(u64);

/// program counter, index of the current instruction
pc: usize = 0,
/// stack base, points to the bottom of the stack
sb: [*]u64,
/// stack pointer, points to the bottom of the current stack frame
sp: [*]u64,

/// initialize a new VM
pub fn init(gpa: Allocator) !VM {
    const slice: []u64 = try gpa.alloc(u64, N_REGS);
    const sb = slice.ptr;

    return .{
        .sb = sb,
        .sp = sb,
    };
}

pub fn deinit(vm: VM, gpa: Allocator) void {
    gpa.free(vm.sb[0..N_REGS]);
}

/// run the vm
pub fn run(vm: *VM, instructions: []const Instruction) void {
    while (true) : (vm.pc += 1) {
        const inst = instructions[vm.pc];
        switch (inst.op) {
            .hlt => break,
            .add => {
                const pl = inst.pl.data_reg;
                // TODO : sizing & shit. rn this is treated as 64 bit always
                
                const a = vm.sp[pl.ra];
                const b = vm.sp[pl.rb];
                vm.sp[pl.rd] = a +% b;
                std.debug.print(
                    "r{d}({d}) + r{d}({d}) = r{d}({d})\n", 
                    .{  pl.ra, vm.sp[pl.ra],
                        pl.rb, vm.sp[pl.rb], 
                        pl.rd, vm.sp[pl.rd]
                    });
            },
            .movz => {
                const pl = inst.pl.move;
                vm.sp[pl.rd] = pl.imm;
                std.debug.print("loaded {d} into r{d}\n", .{
                    pl.imm, pl.rd
                });
            },
        }
    } 
}
