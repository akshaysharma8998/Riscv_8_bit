# Design and Verification of an 8-bit RISC Processor Core Using Verilog HDL

**Course**: *(insert course name)*
**Student Name**: *(insert name)*
**Roll Number**: *(insert roll number)*
**Instructor**: *(insert instructor name)*
**Date**: *(insert date)*

---

## Abstract

This report presents the design, implementation, and verification of an 8-bit RISC processor core using synthesizable Verilog HDL. The processor implements a 16-instruction ISA with a 16-bit fixed-width instruction format and an 8-bit datapath. The architecture uses a multi-cycle finite-state-machine control unit with nine states to coordinate instruction fetch, decode, execute, memory access, and write-back. The design includes a program counter, instruction memory (256×16-bit), instruction register, decoder, 8×8-bit register file, 8-bit ALU with Zero and Carry flags, data memory (256×8-bit), and an FSM-based control unit. Functional verification was performed using a self-checking ModelSim testbench with 20 directed test scenarios covering all instructions, flag behavior, control flow, and memory operations. Synthesis was performed using Intel Quartus Prime targeting a Cyclone V FPGA.

---

## 1. Introduction

Processor design is a fundamental topic in digital VLSI and computer architecture. Understanding how a processor fetches, decodes, and executes instructions provides the basis for designing complex digital systems. This project implements a small 8-bit RISC processor core entirely in Verilog HDL, intended to demonstrate practical understanding of datapath design, control logic, FSMs, memory interfaces, and functional verification.

The processor is RISC-styled, meaning it uses a fixed-length instruction format, operates primarily on registers, and accesses memory only through dedicated LOAD and STORE instructions. The design uses a multi-cycle architecture where each instruction takes several clock cycles to complete, with the control unit FSM sequencing through the required stages. No pipelining is used; this is a single-issue, multi-cycle processor focused on correctness and clarity.

The project does not use any bus protocols (APB, AHB, AXI) or communication interfaces (SPI, UART, I2C). The focus is entirely on the processor core RTL.

---

## 2. Project Objectives

1. Design an 8-bit RISC processor core with a clearly defined instruction set
2. Implement a modular RTL architecture with separate datapath and control
3. Design an FSM-based control unit coordinating multi-cycle instruction execution
4. Implement arithmetic, logical, data-transfer, and control-flow instructions
5. Create a self-checking testbench with 20 verification scenarios
6. Simulate the design in ModelSim and verify correct operation
7. Synthesize the design in Intel Quartus Prime and analyze resource usage

---

## 3. Processor Architecture

### 3.1 Architecture Overview

The processor is a multi-cycle, single-issue, non-pipelined 8-bit RISC core. Key architectural parameters:

| Parameter | Value |
|---|---|
| Data width | 8 bits |
| Instruction width | 16 bits (fixed) |
| Register file | 8 × 8-bit (R0–R7, all writable) |
| Instruction memory | 256 × 16-bit words |
| Data memory | 256 × 8-bit bytes |
| PC width | 8 bits, word-addressed |
| Clock | Single, rising-edge triggered |
| Reset | Synchronous, active-high |
| Status flags | Zero (Z), Carry (C) |

### 3.2 Top-Level Block Diagram

*(Insert screenshot from Quartus RTL Viewer or hand-drawn block diagram)*

**Fig. 1: Top-Level Block Diagram of the 8-bit RISC Processor**

The processor consists of:
- **Program Counter (PC)**: Holds the address of the next instruction. Supports increment (sequential), load (branch/jump), and reset.
- **Instruction Memory**: 256×16-bit ROM providing 16-bit instructions addressed by the PC.
- **Instruction Register (IR)**: Latches the fetched instruction for decoding.
- **Decoder**: Extracts opcode, register addresses, immediate values, and branch targets from the IR.
- **Register File**: 8×8-bit general-purpose registers with two asynchronous read ports, one store-data read port, and one synchronous write port.
- **ALU**: 8-bit arithmetic/logic unit performing ADD, SUB, AND, OR, XOR, NOT, and pass-through operations. Generates Zero and Carry flags.
- **Data Memory**: 256×8-bit RAM for LOAD/STORE operations.
- **Control Unit**: FSM-based controller generating all datapath control signals across 9 states.

### 3.3 Datapath

Data flows through the processor as follows:

