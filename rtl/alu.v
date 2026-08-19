// ALU — 8-bit Arithmetic Logic Unit
// Supports ADD, SUB, AND, OR, XOR, NOT, PASS_A, PASS_B
module alu (
    input  wire [7:0] alu_a,
    input  wire [7:0] alu_b,
    input  wire [3:0] alu_op,
    output reg  [7:0] alu_result,
    output wire       zero_flag,
    output wire       carry_flag
);

    // ALU operation codes
    localparam ALU_ADD    = 4'd0;
    localparam ALU_SUB    = 4'd1;
    localparam ALU_AND    = 4'd2;
    localparam ALU_OR     = 4'd3;
    localparam ALU_XOR    = 4'd4;
    localparam ALU_NOT    = 4'd5;
    localparam ALU_PASS_A = 4'd6;  // Pass-through for MOV
    localparam ALU_PASS_B = 4'd7;  // Pass-through for immediate load
    localparam ALU_ADD_IMM = 4'd8; // Add immediate (same as ADD, used for clarity)

    reg carry_out;

    always @(*) begin
        alu_result = 8'd0;
        carry_out  = 1'b0;
        case (alu_op)
            ALU_ADD, ALU_ADD_IMM: begin
                {carry_out, alu_result} = {1'b0, alu_a} + {1'b0, alu_b};
            end
            ALU_SUB: begin
                {carry_out, alu_result} = {1'b0, alu_a} - {1'b0, alu_b};
            end
            ALU_AND: begin
                alu_result = alu_a & alu_b;
            end
            ALU_OR: begin
                alu_result = alu_a | alu_b;
            end
            ALU_XOR: begin
                alu_result = alu_a ^ alu_b;
            end
            ALU_NOT: begin
                alu_result = ~alu_a;
            end
            ALU_PASS_A: begin
                alu_result = alu_a;
            end
            ALU_PASS_B: begin
                alu_result = alu_b;
            end
            default: begin
                alu_result = 8'd0;
            end
        endcase
    end

    assign zero_flag  = (alu_result == 8'd0);
    assign carry_flag = carry_out;

endmodule
