//! bytecode instructions

// NOTE : a global zero register might be a good idea, since instructions
// like MOV will assemble to things like ORR x1 xzr x2 (load)

// TODO : look into if its worth making this a u7 to be closer to riscv, this does also free a bit we can use for instruction formats.
// notw on above TODO, it is worth it and this will be done later
pub const Op = enum(u8) {
    /// halt, this instruction immediately terminates the vm. 
    /// raw format.
    hlt = 0,

    // INTEGER ARITHMETIC -----------------------
    /// add two integers, R format
    add,
    /// subtract two integers, R format
    sub,
    /// multiply two integers, R format
    mul,
    /// divide two integers, R format
    div,
    // TODO : immediate ops  
    //-------------------------------------------

    // FLOATING POINT ARITHMETIC ----------------
    /// 32 bit floating point add, R format
    @"fadd.s",
    /// 64 bit floating point add, R format
    @"fadd.d",
    /// 32 bit floating point subtract, R format
    @"fsub.s",
    /// 64 bit floating point subtract, R format
    @"fsub.d",
    /// 32 bit floating point multiply, R format
    @"fmul.s",
    /// 64 bit floating point multiply, R format
    @"fmul.d",
    /// 32 bit floating point divide, R format
    @"fdiv.s",
    /// 64 bit floating point divide, R format
    @"fdiv.d",
    //-------------------------------------------

    // BITWISE OPS ------------------------------
    /// bitwise and, R format
    @"and",
    /// bitwise or, R format
    @"or",
    /// bitwise xor, R format
    xor,
    /// logical shift left, filling with 0, R format
    sll,
    /// logical shift right, filling with 0, R format
    srl,
    /// arithmetic shift right, filling with sign bit, R format
    sra,
    //-------------------------------------------

    // BRANCH OPS -------------------------------
    /// branch if equal, B format.
    beq,
    /// branch if not equal, B format.
    bne,
    /// branch if less than, B format.
    blt,
    /// branch if greater than, B format.
    bgt,
    /// branch if less than unsigned, B format.
    bltu,
    /// branch if greater than unsigned, B format.
    bgtu,
    //-------------------------------------------

    // MEMORY OPS -------------------------------
    /// load byte from the satck, sign extends, I format 
    lb,
    /// load half from the stack, sign extends, I format
    lh,
    /// load unsigned byte from the satck, sign extends, I format 
    lbu,
    /// load unsigned half from the stack, sign extends, I format
    lhu,
    /// load word from the stack, sign extends, I format
    lw,
    /// load a small immediate value, I format.
    lsi,
    /// load upper immediate, U format.
    lui,
    /// store byte on the stack, S format,
    sb,
    /// store half on the stack, S format,
    sh,
    /// store word on the stack, S format
    sw,
    //-------------------------------------------
};

/// data processing instruction
pub const R = packed struct(u24) {
    /// 6 bit immediate value
    imm: u6,
    /// destination register
    rd: u5,
    /// source register b
    rb: u5,
    /// source register a
    ra: u5,
    /// register size, 0 = 32 bit, 1 = 64 bit
    size: u1,

    // unused bits idk what to do with 
    _rem: u2 = 0,
};

pub const I = packed struct(u24) {
    /// 14 bit immediate value 
    imm: i14,
    /// destination register
    rd: u5,
    /// source register
    ra: u5,
};

pub const S = packed struct(u24) {
    /// 14 bit immediate value 
    imm: i14,
    /// source register a 
    ra: u5,
    /// source register b
    rb: u5,
};

/// branch instruction
pub const B = packed struct(u24) {
    /// offset used for branching
    imm: i14,
    /// source register a
    ra: u5,
    /// source register b
    rb: u5,
};

pub const J = packed struct(u24) {
    /// immediate offset value,
    imm: i19,
    /// destination/link register
    rd: u5,
};

pub const U = packed struct(u24) {
    /// 18 bit immediate value
    imm: i18,
    /// destination register
    rd: u5,

    _rem: u1 = 0,
};

/// instruction payload, differs based on opcode
pub const Payload = packed union(u24) {
    raw:       u24,
    register:  R,
    immediate: I,
    store:     S,
    branch:    B,
    jump:      J,
    upper:     U,
};

pub const Instruction = packed struct(u32) {
    /// instruction opcode
    op: Op,
    /// instruction payload data, format is determined by opcode
    pl: Payload,
}; 