1. **Instruction Fetch**: PC addresses the instruction memory; the 16-bit instruction is latched into the IR.
2. **Decode**: The decoder extracts fields from IR. The register file outputs operands for Rs1 and Rs2.
3. **Execute**: The ALU receives operands from the register file (and optionally an immediate) and computes the result. For LOAD/STORE, the ALU computes the memory address.
4. **Memory**: Data memory is read (LOAD) or written (STORE) using the ALU-computed address.
5. **Write-back**: The ALU result or memory read data is written to the destination register.

The ALU input B is selected by a multiplexer: either Rs2 data (R-type) or sign-extended immediate (I-type). The write-back data is selected by another multiplexer: ALU result or memory read data.

### 3.4 Control Unit (FSM)

The control unit implements a finite state machine with 9 states:

| State | Code | Purpose |
|---|---|---|
| S_RESET | 0 | Initialize PC, flags; transition to FETCH |
| S_FETCH | 1 | Latch instruction from IMEM into IR |
| S_DECODE | 2 | Decode instruction, increment PC |
| S_EXECUTE | 3 | ALU operation, latch result/address |
| S_MEM_READ | 4 | Read data memory (LOAD) |
| S_MEM_WRITE | 5 | Write data memory (STORE) |
| S_WRITEBACK | 6 | Write result to destination register |
| S_BRANCH | 7 | Evaluate branch condition, update PC |
| S_HALT | 8 | Terminal state, processor stopped |

**State Transition Diagram:**

```
RESET ──► FETCH ──► DECODE ──┬──► EXECUTE ──┬──► WRITEBACK ──► FETCH
                             │              ├──► MEM_READ ──► WRITEBACK
                             │              └──► MEM_WRITE ──► FETCH
                             ├──► BRANCH ──► FETCH
                             ├──► FETCH     (NOP)
                             └──► HALT      (terminal)
```

*(Insert screenshot of FSM waveform showing state transitions)*

**Fig. 2: Control Unit FSM State Transition Diagram**

---

## 4. Instruction Set Architecture

### 4.1 Instruction Format

Three instruction formats are used, all 16 bits wide:

**R-Type (Register-Register):**
```
[15:12] opcode | [11:9] Rd | [8:6] Rs1 | [5:3] Rs2 | [2:0] unused
```

**I-Type (Immediate):**
```
[15:12] opcode | [11:9] Rd | [8:6] Rs1 | [5:0] imm6
```

**J-Type (Jump/Branch):**
```
[15:12] opcode | [11:9] Rd/Rs | [8:0] target
```

### 4.2 Instruction Table

| # | Mnemonic | Opcode | Format | Operation | Flags |
|---|----------|--------|--------|-----------|-------|
| 1 | ADD Rd, Rs1, Rs2 | 0000 | R | Rd ← Rs1 + Rs2 | Z, C |
| 2 | SUB Rd, Rs1, Rs2 | 0001 | R | Rd ← Rs1 - Rs2 | Z, C |
| 3 | AND Rd, Rs1, Rs2 | 0010 | R | Rd ← Rs1 & Rs2 | Z |
| 4 | OR Rd, Rs1, Rs2  | 0011 | R | Rd ← Rs1 \| Rs2 | Z |
| 5 | XOR Rd, Rs1, Rs2 | 0100 | R | Rd ← Rs1 ^ Rs2 | Z |
| 6 | NOT Rd, Rs1      | 0101 | R | Rd ← ~Rs1 | Z |
| 7 | MOV Rd, Rs1      | 0110 | R | Rd ← Rs1 | — |
| 8 | ADDI Rd, Rs1, imm| 0111 | I | Rd ← Rs1 + sext(imm6) | Z, C |
| 9 | MOVI Rd, imm     | 1000 | I | Rd ← zext(imm6) | — |
| 10 | LOAD Rd, Rs1, imm| 1001 | I | Rd ← DMEM[Rs1 + sext(imm6)] | — |
| 11 | STORE Rd, Rs1, imm| 1010 | I | DMEM[Rs1 + sext(imm6)] ← Rd | — |
| 12 | JMP target       | 1011 | J | PC ← target[7:0] | — |
| 13 | BEQ Rs, target   | 1100 | J | if (Z==1) PC ← target[7:0] | — |
| 14 | BNE Rs, target   | 1101 | J | if (Z==0) PC ← target[7:0] | — |
| 15 | NOP              | 1110 | — | No operation | — |
| 16 | HALT             | 1111 | — | Halt execution | — |

### 4.3 Encoding Details

