# Prajwal's DLCD Task: Hazard Detection, Forwarding, Pipeline Control

**Project:** 5-stage 32-bit MIPS processor (IF, ID, EX, MEM, WB).  
**Owner:** Member 3 — Forwarding + Hazard Detection + Pipeline Control.  
**Intended simulator:** QuestaSim / ModelSim (Verilog 2001 RTL, SystemVerilog testbenches).

## Exactly what is included

| Path | Purpose |
| --- | --- |
| `rtl/forwarding_unit.v` | EX/MEM and MEM/WB RAW forwarding priority; handles zero register and excludes load-address forwarding |
| `rtl/forwarding_mux.v` | 32-bit 3-to-1 operand multiplexer; instantiate twice |
| `rtl/hazard_detection_unit.v` | One-cycle interlock for LW followed immediately by a consumer |
| `rtl/mips_source_usage.v` | Determines which source fields an ID instruction *actually reads* |
| `rtl/pipeline_control.v` | Generates PC hold, IF/ID hold, ID/EX bubble, and taken-BEQ flush |
| `rtl/pc_register.v` | Optional PC register implementation with hold + branch target |
| `rtl/if_id_register.v` | Optional IF/ID pipeline register with hold + flush |
| `tb/tb_forwarding_unit.sv` | Test forwarding choices, priorities, zero register, mux data |
| `tb/tb_hazard_detection_unit.sv` | Test load-use conditions and no false stalls |
| `tb/tb_pipeline_control.sv` | Test actual cycle-by-cycle PC/IF-ID hold/branch flush registers |
| `tb/tb_dependency_paths.sv` | Small datapath check for dependent arithmetic and load-use forward after stall |
| `questa/run_all.do` | Compile + run all four self-checking testbenches |
| `questa/view_forwarding.do` | Display forwarding waveforms in GUI |
| `questa/view_stall_and_branch.do` | Display stall / branch waveforms in GUI |
| `run_iverilog.sh` | Alternative local tests if Icarus Verilog is installed |

**Scope:** These are independent hazard-control modules and isolated tests. They are **not** a complete five-stage processor. Final top-level execution must be tested after your group integrates the modules.

## Day 1: What to do first

1. Send the integration lead your module ports (`rtl/*.v`) and confirm the ISA is standard 32-bit MIPS (`ADD, SUB, AND, OR, SLT, ADDI, LW, SW, BEQ`).
2. Confirm `BEQ` is resolved in **EX** (not ID/MEM). Confirm there are **4 pipeline registers** and each destination signal is the actual 5-bit register being written.
3. Agree that `MEM/WB` provides its **final write-back value**, selected between loaded data and ALU result.
4. Do **not** change the `forward_a/forward_b` 2-bit encoding without changing muxes and testbenches together.

## Day 2: How to run it in QuestaSim (Windows/Linux lab PC)

1. Download and unzip this folder onto the PC where QuestaSim is installed.
2. Open QuestaSim, use **File > Change Directory** and select the folder `prajwal_hazard_package` (the folder containing `rtl`, `tb`, and `questa`). Or from the QuestaSim Transcript enter `cd /path/to/prajwal_hazard_package`.
3. For easiest all-tests run, type in QuestaSim's **Transcript**:

   ```tcl
   do questa/run_all.do
   ```

   This script ends the simulator session automatically. For a GUI waveform demo, open a new QuestaSim GUI session afterward and compile as shown below.

4. For GUI waveforms, open QuestaSim in the same folder, then paste:

   ```tcl
   if {![file isdirectory hazard_work]} {vlib hazard_work}
   vmap hazard_work hazard_work
   vlog -sv -work hazard_work rtl/*.v tb/*.sv
   do questa/view_forwarding.do
   ```

   `view_forwarding.do` shows all signal activity. To display stalls instead, first end the current simulation (`quit -sim`), then:

   ```tcl
   do questa/view_stall_and_branch.do
   ```

5. The Transcript should print multiple `PASS` messages and no `FAIL` or `$fatal`. If it prints `FAIL`, do **not** claim your logic was verified: fix the issue first.

**If you use macOS:** QuestaSim is normally available on Windows/Linux, not as a native macOS application. An alternative for local checking is to install Icarus Verilog (`brew install icarus-verilog`), open Terminal in this folder, and execute:

```bash
./run_iverilog.sh
```

