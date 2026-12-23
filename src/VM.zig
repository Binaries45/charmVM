
const std = @import("std");
const Allocator = std.mem.Allocator;

const instruction = @import("instruction.zig");
const Instruction = instruction.Instruction;

pub const Logger = @import("VM/Logger.zig");

const VM = @This();

/// stack size in bytes
pub const STACK_SIZE: usize = 8 * 1024 * 1024;

/// program counter, index of the current instruction
pc: usize = 0,
/// registers, register 0 is intended to be the zero register
regs: [32]u64 = @splat(0),
/// stack base, points to the bottom of the stack
sb: [*]u8,
/// stack pointer, points to the bottom of the current stack frame
sp: [*]u8,

// TODO : maybe make things like logging toggleable via a comptime config

/// initialize a new VM
pub fn init(gpa: Allocator) !VM {
    // TODO : maybe we make the stack grow down instead 
    // (sb will just add length to the pointer to get the end)
    const slice: []u8 = try gpa.alloc(u8, STACK_SIZE);
    const sb = slice.ptr;

    return .{
        .sb = sb,
        .sp = sb,
    };
}

pub fn deinit(vm: VM, gpa: Allocator) void {
    gpa.free(vm.sb[0..STACK_SIZE]);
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
    vm.pc = 0;
    // TODO : maybe bounds check instead of true, 
    //        in case we jump out of range
    while (true) : (vm.pc += 1) {
        const inst = instructions[vm.pc];
        switch (inst.op) {
            .hlt => break,
            // TODO : sizing. all ops are treated as 
            //        full width right now.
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

                vm.regs[pl.rd] = res;
            },
            .@"fadd.s" => {
                const pl = inst.pl.register;
                const a: f32 = @bitCast(@as(u32, 
                    @truncate(vm.regs[pl.ra])
                ));
                const b: f32 = @bitCast(@as(u32, 
                    @truncate(vm.regs[pl.rb])
                ));

                vm.regs[pl.rd] = @as(u64, @as(u32, @bitCast(a + b)));
            },
            .@"fadd.d" => {
                const pl = inst.pl.register;
                const a: f64 = @bitCast(vm.regs[pl.ra]);
                const b: f64 = @bitCast(vm.regs[pl.rb]);
                vm.regs[pl.rd] = @as(u32, @bitCast(a + b));
            },
            .@"fsub.s" => {
                const pl = inst.pl.register;
                const a: f32 = @bitCast(@as(u32, 
                    @truncate(vm.regs[pl.ra])
                ));
                const b: f32 = @bitCast(@as(u32, 
                    @truncate(vm.regs[pl.rb])
                ));

                vm.regs[pl.rd] = @as(u64, @as(u32, @bitCast(a - b)));
            },
            .@"fsub.d" => {
                const pl = inst.pl.register;
                const a: f64 = @bitCast(vm.regs[pl.ra]);
                const b: f64 = @bitCast(vm.regs[pl.rb]);
                vm.regs[pl.rd] = @as(u32, @bitCast(a - b));
            },
            .@"fmul.s" => {
                const pl = inst.pl.register;
                const a: f32 = @bitCast(@as(u32, 
                    @truncate(vm.regs[pl.ra])
                ));
                const b: f32 = @bitCast(@as(u32, 
                    @truncate(vm.regs[pl.rb])
                ));

                vm.regs[pl.rd] = @as(u64, @as(u32, @bitCast(a * b)));
            },
            .@"fmul.d" => {
                const pl = inst.pl.register;
                const a: f64 = @bitCast(vm.regs[pl.ra]);
                const b: f64 = @bitCast(vm.regs[pl.rb]);
                vm.regs[pl.rd] = @as(u32, @bitCast(a * b));
            },
            .@"fdiv.s" => {
                const pl = inst.pl.register;
                const a: f32 = @bitCast(@as(u32, 
                    @truncate(vm.regs[pl.ra])
                ));
                const b: f32 = @bitCast(@as(u32, 
                    @truncate(vm.regs[pl.rb])
                ));

                vm.regs[pl.rd] = @as(u64, @as(u32, @bitCast(a / b)));
            },
            .@"fdiv.d" => {
                const pl = inst.pl.register;
                const a: f64 = @bitCast(vm.regs[pl.ra]);
                const b: f64 = @bitCast(vm.regs[pl.rb]);
                vm.regs[pl.rd] = @as(u32, @bitCast(a / b));
            },
            .@"and" => {
                const pl = inst.pl.register;
                const a = vm.regs[pl.ra];
                const b = vm.regs[pl.rb];
                vm.regs[pl.rd] = a & b;
            },
            .@"or" => {
                const pl = inst.pl.register;
                const a = vm.regs[pl.ra];
                const b = vm.regs[pl.rb];
                vm.regs[pl.rd] = a | b;
            },
            .xor => {
                const pl = inst.pl.register;
                const a = vm.regs[pl.ra];
                const b = vm.regs[pl.rb];
                vm.regs[pl.rd] = a ^ b;
            },
            .sll => {
                const pl = inst.pl.register;
                const a = vm.regs[pl.ra];
                const b = vm.regs[pl.rb];
                vm.regs[pl.rd] = a << b;
            },
            .srl => {
                const pl = inst.pl.register;
                const a = vm.regs[pl.ra];
                const b = vm.regs[pl.rb];
                vm.regs[pl.rd] = a >> b;
            },
            .sra => {
                const pl = inst.pl.register;
                const a: i64 = @bitCast(vm.regs[pl.ra]);
                const b: i64 = @bitCast(vm.regs[pl.rb]);
                vm.regs[pl.rd] = a >> b;
            },
            .beq => {
                const pl = inst.pl.branch;
                if (vm.regs[pl.ra] == vm.regs[pl.rb]) vm.pc = @as(usize, 
                    @intCast(@as(isize, @intCast(vm.pc)) + pl.imm)
                );
            },
            .bne => {
                const pl = inst.pl.branch;
                if (vm.regs[pl.ra] != vm.regs[pl.rb]) 
                    vm.pc = @bitCast(
                        @as(isize, @bitCast(vm.pc)) + pl.imm
                    );
            },
            .blt => {
                const pl = inst.pl.branch;
                const ra: i64 = @bitCast(vm.regs[pl.ra]);
                const rb: i64 = @bitCast(vm.regs[pl.rb]);
                if (ra < rb) vm.pc = @bitCast(
                    @as(isize, @bitCast(vm.pc)) + pl.imm
                );
            },
            .bgt => {
                const pl = inst.pl.branch;
                const ra: i64 = @bitCast(vm.regs[pl.ra]);
                const rb: i64 = @bitCast(vm.regs[pl.rb]);
                if (ra > rb) vm.pc = @bitCast(
                    @as(isize, @bitCast(vm.pc)) + pl.imm
                );
            },
            .bltu => {
                const pl = inst.pl.branch;
                if (vm.regs[pl.ra] < vm.regs[pl.rb]) vm.pc = @bitCast(
                    @as(isize, @bitCast(vm.pc)) + pl.imm
                );
            },
            .bgtu => {
                const pl = inst.pl.branch;
                if (vm.regs[pl.ra] > vm.regs[pl.rb]) vm.pc = @bitCast(
                    @as(isize, @bitCast(vm.pc)) + pl.imm
                );
            },
            .lb => {
                const pl = inst.pl.immediate;
                const offset: u64 = @bitCast(@as(i64, pl.imm));
                const loc = vm.regs[pl.ra] +% offset;
                const load_res: i8 = @bitCast(vm.load(u8, loc));
                vm.regs[pl.rd] = @bitCast(@as(i64, load_res));
            },
            .lbu => {
                const pl = inst.pl.immediate;
                const offset: u64 = @bitCast(@as(i64, pl.imm));
                const loc = vm.regs[pl.ra] +% offset;
                vm.regs[pl.rd] = vm.load(u8, loc);
            },
            .lh => {
                const pl = inst.pl.immediate;
                const offset: u64 = @bitCast(@as(i64, pl.imm));
                const loc = vm.regs[pl.ra] +% offset;
                const load_res: i16 = @bitCast(vm.load(u16, loc));
                vm.regs[pl.rd] = @bitCast(@as(i64, load_res));
            },
            .lhu => {
                const pl = inst.pl.immediate;
                const offset: u64 = @bitCast(@as(i64, pl.imm));
                const loc = vm.regs[pl.ra] +% offset;
                vm.regs[pl.rd] = vm.load(u16, loc);
            },
            .lw => {
                const pl = inst.pl.immediate;
                const offset: u64 = @bitCast(@as(i64, pl.imm));
                const loc = vm.regs[pl.ra] +% offset;
                vm.regs[pl.rd] = vm.load(u64, loc);
            },
            .lsi => {
                const pl = inst.pl.immediate;
                vm.regs[pl.rd] = @bitCast(@as(i64, pl.imm));
            },
            .lui => {
                const pl = inst.pl.upper;
                vm.regs[pl.rd] = @as(u64, 
                    @bitCast(@as(i64, pl.imm))
                ) << 14;
            },
            .sb => {
                const pl = inst.pl.store;
                const offset: u64 = @bitCast(@as(i64, pl.imm));
                const loc = vm.regs[pl.ra] +% offset;
                vm.store(u8, loc, @truncate(vm.regs[pl.rb]));
            },
            .sh => {
                const pl = inst.pl.store;
                const offset: u64 = @bitCast(@as(i64, pl.imm));
                const loc = vm.regs[pl.ra] +% offset;
                vm.store(u16, loc, @truncate(vm.regs[pl.rb]));
            },
            .sw => {
                const pl = inst.pl.store;
                const offset: u64 = @bitCast(@as(i64, pl.imm));
                const loc = vm.regs[pl.ra] +% offset;
                vm.store(u64, loc, vm.regs[pl.rb]);
            },
        }
        vm.regs[0] = 0; // maintain zero register
        Logger.log(logger, vm, inst);
    }
}

// instruction helpers --------------------------
fn load(vm: *VM, T: type, addr: u64) T {
    const N = @sizeOf(T);
    return std.mem.readInt(T, vm.sp[addr..][0..N], .little);
}

fn store(vm: *VM, T: type, addr: u64, v: T) void {
    const N = @sizeOf(T);
    std.mem.writeInt(T, vm.sp[addr..][0..N], v, .little);
}
//-----------------------------------------------