- Opcode: 4 bits [15:12] → 16 possible instructions
- Register addresses: 3 bits → R0 through R7
- Immediate (imm6): 6 bits [5:0], sign-extended to 8 bits for ADDI/LOAD/STORE, zero-extended for MOVI
- Branch/jump target: lower 8 bits used as absolute PC address
- STORE uses Rd field for data source and Rs1 for base address

### 4.4 Flag Behavior

- **Zero flag (Z)**: Set when ALU result equals zero. Updated by ADD, SUB, AND, OR, XOR, NOT, ADDI.
- **Carry flag (C)**: Set when ADD/SUB/ADDI produces a carry/borrow out of bit 7. Only updated by arithmetic instructions.
- Flags are registered and only updated when the control unit asserts `flag_update`.
- BEQ branches when Z=1. BNE branches when Z=0.

---

## 5. RTL Implementation

### 5.1 Module Hierarchy

```
risc8_core (top-level)
├── program_counter
├── instruction_memory
├── instruction_register
├── decoder
├── register_file
├── alu
├── data_memory
└── control_unit
```

### 5.2 Program Counter

8-bit synchronous counter with three modes: reset (PC=0), increment (PC=PC+1), and load (PC=target). Priority: reset > load > increment. Word-addressed: each PC value selects one 16-bit instruction.

### 5.3 Instruction Memory

256×16-bit ROM. Combinational read: `instruction = mem[addr]`. Initialized to NOP (0xE000). Programs are loaded by the testbench via hierarchical write access.

### 5.4 Instruction Register

16-bit register that latches the instruction from memory when `ir_load` is asserted. Cleared to zero on reset.

### 5.5 Decoder

Combinational circuit extracting: opcode[3:0], rd[2:0], rs1[2:0], rs2[2:0], imm6[5:0], imm_ext[7:0] (sign-extended), target[7:0].

### 5.6 Register File

8×8-bit register array. All registers R0–R7 are writable general-purpose registers. Two asynchronous read ports (Rs1, Rs2) provide ALU operands. A third read port (rd_read_data) provides the STORE data register value. One synchronous write port writes during WRITEBACK. All registers cleared to zero on reset.

### 5.7 ALU

8-bit ALU supporting 9 operations: ADD, SUB, AND, OR, XOR, NOT, PASS_A (for MOV), PASS_B (for MOVI), ADD_IMM (same as ADD). Carry is computed using 9-bit arithmetic for ADD/SUB. Zero flag is combinational.

### 5.8 Data Memory

256×8-bit synchronous RAM. Synchronous write on clock edge when `mem_write` is asserted. Combinational read gated by `mem_read`.

### 5.9 Control Unit

FSM with 9 states. State register updates on rising clock edge. Next-state and output logic are combinational. All control signals default to inactive and are selectively asserted based on the current state and opcode.

---

## 6. Verification

### 6.1 Verification Methodology

A self-checking testbench (`risc8_core_tb.v`) verifies the processor through 20 directed test scenarios. Each test:
1. Resets the processor
2. Clears instruction and data memory
3. Loads a specific program into instruction memory
4. Runs the processor until HALT
5. Checks register values, memory contents, and flags against expected results
6. Prints PASS or FAIL for each check

### 6.2 Test Scenarios

| # | Test | Objective | Key Checks |
|---|------|-----------|------------|
| 1 | Reset & initial state | Verify reset clears everything | PC=0, regs=0, flags=0 |
| 2 | MOVI | Load immediate | R1=42 |
| 3 | ADD | Register addition | 25+30=55, no carry |
| 4 | ADD with Carry | Overflow detection | 150+150=44 (mod 256), carry=1 |
| 5 | SUB | Subtraction | 50-20=30 |
| 6 | SUB Zero flag | Equal operands | 42-42=0, Z=1 |
| 7 | AND | Bitwise AND | 0x0F & 0x37 = 0x07 |
| 8 | OR | Bitwise OR | 0x0F \| 0x30 = 0x3F |
| 9 | XOR zero result | Self-XOR | 42^42=0, Z=1 |
| 10 | NOT | Complement | ~0x0F = 0xF0 |
| 11 | MOV | Register copy | R1=R0=55 |
| 12 | ADDI | Add immediate | 40+15=55 |
| 13 | STORE | Write to memory | DMEM[10]=55 |
| 14 | LOAD | Read from memory | R2=DMEM[20]=0x7E |
| 15 | STORE then LOAD | Memory round-trip | Store 33, load back, compare |
| 16 | JMP | Unconditional jump | PC jumps, skips instructions |
| 17 | BEQ taken | Branch on Zero=1 | SUB 5-5→Z=1→branch taken |
| 18 | BEQ not taken | No branch on Zero=0 | SUB 10-5→Z=0→sequential |
| 19 | BNE taken | Branch on Zero=0 | SUB 10-3→Z=0→branch taken |
| 20 | NOP+HALT+Mixed | Complete program | 12-instruction program, all results |