This automatically runs the same four testbenches. You can use the campus lab's QuestaSim for the required project demo.

## Day 3: Top-level wiring guide (send this to the integration lead)

The 5-stage registers carry:

- **IF/ID**: `instruction`, `PC+4`.
- **ID/EX**: `rs`, `rt`, read-data-1, read-data-2, sign-extended immediate, control bits (e.g. RegWrite, MemRead, MemWrite, ALUSrc, Branch), `PC+4`.
- **EX/MEM**: actual destination register, `RegWrite`, `MemRead`, ALU result, *forwarded store-data*, other controls.
- **MEM/WB**: actual destination register, `RegWrite`, and final selected `WB_Data` (either load result or ALU result).

### A. Instruction source usage, load-use stall and control

```verilog
wire id_uses_rs, id_uses_rt, load_use_stall;
wire pc_write, if_id_write, if_id_flush, id_ex_flush;

mips_source_usage usage (
    .instruction(if_id_instruction),
    .uses_rs(id_uses_rs), .uses_rt(id_uses_rt)
);

hazard_detection_unit hazard (
    .ex_mem_read(id_ex_mem_read), .ex_load_rt(id_ex_rt),
    .id_rs(if_id_instruction[25:21]), .id_rt(if_id_instruction[20:16]),
    .id_uses_rs(id_uses_rs), .id_uses_rt(id_uses_rt),
    .stall(load_use_stall)
);

pipeline_control controls (
    .load_use_stall(load_use_stall),
    .branch_taken_ex(branch_taken_ex),
    .pc_write(pc_write), .if_id_write(if_id_write),
    .if_id_flush(if_id_flush), .id_ex_flush(id_ex_flush)
);
```

**Important:** During a load-use stall, stop updates to **PC** and **IF/ID**, but do NOT freeze ID/EX. Instead insert a **NOP bubble** into ID/EX. At the clock edge, clear all ID/EX side-effect control bits (`RegWrite`, `MemRead`, `MemWrite`, `Branch`, etc.) if `id_ex_flush=1`. The older load in EX must still move into EX/MEM. Without the bubble, the same load can get stuck/repeated.

### B. Forwarding the EX-stage source operands

```verilog
wire [1:0] forward_a, forward_b;
wire [31:0] forwarded_rs, forwarded_rt;

forwarding_unit forwarding (
    .ex_rs(id_ex_rs), .ex_rt(id_ex_rt),
    .mem_write_reg(ex_mem_write_reg),
    .wb_write_reg(mem_wb_write_reg),
    .mem_reg_write(ex_mem_reg_write),
    .mem_mem_read(ex_mem_mem_read),
    .wb_reg_write(mem_wb_reg_write),
    .forward_a(forward_a), .forward_b(forward_b)
);

forwarding_mux mux_a (
    .original_data(id_ex_read_data1),
    .ex_mem_alu_result(ex_mem_alu_result),
    .mem_wb_write_data(mem_wb_write_data),
    .select(forward_a), .result(forwarded_rs)
);

forwarding_mux mux_b (
    .original_data(id_ex_read_data2),
    .ex_mem_alu_result(ex_mem_alu_result),
    .mem_wb_write_data(mem_wb_write_data),
    .select(forward_b), .result(forwarded_rt)
);

// For ADD/SUB/AND/OR/SLT/BEQ, ALU operand B uses forwarded_rt.
// For LW/SW/ADDI, the ALU B operand uses the sign-extended immediate.
wire [31:0] alu_operand_a = forwarded_rs;
wire [31:0] alu_operand_b = id_ex_alu_src ? id_ex_immediate : forwarded_rt;

// IMPORTANT: SW's memory write data uses forwarded_rt, NOT alu_operand_b.
wire [31:0] store_data_for_ex_mem = forwarded_rt;

// If BEQ is resolved in EX: compare forwarded data, not old ID values.
wire branch_taken_ex = id_ex_branch && (forwarded_rs == forwarded_rt);
// Branch target: id_ex_pc_plus4 + (signed immediate shifted left by 2).
```

Use correct **actual** 5-bit destination signals:

- R-type: `rd` (bits 15:11)
- ADDI/LW: `rt` (bits 20:16)
- SW/BEQ: don't write any register

