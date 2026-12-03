`timescale 1ns/1ps
module tb_pipeline_registers;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg reset = 1'b1;

    // ID/EX
    reg id_flush;
    reg [31:0] pc4_i, rd1_i, rd2_i;
    reg [15:0] imm_i;
    reg [4:0] rs_i, rt_i, rd_i;
    reg reg_dst_i, alu_src_i, branch_i, mem_read_i, mem_write_i, mem_to_reg_i, reg_write_i;
    reg [1:0] alu_op_i;
    wire [31:0] pc4_o, rd1_o, rd2_o, imm_o;
    wire [4:0] rs_o, rt_o, rd_o;
    wire reg_dst_o, alu_src_o, branch_o, mem_read_o, mem_write_o, mem_to_reg_o, reg_write_o;
    wire [1:0] alu_op_o;

    id_ex idex(
        .clk(clk), .reset(reset), .flush(id_flush),
        .pc_plus4_in(pc4_i), .read_data1_in(rd1_i), .read_data2_in(rd2_i),
        .immediate_in(imm_i), .rs_in(rs_i), .rt_in(rt_i), .rd_in(rd_i),
        .reg_dst_in(reg_dst_i), .alu_src_in(alu_src_i), .alu_op_in(alu_op_i),
        .branch_in(branch_i), .mem_read_in(mem_read_i), .mem_write_in(mem_write_i),
        .mem_to_reg_in(mem_to_reg_i), .reg_write_in(reg_write_i),
        .pc_plus4_out(pc4_o), .read_data1_out(rd1_o), .read_data2_out(rd2_o),
        .immediate_out(imm_o), .rs_out(rs_o), .rt_out(rt_o), .rd_out(rd_o),
        .reg_dst_out(reg_dst_o), .alu_src_out(alu_src_o), .alu_op_out(alu_op_o),
        .branch_out(branch_o), .mem_read_out(mem_read_o), .mem_write_out(mem_write_o),
        .mem_to_reg_out(mem_to_reg_o), .reg_write_out(reg_write_o)
    );

    // EX/MEM
    reg [31:0] ex_alu_i, ex_store_i;
    reg [4:0] ex_wr_i;
    reg ex_mr_i, ex_mw_i, ex_mtr_i, ex_rw_i;
    wire [31:0] ex_alu_o, ex_store_o;
    wire [4:0] ex_wr_o;
    wire ex_mr_o, ex_mw_o, ex_mtr_o, ex_rw_o;
    ex_mem exmem(
        .clk(clk), .reset(reset), .alu_result_in(ex_alu_i), .store_data_in(ex_store_i),
        .write_reg_in(ex_wr_i), .mem_read_in(ex_mr_i), .mem_write_in(ex_mw_i),
        .mem_to_reg_in(ex_mtr_i), .reg_write_in(ex_rw_i),
        .alu_result_out(ex_alu_o), .store_data_out(ex_store_o), .write_reg_out(ex_wr_o),
        .mem_read_out(ex_mr_o), .mem_write_out(ex_mw_o), .mem_to_reg_out(ex_mtr_o),
        .reg_write_out(ex_rw_o)
    );

    // MEM/WB
    reg [31:0] mw_mem_i, mw_alu_i;
    reg [4:0] mw_wr_i;
    reg mw_mtr_i, mw_rw_i;
    wire [31:0] mw_mem_o, mw_alu_o, wb_data;
    wire [4:0] mw_wr_o, wb_reg;
    wire mw_mtr_o, mw_rw_o, wb_we;
    mem_wb memwb(
        .clk(clk), .reset(reset), .memory_data_in(mw_mem_i), .alu_result_in(mw_alu_i),
        .write_reg_in(mw_wr_i), .mem_to_reg_in(mw_mtr_i), .reg_write_in(mw_rw_i),
        .memory_data_out(mw_mem_o), .alu_result_out(mw_alu_o), .write_reg_out(mw_wr_o),
        .mem_to_reg_out(mw_mtr_o), .reg_write_out(mw_rw_o),
        .wb_write_data(wb_data), .wb_write_reg(wb_reg), .wb_reg_write(wb_we)
    );

    initial begin
        $dumpfile("build/tb_pipeline_registers.vcd");
        $dumpvars(0, tb_pipeline_registers);

        id_flush=0; pc4_i=0; rd1_i=0; rd2_i=0; imm_i=0; rs_i=0; rt_i=0; rd_i=0;
        reg_dst_i=0; alu_src_i=0; alu_op_i=0; branch_i=0; mem_read_i=0; mem_write_i=0; mem_to_reg_i=0; reg_write_i=0;
        ex_alu_i=0; ex_store_i=0; ex_wr_i=0; ex_mr_i=0; ex_mw_i=0; ex_mtr_i=0; ex_rw_i=0;
        mw_mem_i=0; mw_alu_i=0; mw_wr_i=0; mw_mtr_i=0; mw_rw_i=0;

        repeat (2) @(posedge clk); #1 reset=0;

        // ID/EX load and negative immediate sign extension.
        @(negedge clk);
        pc4_i=32'd100; rd1_i=32'd11; rd2_i=32'd22; imm_i=16'hFFFC;
        rs_i=5'd1; rt_i=5'd2; rd_i=5'd3;
        reg_dst_i=1; alu_src_i=1; alu_op_i=2'b10; branch_i=1; mem_read_i=1; mem_write_i=1; mem_to_reg_i=1; reg_write_i=1;
        @(posedge clk); #1;
        if (imm_o !== 32'hFFFF_FFFC || pc4_o !== 32'd100 || rs_o !== 5'd1 || !reg_write_o)
            $fatal(1, "ID/EX load/sign extension failed");
        $display("PASS: ID/EX propagation + sign extension");

        // Flush must create a bubble.
        @(negedge clk); id_flush=1;
        @(posedge clk); #1;
        if (reg_write_o || mem_read_o || mem_write_o || branch_o || pc4_o !== 0)
            $fatal(1, "ID/EX flush failed");
        $display("PASS: ID/EX bubble/flush");
        @(negedge clk); id_flush=0;

        // EX/MEM propagation.
        ex_alu_i=32'h0000_0040; ex_store_i=32'hCAFE_BABE; ex_wr_i=5'd9;
        ex_mr_i=1; ex_mw_i=0; ex_mtr_i=1; ex_rw_i=1;
        @(posedge clk); #1;
        if (ex_alu_o !== 32'h40 || ex_store_o !== 32'hCAFE_BABE || ex_wr_o !== 5'd9 || !ex_mr_o || !ex_rw_o)
            $fatal(1, "EX/MEM propagation failed");
        $display("PASS: EX/MEM propagation");

        // MEM/WB ALU write-back selection.
        @(negedge clk);
        mw_mem_i=32'h1111_1111; mw_alu_i=32'h2222_2222; mw_wr_i=5'd10; mw_mtr_i=0; mw_rw_i=1;
        @(posedge clk); #1;
        if (wb_data !== 32'h2222_2222 || wb_reg !== 5'd10 || !wb_we)
            $fatal(1, "MEM/WB ALU write-back selection failed");
        $display("PASS: MEM/WB ALU write-back");

        // MEM/WB load write-back selection.
        @(negedge clk);
        mw_mem_i=32'hDEAD_BEEF; mw_alu_i=32'h0000_0040; mw_wr_i=5'd7; mw_mtr_i=1; mw_rw_i=1;
        @(posedge clk); #1;
        if (wb_data !== 32'hDEAD_BEEF || wb_reg !== 5'd7 || !wb_we)
            $fatal(1, "MEM/WB memory write-back selection failed");
        $display("PASS: MEM/WB load write-back");

        $display("ALL PIPELINE REGISTER TESTS PASSED");
        $finish;
    end
endmodule
