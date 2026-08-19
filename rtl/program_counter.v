// Program Counter — 8-bit RISC Processor
// Synchronous PC with load, increment, and reset
module program_counter (
    input  wire       clk,
    input  wire       rst,
    input  wire       pc_inc,
    input  wire       pc_load,
    input  wire [7:0] pc_in,
    output reg  [7:0] pc_out
);

    always @(posedge clk) begin
        if (rst)
            pc_out <= 8'd0;
        else if (pc_load)
            pc_out <= pc_in;
        else if (pc_inc)
            pc_out <= pc_out + 8'd1;
    end

endmodule
