// risc8_core — Top-Level 8-bit RISC Processor
// Multi-cycle, single-issue, non-pipelined RISC processor core
// Integrates: PC, IMEM, IR, Decoder, Register File, ALU, DMEM, Control Unit
module risc8_core (
    input  wire clk,
    input  wire rst,
    output wire halt_out
);

    // Program Counter signals
    wire [7:0] pc_out;
    wire       pc_inc;
    wire       pc_load;

    // Instruction path signals
    wire [15:0] imem_instruction;
    wire [15:0] ir_out;
    wire        ir_load;

    // Decoder outputs
    wire [3:0] opcode;
    wire [2:0] rd, rs1, rs2;
    wire [5:0] imm6;
    wire [7:0] imm_ext;
    wire [7:0] imm_zext;
    wire [7:0] target;

    // Register File signals
    wire [7:0] rs1_data, rs2_data, rd_read_data;
    wire       reg_write;
    wire [7:0] rd_write_data;

    // ALU signals
    wire [7:0] alu_a, alu_b;
    wire [7:0] alu_result;
    wire       alu_zero, alu_carry;
    wire [3:0] alu_op;
    wire       alu_src_b_sel;

    // Memory signals
    wire       mem_read, mem_write;
    wire [7:0] mem_read_data;

    // Control signals
    wire       wb_sel;
    wire       flag_update;
    wire       halt;
    wire [3:0] state;

    // Registered pipeline values
    reg [7:0] alu_result_reg;
    reg [7:0] mem_addr_reg;
    reg [7:0] store_data_reg;
    reg        zero_flag_reg;
    reg        carry_flag_reg;

    // FSM state encoding (must match control_unit.v)
    localparam S_EXECUTE = 4'd3;

    // =========================================================================
    // Program Counter
    // =========================================================================
    program_counter u_pc (
        .clk     (clk),
        .rst     (rst),
        .pc_inc  (pc_inc),
        .pc_load (pc_load),
        .pc_in   (target),     // Branch/jump target from decoder
        .pc_out  (pc_out)
    );

    // =========================================================================
    // Instruction Memory
    // =========================================================================
    instruction_memory u_imem (
        .addr        (pc_out),
        .instruction (imem_instruction)
    );

    // =========================================================================
    // Instruction Register
    // =========================================================================
    instruction_register u_ir (
        .clk     (clk),
        .rst     (rst),
        .ir_load (ir_load),
        .ir_in   (imem_instruction),
        .ir_out  (ir_out)
    );

    // =========================================================================
    // Instruction Decoder
    // =========================================================================
    decoder u_decoder (
        .ir      (ir_out),
        .opcode  (opcode),
        .rd      (rd),
        .rs1     (rs1),
        .rs2     (rs2),
        .imm6    (imm6),
        .imm_sext(imm_ext),
        .imm_zext(imm_zext),
        .target  (target)
    );

    // =========================================================================
    // Register File
    // =========================================================================
    register_file u_regfile (
        .clk          (clk),
        .rst          (rst),
        .reg_write    (reg_write),
        .rd_addr      (rd),
        .rd_data      (rd_write_data),
        .rs1_addr     (rs1),
        .rs2_addr     (rs2),
        .rs1_data     (rs1_data),
        .rs2_data     (rs2_data),
        .rd_read_data (rd_read_data)
    );

    // Write-back MUX: ALU result or memory read data
    assign rd_write_data = wb_sel ? mem_read_data : alu_result_reg;

    // =========================================================================
    // ALU
    // =========================================================================
    // ALU input A: Rs1 data (always from register file read port 1)
    assign alu_a = rs1_data;

    // ALU input B MUX: Rs2 data, sign-extended immediate, or zero-extended immediate
    // MOVI (opcode 1000) uses zero-extended immediate
    assign alu_b = alu_src_b_sel ? (opcode == 4'b1000 ? imm_zext : imm_ext) : rs2_data;

    alu u_alu (
        .alu_a      (alu_a),
        .alu_b      (alu_b),
        .alu_op     (alu_op),
        .alu_result (alu_result),
        .zero_flag  (alu_zero),
        .carry_flag (alu_carry)
    );

    // =========================================================================
    // Data Memory
    // =========================================================================
    // STORE data path: For STORE instruction, ir[11:9] = Rd field = data source register
    //   The rd_read_data port reads regs[rd_addr] = regs[ir[11:9]]
    //   rs1 = ir[8:6] = base address register
    //   ALU computes: address = Rs1 + sext(imm6)
    //   Data to store = rd_read_data (latched in store_data_reg)

    data_memory u_dmem (
        .clk        (clk),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .addr       (mem_addr_reg),
        .write_data (store_data_reg),
        .read_data  (mem_read_data)
    );

    // =========================================================================
    // Control Unit
    // =========================================================================
    control_unit u_ctrl (
        .clk           (clk),
        .rst           (rst),
        .opcode        (opcode),
        .zero_flag     (zero_flag_reg),
        .carry_flag    (carry_flag_reg),
        .pc_inc        (pc_inc),
        .pc_load       (pc_load),
        .ir_load       (ir_load),
        .reg_write     (reg_write),
        .alu_op        (alu_op),
        .alu_src_b_sel (alu_src_b_sel),
        .mem_read      (mem_read),
        .mem_write     (mem_write),
        .wb_sel        (wb_sel),
        .flag_update   (flag_update),
        .halt          (halt),
        .state_out     (state)
    );

    assign halt_out = halt;

    // =========================================================================
    // Pipeline Registers — Latch ALU results, memory address, store data, flags
    // =========================================================================
    always @(posedge clk) begin
        if (rst) begin
            alu_result_reg <= 8'd0;
            mem_addr_reg   <= 8'd0;
            store_data_reg <= 8'd0;
            zero_flag_reg  <= 1'b0;
            carry_flag_reg <= 1'b0;
        end else begin
            // Latch ALU result and memory address during EXECUTE
            if (state == S_EXECUTE) begin
                alu_result_reg <= alu_result;
                mem_addr_reg   <= alu_result;     // LOAD/STORE: ALU computes address
                store_data_reg <= rd_read_data;   // STORE: data from regs[rd]
            end
            // Update flags only when control unit asserts flag_update
            if (flag_update) begin
                zero_flag_reg  <= alu_zero;
                carry_flag_reg <= alu_carry;
            end
        end
    end

endmodule
