
const std = @import("std");
const Allocator = std.mem.Allocator;

const Instruction = @import("Instruction.zig");

const VM = @This();

/// stack size in bytes
pub const STACK_SIZE: usize = 8 * 1024 * 1024;
/// the numer of registers allocated that fit in the stack
pub const N_REGS: usize = STACK_SIZE / @sizeOf(u64);

/// program counter, index of the current instruction
pc: usize = 0,
/// stack base, points to the bottom of the stack
sb: [*]u64,

/// initialize a new VM
pub fn init(gpa: Allocator) !VM {
    const slice: []u64 = try gpa.alloc(u64, N_REGS);
    const sb = slice.ptr;

    return .{
        .sb = sb,
    };
}

pub fn deinit(vm: VM, gpa: Allocator) void {
    gpa.free(vm.sb[0..N_REGS]);
}

/// run the vm
// TODO : take in pointer to instructions, expects the instructions to
// end with a 'hlt' instruction.
pub fn run(vm: *VM, instructions: [*]Instruction) void {
    _ = vm;
    _ = instructions;
}
