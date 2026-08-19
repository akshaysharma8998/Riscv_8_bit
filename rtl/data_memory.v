// Data Memory — 256 x 8-bit synchronous RAM
// Synchronous write, combinational read
module data_memory (
    input  wire       clk,
    input  wire       mem_read,
    input  wire       mem_write,
    input  wire [7:0] addr,
    input  wire [7:0] write_data,
    output wire [7:0] read_data
);

    reg [7:0] mem [0:255];

    // Combinational read
    assign read_data = mem_read ? mem[addr] : 8'd0;

    // Synchronous write
    always @(posedge clk) begin
        if (mem_write)
            mem[addr] <= write_data;
    end

    // Initialize memory to zero
    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 8'd0;
    end

endmodule