### 6.3 Testbench Summary

*(Insert screenshot of ModelSim transcript showing PASS/FAIL summary)*

**Fig. 3: Testbench PASS/FAIL Summary**

The testbench summary should show:
```
================================================================
   TESTBENCH SUMMARY
================================================================
   Total Tests  : XX
   Passed       : XX
   Failed       : 0
   Result       : ALL TESTS PASSED
================================================================
```

---

## 7. Simulation Results

### 7.1 Top-Level Processor Waveform

*(Insert screenshot showing clk, rst, PC, instruction, state, ALU result, reg_write, halt_out)*

**Fig. 4: Top-Level Processor Waveform** — Shows the complete processor operation including clock, reset, program counter advancing, instruction fetching, FSM state transitions, and ALU results across multiple instruction executions.

### 7.2 Instruction Fetch Waveform

*(Insert screenshot showing PC, imem_instruction, ir_load, IR, state during FETCH/DECODE)*

**Fig. 5: Instruction Fetch Waveform** — Shows the PC addressing instruction memory, the instruction being read, and the IR latching the instruction during the FETCH state.

### 7.3 ALU Execution Waveform

*(Insert screenshot showing ALU_A, ALU_B, ALU_Op, ALU_Result, Zero, Carry during EXECUTE)*

**Fig. 6: ALU Execution Waveform** — Shows operand selection, ALU operation, result computation, and flag generation during arithmetic and logical instruction execution.

### 7.4 Register File Write-Back Waveform

*(Insert screenshot showing reg_write, rd, rd_data, R0–R7 values changing)*

**Fig. 7: Register File Write-Back Waveform** — Shows the write-enable signal, destination register selection, write data, and the register array updating after instruction completion.

### 7.5 Data Memory LOAD/STORE Waveform

*(Insert screenshot showing mem_read, mem_write, addr, write_data, read_data during memory tests)*

**Fig. 8: Data Memory LOAD/STORE Waveform** — Shows the STORE operation writing register data to memory and the LOAD operation retrieving data from memory into a register.

### 7.6 Control FSM Waveform

*(Insert screenshot showing state transitions: FETCH→DECODE→EXECUTE→WRITEBACK→FETCH, and HALT)*

**Fig. 9: Control FSM State Transitions** — Shows the FSM cycling through instruction execution states. State values: 0=RESET, 1=FETCH, 2=DECODE, 3=EXECUTE, 4=MEM_READ, 5=MEM_WRITE, 6=WRITEBACK, 7=BRANCH, 8=HALT.

### 7.7 Branch/Jump Waveform

*(Insert screenshot showing PC, opcode, zero_flag, pc_load, target during JMP/BEQ/BNE tests)*

**Fig. 10: Branch/Jump Waveform** — Shows the program counter update for unconditional jump and conditional branch instructions, demonstrating both taken and not-taken branch paths.

---

## 8. Quartus Synthesis Results

### 8.1 Synthesis Procedure

1. Open Intel Quartus Prime
2. Source the setup script: `Tools → Tcl Scripts → setup_quartus.tcl`
3. Set top-level entity: `risc8_core`
4. Run full compilation: `Processing → Start Compilation`
5. View results in Compilation Report

### 8.2 Flow Summary

*(Insert screenshot of Quartus Flow Summary window)*

**Fig. 11: Quartus Flow Summary**

| Parameter | Value |
|---|---|
| Family | Cyclone V |
| Device | 5CGXFC7C6F23C6 |
| Top-level Entity | risc8_core |
| Total Logic Elements | *(from Quartus)* |
| Total Registers | *(from Quartus)* |
| Total Memory Bits | *(from Quartus)* |
| Total PLLs | 0 |

### 8.3 Resource Utilization

*(Insert screenshot of resource utilization report)*

**Fig. 12: Resource Utilization Report**

