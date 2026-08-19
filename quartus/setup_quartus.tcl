# Quartus Prime Project Setup Script — 8-bit RISC Processor
# Usage: In Quartus → Tools → Tcl Scripts → Run this script
# OR: In Quartus Tcl Console: source setup_quartus.tcl

package require ::quartus::project

# Project settings
set PROJECT_NAME "risc8_core"
set TOP_LEVEL    "risc8_core"

# FPGA Device — Cyclone V (same as previous APB UART project)
# Change if your target board uses a different device.
#   Cyclone IV E: EP4CE115F29C7  (DE2-115 board)
#   Cyclone V:    5CSEMA5F31C6   (DE1-SoC board)
#   MAX 10:       10M50DAF484C7G (DE10-Lite board)
set DEVICE_PART  "5CGXFC7C6F23C6"
set DEVICE_FAMILY "Cyclone V"

# Create or open project
if {[project_exists $PROJECT_NAME]} {
    project_open $PROJECT_NAME
} else {
    project_new $PROJECT_NAME
}

# Set device
set_global_assignment -name FAMILY "$DEVICE_FAMILY"
set_global_assignment -name DEVICE $DEVICE_PART
set_global_assignment -name TOP_LEVEL_ENTITY $TOP_LEVEL

# Add RTL source files
set_global_assignment -name VERILOG_FILE ../rtl/program_counter.v
set_global_assignment -name VERILOG_FILE ../rtl/instruction_memory.v
set_global_assignment -name VERILOG_FILE ../rtl/instruction_register.v
set_global_assignment -name VERILOG_FILE ../rtl/decoder.v
set_global_assignment -name VERILOG_FILE ../rtl/register_file.v
set_global_assignment -name VERILOG_FILE ../rtl/alu.v
set_global_assignment -name VERILOG_FILE ../rtl/data_memory.v
set_global_assignment -name VERILOG_FILE ../rtl/control_unit.v
set_global_assignment -name VERILOG_FILE ../rtl/risc8_core.v

# Timing constraints
set_global_assignment -name SDC_FILE risc8_core.sdc

# Additional settings
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name MIN_CORE_JUNCTION_TEMP 0
set_global_assignment -name MAX_CORE_JUNCTION_TEMP 85
set_global_assignment -name ERROR_CHECK_FREQUENCY_DIVISOR 256

# Close and save project
project_close

puts ""
puts "============================================"
puts "  Quartus Project Created Successfully"
puts "============================================"
puts "  Project : $PROJECT_NAME"
puts "  Top     : $TOP_LEVEL"
puts "  Device  : $DEVICE_PART ($DEVICE_FAMILY)"
puts ""
puts "  Next Steps:"
puts "  1. Open $PROJECT_NAME.qpf in Quartus"
puts "  2. Processing > Start Compilation"
puts "  3. Tools > Netlist Viewers > RTL Viewer"
puts "  4. Tools > Netlist Viewers > Technology Map Viewer"
puts "  5. Compilation Report > Flow Summary"
puts "  6. Compilation Report > Timing Analyzer"
puts "============================================"
