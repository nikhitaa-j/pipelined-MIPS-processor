`timescale 1ns/1ps
// Integration-style datapath test for Parth's complete block.
// Drives decoded ID values/control into ID/EX, then checks EX -> MEM -> WB.
// This is not the group's full CPU top-level; hazards/forwarding are owned by
// the other member and connect around these same ports during final integration.
module tb_execution_datapath;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg reset = 1'b1;

    // Inputs from decode stage into ID/EX
    reg flush;
    reg [31:0] pc4_in, read1_in, read2_in;
    reg [15:0] imm_in;
    reg [4:0] rs_in, rt_in, rd_in;
    reg reg_dst_in, alu_src_in, branch_in, mem_read_in, mem_write_in, mem_to_reg_in, reg_write_in;
    reg [1:0] alu_op_in;

    wire [31:0] id_pc4, id_a, id_b, id_imm;
    wire [4:0] id_rs, id_rt, id_rd;
    wire id_reg_dst, id_alu_src, id_branch, id_mem_read, id_mem_write, id_mem_to_reg, id_reg_write;
    wire [1:0] id_alu_op;

    id_ex idex(
        .clk(clk), .reset(reset), .flush(flush),
        .pc_plus4_in(pc4_in), .read_data1_in(read1_in), .read_data2_in(read2_in),
        .immediate_in(imm_in), .rs_in(rs_in), .rt_in(rt_in), .rd_in(rd_in),
        .reg_dst_in(reg_dst_in), .alu_src_in(alu_src_in), .alu_op_in(alu_op_in),
        .branch_in(branch_in), .mem_read_in(mem_read_in), .mem_write_in(mem_write_in),
        .mem_to_reg_in(mem_to_reg_in), .reg_write_in(reg_write_in),
        .pc_plus4_out(id_pc4), .read_data1_out(id_a), .read_data2_out(id_b),
        .immediate_out(id_imm), .rs_out(id_rs), .rt_out(id_rt), .rd_out(id_rd),
        .reg_dst_out(id_reg_dst), .alu_src_out(id_alu_src), .alu_op_out(id_alu_op),
        .branch_out(id_branch), .mem_read_out(id_mem_read), .mem_write_out(id_mem_write),
        .mem_to_reg_out(id_mem_to_reg), .reg_write_out(id_reg_write)
    );

    // In final integration these two sources are the outputs of forwarding_mux.
    wire [31:0] forwarded_rs = id_a;
    wire [31:0] forwarded_rt = id_b;
    wire [31:0] alu_b = id_alu_src ? id_imm : forwarded_rt;
    wire [4:0]  ex_write_reg = id_reg_dst ? id_rd : id_rt;

    wire [3:0] alu_ctrl;
    wire [31:0] alu_result;
    wire alu_zero;
    alu_control ac(.alu_op(id_alu_op), .funct(id_imm[5:0]), .alu_control_out(alu_ctrl));
    alu alu0(.a(forwarded_rs), .b(alu_b), .alu_control(alu_ctrl), .result(alu_result), .zero(alu_zero));

    // Branch resolution signals for the integration lead/hazard logic.
    wire branch_taken_ex = id_branch && (forwarded_rs == forwarded_rt);
    wire [31:0] branch_target_ex = id_pc4 + (id_imm << 2);

    wire [31:0] ex_alu_result, ex_store_data;
    wire [4:0] ex_write_reg_o;
    wire ex_mem_read, ex_mem_write, ex_mem_to_reg, ex_reg_write;
    ex_mem exmem(
        .clk(clk), .reset(reset), .alu_result_in(alu_result), .store_data_in(forwarded_rt),
        .write_reg_in(ex_write_reg), .mem_read_in(id_mem_read), .mem_write_in(id_mem_write),
        .mem_to_reg_in(id_mem_to_reg), .reg_write_in(id_reg_write),
        .alu_result_out(ex_alu_result), .store_data_out(ex_store_data), .write_reg_out(ex_write_reg_o),
        .mem_read_out(ex_mem_read), .mem_write_out(ex_mem_write),
        .mem_to_reg_out(ex_mem_to_reg), .reg_write_out(ex_reg_write)
    );

    wire [31:0] memory_read_data;
    data_memory dmem(
        .clk(clk), .reset(reset), .mem_read(ex_mem_read), .mem_write(ex_mem_write),
        .address(ex_alu_result), .write_data(ex_store_data), .read_data(memory_read_data)
    );

    wire [31:0] mw_mem, mw_alu, wb_data;
    wire [4:0] mw_reg, wb_reg;
    wire mw_mtr, mw_rw, wb_we;
    mem_wb memwb(
        .clk(clk), .reset(reset), .memory_data_in(memory_read_data), .alu_result_in(ex_alu_result),
        .write_reg_in(ex_write_reg_o), .mem_to_reg_in(ex_mem_to_reg), .reg_write_in(ex_reg_write),
        .memory_data_out(mw_mem), .alu_result_out(mw_alu), .write_reg_out(mw_reg),
        .mem_to_reg_out(mw_mtr), .reg_write_out(mw_rw),
        .wb_write_data(wb_data), .wb_write_reg(wb_reg), .wb_reg_write(wb_we)
    );

    task automatic drive_nop;
        begin
            pc4_in=0; read1_in=0; read2_in=0; imm_in=0; rs_in=0; rt_in=0; rd_in=0;
            reg_dst_in=0; alu_src_in=0; alu_op_in=0; branch_in=0;
            mem_read_in=0; mem_write_in=0; mem_to_reg_in=0; reg_write_in=0;
        end
    endtask

    initial begin
        $dumpfile("build/tb_execution_datapath.vcd");
        $dumpvars(0, tb_execution_datapath);
        flush=0; drive_nop();

        repeat (2) @(posedge clk); #1 reset=0;

        // ADDI r5,r0,12 => 12 reaches WB and selects rt as destination.
        @(negedge clk);
        pc4_in=32'd4; read1_in=32'd0; read2_in=32'd0; imm_in=16'd12;
        rs_in=0; rt_in=5'd5; rd_in=0;
        reg_dst_in=0; alu_src_in=1; alu_op_in=2'b00; branch_in=0;
        mem_read_in=0; mem_write_in=0; mem_to_reg_in=0; reg_write_in=1;
        @(posedge clk); #1;          // enters ID/EX
        @(negedge clk); drive_nop();
        @(posedge clk); #1;          // enters EX/MEM
        @(posedge clk); #1;          // enters MEM/WB
        if (wb_data !== 32'd12 || wb_reg !== 5'd5 || !wb_we)
            $fatal(1, "ADDI datapath failed: data=%0d reg=%0d we=%b", wb_data, wb_reg, wb_we);
        $display("PASS: ADDI execute -> write-back");

        // SW: base 8 + offset 8 = address 16, store 0xA5A55A5A.
        @(negedge clk);
        pc4_in=32'd8; read1_in=32'd8; read2_in=32'hA5A5_5A5A; imm_in=16'd8;
        rs_in=5'd1; rt_in=5'd2; rd_in=0;
        reg_dst_in=0; alu_src_in=1; alu_op_in=2'b00; branch_in=0;
        mem_read_in=0; mem_write_in=1; mem_to_reg_in=0; reg_write_in=0;
        @(posedge clk); #1;
        @(negedge clk); drive_nop();
        @(posedge clk); #1;          // SW reaches EX/MEM
        @(posedge clk); #1;          // memory write occurs using EX/MEM control/data

        // LW r7,8(r1), base=8 -> address 16, should read stored value.
        @(negedge clk);
        pc4_in=32'd12; read1_in=32'd8; read2_in=32'd0; imm_in=16'd8;
        rs_in=5'd1; rt_in=5'd7; rd_in=0;
        reg_dst_in=0; alu_src_in=1; alu_op_in=2'b00; branch_in=0;
        mem_read_in=1; mem_write_in=0; mem_to_reg_in=1; reg_write_in=1;
        @(posedge clk); #1;
        @(negedge clk); drive_nop();
        @(posedge clk); #1;          // LW reaches EX/MEM, combinational memory read active
        @(posedge clk); #1;          // loaded data enters MEM/WB
        if (wb_data !== 32'hA5A5_5A5A || wb_reg !== 5'd7 || !wb_we)
            $fatal(1, "LW datapath failed: data=%h reg=%0d we=%b", wb_data, wb_reg, wb_we);
        $display("PASS: SW memory access -> LW memory access -> write-back");

        // R-type SUB: 30 - 11 = 19, destination rd=9.
        @(negedge clk);
        pc4_in=32'd16; read1_in=32'd30; read2_in=32'd11; imm_in=16'h0022; // funct[5:0]=100010
        rs_in=5'd3; rt_in=5'd4; rd_in=5'd9;
        reg_dst_in=1; alu_src_in=0; alu_op_in=2'b10; branch_in=0;
        mem_read_in=0; mem_write_in=0; mem_to_reg_in=0; reg_write_in=1;
        @(posedge clk); #1;
        @(negedge clk); drive_nop();
        @(posedge clk); #1;
        @(posedge clk); #1;
        if (wb_data !== 32'd19 || wb_reg !== 5'd9 || !wb_we)
            $fatal(1, "R-type SUB datapath failed: data=%0d reg=%0d", wb_data, wb_reg);
        $display("PASS: R-type ALU execute -> write-back");

        // BEQ support calculations in EX: PC+4=100, immediate=-2 => target 92.
        @(negedge clk);
        pc4_in=32'd100; read1_in=32'd55; read2_in=32'd55; imm_in=16'hFFFE;
        rs_in=5'd1; rt_in=5'd2; rd_in=0;
        reg_dst_in=0; alu_src_in=0; alu_op_in=2'b01; branch_in=1;
        mem_read_in=0; mem_write_in=0; mem_to_reg_in=0; reg_write_in=0;
        @(posedge clk); #1;
        if (!branch_taken_ex || branch_target_ex !== 32'd92)
            $fatal(1, "BEQ EX calculation failed: taken=%b target=%0d", branch_taken_ex, branch_target_ex);
        $display("PASS: BEQ compare and branch target calculation");

        $display("ALL EXECUTION DATAPATH TESTS PASSED");
        $finish;
    end
endmodule
