# 5-Stage Pipelined MIPS Processor with Hazard Detection

A 32-bit, 5-stage pipelined MIPS processor (IF → ID → EX → MEM → WB) written in Verilog. It has a hazard detection unit, data forwarding, load-use stalling and branch flushing, and it is verified with self-checking testbenches in QuestaSim and Icarus Verilog.

## Features

- **Supported instructions:** R-type `ADD`, `SUB`, `AND`, `OR`, `SLT`; I-type `ADDI`, `LW`, `SW`, `BEQ`
- **Forwarding unit:** EX/MEM → EX and MEM/WB → EX forwarding for both ALU operands, plus a WB → ID bypass in the register read
- **Hazard detection:** a load-use hazard freezes the PC and IF/ID and inserts a bubble into ID/EX (one stall)
- **Branch handling:** BEQ is resolved in EX, and a taken branch flushes the two wrong-path instructions
- **Memory:** a 32 × 32-bit register file ($0 hardwired to zero) and byte-addressed data memory

## Repository layout

```
rtl/                 Verilog source for every module
  mips_pipeline.v    top-level integration of the full pipeline
tb/testbench.sv      self-checking integration testbench
tb/unit/             unit testbenches (ALU, memory, pipeline registers, hazards, forwarding, IF/ID)
questa/              QuestaSim scripts (compile.do, wave.do, unit_tests.do, ...)
programs/            test program / hex file
docs/                notes for each subsystem and test results
run_tests.sh         runs every testbench with Icarus Verilog
```

## Running the simulation

**QuestaSim** (run from the repo root, in the Transcript window):

```tcl
do questa/compile.do      # integration test
do questa/wave.do         # integration test with waveforms
do questa/unit_tests.do   # all unit tests
```

**Icarus Verilog** (free):

```bash
./run_tests.sh
```

## Verification

The integration testbench runs a program that covers arithmetic, memory, forwarding, a load-use stall, a taken branch and logic ops. It checks the final register and memory state:

```
R1=10 R2=20 R3=10 R4=20 R5=40
R6=0 R7=50 R9=10 R10=30 R11=1
Memory[0]=20, cycles=35, stalls=1, taken-branch cycles=1
PASS: integrated pipeline arithmetic, memory, forwarding, load-use stall, branch flush, AND/OR/SLT
```

All 9 unit testbenches pass as well.

## Team

| Member | Contribution |
|---|---|
| Pranaya | IF/ID stage: program counter, instruction memory, register file, control unit, IF/ID register |
| Parth | Execution datapath: ALU, ALU control, data memory, ID/EX, EX/MEM and MEM/WB registers |
| Prajwal | Hazard detection unit, forwarding unit and muxes, pipeline control |
| Nikithaa | Top-level integration (`mips_pipeline.v`), integration testbench and QuestaSim flow |
