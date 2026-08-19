// Register File — 8 x 8-bit general-purpose registers (R0–R7, all writable)
// Two asynchronous read ports + one store-data read port, one synchronous write port
module register_file (
    input  wire       clk,
    input  wire       rst,
    input  wire       reg_write,
    input  wire [2:0] rd_addr,
    input  wire [7:0] rd_data,
    input  wire [2:0] rs1_addr,
    input  wire [2:0] rs2_addr,
    output wire [7:0] rs1_data,
    output wire [7:0] rs2_data,
    output wire [7:0] rd_read_data  // Third read port: reads regs[rd_addr] for STORE
);

    reg [7:0] regs [0:7];

    // Asynchronous reads
    assign rs1_data    = regs[rs1_addr];
    assign rs2_data    = regs[rs2_addr];
    assign rd_read_data = regs[rd_addr]; // Used by STORE to get data from Rd field

    // Synchronous write with reset
    integer i;
    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 8; i = i + 1)
                regs[i] <= 8'd0;
        end else if (reg_write) begin
            regs[rd_addr] <= rd_data;
        end
    end

endmodule
