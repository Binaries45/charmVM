//! the charm bytecode assembler, reads in the human readable form
//! of bytecode and encodes each instruction into the raw 32-bit
//! instructions.

const std = @import("std");
const Allocator = std.mem.Allocator;
const ArrayList = std.ArrayList;

const instruction = @import("instruction.zig");
const Op = instruction.Op;
const R = instruction.R;
const I = instruction.I;
const Move = instruction.Move;
const B = instruction.B;
const Payload = instruction.Payload;
const Instruction = instruction.Instruction;

gpa: Allocator,
/// raw source code
src: [:0]const u8,
/// current position in the source
pos: usize = 0,

pub const Register = struct {
    width: Width,
    n: u5,

    pub const Width = enum(u8) {
        /// 64 bits 
        x = 'x',
        /// 32 bits
        w = 'w',
    };
};

pub const AssembleError = error {
    OutOfMemory,
    InvalidInstruction,

    IntParseInvalidChar,
    ImmediateTooLarge,
    ImmediateOutOfRange,
    FloatParseInvalidChar,

    ExpectedRegister,
    ExpectedImmediate,

    InvalidRegisterWidth,
    InvalidRegisterNumber,
    IncompatibleRegisterWidths,
    RegisterNameTooShort,
    RegisterNameTooLong,

    InvalidImmediateType,
};

pub fn init(gpa: Allocator, src: [:0]const u8) !@This() {
    return .{
        .gpa = gpa,
        .src = src,
    };
}

pub fn deinit(assembler: *@This()) void {
    _ = assembler;
}

/// parse a single register from a string
fn register(raw: []const u8) AssembleError!Register {
    if (raw.len < 2) return AssembleError.RegisterNameTooShort;
    if (raw.len > 4) return AssembleError.RegisterNameTooLong;

    if (raw[0] != @backingInt(Register.Width.x) 
        and raw[0] != @backingInt(Register.Width.w)) {
        return AssembleError.InvalidRegisterWidth;
    }

    const width: Register.Width = @fromBackingInt(raw[0]);

    const n = std.fmt.parseInt(u5, raw[1..], 10) catch |e| {
        return switch (e) {
            error.Overflow => AssembleError.InvalidRegisterNumber,
            error.InvalidCharacter => AssembleError.IntParseInvalidChar,
        };
    };
   
    return .{
        .width = width,
        .n = n,
    };
}

/// parse an immediate value from a string
pub fn immediate(T: type, raw: []const u8) AssembleError!T {
    if (@typeInfo(T) != .int) return AssembleError.InvalidImmediateType;

    const wide = std.fmt.parseInt(i64, raw, 0) catch |e| {
        return switch (e) {
            error.Overflow => AssembleError.ImmediateTooLarge,
            error.InvalidCharacter => AssembleError.IntParseInvalidChar
        };
    };

    if (std.math.cast(T, wide)) |v| return v;

    const Bits = @Int(.unsigned, @bitSizeOf(T));

    return @bitCast(std.math.cast(Bits, wide) orelse 
        return AssembleError.ImmediateOutOfRange
    );
}

