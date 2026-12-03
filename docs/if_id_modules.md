# DLCD Pipelined MIPS — Pranaya's Completed Module Package

## Scope of this package
This package contains Pranaya's assigned modules:
1. Program Counter
2. Instruction Memory
3. Register File
4. Main Control Unit
5. IF/ID pipeline register

It is a subsystem, not the complete CPU. The complete processor requires the execution datapath, remaining pipeline registers, hazard/forwarding logic, and top-level integration from the other team members.

## Requirements
- Icarus Verilog (`iverilog`, `vvp`)
- Run commands from this folder.

## Compile and run tests
```bash
mkdir -p build
iverilog -g2012 -Wall -o build/tb_pranaya \
  program_counter.v instruction_memory.v register_file.v \
  control_unit.v if_id.v tb_pranaya_modules.v
vvp build/tb_pranaya
```
Expected final line:
`ALL PRANAYA MODULE TESTS PASSED`

The testbench writes `build/pranaya_modules.vcd`. If GTKWave is installed:
```bash
gtkwave build/pranaya_modules.vcd
```

## Module interface summary

### program_counter
Inputs: `clk`, `reset`, `pc_write`, `branch_taken`, `branch_target[31:0]`
Output: `pc[31:0]`
- Reset sets PC to 0.
- If `pc_write=0`, PC holds (stall).
- Otherwise it jumps to `branch_target` when `branch_taken=1`, else PC += 4.

### instruction_memory
Parameter: `DEPTH=256`, `INIT_FILE=""`
Input: `address[31:0]`
Output: `instruction[31:0]`
- Address is a byte address and must be word-aligned.
- Index uses `address[31:2]`.
- Program image can be loaded via `$readmemh`.

### register_file
Inputs: `clk`, `reset`, `reg_write`, `read_reg1[4:0]`, `read_reg2[4:0]`,
`write_reg[4:0]`, `write_data[31:0]`
Outputs: `read_data1[31:0]`, `read_data2[31:0]`
- Two asynchronous read ports, one synchronous write port.
- Register 0 always reads as zero and ignores writes.

### control_unit
Input: `opcode[5:0]`
Outputs: `reg_dst`, `alu_src`, `mem_to_reg`, `reg_write`, `mem_read`,
`mem_write`, `branch`, `alu_op[1:0]`
- `alu_op=00`: ADD (ADDI/address calculations)
- `alu_op=01`: SUB (BEQ comparison)
- `alu_op=10`: R-type ALU operation selected using `funct`

Supported opcodes:
- R-type `000000`
- LW `100011`
- SW `101011`
- ADDI `001000`
- BEQ `000100`

R-type funct codes expected by ALU control:
- ADD `100000`
- SUB `100010`
- AND `100100`
- OR `100101`
- SLT `101010`

### if_id
Inputs: `clk`, `reset`, `enable`, `flush`, `pc_in[31:0]`, `instruction_in[31:0]`
Outputs: `pc_out[31:0]`, `instruction_out[31:0]`
- Reset/flush writes a NOP (`32'd0`).
- `enable=0` holds values during a stall.

## Integration notes for the team
- Common datapath width: 32 bits.
- Register indices are 5 bits.
- PC is a byte address and increments by 4.
- Reset is active-high asynchronous.
- Use a common active-high clock/reset convention.
- All team members should agree on branch resolution stage and flush policy before final integration.
- `pc_write` and IF/ID `enable` must be driven consistently by the hazard/stall controller.
- This package uses standard MIPS encodings for the listed subset.

## Current verification coverage
The included testbench checks:
- PC reset, increment, and branch redirect
- Instruction memory read
- Register file read/write and R0 behavior
- LW, SW, and BEQ control decoding
- IF/ID load, hold, and flush
