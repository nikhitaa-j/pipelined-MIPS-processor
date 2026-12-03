# Nikithaa — MIPS Pipeline Integration Package

This package integrates the supplied modules from Pranaya, Parth, and Prajwal.
Target: Verilog 5-stage MIPS subset, simulated with QuestaSim.

## Files
- `rtl/mips_pipeline.v`: top-level integration (Nikithaa)
- `tb/testbench.sv`: self-checking integration testbench
- `rtl/`: the teammates' RTL modules, copied into one source directory
- `programs/`: notes / optional program files

## Supported instructions
R-type: ADD, SUB, AND, OR, SLT
I-type: ADDI, LW, SW, BEQ

## Important integration adjustment
Parth's `id_ex.v` did not originally retain the R-type `funct` field. The top-level needs this field in EX to select the ALU operation, so `funct_in` and `funct_out` were added to `id_ex.v`. Existing named-port instantiations may omit these new ports if they do not use them; this integrated top connects them.

## Run in QuestaSim
Open QuestaSim and set the working directory to this package's root directory. In the Transcript run:

```tcl
do questa/compile.do
```

For a GUI waveform session instead:
```tcl
do questa/wave.do
```

The testbench loads a small program directly into the instruction-memory array, so it does not depend on a `readmemh` path.

## Expected result
The testbench checks:
- R1=10, R2=20, R3=10
- SW then LW at byte address 0 gives R4=20
- load-use dependency gives R5=40 after a stall
- taken BEQ flushes both wrong-path writes to R6
- target instruction writes R7=50
- AND gives R9=10, OR gives R10=30, SLT gives R11=1
- data memory word 0 is 20

The testbench is self-checking and calls `$fatal` on a failed check. Do not report a PASS unless QuestaSim actually runs it and prints the PASS line.

## Waveform signals to add
`clk`, `reset`, `dut.pc`, `dut.if_id_instruction`, `dut.id_ex_rs`, `dut.id_ex_rt`,
`dut.forward_a`, `dut.forward_b`, `dut.load_use_stall`, `dut.pc_write`,
`dut.if_id_write`, `dut.if_id_flush`, `dut.id_ex_flush`, `dut.alu_result`,
`dut.ex_mem_write_reg`, `dut.mem_wb_write_reg`, `dut.mem_wb_write_data`,
`dut.u_regfile.regs[1]`, `dut.u_regfile.regs[2]`, `dut.u_regfile.regs[5]`.

## Integration assumptions
- Branch is resolved in EX.
- Data memory is byte-addressed; address bits `[9:2]` select a word.
- Load-use stalls freeze PC and IF/ID and flush ID/EX.
- EX/MEM forwarding is disabled for loads because its ALU result is the address, not loaded data.
- A WB-to-ID bypass is included in `mips_pipeline.v` to avoid stale same-cycle register reads.
