// Instruction Memory — 256 x 16-bit ROM
// Word-addressed: each PC value selects one 16-bit instruction
module instruction_memory (
    input  wire [7:0]  addr,
    output wire [15:0] instruction
);

    reg [15:0] mem [0:255];

    assign instruction = mem[addr];

    // Default initialization — fill with NOP (opcode 4'b1110)
    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 16'hE000; // NOP
    end

endmodule
