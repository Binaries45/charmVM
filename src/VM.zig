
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
/// vm flags
flags: Flags = .{},

pub const Flags = packed struct(u64) {
    carry: u1 = 0,
    zero:  u1 = 0,

    // remaming space for future flags
    _rem:  u62 = 0,
};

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
            // TODO : sizing. all ops are treated as full width right now.
            .add => {
                const pl = inst.pl.data_reg;
                const a = vm.sp[pl.ra];
                const b = vm.sp[pl.rb];
                vm.sp[pl.rd] = a +% b;
            },
            .sub => {
                const pl = inst.pl.data_reg;
                const a = vm.sp[pl.ra];
                const b = vm.sp[pl.rb];
                vm.sp[pl.rd] = a -% b;
            },
            .mul => {
                const pl = inst.pl.data_reg;
                const a = vm.sp[pl.ra];
                const b = vm.sp[pl.rb];
                vm.sp[pl.rd] = a *% b;
            },
            .div => {
                const pl = inst.pl.data_reg;
                const a = vm.sp[pl.ra];
                const b = vm.sp[pl.rb];
                vm.sp[pl.rd] = a / b;
            },
            .movz => {
                const pl = inst.pl.move;
                vm.sp[pl.rd] = pl.imm;
            },
        }
    }
    // TODO : log final vm state
}

