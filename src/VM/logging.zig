
const std = @import("std");
const Instruction = @import("../instruction.zig").Instruction;
const VM = @import("../VM.zig");

fn line(n: usize) void {
    for (0..n) |_| std.debug.print("\u{2500}", .{});
}

fn formatInst(inst: Instruction) void {
    std.debug.print("{s: <3} ", .{@tagName(inst.op)});
    switch (inst.op) {
        .hlt => unreachable,
        .add, .sub, .mul, .div => {
            const pl = inst.pl.register;
            const size: u8 = if (pl.size == 1) 'x' else 'w';
            std.debug.print("{c}{d} ", .{size, pl.ra});
            std.debug.print("{c}{d} ", .{size, pl.rb});
            std.debug.print("{c}{d} ", .{size, pl.rd});
        },
        .beq, .bne, .bgt, .blt, .bgtu, .bltu => {
            const pl = inst.pl.branch;
            std.debug.print("x{d} ", .{pl.ra});
            std.debug.print("x{d} ", .{pl.rb});
            std.debug.print("{d} ", .{pl.imm});
        },
        .lb, .lh, .lw => {
            const pl = inst.pl.immediate;
            std.debug.print("x{d} ", .{pl.ra});
            std.debug.print("x{d} ", .{pl.rd});
            std.debug.print("{d} ", .{pl.imm});
        },
        .lsi => {
            const pl = inst.pl.immediate;
            std.debug.print("x{d} ", .{pl.rd});
            std.debug.print("{d} ", .{pl.imm});
        },
        .lui => {
            const pl = inst.pl.upper;
            std.debug.print("x{d} ", .{pl.rd});
            std.debug.print("{d} ", .{pl.imm});
        },
        .sb, .sh, .sw => {
            const pl = inst.pl.store;
            std.debug.print("x{d} ", .{pl.ra});
            std.debug.print("x{d} ", .{pl.rb});
            std.debug.print("{d} ", .{pl.imm});
        },
    }
}

// TODO : make this take in a writer eventually
/// log the current state of the vm.
pub fn logState(vm: *VM, inst: Instruction) void {
    std.debug.print("\u{250C}\u{2500} STATE ", .{});
    line(50 - 9);
    std.debug.print("\n", .{});

    std.debug.print("\u{2502} pc: {d} | sp: {x} (+{d}) | sb: {x}\n", .{
        vm.pc, @intFromPtr(vm.sp), vm.sp-vm.sb, @intFromPtr(vm.sb),
    });
    std.debug.print("\u{251C}", .{});
    line(50 - 1);
    std.debug.print("\n", .{});

    std.debug.print("\u{2502} ", .{});
    formatInst(inst);
    // NOTE : there is room for some more info after the instruction 
    std.debug.print("\n", .{});

    std.debug.print("\u{251C}", .{});
    line(50 - 1);
    std.debug.print("\n", .{});
  
    for (vm.regs, 0..) |r, i| {
        std.debug.print("\u{2502} x{d:0>2} : 0x{x:0>16} {d} {d:.8}\n", .{
            i, r, r, @as(f64, @bitCast(r))
        });
    }

    std.debug.print("\u{2514}", .{});
    line(50 - 1);
    std.debug.print("\n\n", .{});
}