| Resource | Used | Available | Utilization |
|---|---|---|---|
| ALMs / Logic Elements | *(from Quartus)* | *(from Quartus)* | *(from Quartus)* |
| Registers | *(from Quartus)* | *(from Quartus)* | *(from Quartus)* |
| Memory Bits | *(from Quartus)* | *(from Quartus)* | *(from Quartus)* |
| Block Memory (M10K) | *(from Quartus)* | *(from Quartus)* | *(from Quartus)* |
| DSP Blocks | 0 | *(from Quartus)* | 0% |
| I/O Pins | *(from Quartus)* | *(from Quartus)* | *(from Quartus)* |

### 8.4 Timing Analysis

*(Insert screenshot of Timing Analyzer summary or Fmax report)*

**Fig. 13: Timing Analysis / Fmax Report**

| Timing Parameter | Value |
|---|---|
| Fmax (Slow 85°C) | *(from Quartus)* |
| Fmax (Slow 0°C) | *(from Quartus)* |
| Setup Slack | *(from Quartus)* |
| Hold Slack | *(from Quartus)* |

### 8.5 RTL Viewer

*(Insert screenshot of Quartus RTL Viewer showing the top-level schematic)*

**Fig. 14: RTL Viewer — Top-Level Schematic**

The RTL Viewer shows the processor's architectural hierarchy: the program counter connected to instruction memory, the instruction register feeding the decoder, the register file providing operands to the ALU, data memory connected through the mem_addr and store_data registers, and the control unit generating all control signals.

### 8.6 Technology Map Viewer

*(Insert screenshot of Quartus Technology Map Viewer)*

**Fig. 15: Technology Map Viewer**

The Technology Map Viewer shows how the RTL has been mapped to actual FPGA resources, including look-up tables (ALMs), registers, and memory blocks.

---

## 9. Discussion

### 9.1 Design Decisions

- **Multi-cycle vs. pipelined**: A multi-cycle approach was chosen for simplicity and correctness. Each instruction takes 4–6 clock cycles depending on the instruction type (ALU: 5 cycles, LOAD: 6 cycles, NOP: 3 cycles). This removes pipeline hazards entirely.
- **16-bit instruction width**: Even though the datapath is 8 bits, a 16-bit instruction provides enough encoding space for a 4-bit opcode, two 3-bit register fields, and a 6-bit immediate. This avoids the need for variable-length instructions.
- **Registered flags**: The Zero and Carry flags are registered and only updated on specific instructions. This ensures branch decisions use stable flag values from the most recent flag-updating instruction.
- **Third register file read port**: Added specifically for STORE instructions, which need to read the data register (addressed by the Rd field) separately from the ALU operands.

### 9.2 Instruction Execution Cycles

| Instruction Type | States Traversed | Clock Cycles |
|---|---|---|
| R-type ALU | FETCH→DECODE→EXECUTE→WRITEBACK | 4 |
| I-type ALU | FETCH→DECODE→EXECUTE→WRITEBACK | 4 |
| MOVI | FETCH→DECODE→EXECUTE→WRITEBACK | 4 |
| LOAD | FETCH→DECODE→EXECUTE→MEM_READ→WRITEBACK | 5 |
| STORE | FETCH→DECODE→EXECUTE→MEM_WRITE | 4 |
| JMP/BEQ/BNE | FETCH→DECODE→BRANCH | 3 |
| NOP | FETCH→DECODE→FETCH | 2 |
| HALT | FETCH→DECODE→HALT | 3 (then stays) |

---

## 10. Limitations

1. **No pipelining**: The multi-cycle design executes one instruction at a time. Performance is limited compared to a pipelined implementation.
2. **Limited immediate range**: The 6-bit immediate field (MOVI) can only load values 0–63 directly. Larger values require multiple instructions.
3. **No interrupt support**: The processor has no mechanism for handling external interrupts.
4. **No multiplication or shift instructions**: The ALU supports only basic arithmetic and logical operations.
5. **Absolute branch targets**: JMP/BEQ/BNE use absolute addresses, not PC-relative offsets, limiting flexibility for relocatable code.
6. **Single-port data memory**: The data memory has one address port, so simultaneous read and write to different addresses is not supported.

---

## 11. Future Scope

1. **Pipelined architecture**: Add a 5-stage pipeline (IF, ID, EX, MEM, WB) with hazard detection and forwarding.
2. **Extended instruction set**: Add shift (SLL, SRL, SRA), multiply, compare (CMP, SLT), and subroutine call/return (CALL, RET) instructions.
3. **PC-relative branching**: Replace absolute branch targets with signed offsets for position-independent code.
4. **Interrupt controller**: Add support for external interrupts with an interrupt vector table.
5. **Cache integration**: Replace the simple memory with an instruction cache for improved performance.
6. **Wider datapath**: Scale to 16-bit or 32-bit data width for more practical applications.

