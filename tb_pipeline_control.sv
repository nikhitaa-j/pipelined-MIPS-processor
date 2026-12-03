`timescale 1ns/1ps
module tb_pipeline_control;
    reg clk, reset;
    reg load_use_stall, branch_taken_ex;
    reg [31:0] branch_target_ex, fetched_instruction;
    wire [31:0] fetched_pc_plus4;
    wire [31:0] pc, if_id_instruction, if_id_pc_plus4;
    wire pc_write, if_id_write, if_id_flush, id_ex_flush;
    integer cases;
    assign fetched_pc_plus4 = pc + 32'd4;

    pipeline_control control (
        .load_use_stall(load_use_stall), .branch_taken_ex(branch_taken_ex),
        .pc_write(pc_write), .if_id_write(if_id_write),
        .if_id_flush(if_id_flush), .id_ex_flush(id_ex_flush)
    );
    pc_register pc_unit (
        .clk(clk), .reset(reset), .pc_write(pc_write),
        .branch_taken_ex(branch_taken_ex), .branch_target_ex(branch_target_ex), .pc(pc)
    );
    if_id_register ifid (
        .clk(clk), .reset(reset), .if_id_write(if_id_write),
        .if_id_flush(if_id_flush), .fetched_instruction(fetched_instruction),
        .fetched_pc_plus4(fetched_pc_plus4),
        .if_id_instruction(if_id_instruction), .if_id_pc_plus4(if_id_pc_plus4)
    );

    always #5 clk=~clk;
    task automatic step;
        begin @(posedge clk); #1; end
    endtask
    task automatic verify(input [31:0] want_pc,
                           input [31:0] want_ins,
                           input [31:0] want_pc4,
                           input string name);
        begin
            if (pc !== want_pc || if_id_instruction !== want_ins ||
                if_id_pc_plus4 !== want_pc4)
                $fatal(1,"FAIL %s: PC=%h IFID ins=%h IFID PC4=%h",name,
                       pc,if_id_instruction,if_id_pc_plus4);
            cases = cases + 1;
            $display("PASS %s",name);
        end
    endtask

    initial begin
        clk=0; reset=1; cases=0;
        load_use_stall=0; branch_taken_ex=0; branch_target_ex=32'd64;
        fetched_instruction=32'h20210005;
        #2;
        if (pc !== 0 || if_id_instruction !== 0)
            $fatal(1,"FAIL reset");
        reset=0;
        step();
        verify(32'd4,32'h20210005,32'd4,"Normal IF fetch and PC advance");

        @(negedge clk);
        load_use_stall=1;
        fetched_instruction=32'h20220009;
        #1;
        if (pc_write !== 0 || if_id_write !== 0 || id_ex_flush !== 1 || if_id_flush !== 0)
            $fatal(1,"FAIL stall control outputs");
        step();
        verify(32'd4,32'h20210005,32'd4,"Stall holds PC and IF/ID; bubbles ID/EX");

        @(negedge clk);
        load_use_stall=0;
        step();
        verify(32'd8,32'h20220009,32'd8,"Pipeline resumes after one cycle");

        @(negedge clk);
        branch_taken_ex=1;
        #1;
        if (pc_write !== 1 || if_id_write !== 1 || if_id_flush !== 1 || id_ex_flush !== 1)
            $fatal(1,"FAIL branch flush control outputs");
        step();
        verify(32'd64,32'd0,32'd0,"Taken EX branch redirects PC and flushes IF/ID");

        @(negedge clk);
        branch_taken_ex=0;
        fetched_instruction=32'h20030032;
        step();
        verify(32'd68,32'h20030032,32'd68,"Fetch instruction from branch target");

        @(negedge clk);
        branch_taken_ex=1;
        load_use_stall=1;
        branch_target_ex=32'd128;
        #1;
        if (pc_write !== 1 || if_id_flush !== 1 || id_ex_flush !== 1)
            $fatal(1,"FAIL branch priority over stall");
        step();
        verify(32'd128,32'd0,32'd0,"Branch takes priority over simultaneous stall");
        $display("PASS tb_pipeline_control: %0d checks",cases);
        $finish;
    end
endmodule
