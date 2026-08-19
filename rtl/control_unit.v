// Control Unit — FSM-based multi-cycle controller
// Generates all control signals for the 8-bit RISC processor
module control_unit (
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] opcode,
    input  wire       zero_flag,
    input  wire       carry_flag,
    output reg        pc_inc,
    output reg        pc_load,
    output reg        ir_load,
    output reg        reg_write,
    output reg  [3:0] alu_op,
    output reg        alu_src_b_sel,  // 0=rs2_data, 1=immediate
    output reg        mem_read,
    output reg        mem_write,
    output reg        wb_sel,         // 0=ALU result, 1=memory read data
    output reg        flag_update,
    output reg        halt,
    output reg  [3:0] state_out       // debug: current state
);

    // Instruction opcodes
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

    // ALU operation codes (must match alu.v)
    localparam ALU_ADD    = 4'd0;
    localparam ALU_SUB    = 4'd1;
    localparam ALU_AND    = 4'd2;
    localparam ALU_OR     = 4'd3;
    localparam ALU_XOR    = 4'd4;
    localparam ALU_NOT    = 4'd5;
    localparam ALU_PASS_A = 4'd6;
    localparam ALU_PASS_B = 4'd7;
    localparam ALU_ADD_IMM = 4'd8;

    // FSM states
    localparam S_RESET     = 4'd0;
    localparam S_FETCH     = 4'd1;
    localparam S_DECODE    = 4'd2;
    localparam S_EXECUTE   = 4'd3;
    localparam S_MEM_READ  = 4'd4;
    localparam S_MEM_WRITE = 4'd5;
    localparam S_WRITEBACK = 4'd6;
    localparam S_BRANCH    = 4'd7;
    localparam S_HALT      = 4'd8;

    reg [3:0] state, next_state;

    // State register
    always @(posedge clk) begin
        if (rst)
            state <= S_RESET;
        else
            state <= next_state;
    end

    // Debug output
    always @(*) begin
        state_out = state;
    end

    // Next-state logic
    always @(*) begin
        next_state = state;
        case (state)
            S_RESET: begin
                next_state = S_FETCH;
            end
            S_FETCH: begin
                next_state = S_DECODE;
            end
            S_DECODE: begin
                case (opcode)
                    OP_LOAD:  next_state = S_EXECUTE;
                    OP_STORE: next_state = S_EXECUTE;
                    OP_JMP:   next_state = S_BRANCH;
                    OP_BEQ:   next_state = S_BRANCH;
                    OP_BNE:   next_state = S_BRANCH;
                    OP_NOP:   next_state = S_FETCH;
                    OP_HALT:  next_state = S_HALT;
                    default:  next_state = S_EXECUTE;
                endcase
            end
            S_EXECUTE: begin
                case (opcode)
                    OP_LOAD:  next_state = S_MEM_READ;
                    OP_STORE: next_state = S_MEM_WRITE;
                    default:  next_state = S_WRITEBACK;
                endcase
            end
            S_MEM_READ: begin
                next_state = S_WRITEBACK;
            end
            S_MEM_WRITE: begin
                next_state = S_FETCH;
            end
            S_WRITEBACK: begin
                next_state = S_FETCH;
            end
            S_BRANCH: begin
                next_state = S_FETCH;
            end
            S_HALT: begin
                next_state = S_HALT; // Terminal state
            end
            default: begin
                next_state = S_RESET;
            end
        endcase
    end

    // Output logic — control signals based on current state and opcode
    always @(*) begin
        // Default: all signals inactive
        pc_inc        = 1'b0;
        pc_load       = 1'b0;
        ir_load       = 1'b0;
        reg_write     = 1'b0;
        alu_op        = ALU_ADD;
        alu_src_b_sel = 1'b0;
        mem_read      = 1'b0;
        mem_write     = 1'b0;
        wb_sel        = 1'b0;
        flag_update   = 1'b0;
        halt          = 1'b0;

        case (state)
            S_RESET: begin
                // Everything stays at defaults (reset)
            end

            S_FETCH: begin
                ir_load = 1'b1; // Latch instruction from memory
            end

            S_DECODE: begin
                // Increment PC to point to next instruction
                // (we do this in DECODE so FETCH can use current PC)
                pc_inc = 1'b1;
            end

            S_EXECUTE: begin
                // Set ALU operation and source based on opcode
                case (opcode)
                    OP_ADD: begin
                        alu_op      = ALU_ADD;
                        flag_update = 1'b1;
                    end
                    OP_SUB: begin
                        alu_op      = ALU_SUB;
                        flag_update = 1'b1;
                    end
                    OP_AND: begin
                        alu_op      = ALU_AND;
                        flag_update = 1'b1;
                    end
                    OP_OR: begin
                        alu_op      = ALU_OR;
                        flag_update = 1'b1;
                    end
                    OP_XOR: begin
                        alu_op      = ALU_XOR;
                        flag_update = 1'b1;
                    end
                    OP_NOT: begin
                        alu_op      = ALU_NOT;
                        flag_update = 1'b1;
                    end
                    OP_MOV: begin
                        alu_op = ALU_PASS_A; // Pass Rs1 through
                    end
                    OP_ADDI: begin
                        alu_op        = ALU_ADD_IMM;
                        alu_src_b_sel = 1'b1; // Use immediate
                        flag_update   = 1'b1;
                    end
                    OP_MOVI: begin
                        alu_op        = ALU_PASS_B;
                        alu_src_b_sel = 1'b1; // Use immediate
                    end
                    OP_LOAD: begin
                        alu_op        = ALU_ADD;
                        alu_src_b_sel = 1'b1; // Rs1 + imm = address
                    end
                    OP_STORE: begin
                        alu_op        = ALU_ADD;
                        alu_src_b_sel = 1'b1; // Rs1 + imm = address
                    end
                    default: begin
                        alu_op = ALU_ADD;
                    end
                endcase
            end

            S_MEM_READ: begin
                mem_read = 1'b1;
            end

            S_MEM_WRITE: begin
                mem_write = 1'b1;
            end

            S_WRITEBACK: begin
                reg_write = 1'b1;
                case (opcode)
                    OP_LOAD: begin
                        wb_sel = 1'b1; // Write memory data to register
                        mem_read = 1'b1; // Keep data memory read port active to provide data
                    end
                    default: wb_sel = 1'b0; // Write ALU result to register
                endcase
            end

            S_BRANCH: begin
                case (opcode)
                    OP_JMP: begin
                        pc_load = 1'b1;
                    end
                    OP_BEQ: begin
                        pc_load = zero_flag;
                    end
                    OP_BNE: begin
                        pc_load = ~zero_flag;
                    end
                    default: begin
                        pc_load = 1'b0;
                    end
                endcase
            end

            S_HALT: begin
                halt = 1'b1;
            end
        endcase
    end

endmodule
