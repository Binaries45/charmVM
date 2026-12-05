//! bytecode instructions

// NOTE : a global zero register might be a good idea, since instructions
// like MOV will assemble to things like ORR x1 xzr x2 (load)

// TODO : look into if its worth making this a u7 to be closer to riscv, this does also free a bit we can use for instruction formats.
// notw on above TODO, it is worth it and this will be done later
pub const Op = enum(u8) {
    /// halt, this instruction immediately terminates the vm. 
    /// B format.
    hlt = 0,

    // integer arithmetic
    /// add two integers, R format
    add,
    /// subtract two integers, R format
    sub,
    /// multiply two integers, R format
    mul,
    /// divide two integers, R format
    div,

    // floating point arithmetic

    // memory ops
    /// move with zero, uses the Move format
    movz,  // TODO : rename this for riscv
    // TODO : movzx for 16 and 8 bit sizes
};

/// data processing instruction
pub const DataRegister = packed struct(u24) {
    /// 6 bit immediate value
    imm: u6,
    /// destination register
    rd: u5,
    /// source register b
    rb: u5,
    /// source register a
    ra: u5,
    /// set vm flags, 0 = false, 1 = true. 
    /// note : this might not be needed becuase the opcode
    /// might tell us this already.
    set_flags: bool,
    /// register size, 0 = 32 bit, 1 = 64 bit
    size: u1,

    // unused bits idk what to do with 
    _rem: u1 = 0,
};

/// data processing instruction
pub const DataImm = packed struct(u24) {
    /// 13 bit immediate value 
    imm: u13,
    /// destination register
    rd: u5,
    /// source register
    ra: u5,
    /// register size, 0 = 32 bit, 1 = 64 bit
    size: u1,
};

/// move instruction
pub const Move = packed struct(u24) {
    /// 16 bit immediate value
    imm: u16,
    /// destination register
    rd: u5,
    /// half width selector, 
    /// 0 = bits 0-15,  1 = bits 16-31, 
    /// 2 = bits 32-48, 3 = bits 48-64.
    ///
    /// this is really just a quarter width selector relative to the full
    /// register but 
    half: u2,
    /// register size, 0 = 32 bit, 1 = 64 bit
    size: u1,
};

/// branch instruction
pub const Branch = packed struct(u24) {
    // TODO : this can get better if we look at riscv 
    /// 24 bit signed offset from the current instruction. 
    /// In the case of 'hlt' instructions this is used for exit codes
    imm: i24,
};

/// instruction payload, differs based on opcode
pub const Payload = packed union(u24) {
    data_reg: DataRegister,
    data_imm: DataImm,
    // TODO : remove the two below, replace with S, B, U, J 
    // type instructions
    move:     Move,
    branch:   Branch,
};

pub const Instruction = packed struct(u32) {
    /// instruction opcode
    op: Op,
    /// instruction payload data, format is determined by opcode
    pl: Payload,
}; 