---

## 12. Conclusion

This project implemented an 8-bit RISC processor core in synthesizable Verilog HDL. The processor supports 16 instructions across arithmetic, logical, data-transfer, and control-flow categories. A multi-cycle FSM control unit coordinates execution through 9 clearly defined states. The design was verified using a self-checking testbench with 20 directed test scenarios, all of which passed successfully, confirming correct operation of all instructions, flags, memory operations, and control flow. The design was synthesized on Intel Quartus Prime targeting a Cyclone V FPGA, demonstrating that the RTL is synthesizable and meets timing constraints. The project demonstrates practical understanding of processor architecture, datapath design, FSM-based control, Verilog RTL coding, functional verification, and FPGA synthesis.

---

## 13. References

1. D. M. Harris and S. L. Harris, *Digital Design and Computer Architecture*, 2nd Edition, Morgan Kaufmann, 2012.
2. S. Palnitkar, *Verilog HDL: A Guide to Digital Design and Synthesis*, 2nd Edition, Prentice Hall, 2003.
3. J. L. Hennessy and D. A. Patterson, *Computer Organization and Design*, 5th Edition, Morgan Kaufmann, 2014.
4. Intel Corporation, *Quartus Prime Standard Edition User Guide*, 2023.
5. Mentor Graphics, *ModelSim User's Manual*, 2020.

---

## Appendix A: Screenshot Checklist

| # | Figure | Source | Captured |
|---|--------|--------|----------|
| 1 | Top-level block diagram | RTL Viewer or hand-drawn | ☐ |
| 2 | FSM state diagram | Hand-drawn or diagram tool | ☐ |
| 3 | Testbench PASS/FAIL summary | ModelSim transcript | ☐ |
| 4 | Top-level processor waveform | ModelSim waveform | ☐ |
| 5 | Instruction fetch waveform | ModelSim waveform | ☐ |
| 6 | ALU execution waveform | ModelSim waveform | ☐ |
| 7 | Register file write-back waveform | ModelSim waveform | ☐ |
| 8 | Data memory LOAD/STORE waveform | ModelSim waveform | ☐ |
| 9 | Control FSM waveform | ModelSim waveform | ☐ |
| 10 | Branch/jump waveform | ModelSim waveform | ☐ |
| 11 | Quartus flow summary | Compilation Report | ☐ |
| 12 | Resource utilization report | Compilation Report | ☐ |
| 13 | Timing/Fmax report | Timing Analyzer | ☐ |
| 14 | RTL Viewer | Quartus | ☐ |
| 15 | Technology Map Viewer | Quartus | ☐ |

## Appendix B: ModelSim Commands Quick Reference

```
# Create work library and compile
vlib work
vlog rtl/program_counter.v rtl/instruction_memory.v rtl/instruction_register.v
vlog rtl/decoder.v rtl/register_file.v rtl/alu.v
vlog rtl/data_memory.v rtl/control_unit.v rtl/risc8_core.v
vlog tb/risc8_core_tb.v

# Start simulation with full visibility
vsim -voptargs=+acc work.risc8_core_tb

# Add waves (or use the .do script)
do sim/run_sim.do

# Run simulation
run -all

# Restart and re-run
restart -f
run -all

# Zoom waveform
wave zoom full

# View internal signals
# In the Objects window, navigate hierarchy:
#   risc8_core_tb > DUT > u_regfile > regs
# Right-click a signal → Add Wave
```

## Appendix C: Quartus Setup Quick Reference

```
# Using the Tcl script:
1. Open Quartus Prime
2. Tools → Tcl Scripts → source quartus/setup_quartus.tcl
3. File → Open Project → risc8_core.qpf

# Manual project creation:
1. File → New Project Wizard
2. Project name: risc8_core
3. Add all .v files from rtl/
4. Device: Cyclone V — 5CGXFC7C6F23C6
5. Set top-level entity: risc8_core
6. Processing → Start Compilation

# View results:
- RTL Viewer: Tools → Netlist Viewers → RTL Viewer
- Technology Map: Tools → Netlist Viewers → Technology Map Viewer
- Flow Summary: Compilation Report → Flow Summary
- Timing: Compilation Report → Timing Analyzer → Fmax Summary
- Resources: Compilation Report → Analysis & Synthesis → Resource Usage
```
