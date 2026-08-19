# SDC Timing Constraints — 8-bit RISC Processor
# Target: 100 MHz clock

create_clock -name clk -period 10.000 [get_ports clk]

# Input/output delays (conservative estimates)
set_input_delay  -clock clk -max 2.0 [get_ports rst]
set_input_delay  -clock clk -min 0.5 [get_ports rst]
set_output_delay -clock clk -max 2.0 [get_ports halt_out]
set_output_delay -clock clk -min 0.5 [get_ports halt_out]