pub fn assemble(assembler: *@This()) AssembleError![]const Instruction {
    var token_iter = std.mem.tokenizeAny(u8, assembler.src, " \t\r\n");
    var instructions: ArrayList(Instruction) = .empty;

    while (token_iter.next()) |t| {
        const maybe_op = std.meta.stringToEnum(Op, t);

        const op = if (maybe_op) |op| 
            op else return AssembleError.InvalidInstruction;

        const payload = sw: switch (op) {
            .hlt => {
                // read optional immediate value
                const raw_imm = token_iter.next() orelse 
                    break :sw Payload{ .raw = 0 };
                
                const imm = try immediate(u24, raw_imm);

                break :sw Payload{ .raw = imm };
            },
            .add, 
            .sub, 
            .mul, 
            .div, 
            .@"fadd.s",
            .@"fadd.d",
            .@"fsub.s",
            .@"fsub.d",
            .@"fmul.s",
            .@"fmul.d",
            .@"fdiv.s",
            .@"fdiv.d" => {
                const raw_ra = token_iter.next() orelse 
                    return AssembleError.ExpectedRegister;

                const raw_rb = token_iter.next() orelse 
                    return AssembleError.ExpectedRegister;
                
                const raw_rd = token_iter.next() orelse 
                    return AssembleError.ExpectedRegister;

                const ra = try register(raw_ra);
                const rb = try register(raw_rb);
                const rd = try register(raw_rd);

                if (
                    ra.width != rb.width 
                    or ra.width != rd.width 
                    or rb.width != rd.width
                ) return AssembleError.IncompatibleRegisterWidths;

                break :sw Payload{ .register = .{
                    .size = @intFromBool(ra.width == .x),
                    .imm = 0,
                    .ra = ra.n,
                    .rb = rb.n,
                    .rd = rd.n,
                }};
            },
            .beq, .bne, .bgt, .blt, .bgtu, .bltu => {
                const raw_ra = token_iter.next() orelse
                    return AssembleError.ExpectedRegister;
                
                const raw_rb = token_iter.next() orelse
                    return AssembleError.ExpectedRegister;

                const raw_imm = token_iter.next() orelse
                    return AssembleError.ExpectedImmediate;
        
                const ra = try register(raw_ra);
                const rb = try register(raw_rb);
                const imm = try immediate(i14, raw_imm);

                break :sw Payload{ .branch = .{
                    .ra = ra.n,
                    .rb = rb.n,
                    .imm = imm,
                }};
            },
            .lb, .lh, .lw, .lbu, .lhu => {
                const raw_ra = token_iter.next() orelse 
                    return AssembleError.ExpectedRegister;
                
                const raw_rd = token_iter.next() orelse 
                    return AssembleError.ExpectedRegister;
            
                const raw_imm = token_iter.next() orelse
                    return AssembleError.ExpectedImmediate;

                const ra = try register(raw_ra);
                const rd = try register(raw_rd);
                const imm = try immediate(i14, raw_imm);
            
                break :sw Payload{ .immediate = .{
                    .ra = ra.n,
                    .rd = rd.n,
                    .imm = imm,
                }};
            },
            .lsi => {
                const raw_rd = token_iter.next() orelse 
                    return AssembleError.ExpectedRegister;
                
                const raw_imm = token_iter.next() orelse 
                    return AssembleError.ExpectedImmediate;

                const rd = try register(raw_rd);
                const imm = try immediate(i14, raw_imm);

                break :sw Payload{ .immediate = .{ 
                    .imm = imm, 
                    .rd = rd.n, 
                    .ra = 0,
                }};
            },
            .lui => {
                const raw_rd = token_iter.next() orelse 
                    return AssembleError.ExpectedRegister;
                
                const raw_imm = token_iter.next() orelse 
                    return AssembleError.ExpectedImmediate;

                const rd = try register(raw_rd);
                const imm = try immediate(i18, raw_imm);

                break :sw Payload{ .upper = .{
                    .imm = imm,
                    .rd = rd.n,
                }};
            },
            .sb, .sh, .sw => {
                const raw_ra = token_iter.next() orelse
                    return AssembleError.ExpectedRegister;
                
                const raw_rb = token_iter.next() orelse
                    return AssembleError.ExpectedRegister;

                const raw_imm = token_iter.next() orelse
                    return AssembleError.ExpectedImmediate;
        
                const ra = try register(raw_ra);
                const rb = try register(raw_rb);
                const imm = try immediate(i14, raw_imm);

                break :sw Payload{ .store = .{
                    .ra = ra.n,
                    .rb = rb.n,
                    .imm = imm,
                }};
            },
        };

        try instructions.append(assembler.gpa, .{ 
            .op = op, 
            .pl = payload,
        });
    }

    return instructions.toOwnedSlice(assembler.gpa);
}
