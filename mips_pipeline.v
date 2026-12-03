`timescale 1ns/1ps
// Top-level integration by Nikithaa.
// Supported subset: ADD, SUB, AND, OR, SLT, ADDI, LW, SW, BEQ.
// BEQ is resolved in EX; forwarding codes: 00=register, 01=MEM/WB, 10=EX/MEM.
module mips_pipeline (
    input wire clk,
    input wire reset
);
    // ---------------- IF ----------------
    wire [31:0] pc;
    wire [31:0] instruction_if;
    wire [31:0] pc_plus4_if = pc + 32'd4;

    wire pc_write, if_id_write, if_id_flush, id_ex_flush;
    wire branch_taken_ex;
    wire [31:0] branch_target_ex;

    program_counter u_pc (
        .clk(clk), .reset(reset), .pc_write(pc_write),
        .branch_taken(branch_taken_ex), .branch_target(branch_target_ex), .pc(pc)
    );

    instruction_memory #(.DEPTH(256), .INIT_FILE("")) u_imem (
        .address(pc), .instruction(instruction_if)
    );

    // ---------------- IF/ID ----------------
    wire [31:0] if_id_pc_plus4;
    wire [31:0] if_id_instruction;

    if_id u_if_id (
        .clk(clk), .reset(reset), .enable(if_id_write), .flush(if_id_flush),
        .pc_in(pc_plus4_if), .instruction_in(instruction_if),
        .pc_out(if_id_pc_plus4), .instruction_out(if_id_instruction)
    );

    // ---------------- ID ----------------
    wire [5:0] opcode_id = if_id_instruction[31:26];
    wire [4:0] rs_id = if_id_instruction[25:21];
    wire [4:0] rt_id = if_id_instruction[20:16];
    wire [4:0] rd_id = if_id_instruction[15:11];
    wire [15:0] immediate_id = if_id_instruction[15:0];
    wire [5:0] funct_id = if_id_instruction[5:0];

    wire reg_dst_id, alu_src_id, mem_to_reg_id, reg_write_id;
    wire mem_read_id, mem_write_id, branch_id;
    wire [1:0] alu_op_id;

    control_unit u_control (
        .opcode(opcode_id), .reg_dst(reg_dst_id), .alu_src(alu_src_id),
        .mem_to_reg(mem_to_reg_id), .reg_write(reg_write_id),
        .mem_read(mem_read_id), .mem_write(mem_write_id),
        .branch(branch_id), .alu_op(alu_op_id)
    );

    // WB-to-ID bypass avoids reading stale data on a same-edge WB/ID overlap.
    wire [31:0] reg_read1_raw, reg_read2_raw;
    wire [31:0] mem_wb_write_data;
    wire [4:0] mem_wb_write_reg;
    wire mem_wb_reg_write;
    wire [31:0] reg_read1 = (mem_wb_reg_write && (mem_wb_write_reg != 0) &&
                              (mem_wb_write_reg == rs_id)) ? mem_wb_write_data : reg_read1_raw;
    wire [31:0] reg_read2 = (mem_wb_reg_write && (mem_wb_write_reg != 0) &&
                              (mem_wb_write_reg == rt_id)) ? mem_wb_write_data : reg_read2_raw;

    register_file u_regfile (
        .clk(clk), .reset(reset), .reg_write(mem_wb_reg_write),
        .read_reg1(rs_id), .read_reg2(rt_id), .write_reg(mem_wb_write_reg),
        .write_data(mem_wb_write_data), .read_data1(reg_read1_raw), .read_data2(reg_read2_raw)
    );

    // ---------------- Hazard detection / pipeline control ----------------
    wire id_uses_rs, id_uses_rt, load_use_stall;
    mips_source_usage u_source_usage (
        .instruction(if_id_instruction), .uses_rs(id_uses_rs), .uses_rt(id_uses_rt)
    );

    // ---------------- ID/EX ----------------
    wire [31:0] id_ex_pc_plus4, id_ex_read_data1, id_ex_read_data2, id_ex_immediate;
    wire [4:0] id_ex_rs, id_ex_rt, id_ex_rd;
    wire [5:0] id_ex_funct;
    wire id_ex_reg_dst, id_ex_alu_src, id_ex_branch;
    wire [1:0] id_ex_alu_op;
    wire id_ex_mem_read, id_ex_mem_write, id_ex_mem_to_reg, id_ex_reg_write;

    id_ex u_id_ex (
        .clk(clk), .reset(reset), .flush(id_ex_flush),
        .pc_plus4_in(if_id_pc_plus4), .read_data1_in(reg_read1), .read_data2_in(reg_read2),
        .immediate_in(immediate_id), .rs_in(rs_id), .rt_in(rt_id), .rd_in(rd_id), .funct_in(funct_id),
        .reg_dst_in(reg_dst_id), .alu_src_in(alu_src_id), .alu_op_in(alu_op_id),
        .branch_in(branch_id), .mem_read_in(mem_read_id), .mem_write_in(mem_write_id),
        .mem_to_reg_in(mem_to_reg_id), .reg_write_in(reg_write_id),
        .pc_plus4_out(id_ex_pc_plus4), .read_data1_out(id_ex_read_data1),
        .read_data2_out(id_ex_read_data2), .immediate_out(id_ex_immediate),
        .rs_out(id_ex_rs), .rt_out(id_ex_rt), .rd_out(id_ex_rd), .funct_out(id_ex_funct),
        .reg_dst_out(id_ex_reg_dst), .alu_src_out(id_ex_alu_src), .alu_op_out(id_ex_alu_op),
        .branch_out(id_ex_branch), .mem_read_out(id_ex_mem_read), .mem_write_out(id_ex_mem_write),
        .mem_to_reg_out(id_ex_mem_to_reg), .reg_write_out(id_ex_reg_write)
    );

    // Load-use hazard compares the EX-stage load against the ID-stage source usage.
    hazard_detection_unit u_hazard (
        .ex_mem_read(id_ex_mem_read), .ex_load_rt(id_ex_rt),
        .id_rs(rs_id), .id_rt(rt_id), .id_uses_rs(id_uses_rs), .id_uses_rt(id_uses_rt),
        .stall(load_use_stall)
    );

    // ---------------- EX: forwarding, ALU, branch ----------------
    wire [4:0] ex_write_reg = id_ex_reg_dst ? id_ex_rd : id_ex_rt;
    wire [31:0] ex_mem_alu_result, ex_mem_store_data;
    wire [4:0] ex_mem_write_reg;
    wire ex_mem_mem_read, ex_mem_mem_write, ex_mem_mem_to_reg, ex_mem_reg_write;

    wire [1:0] forward_a, forward_b;
    wire [31:0] forwarded_rs, forwarded_rt;

    forwarding_unit u_forwarding (
        .ex_rs(id_ex_rs), .ex_rt(id_ex_rt),
        .mem_write_reg(ex_mem_write_reg), .wb_write_reg(mem_wb_write_reg),
        .mem_reg_write(ex_mem_reg_write), .mem_mem_read(ex_mem_mem_read),
        .wb_reg_write(mem_wb_reg_write), .forward_a(forward_a), .forward_b(forward_b)
    );

    forwarding_mux u_forward_a (
        .original_data(id_ex_read_data1), .ex_mem_alu_result(ex_mem_alu_result),
        .mem_wb_write_data(mem_wb_write_data), .select(forward_a), .result(forwarded_rs)
    );
    forwarding_mux u_forward_b (
        .original_data(id_ex_read_data2), .ex_mem_alu_result(ex_mem_alu_result),
        .mem_wb_write_data(mem_wb_write_data), .select(forward_b), .result(forwarded_rt)
    );

    wire [31:0] alu_operand_a = forwarded_rs;
    wire [31:0] alu_operand_b = id_ex_alu_src ? id_ex_immediate : forwarded_rt;
    wire [3:0] alu_control_signal;
    wire [31:0] alu_result;
    wire alu_zero;

    alu_control u_alu_control (
        .alu_op(id_ex_alu_op), .funct(id_ex_funct), .alu_control_out(alu_control_signal)
    );
    alu u_alu (
        .a(alu_operand_a), .b(alu_operand_b), .alu_control(alu_control_signal),
        .result(alu_result), .zero(alu_zero)
    );

    assign branch_taken_ex = id_ex_branch && (forwarded_rs == forwarded_rt);
    assign branch_target_ex = id_ex_pc_plus4 + (id_ex_immediate << 2);

    pipeline_control u_pipeline_control (
        .load_use_stall(load_use_stall), .branch_taken_ex(branch_taken_ex),
        .pc_write(pc_write), .if_id_write(if_id_write),
        .if_id_flush(if_id_flush), .id_ex_flush(id_ex_flush)
    );

    // ---------------- EX/MEM ----------------
    ex_mem u_ex_mem (
        .clk(clk), .reset(reset), .alu_result_in(alu_result),
        .store_data_in(forwarded_rt), .write_reg_in(ex_write_reg),
        .mem_read_in(id_ex_mem_read), .mem_write_in(id_ex_mem_write),
        .mem_to_reg_in(id_ex_mem_to_reg), .reg_write_in(id_ex_reg_write),
        .alu_result_out(ex_mem_alu_result), .store_data_out(ex_mem_store_data),
        .write_reg_out(ex_mem_write_reg), .mem_read_out(ex_mem_mem_read),
        .mem_write_out(ex_mem_mem_write), .mem_to_reg_out(ex_mem_mem_to_reg),
        .reg_write_out(ex_mem_reg_write)
    );

    // ---------------- MEM ----------------
    wire [31:0] data_memory_read_data;
    data_memory u_dmem (
        .clk(clk), .reset(reset), .mem_read(ex_mem_mem_read), .mem_write(ex_mem_mem_write),
        .address(ex_mem_alu_result), .write_data(ex_mem_store_data), .read_data(data_memory_read_data)
    );

    // ---------------- MEM/WB + WB ----------------
    wire [31:0] mem_wb_memory_data, mem_wb_alu_result;
    wire mem_wb_mem_to_reg;
    mem_wb u_mem_wb (
        .clk(clk), .reset(reset), .memory_data_in(data_memory_read_data),
        .alu_result_in(ex_mem_alu_result), .write_reg_in(ex_mem_write_reg),
        .mem_to_reg_in(ex_mem_mem_to_reg), .reg_write_in(ex_mem_reg_write),
        .memory_data_out(mem_wb_memory_data), .alu_result_out(mem_wb_alu_result),
        .write_reg_out(mem_wb_write_reg), .mem_to_reg_out(mem_wb_mem_to_reg),
        .reg_write_out(mem_wb_reg_write), .wb_write_data(mem_wb_write_data),
        .wb_write_reg(), .wb_reg_write()
    );
endmodule
