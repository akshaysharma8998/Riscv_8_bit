// Instruction Register — 16-bit latch for fetched instruction
module instruction_register (
    input  wire        clk,
    input  wire        rst,
    input  wire        ir_load,
    input  wire [15:0] ir_in,
    output reg  [15:0] ir_out
);

    always @(posedge clk) begin
        if (rst)
            ir_out <= 16'd0;
        else if (ir_load)
            ir_out <= ir_in;
    end

endmodule
