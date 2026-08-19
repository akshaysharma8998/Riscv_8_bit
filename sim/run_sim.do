# ModelSim Simulation Script — 8-bit RISC Processor
# Usage: In ModelSim transcript, type: do run_sim.do

# Quit any existing simulation
quit -sim

# Create work library
vlib work
vmap work work

# Compile RTL modules (order matters for dependencies)
vlog rtl/program_counter.v
vlog rtl/instruction_memory.v
vlog rtl/instruction_register.v
vlog rtl/decoder.v
vlog rtl/register_file.v
vlog rtl/alu.v
vlog rtl/data_memory.v
vlog rtl/control_unit.v
vlog rtl/risc8_core.v

# Compile testbench
vlog tb/risc8_core_tb.v

# Elaborate and start simulation
vsim -voptargs=+acc work.risc8_core_tb

# ===================================================================
# Waveform Setup — Top-Level Processor View
# ===================================================================
add wave -divider "=== CLOCK & RESET ==="
add wave -label "clk"      /risc8_core_tb/clk
add wave -label "rst"      /risc8_core_tb/rst
add wave -label "halt_out" /risc8_core_tb/halt_out

add wave -divider "=== PROGRAM COUNTER ==="
add wave -label "PC"       -radix unsigned /risc8_core_tb/DUT/pc_out

add wave -divider "=== INSTRUCTION ==="
add wave -label "Instruction" -radix hex /risc8_core_tb/DUT/imem_instruction
add wave -label "IR"          -radix hex /risc8_core_tb/DUT/ir_out
add wave -label "Opcode"      -radix binary /risc8_core_tb/DUT/opcode

add wave -divider "=== CONTROL FSM ==="
add wave -label "State"    -radix unsigned /risc8_core_tb/DUT/state

add wave -divider "=== CONTROL SIGNALS ==="
add wave -label "pc_inc"        /risc8_core_tb/DUT/pc_inc
add wave -label "pc_load"       /risc8_core_tb/DUT/pc_load
add wave -label "ir_load"       /risc8_core_tb/DUT/ir_load
add wave -label "reg_write"     /risc8_core_tb/DUT/reg_write
add wave -label "alu_src_b_sel" /risc8_core_tb/DUT/alu_src_b_sel
add wave -label "mem_read"      /risc8_core_tb/DUT/mem_read
add wave -label "mem_write"     /risc8_core_tb/DUT/mem_write
add wave -label "wb_sel"        /risc8_core_tb/DUT/wb_sel
add wave -label "flag_update"   /risc8_core_tb/DUT/flag_update

add wave -divider "=== ALU ==="
add wave -label "ALU_A"      -radix unsigned /risc8_core_tb/DUT/alu_a
add wave -label "ALU_B"      -radix unsigned /risc8_core_tb/DUT/alu_b
add wave -label "ALU_Op"     -radix unsigned /risc8_core_tb/DUT/alu_op
add wave -label "ALU_Result" -radix unsigned /risc8_core_tb/DUT/alu_result
add wave -label "ALU_Zero"   /risc8_core_tb/DUT/alu_zero
add wave -label "ALU_Carry"  /risc8_core_tb/DUT/alu_carry

add wave -divider "=== FLAGS (Registered) ==="
add wave -label "Zero_Flag"  /risc8_core_tb/DUT/zero_flag_reg
add wave -label "Carry_Flag" /risc8_core_tb/DUT/carry_flag_reg

add wave -divider "=== REGISTER FILE ==="
add wave -label "R0" -radix unsigned /risc8_core_tb/DUT/u_regfile/regs(0)
add wave -label "R1" -radix unsigned /risc8_core_tb/DUT/u_regfile/regs(1)
add wave -label "R2" -radix unsigned /risc8_core_tb/DUT/u_regfile/regs(2)
add wave -label "R3" -radix unsigned /risc8_core_tb/DUT/u_regfile/regs(3)
add wave -label "R4" -radix unsigned /risc8_core_tb/DUT/u_regfile/regs(4)
add wave -label "R5" -radix unsigned /risc8_core_tb/DUT/u_regfile/regs(5)
add wave -label "R6" -radix unsigned /risc8_core_tb/DUT/u_regfile/regs(6)
add wave -label "R7" -radix unsigned /risc8_core_tb/DUT/u_regfile/regs(7)

add wave -divider "=== DATA MEMORY ==="
add wave -label "MEM_Addr"  -radix unsigned /risc8_core_tb/DUT/mem_addr_reg
add wave -label "MEM_WData" -radix unsigned /risc8_core_tb/DUT/store_data_reg
add wave -label "MEM_RData" -radix unsigned /risc8_core_tb/DUT/mem_read_data

add wave -divider "=== DECODER ==="
add wave -label "Rd"     -radix unsigned /risc8_core_tb/DUT/rd
add wave -label "Rs1"    -radix unsigned /risc8_core_tb/DUT/rs1
add wave -label "Rs2"    -radix unsigned /risc8_core_tb/DUT/rs2
add wave -label "Imm6"   -radix decimal /risc8_core_tb/DUT/imm6
add wave -label "ImmExt" -radix decimal /risc8_core_tb/DUT/imm_ext
add wave -label "Target" -radix unsigned /risc8_core_tb/DUT/target

# ===================================================================
# Run Simulation
# ===================================================================
run -all

# Zoom to fit all signals
wave zoom full

# Print completion message
echo ""
echo "============================================"
echo "  Simulation complete. Check transcript"
echo "  for PASS/FAIL results."
echo "============================================"
echo ""
echo "Waveform Tips:"
echo "  - Zoom In:  Ctrl + Mouse Wheel Up"
echo "  - Zoom Out: Ctrl + Mouse Wheel Down"
echo "  - Zoom Fit: View > Zoom > Zoom Full"
echo "  - To restart: restart -f; run -all"
echo ""
