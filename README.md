# 8-bit RISC Processor Core — Verilog RTL Design

An 8-bit RISC processor core designed in synthesizable Verilog HDL with a self-checking testbench, ModelSim simulation script, and Intel Quartus Prime synthesis setup.

## Architecture

- **Data width**: 8-bit
- **Instruction width**: 16-bit (fixed)
- **Register file**: 8 × 8-bit (R0–R7, all writable)
- **Instruction memory**: 256 × 16-bit words
- **Data memory**: 256 × 8-bit bytes
- **Control**: Multi-cycle FSM (9 states)
- **ISA**: 16 instructions (ADD, SUB, AND, OR, XOR, NOT, MOV, ADDI, MOVI, LOAD, STORE, JMP, BEQ, BNE, NOP, HALT)

## Project Structure

```
riscv_8_bit/
├── rtl/
│   ├── program_counter.v      — 8-bit synchronous program counter
│   ├── instruction_memory.v   — 256×16-bit instruction ROM
│   ├── instruction_register.v — 16-bit instruction latch
│   ├── decoder.v              — Instruction field decoder
│   ├── register_file.v        — 8×8-bit register file (3 read + 1 write port)
│   ├── alu.v                  — 8-bit ALU (9 operations, Zero/Carry flags)
│   ├── data_memory.v          — 256×8-bit data RAM
│   ├── control_unit.v         — FSM control unit (9 states)
│   └── risc8_core.v           — Top-level processor integration
├── tb/
│   └── risc8_core_tb.v        — Self-checking testbench (20 scenarios)
├── sim/
│   └── run_sim.do             — ModelSim automation script
├── quartus/
│   ├── setup_quartus.tcl      — Quartus project setup script
│   └── risc8_core.sdc         — Timing constraints (100 MHz)
├── docs/
│   └── report_template.md     — Project report template
└── README.md
```

## ModelSim Simulation

1. Open ModelSim
2. `File → Change Directory` → navigate to `sim/`
3. In the transcript: `do run_sim.do`
4. Check transcript for `ALL TESTS PASSED`
5. Examine waveforms and capture screenshots for the report

### Manual Commands
```
vlib work
vlog ../rtl/*.v ../tb/risc8_core_tb.v
vsim -voptargs=+acc work.risc8_core_tb
run -all
```

## Quartus Synthesis

1. Open Intel Quartus Prime
2. `Tools → Tcl Scripts` → source `quartus/setup_quartus.tcl`
3. `Processing → Start Compilation`
4. View: RTL Viewer, Technology Map, Flow Summary, Timing Analyzer
5. Capture screenshots for the report

**Target Device**: Cyclone V `5CGXFC7C6F23C6`

## Instruction Set

| Mnemonic | Opcode | Format | Operation |
|----------|--------|--------|-----------|
| ADD Rd,Rs1,Rs2 | 0000 | R | Rd ← Rs1 + Rs2 |
| SUB Rd,Rs1,Rs2 | 0001 | R | Rd ← Rs1 - Rs2 |
| AND Rd,Rs1,Rs2 | 0010 | R | Rd ← Rs1 & Rs2 |
| OR  Rd,Rs1,Rs2 | 0011 | R | Rd ← Rs1 \| Rs2 |
| XOR Rd,Rs1,Rs2 | 0100 | R | Rd ← Rs1 ^ Rs2 |
| NOT Rd,Rs1     | 0101 | R | Rd ← ~Rs1 |
| MOV Rd,Rs1     | 0110 | R | Rd ← Rs1 |
| ADDI Rd,Rs1,imm| 0111 | I | Rd ← Rs1 + sext(imm6) |
| MOVI Rd,imm    | 1000 | I | Rd ← zext(imm6) |
| LOAD Rd,Rs1,imm| 1001 | I | Rd ← DMEM[Rs1 + sext(imm6)] |
| STORE Rd,Rs1,imm| 1010 | I | DMEM[Rs1 + sext(imm6)] ← Rd |
| JMP target     | 1011 | J | PC ← target[7:0] |
| BEQ Rs,target  | 1100 | J | if(Z==1) PC ← target[7:0] |
| BNE Rs,target  | 1101 | J | if(Z==0) PC ← target[7:0] |
| NOP            | 1110 | — | No operation |
| HALT           | 1111 | — | Stop execution |
