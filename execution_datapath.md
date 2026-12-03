# Parth — Execution Datapath: ALU, Memory & Write-Back

This package completes the work shown in Parth's assignment card for the group's **32-bit 5-stage pipelined MIPS processor**. It was designed to match the conventions used by the two supplied teammate packages.

## Completed responsibilities

- ALU for arithmetic and logical operations.
- ALU control.
- 16-bit immediate sign extension.
- Data memory for `LW` and `SW`.
- `ID/EX`, `EX/MEM`, and `MEM/WB` pipeline registers.
- Write-back selection and register-write outputs.
- Self-checking unit tests for ALU and memory.
- Additional tests for pipeline registers and the complete execution/memory/write-back path.

Supported ISA subset: `ADD`, `SUB`, `AND`, `OR`, `SLT`, `ADDI`, `LW`, `SW`, `BEQ`.

## Production files requested in the assignment

| File | Purpose |
|---|---|
| `rtl/alu.v` | 32-bit ADD/SUB/AND/OR/signed-SLT + zero flag |
| `rtl/alu_control.v` | Converts teammate control unit's `alu_op` + funct to ALU control |
| `rtl/data_memory.v` | 256 x 32-bit word memory; combinational read, clocked write |
| `rtl/id_ex.v` | ID/EX pipeline register; also performs 16→32-bit sign extension and bubble flush |
| `rtl/ex_mem.v` | EX/MEM register for result, forwarded store data, destination and controls |
| `rtl/mem_wb.v` | MEM/WB register + final write-back mux and register-write outputs |

## Integration contract with the teammate modules

The supplied control unit uses:

- `alu_op=00` → ADD for `LW`, `SW`, `ADDI`
- `alu_op=01` → SUB for `BEQ`
- `alu_op=10` → decode R-type `funct`

The hazard/forwarding package uses:

- `forward=00` → ID/EX value
- `forward=01` → final MEM/WB write-back value
- `forward=10` → EX/MEM ALU result

So the EX-stage wiring should be:

```verilog
wire [31:0] alu_operand_a = forwarded_rs;
wire [31:0] alu_operand_b = id_ex_alu_src ? id_ex_immediate : forwarded_rt;
wire [4:0]  ex_write_reg  = id_ex_reg_dst ? id_ex_rd : id_ex_rt;

alu_control ac (
    .alu_op(id_ex_alu_op),
    .funct(id_ex_immediate[5:0]),
    .alu_control_out(alu_ctrl)
);

alu alu0 (
    .a(alu_operand_a), .b(alu_operand_b),
    .alu_control(alu_ctrl), .result(alu_result), .zero(alu_zero)
);

// SW must store the forwarded rt value, NOT alu_operand_b.
// Pass forwarded_rt into ex_mem.store_data_in.

wire branch_taken_ex = id_ex_branch && (forwarded_rs == forwarded_rt);
wire [31:0] branch_target_ex = id_ex_pc_plus4 + (id_ex_immediate << 2);
```

Connect the hazard package's `id_ex_flush` directly to `id_ex.flush`. On a load-use stall this inserts a bubble while the older load advances. A taken BEQ also flushes ID/EX through the same signal.

### EX/MEM signals expected by forwarding

Use:

```text
ex_mem.write_reg_out  -> forwarding_unit.mem_write_reg
ex_mem.reg_write_out  -> forwarding_unit.mem_reg_write
ex_mem.mem_read_out   -> forwarding_unit.mem_mem_read
ex_mem.alu_result_out -> forwarding_mux.ex_mem_alu_result
```

### MEM/WB signals expected by forwarding and register file

Use:

```text
mem_wb.wb_write_data -> forwarding_mux.mem_wb_write_data
mem_wb.wb_write_reg  -> forwarding_unit.wb_write_reg AND register_file.write_reg
mem_wb.wb_reg_write  -> forwarding_unit.wb_reg_write AND register_file.reg_write
mem_wb.wb_write_data -> register_file.write_data
```

This is the required write-back selection/register-write logic: for `LW`, `wb_write_data` is memory data; otherwise it is the ALU result.

## Run on macOS with Icarus Verilog

From this folder:

```bash
brew install icarus-verilog
./run_iverilog.sh
```

Expected final line:

```text
ALL PARTH TESTBENCHES PASSED
```

The script runs:

1. `tb_alu` — ALU + ALU-control operations and zero flag.
2. `tb_data_memory` — `SW`, `LW`, address separation and read gating.
3. `tb_pipeline_registers` — sign extension, ID/EX flush, EX/MEM propagation and both WB mux choices.
4. `tb_execution_datapath` — end-to-end decoded-data checks for ADDI, SW→LW, R-type SUB and BEQ EX calculations.

## View waveforms on macOS

Each test writes a VCD into `build/`. If GTKWave is installed:

```bash
brew install --cask gtkwave
gtkwave build/tb_execution_datapath.vcd
```

## Run in QuestaSim / ModelSim

Change directory to this package, then in the Transcript:

```tcl
do questa/run_all.do
```

For the integrated execution waveform in the GUI:

```tcl
do questa/view_execution.do
```

## Notes for final group integration

- The data memory uses **byte addresses**, with `address[9:2]` selecting one of 256 32-bit words (1 KiB total).
- Memory writes are synchronous; reads are combinational, which is appropriate for the simple educational pipeline used by the teammates.
- `id_ex` receives the original 16-bit instruction low field. It sign-extends that field while latching it. For R-type instructions, the low six bits still contain `funct`, so `id_ex_immediate[5:0]` can feed `alu_control`.
- BEQ is resolved in EX, matching the hazard package. The branch decision and target are combinational EX logic and therefore do not need to be stored in EX/MEM.
- Do not forward an EX/MEM load's ALU result as loaded data; the teammate forwarding unit already blocks that case and uses the one-cycle load-use stall.
- The group's full processor top-level still has to instantiate the other members' IF/ID, control/register-file, hazard/forwarding modules together with these six production modules.
