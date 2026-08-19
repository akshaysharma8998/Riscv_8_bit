// risc8_core_tb — Self-Checking Testbench for 8-bit RISC Processor
// 20 verification scenarios covering all instructions, flags, and control flow
`timescale 1ns / 1ps

module risc8_core_tb;

    // Clock and reset
    reg clk;
    reg rst;
    wire halt_out;

    // Test counters
    integer test_num;
    integer pass_count;
    integer fail_count;
    integer total_tests;

    // Cycle counter for timeout
    integer cycle_count;
    localparam MAX_CYCLES = 200;

    // Clock generation: 10ns period (100 MHz)
    initial clk = 0;
    always #5 clk = ~clk;

    // DUT instantiation
    risc8_core DUT (
        .clk      (clk),
        .rst      (rst),
        .halt_out (halt_out)
    );

    // =========================================================================
    // Helper Tasks
    // =========================================================================

    // Instruction encoding helpers
    // R-type: {opcode[3:0], rd[2:0], rs1[2:0], rs2[2:0], unused[2:0]}
    function [15:0] R_TYPE;
        input [3:0] op;
        input [2:0] rd_f, rs1_f, rs2_f;
        R_TYPE = {op, rd_f, rs1_f, rs2_f, 3'b000};
    endfunction

    // I-type: {opcode[3:0], rd[2:0], rs1[2:0], imm6[5:0]}
    function [15:0] I_TYPE;
        input [3:0] op;
        input [2:0] rd_f, rs1_f;
        input [5:0] imm;
        I_TYPE = {op, rd_f, rs1_f, imm};
    endfunction

    // J-type: {opcode[3:0], rd[2:0], target[8:0]}
    // For BEQ/BNE: rd field = Rs (register used for comparison context)
    function [15:0] J_TYPE;
        input [3:0] op;
        input [2:0] rd_f;
        input [8:0] tgt;
        J_TYPE = {op, rd_f, tgt};
    endfunction

    // NOP/HALT: {opcode[3:0], 12'b0}
    function [15:0] SIMPLE;
        input [3:0] op;
        SIMPLE = {op, 12'b0};
    endfunction

    // Opcode constants
    localparam OP_ADD   = 4'b0000;
    localparam OP_SUB   = 4'b0001;
    localparam OP_AND   = 4'b0010;
    localparam OP_OR    = 4'b0011;
    localparam OP_XOR   = 4'b0100;
    localparam OP_NOT   = 4'b0101;
    localparam OP_MOV   = 4'b0110;
    localparam OP_ADDI  = 4'b0111;
    localparam OP_MOVI  = 4'b1000;
    localparam OP_LOAD  = 4'b1001;
    localparam OP_STORE = 4'b1010;
    localparam OP_JMP   = 4'b1011;
    localparam OP_BEQ   = 4'b1100;
    localparam OP_BNE   = 4'b1101;
    localparam OP_NOP   = 4'b1110;
    localparam OP_HALT  = 4'b1111;

    // Task: Apply reset for 2 clock cycles
    task apply_reset;
        begin
            rst = 1;
            @(posedge clk);
            @(posedge clk);
            rst = 0;
            @(posedge clk); // Wait one cycle for FETCH to begin
        end
    endtask

    // Task: Clear instruction memory
    task clear_imem;
        integer idx;
        begin
            for (idx = 0; idx < 256; idx = idx + 1)
                DUT.u_imem.mem[idx] = 16'hE000; // NOP
        end
    endtask

    // Task: Clear data memory
    task clear_dmem;
        integer idx;
        begin
            for (idx = 0; idx < 256; idx = idx + 1)
                DUT.u_dmem.mem[idx] = 8'd0;
        end
    endtask

    // Task: Run until HALT or timeout
    task run_until_halt;
        begin
            cycle_count = 0;
            while (!halt_out && cycle_count < MAX_CYCLES) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end
            @(posedge clk); // One extra cycle for halt to settle
        end
    endtask

    // Task: Check register value
    task check_reg;
        input [2:0]  reg_num;
        input [7:0]  expected;
        input [255:0] msg;
        begin
            if (DUT.u_regfile.regs[reg_num] === expected) begin
                $display("  [PASS] %0s: R%0d = 0x%02H (expected 0x%02H)",
                         msg, reg_num, DUT.u_regfile.regs[reg_num], expected);
                pass_count = pass_count + 1;
            end else begin
                $display("  [FAIL] %0s: R%0d = 0x%02H (expected 0x%02H)",
                         msg, reg_num, DUT.u_regfile.regs[reg_num], expected);
                fail_count = fail_count + 1;
            end
            total_tests = total_tests + 1;
        end
    endtask

    // Task: Check data memory value
    task check_dmem;
        input [7:0]  addr;
        input [7:0]  expected;
        input [255:0] msg;
        begin
            if (DUT.u_dmem.mem[addr] === expected) begin
                $display("  [PASS] %0s: DMEM[0x%02H] = 0x%02H (expected 0x%02H)",
                         msg, addr, DUT.u_dmem.mem[addr], expected);
                pass_count = pass_count + 1;
            end else begin
                $display("  [FAIL] %0s: DMEM[0x%02H] = 0x%02H (expected 0x%02H)",
                         msg, addr, DUT.u_dmem.mem[addr], expected);
                fail_count = fail_count + 1;
            end
            total_tests = total_tests + 1;
        end
    endtask

    // Task: Check zero flag
    task check_zero_flag;
        input         expected;
        input [255:0] msg;
        begin
            if (DUT.zero_flag_reg === expected) begin
                $display("  [PASS] %0s: Zero flag = %0b (expected %0b)",
                         msg, DUT.zero_flag_reg, expected);
                pass_count = pass_count + 1;
            end else begin
                $display("  [FAIL] %0s: Zero flag = %0b (expected %0b)",
                         msg, DUT.zero_flag_reg, expected);
                fail_count = fail_count + 1;
            end
            total_tests = total_tests + 1;
        end
    endtask

    // Task: Check carry flag
    task check_carry_flag;
        input         expected;
        input [255:0] msg;
        begin
            if (DUT.carry_flag_reg === expected) begin
                $display("  [PASS] %0s: Carry flag = %0b (expected %0b)",
                         msg, DUT.carry_flag_reg, expected);
                pass_count = pass_count + 1;
            end else begin
                $display("  [FAIL] %0s: Carry flag = %0b (expected %0b)",
                         msg, DUT.carry_flag_reg, expected);
                fail_count = fail_count + 1;
            end
            total_tests = total_tests + 1;
        end
    endtask

    // Task: Check that halt is asserted
    task check_halt;
        input         expected;
        input [255:0] msg;
        begin
            if (halt_out === expected) begin
                $display("  [PASS] %0s: halt_out = %0b (expected %0b)",
                         msg, halt_out, expected);
                pass_count = pass_count + 1;
            end else begin
                $display("  [FAIL] %0s: halt_out = %0b (expected %0b)",
                         msg, halt_out, expected);
                fail_count = fail_count + 1;
            end
            total_tests = total_tests + 1;
        end
    endtask

    // =========================================================================
    // Main Test Stimulus
    // =========================================================================
    initial begin
        $display("");
        $display("================================================================");
        $display("   8-bit RISC Processor — Self-Checking Testbench");
        $display("   20 Verification Scenarios");
        $display("================================================================");
        $display("");

        pass_count  = 0;
        fail_count  = 0;
        total_tests = 0;
        test_num    = 0;

        // ==================================================================
        // TEST 1: Reset & Initial State Verification
        // ==================================================================
        test_num = 1;
        $display("--- Test %0d: Reset & Initial State ---", test_num);
        clear_imem;
        clear_dmem;
        apply_reset;

        // Check all registers are zero
        check_reg(0, 8'h00, "Reset R0");
        check_reg(1, 8'h00, "Reset R1");
        check_reg(7, 8'h00, "Reset R7");
        check_zero_flag(1'b0, "Reset zero flag");
        check_carry_flag(1'b0, "Reset carry flag");
        $display("");

        // ==================================================================
        // TEST 2: MOVI — Load Immediate
        // ==================================================================
        test_num = 2;
        $display("--- Test %0d: MOVI (Load Immediate) ---", test_num);
        clear_imem;
        apply_reset;

        // Program: MOVI R1, 42 → HALT
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd42); // R1 = 42
        DUT.u_imem.mem[1] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(1, 8'd42, "MOVI R1, 42");
        $display("");

        // ==================================================================
        // TEST 3: ADD — Register Addition
        // ==================================================================
        test_num = 3;
        $display("--- Test %0d: ADD (Register Addition) ---", test_num);
        clear_imem;
        apply_reset;

        // Program: MOVI R0, 25 → MOVI R1, 30 → ADD R2, R0, R1 → HALT
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd25);
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd30);
        DUT.u_imem.mem[2] = R_TYPE(OP_ADD, 3'd2, 3'd0, 3'd1);
        DUT.u_imem.mem[3] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(0, 8'd25, "R0 = 25");
        check_reg(1, 8'd30, "R1 = 30");
        check_reg(2, 8'd55, "ADD R2 = R0+R1 = 55");
        check_zero_flag(1'b0, "ADD result nonzero");
        check_carry_flag(1'b0, "ADD no carry");
        $display("");

        // ==================================================================
        // TEST 4: ADD with Carry Flag
        // ==================================================================
        test_num = 4;
        $display("--- Test %0d: ADD with Carry Flag ---", test_num);
        clear_imem;
        apply_reset;

        // 200 + 100 = 300 = 0x12C → result=0x2C, carry=1
        // MOVI max is 63, so use MOVI + ADDI to build values
        // R0 = 50, then ADDI R0, R0, 50 → R0=100, ADDI R0, R0, 50 → R0=150
        // Actually, let's use multiple MOVIs and ADDs
        // MOVI R0, 50 → MOVI R1, 50 → ADD R0, R0, R1 → ADD R0, R0, R1 → R0=150
        // MOVI R2, 50 → ADD R2, R2, R1 → ADD R2, R2, R1 → R2=150
        // ADD R3, R0, R2 → 150+150=300 → carry
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd50);   // R0=50
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd50);   // R1=50
        DUT.u_imem.mem[2] = R_TYPE(OP_ADD, 3'd0, 3'd0, 3'd1);     // R0=100
        DUT.u_imem.mem[3] = R_TYPE(OP_ADD, 3'd0, 3'd0, 3'd1);     // R0=150
        DUT.u_imem.mem[4] = I_TYPE(OP_MOVI, 3'd2, 3'd0, 6'd50);   // R2=50
        DUT.u_imem.mem[5] = R_TYPE(OP_ADD, 3'd2, 3'd2, 3'd1);     // R2=100
        DUT.u_imem.mem[6] = R_TYPE(OP_ADD, 3'd2, 3'd2, 3'd1);     // R2=150
        DUT.u_imem.mem[7] = R_TYPE(OP_ADD, 3'd3, 3'd0, 3'd2);     // R3=150+150=300→carry
        DUT.u_imem.mem[8] = SIMPLE(OP_HALT);

        run_until_halt;
        // 150+150 = 300 = 0x12C, result = 0x2C = 44
        check_reg(3, 8'd44, "ADD 150+150 overflow result");
        check_carry_flag(1'b1, "ADD carry flag set");
        $display("");

        // ==================================================================
        // TEST 5: SUB — Register Subtraction
        // ==================================================================
        test_num = 5;
        $display("--- Test %0d: SUB (Register Subtraction) ---", test_num);
        clear_imem;
        apply_reset;

        // R0=50, R1=20, R2 = R0 - R1 = 30
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd50);
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd20);
        DUT.u_imem.mem[2] = R_TYPE(OP_SUB, 3'd2, 3'd0, 3'd1);
        DUT.u_imem.mem[3] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(2, 8'd30, "SUB R2 = R0-R1 = 30");
        check_zero_flag(1'b0, "SUB result nonzero");
        $display("");

        // ==================================================================
        // TEST 6: SUB Zero Flag — Equal Operands
        // ==================================================================
        test_num = 6;
        $display("--- Test %0d: SUB Zero Flag (equal operands) ---", test_num);
        clear_imem;
        apply_reset;

        // R0=42, R1=42, R2 = R0 - R1 = 0
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd42);
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd42);
        DUT.u_imem.mem[2] = R_TYPE(OP_SUB, 3'd2, 3'd0, 3'd1);
        DUT.u_imem.mem[3] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(2, 8'd0, "SUB R0-R1 = 0");
        check_zero_flag(1'b1, "SUB zero flag set");
        $display("");

        // ==================================================================
        // TEST 7: AND — Bitwise AND
        // ==================================================================
        test_num = 7;
        $display("--- Test %0d: AND (Bitwise AND) ---", test_num);
        clear_imem;
        apply_reset;

        // 0xAA & 0x55 = 0x00
        // MOVI can load max 63=0x3F, need to build 0xAA and 0x55
        // Use MOVI + ADDI chain: R0=0x3F, ADDI R0,R0,0x3F → 0x7E, ADDI R0,R0,0x2C → 0xAA
        // Simpler: MOVI R0,55(0x37) ADDI R0,R0,55(0x37) → 110=0x6E... not 0xAA
        // Let's use values that fit: 0x3F AND 0x15 = 0x15
        // OR: R0=63(0x3F), R1=21(0x15), AND → 0x3F & 0x15 = 0x15
        // Better test: R0=0x0F (15), R1=0x37 (55), AND → 0x0F & 0x37 = 0x07
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd15);  // R0 = 0x0F
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd55);  // R1 = 0x37
        DUT.u_imem.mem[2] = R_TYPE(OP_AND, 3'd2, 3'd0, 3'd1);    // R2 = 0x0F & 0x37 = 0x07
        DUT.u_imem.mem[3] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(2, 8'h07, "AND 0x0F & 0x37 = 0x07");
        check_zero_flag(1'b0, "AND result nonzero");
        $display("");

        // ==================================================================
        // TEST 8: OR — Bitwise OR
        // ==================================================================
        test_num = 8;
        $display("--- Test %0d: OR (Bitwise OR) ---", test_num);
        clear_imem;
        apply_reset;

        // R0=0x0F(15), R1=0x30(48), OR → 0x3F(63)
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd15);  // R0 = 0x0F
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd48);  // R1 = 0x30
        DUT.u_imem.mem[2] = R_TYPE(OP_OR, 3'd2, 3'd0, 3'd1);     // R2 = 0x0F | 0x30 = 0x3F
        DUT.u_imem.mem[3] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(2, 8'h3F, "OR 0x0F | 0x30 = 0x3F");
        $display("");

        // ==================================================================
        // TEST 9: XOR — Bitwise XOR with Zero Result
        // ==================================================================
        test_num = 9;
        $display("--- Test %0d: XOR (Bitwise XOR, zero result) ---", test_num);
        clear_imem;
        apply_reset;

        // R0=42, R1=42, XOR → 0 (zero flag)
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd42);
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd42);
        DUT.u_imem.mem[2] = R_TYPE(OP_XOR, 3'd2, 3'd0, 3'd1);
        DUT.u_imem.mem[3] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(2, 8'd0, "XOR 42 ^ 42 = 0");
        check_zero_flag(1'b1, "XOR zero flag set");
        $display("");

        // ==================================================================
        // TEST 10: NOT — Bitwise Complement
        // ==================================================================
        test_num = 10;
        $display("--- Test %0d: NOT (Bitwise Complement) ---", test_num);
        clear_imem;
        apply_reset;

        // NOT 0x0F = 0xF0
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd15);  // R0 = 0x0F
        DUT.u_imem.mem[1] = R_TYPE(OP_NOT, 3'd1, 3'd0, 3'd0);    // R1 = ~R0 = 0xF0
        DUT.u_imem.mem[2] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(1, 8'hF0, "NOT ~0x0F = 0xF0");
        check_zero_flag(1'b0, "NOT result nonzero");
        $display("");

        // ==================================================================
        // TEST 11: MOV — Register-to-Register Copy
        // ==================================================================
        test_num = 11;
        $display("--- Test %0d: MOV (Register Copy) ---", test_num);
        clear_imem;
        apply_reset;

        // R0=55, MOV R1,R0 → R1=55
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd55);
        DUT.u_imem.mem[1] = R_TYPE(OP_MOV, 3'd1, 3'd0, 3'd0);    // R1 = R0
        DUT.u_imem.mem[2] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(0, 8'd55, "MOV source R0");
        check_reg(1, 8'd55, "MOV R1 = R0 = 55");
        $display("");

        // ==================================================================
        // TEST 12: ADDI — Add Immediate
        // ==================================================================
        test_num = 12;
        $display("--- Test %0d: ADDI (Add Immediate) ---", test_num);
        clear_imem;
        apply_reset;

        // R0=40, ADDI R1,R0,15 → R1=55
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd40);
        DUT.u_imem.mem[1] = I_TYPE(OP_ADDI, 3'd1, 3'd0, 6'd15);  // R1 = R0 + 15 = 55
        DUT.u_imem.mem[2] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(1, 8'd55, "ADDI R1 = R0+15 = 55");
        check_zero_flag(1'b0, "ADDI nonzero");
        check_carry_flag(1'b0, "ADDI no carry");
        $display("");

        // ==================================================================
        // TEST 13: STORE — Write Register to Data Memory
        // ==================================================================
        test_num = 13;
        $display("--- Test %0d: STORE (Write to Data Memory) ---", test_num);
        clear_imem;
        clear_dmem;
        apply_reset;

        // R0 = 0xAB (need to build: MOVI 43 + ADDI 43 + ADDI 43 = 129? No, 0xAB=171)
        // Simpler: R0 = 55, R1 = 10 (address), STORE R0 to DMEM[R1+0]
        // STORE encoding: opcode=1010, rd=R0(data), rs1=R1(base), imm6=0
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd55);  // R0 = 55
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd10);  // R1 = 10 (address)
        DUT.u_imem.mem[2] = I_TYPE(OP_STORE, 3'd0, 3'd1, 6'd0);  // DMEM[R1+0] = R0 = 55
        DUT.u_imem.mem[3] = SIMPLE(OP_HALT);

        run_until_halt;
        check_dmem(8'd10, 8'd55, "STORE R0 to DMEM[10]");
        $display("");

        // ==================================================================
        // TEST 14: LOAD — Read Data Memory to Register
        // ==================================================================
        test_num = 14;
        $display("--- Test %0d: LOAD (Read from Data Memory) ---", test_num);
        clear_imem;
        clear_dmem;
        apply_reset;

        // Pre-load DMEM[20] = 0x7E
        DUT.u_dmem.mem[20] = 8'h7E;

        // R1 = 20 (address), LOAD R2, R1, 0 → R2 = DMEM[20] = 0x7E
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd20);  // R1 = 20
        DUT.u_imem.mem[1] = I_TYPE(OP_LOAD, 3'd2, 3'd1, 6'd0);   // R2 = DMEM[R1+0]
        DUT.u_imem.mem[2] = SIMPLE(OP_HALT);

        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd20);  // R1 = 20
        DUT.u_imem.mem[1] = I_TYPE(OP_LOAD, 3'd2, 3'd1, 6'd0);   // R2 = DMEM[R1+0]
        DUT.u_imem.mem[2] = SIMPLE(OP_HALT);

        run_until_halt;

        check_reg(2, 8'h7E, "LOAD R2 = DMEM[20] = 0x7E");
        $display("");

        // ==================================================================
        // TEST 15: STORE then LOAD — Memory Round-Trip
        // ==================================================================
        test_num = 15;
        $display("--- Test %0d: STORE then LOAD (Round-Trip) ---", test_num);
        clear_imem;
        clear_dmem;
        apply_reset;

        // R0=33, R1=5(addr), STORE R0→DMEM[5], LOAD R3←DMEM[5], check R3=33
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd33);  // R0 = 33
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd5);   // R1 = 5
        DUT.u_imem.mem[2] = I_TYPE(OP_STORE, 3'd0, 3'd1, 6'd0);  // DMEM[5] = R0
        DUT.u_imem.mem[3] = I_TYPE(OP_LOAD, 3'd3, 3'd1, 6'd0);   // R3 = DMEM[5]
        DUT.u_imem.mem[4] = SIMPLE(OP_HALT);

        run_until_halt;
        check_dmem(8'd5, 8'd33, "Round-trip DMEM[5]");
        check_reg(3, 8'd33, "Round-trip LOAD R3 = 33");
        $display("");

        // ==================================================================
        // TEST 16: JMP — Unconditional Jump
        // ==================================================================
        test_num = 16;
        $display("--- Test %0d: JMP (Unconditional Jump) ---", test_num);
        clear_imem;
        apply_reset;

        // Program:
        // addr 0: MOVI R0, 10
        // addr 1: JMP 4         ← jump over addr 2 and 3
        // addr 2: MOVI R0, 99   ← should be SKIPPED
        // addr 3: MOVI R0, 88   ← should be SKIPPED
        // addr 4: MOVI R1, 20
        // addr 5: HALT
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd10);
        DUT.u_imem.mem[1] = J_TYPE(OP_JMP, 3'd0, 9'd4);
        DUT.u_imem.mem[2] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd99);  // skipped
        DUT.u_imem.mem[3] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd88);  // skipped
        DUT.u_imem.mem[4] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd20);
        DUT.u_imem.mem[5] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(0, 8'd10, "JMP: R0 should stay 10 (skipped 99,88)");
        check_reg(1, 8'd20, "JMP: R1 set after jump target");
        $display("");

        // ==================================================================
        // TEST 17: BEQ Taken — Branch When Zero=1
        // ==================================================================
        test_num = 17;
        $display("--- Test %0d: BEQ Taken (Zero flag = 1) ---", test_num);
        clear_imem;
        apply_reset;

        // Program:
        // addr 0: MOVI R0, 5
        // addr 1: MOVI R1, 5
        // addr 2: SUB R2, R0, R1   → R2=0, Zero=1
        // addr 3: BEQ 6            ← branch taken (Zero=1)
        // addr 4: MOVI R3, 99      ← SKIPPED
        // addr 5: MOVI R3, 88      ← SKIPPED
        // addr 6: MOVI R4, 77
        // addr 7: HALT
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd5);
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd5);
        DUT.u_imem.mem[2] = R_TYPE(OP_SUB, 3'd2, 3'd0, 3'd1);
        DUT.u_imem.mem[3] = J_TYPE(OP_BEQ, 3'd0, 9'd6);
        DUT.u_imem.mem[4] = I_TYPE(OP_MOVI, 3'd3, 3'd0, 6'd99);
        DUT.u_imem.mem[5] = I_TYPE(OP_MOVI, 3'd3, 3'd0, 6'd88);
        DUT.u_imem.mem[6] = I_TYPE(OP_MOVI, 3'd4, 3'd0, 6'd77);  // Correct, 77 fits in 6-bit (max 63)! → use 50
        DUT.u_imem.mem[7] = SIMPLE(OP_HALT);

        // Fix: 77 > 63 (max for 6-bit), use 50 instead
        DUT.u_imem.mem[6] = I_TYPE(OP_MOVI, 3'd4, 3'd0, 6'd50);

        run_until_halt;
        check_reg(3, 8'd0, "BEQ taken: R3 should be 0 (skipped)");
        check_reg(4, 8'd50, "BEQ taken: R4 = 50");
        $display("");

        // ==================================================================
        // TEST 18: BEQ Not Taken — Branch When Zero=0
        // ==================================================================
        test_num = 18;
        $display("--- Test %0d: BEQ Not Taken (Zero flag = 0) ---", test_num);
        clear_imem;
        apply_reset;

        // Program:
        // addr 0: MOVI R0, 10
        // addr 1: MOVI R1, 5
        // addr 2: SUB R2, R0, R1   → R2=5, Zero=0
        // addr 3: BEQ 6            ← NOT taken (Zero=0)
        // addr 4: MOVI R3, 42      ← executed (not skipped)
        // addr 5: JMP 7
        // addr 6: MOVI R3, 99     ← should NOT execute
        // addr 7: HALT
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd10);
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd5);
        DUT.u_imem.mem[2] = R_TYPE(OP_SUB, 3'd2, 3'd0, 3'd1);
        DUT.u_imem.mem[3] = J_TYPE(OP_BEQ, 3'd0, 9'd6);
        DUT.u_imem.mem[4] = I_TYPE(OP_MOVI, 3'd3, 3'd0, 6'd42);
        DUT.u_imem.mem[5] = J_TYPE(OP_JMP, 3'd0, 9'd7);
        DUT.u_imem.mem[6] = I_TYPE(OP_MOVI, 3'd3, 3'd0, 6'd99);
        DUT.u_imem.mem[7] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(3, 8'd42, "BEQ not taken: R3 = 42 (sequential exec)");
        check_reg(2, 8'd5, "SUB result R2 = 5");
        $display("");

        // ==================================================================
        // TEST 19: BNE Taken — Branch When Zero=0
        // ==================================================================
        test_num = 19;
        $display("--- Test %0d: BNE Taken (Zero flag = 0) ---", test_num);
        clear_imem;
        apply_reset;

        // Program:
        // addr 0: MOVI R0, 10
        // addr 1: MOVI R1, 3
        // addr 2: SUB R2, R0, R1   → R2=7, Zero=0
        // addr 3: BNE 6            ← branch taken (Zero=0)
        // addr 4: MOVI R3, 99      ← SKIPPED
        // addr 5: MOVI R3, 88      ← SKIPPED
        // addr 6: MOVI R4, 33
        // addr 7: HALT
        DUT.u_imem.mem[0] = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd10);
        DUT.u_imem.mem[1] = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd3);
        DUT.u_imem.mem[2] = R_TYPE(OP_SUB, 3'd2, 3'd0, 3'd1);
        DUT.u_imem.mem[3] = J_TYPE(OP_BNE, 3'd0, 9'd6);
        DUT.u_imem.mem[4] = I_TYPE(OP_MOVI, 3'd3, 3'd0, 6'd99);
        DUT.u_imem.mem[5] = I_TYPE(OP_MOVI, 3'd3, 3'd0, 6'd88);
        DUT.u_imem.mem[6] = I_TYPE(OP_MOVI, 3'd4, 3'd0, 6'd33);
        DUT.u_imem.mem[7] = SIMPLE(OP_HALT);

        run_until_halt;
        check_reg(3, 8'd0, "BNE taken: R3 = 0 (skipped)");
        check_reg(4, 8'd33, "BNE taken: R4 = 33");
        $display("");

        // ==================================================================
        // TEST 20: NOP + HALT + Mixed Multi-Instruction Program
        // ==================================================================
        test_num = 20;
        $display("--- Test %0d: NOP + HALT + Mixed Program ---", test_num);
        clear_imem;
        clear_dmem;
        apply_reset;

        // Complete program exercising: MOVI, ADD, SUB, AND, NOP, STORE, LOAD, HALT
        // addr 0: MOVI R0, 10        → R0 = 10
        // addr 1: MOVI R1, 20        → R1 = 20
        // addr 2: NOP                 → no effect
        // addr 3: ADD  R2, R0, R1    → R2 = 30
        // addr 4: SUB  R3, R1, R0    → R3 = 10
        // addr 5: AND  R4, R2, R3    → R4 = 30 & 10 = 10 (0x1E & 0x0A = 0x0A)
        // addr 6: MOVI R5, 8         → R5 = 8 (address)
        // addr 7: STORE R2 to DMEM[R5+0] → DMEM[8] = 30
        // addr 8: LOAD R6 from DMEM[R5+0] → R6 = 30
        // addr 9: NOP
        // addr 10: ADDI R7, R6, 5    → R7 = 35
        // addr 11: HALT
        DUT.u_imem.mem[0]  = I_TYPE(OP_MOVI, 3'd0, 3'd0, 6'd10);
        DUT.u_imem.mem[1]  = I_TYPE(OP_MOVI, 3'd1, 3'd0, 6'd20);
        DUT.u_imem.mem[2]  = SIMPLE(OP_NOP);
        DUT.u_imem.mem[3]  = R_TYPE(OP_ADD, 3'd2, 3'd0, 3'd1);
        DUT.u_imem.mem[4]  = R_TYPE(OP_SUB, 3'd3, 3'd1, 3'd0);
        DUT.u_imem.mem[5]  = R_TYPE(OP_AND, 3'd4, 3'd2, 3'd3);
        DUT.u_imem.mem[6]  = I_TYPE(OP_MOVI, 3'd5, 3'd0, 6'd8);
        DUT.u_imem.mem[7]  = I_TYPE(OP_STORE, 3'd2, 3'd5, 6'd0);
        DUT.u_imem.mem[8]  = I_TYPE(OP_LOAD, 3'd6, 3'd5, 6'd0);
        DUT.u_imem.mem[9]  = SIMPLE(OP_NOP);
        DUT.u_imem.mem[10] = I_TYPE(OP_ADDI, 3'd7, 3'd6, 6'd5);
        DUT.u_imem.mem[11] = SIMPLE(OP_HALT);

        run_until_halt;

        check_reg(0, 8'd10,  "Mixed: R0 = 10");
        check_reg(1, 8'd20,  "Mixed: R1 = 20");
        check_reg(2, 8'd30,  "Mixed: ADD R2 = 30");
        check_reg(3, 8'd10,  "Mixed: SUB R3 = 10");
        check_reg(4, 8'd10,  "Mixed: AND R4 = 30&10 = 10");
        check_dmem(8'd8, 8'd30, "Mixed: DMEM[8] = 30");
        check_reg(6, 8'd30,  "Mixed: LOAD R6 = 30");
        check_reg(7, 8'd35,  "Mixed: ADDI R7 = 35");
        check_halt(1'b1, "Mixed: HALT asserted");
        $display("");

        // ==================================================================
        // FINAL SUMMARY
        // ==================================================================
        $display("================================================================");
        $display("   TESTBENCH SUMMARY");
        $display("================================================================");
        $display("   Total Tests  : %0d", total_tests);
        $display("   Passed       : %0d", pass_count);
        $display("   Failed       : %0d", fail_count);
        $display("   Result       : %0s", (fail_count == 0) ? "ALL TESTS PASSED" : "SOME TESTS FAILED");
        $display("================================================================");
        $display("");

        if (fail_count == 0)
            $display(">>> SIMULATION RESULT: PASS <<<");
        else
            $display(">>> SIMULATION RESULT: FAIL <<<");

        $finish;
    end

    // Timeout watchdog
    initial begin
        #500000;
        $display("[ERROR] Global simulation timeout reached!");
        $finish;
    end

endmodule