A MEM-stage load's `ex_mem_alu_result` is its **memory address**, *not* its loaded data. Therefore the forwarding unit refuses EX/MEM forwarding when `ex_mem_mem_read=1`; the one-cycle stall allows forwarding the load value later from MEM/WB.

### C. PC and IF/ID hold and flush

The supplied optional `pc_register.v` and `if_id_register.v` show the exact implementation. If Member 1 already has these modules, **don't introduce duplicate PC/IF-ID blocks**. Have Member 1 add the following controls to their sequential update logic:

- `pc_write=0` -> do not update PC.
- `if_id_write=0` -> do not update IF/ID instruction or its PC+4.
- `if_id_flush=1` -> overwrite IF/ID with NOP (`32'b0`) on clock edge.
- `id_ex_flush=1` -> overwrite all ID/EX side-effect controls with zero (bubble), while leaving the earlier EX-stage instruction free to advance.
- `branch_taken_ex=1` -> next PC is computed branch target; branch priority wins over stall.

When an EX-stage `BEQ` is **taken**, both IF/ID and ID/EX hold wrong-path younger instructions and should be flushed (2 instructions if branch decision truly happens in EX). For a **not taken** BEQ, no flush is needed.

### D. One extra integration pitfall

Ensure the register file supports correct same-cycle **WB write + ID read** semantics (write-first or a WB-to-ID bypass). Forwarding in EX cannot retroactively fix an incorrectly sampled register operand once the producer has already left MEM/WB.

## Day 4: What each test demonstrates

| Testbench | What it proves at the module level |
| --- | --- |
| `tb_forwarding_unit.sv` | Normal operand, both bypass paths, EX priority, load restriction, no R0 forwarding |
| `tb_hazard_detection_unit.sv` | LW -> ADD dependency on rs and rt, SW store data, BEQ, no false ADDI/LW stall |
| `tb_pipeline_control.sv` | PC/IFID hold for one cycle, ID/EX flush output, branch redirect, wrong-path flush |
| `tb_dependency_paths.sv` | `ADD->SUB`: 30-5=25 via EX forwarding; `LW->ADD`: stall then 91+9=100 using WB load data; SW data bypass |

**Limit:** The dependency-path test constructs operand and control signals directly. The group must run complete instruction sequences on the integrated five-stage top-level before claiming full CPU correctness.

### Required integration-level programs to ask member 4 to run

```asm
# Program 1: EX/MEM forwarding (no stall expected)
ADDI R1, R0, 10
ADD  R2, R1, R1     # R2 = 20
SUB  R3, R2, R1     # R3 = 10

# Program 2: load-use hazard (exactly 1 stall expected)
# Preload memory[0] to 91; address conventions depend on memory module.
LW   R7, 0(R0)
ADD  R8, R7, R7     # R8 = 182

# Program 3: taken branch flush (BEQ decision in EX)
ADDI R1, R0, 5
ADDI R2, R0, 5
BEQ  R1, R2, LABEL
ADDI R3, R0, 100     # should be flushed
ADDI R3, R0, 200     # should be flushed
LABEL: ADDI R4, R0, 50 # should execute
```

Your integrated QuestaSim waveforms should display:
`clk`, `pc`, `if_id_instruction`, `id_ex_rs`, `id_ex_rt`, `ex_mem_write_reg`, `mem_wb_write_reg`, `forward_a`, `forward_b`, `load_use_stall`, `pc_write`, `if_id_write`, `if_id_flush`, `id_ex_flush`, `forwarded_rs`, `forwarded_rt`, `alu_operand_a`, `alu_operand_b`, `mem_wb_write_data`.

Expected highlights: forwarding control `10` or `01` for dependencies; `load_use_stall=1` for exactly one cycle for immediate LW use; `pc_write=0` and `if_id_write=0` during that cycle; a pulse on `if_id_flush`/`id_ex_flush` when BEQ is taken.

## Day 5: What to submit / what to tell your teammates

**Give the integration lead:** all files under `rtl/` + the top-level wiring snippets above. Ask them to use the existing PC and IF/ID blocks unless they prefer the optional blocks in this package.

**Give the verification lead:** `tb/`, `questa/`, and the integration-level test programs. They must verify the full pipeline once integration is finished.

**Your individual contribution:** forwarding priority logic, dual 32-bit operand bypass muxes, source-aware load-use hazard check, PC+IF/ID hold / ID-EX bubble controls, EX-branch flushing interface, and module-level verification tests.
