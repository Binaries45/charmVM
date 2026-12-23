
const std = @import("std");
const Allocator = std.mem.Allocator;

const instruction = @import("instruction.zig");
const Instruction = instruction.Instruction;

pub const Logger = @import("VM/Logger.zig");

const VM = @This();

/// stack size in bytes
pub const STACK_SIZE: usize = 8 * 1024 * 1024;
/// the numer of registers allocated that fit in the stack
pub const N_REGS: usize = STACK_SIZE / @sizeOf(u64);

/// program counter, index of the current instruction
pc: usize = 0,
/// registers, register 0 is intended to be the zero register
regs: [32]u64 = @splat(0),
/// stack base, points to the bottom of the stack
sb: [*]u64,
/// stack pointer, points to the bottom of the current stack frame
sp: [*]u64,

// TODO : maybe make things like logging toggleable via a comptime config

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
    runWithLogger(vm, instructions, Logger.None{});
}

/// run the vm with the given logger
pub fn runWithLogger(
    vm: *VM, 
    instructions: []const Instruction, 
    logger: anytype,
) void {
    while (true) : (vm.pc += 1) {
        const inst = instructions[vm.pc];
        switch (inst.op) {
            .hlt => break,
            // TODO : sizing. all ops are treated as full width right now.
            .add => {
                const pl = inst.pl.register;
                const a = vm.regs[pl.ra];
                const b = vm.regs[pl.rb];
                vm.regs[pl.rd] = a +% b;
            },
            .sub => {
                const pl = inst.pl.register;
                const a = vm.regs[pl.ra];
                const b = vm.regs[pl.rb];
                vm.regs[pl.rd] = a -% b;
            },
            .mul => {
                const pl = inst.pl.register;
                const a = vm.regs[pl.ra];
                const b = vm.regs[pl.rb];
                vm.regs[pl.rd] = a *% b;
            },
            .div => {
                const pl = inst.pl.register;
                const a = vm.regs[pl.ra];
                const b = vm.regs[pl.rb];
                const res = if (b == 0) 
                    std.math.maxInt(u64) 
                else if (
                    a == std.math.minInt(i64) 
                    and @as(i64, @bitCast(b)) == -1
                ) a else 
                    a / b;

                // TODO : div by zero should work and result in
                // either max int or -1, or just do nothing idk,
                vm.regs[pl.rd] = res;
            },
            .beq => {
                const pl = inst.pl.branch;
                if (vm.regs[pl.ra] == vm.regs[pl.rb]) vm.pc = @as(usize, 
                    @intCast(@as(isize, @intCast(vm.pc)) + pl.imm)
                );
            },
            .bne => {
                const pl = inst.pl.branch;
                if (vm.regs[pl.ra] != vm.regs[pl.rb]) vm.pc = @as(usize, 
                    @intCast(@as(isize, @intCast(vm.pc)) + pl.imm)
                );
            },
            .blt => {
                const pl = inst.pl.branch;
                const ra: i64 = @intCast(vm.regs[pl.ra]);
                const rb: i64 = @intCast(vm.regs[pl.rb]);
                if (ra < rb) vm.pc = @as(usize, 
                    @intCast(@as(isize, @intCast(vm.pc)) + pl.imm)
                );
            },
            .bgt => {
                const pl = inst.pl.branch;
                const ra: i64 = @intCast(vm.regs[pl.ra]);
                const rb: i64 = @intCast(vm.regs[pl.rb]);
                if (ra > rb) vm.pc = @as(usize, 
                    @intCast(@as(isize, @intCast(vm.pc)) + pl.imm)
                );
            },
            .bgtu => {
                const pl = inst.pl.branch;
                if (vm.regs[pl.ra] > vm.regs[pl.rb]) vm.pc = @as(usize, 
                    @intCast(@as(isize, @intCast(vm.pc)) + pl.imm)
                );
            },
            .bltu => {
                const pl = inst.pl.branch;
                if (vm.regs[pl.ra] < vm.regs[pl.rb]) vm.pc = @as(usize, 
                    @intCast(@as(isize, @intCast(vm.pc)) + pl.imm)
                );
            },
            .lb => {
                const pl = inst.pl.immediate;
                const loc = vm.regs[pl.ra] + pl.imm;
                vm.regs[pl.rd] = (vm.regs[pl.rd] & ~@as(u64, 0xFF))
                                 | (vm.sp[loc] & 0xFF);
            },
            .lh => {
                const pl = inst.pl.immediate;
                const loc = vm.regs[pl.ra] + pl.imm;
                vm.regs[pl.rd] = (vm.regs[pl.rd] & ~@as(u64, 0xFFFF)) 
                                 | (vm.sp[loc] & 0xFFFF);
            },
            .lw => {
                const pl = inst.pl.immediate;
                const loc = vm.regs[pl.ra] + pl.imm;
                vm.regs[pl.rd] = vm.sp[loc];
            },
            .lsi => {
                const pl = inst.pl.immediate;
                vm.regs[pl.rd] = pl.imm;
            },
            .lui => {
                const pl = inst.pl.upper;
                vm.regs[pl.rd] = @as(u64, pl.imm) << 14;
            },
            .sb => {
                const pl = inst.pl.store;
                const loc = vm.regs[pl.ra] + pl.imm;
                vm.sp[loc] = (vm.sp[loc] & ~@as(u64, 0xFF))
                             | (vm.regs[pl.rb] & 0xFF);
            },
            .sh => {
                const pl = inst.pl.store;
                const loc = vm.regs[pl.ra] + pl.imm;
                vm.sp[loc] = (vm.sp[loc] & ~@as(u64, 0xFFFF))
                             | (vm.regs[pl.rb] & 0xFFFF);
            },
            .sw => {
                const pl = inst.pl.store;
                const loc = vm.regs[pl.ra] + pl.imm;
                vm.sp[loc] = vm.regs[pl.rb];
            },
        }
        vm.regs[0] = 0; // maintain zero register
        Logger.log(logger, vm, inst);
    }
}

