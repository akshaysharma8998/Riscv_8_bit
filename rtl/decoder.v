// Instruction Decoder — Extracts fields from 16-bit instruction
module decoder (
    input  wire [15:0] ir,
    output wire [3:0]  opcode,
    output wire [2:0]  rd,
    output wire [2:0]  rs1,
    output wire [2:0]  rs2,
    output wire [5:0]  imm6,
    output wire [7:0]  imm_sext,   // sign-extended immediate (for ADDI, LOAD, STORE)
    output wire [7:0]  imm_zext,   // zero-extended immediate (for MOVI)
    output wire [7:0]  target      // jump/branch target (lower 8 bits)
);

    assign opcode   = ir[15:12];
    assign rd       = ir[11:9];
    assign rs1      = ir[8:6];
    assign rs2      = ir[5:3];
    assign imm6     = ir[5:0];

    // Sign-extend imm6 to 8 bits (for ADDI, LOAD, STORE)
    assign imm_sext = {{2{imm6[5]}}, imm6};

    // Zero-extend imm6 to 8 bits (for MOVI)
    assign imm_zext = {2'b00, imm6};

    // Branch/jump target — lower 8 bits of instruction
    assign target   = ir[7:0];

endmodule
