`timescale 1ns/1ps
// Small functional datapath test (NOT a complete MIPS CPU): demonstrates
// correct operand/result arithmetic for dependent ADD/SUB and LW/ADD patterns.
module tb_dependency_paths;
    reg [4:0] ex_rs,ex_rt,mem_dest,wb_dest;
    reg mem_reg_write,mem_mem_read,wb_reg_write;
    reg [31:0] base_a,base_b,mem_result,wb_value;
    wire [1:0] forward_a,forward_b;
    wire [31:0] a,b;
    reg load_use,branch;
    wire pc_write,if_id_write,if_id_flush,id_ex_flush;
    integer checks;
    forwarding_unit fw (
        .ex_rs(ex_rs),.ex_rt(ex_rt),.mem_write_reg(mem_dest),
        .wb_write_reg(wb_dest),.mem_reg_write(mem_reg_write),
        .mem_mem_read(mem_mem_read),.wb_reg_write(wb_reg_write),
        .forward_a(forward_a),.forward_b(forward_b)
    );
    forwarding_mux ma (.original_data(base_a),.ex_mem_alu_result(mem_result),
        .mem_wb_write_data(wb_value),.select(forward_a),.result(a));
    forwarding_mux mb (.original_data(base_b),.ex_mem_alu_result(mem_result),
        .mem_wb_write_data(wb_value),.select(forward_b),.result(b));
    pipeline_control ctrl (.load_use_stall(load_use),.branch_taken_ex(branch),
        .pc_write(pc_write),.if_id_write(if_id_write),
        .if_id_flush(if_id_flush),.id_ex_flush(id_ex_flush));
    initial begin
        checks=0;
        ex_rs=5'd1;ex_rt=5'd3;mem_dest=5'd1;wb_dest=5'd0;
        mem_reg_write=1;mem_mem_read=0;wb_reg_write=0;
        base_a=32'd0;base_b=32'd5;mem_result=32'd30;wb_value=0;
        load_use=0;branch=0;
        // ADD R1,R2,R3 produced 30; next SUB R4,R1,R3 must use 30, not 0.
        #1;
        if (a !== 30 || b !== 5 || a-b !== 25 || forward_a !== 2'b10)
            $fatal(1,"FAIL RAW SUB result: got %d",a-b);
        checks=checks+1;
        $display("PASS RAW ADD->SUB: forwarded 30, SUB result 25");

        // LW R7,... then ADD R8,R7,R4: the decode stage must interlock.
        load_use=1;
        #1;
        if (pc_write !== 0 || if_id_write !== 0 || id_ex_flush !== 1)
            $fatal(1,"FAIL LW->ADD one-cycle stall controls");
        checks=checks+1;
        $display("PASS load-use hazard: PC/IFID held, ID/EX gets bubble");

        // After the one-cycle bubble, the load reaches MEM/WB; forward DATA.
        load_use=0;
        ex_rs=5'd7;ex_rt=5'd4;mem_dest=5'd0;wb_dest=5'd7;
        mem_reg_write=0;wb_reg_write=1;mem_result=32'd400; // load ADDRESS, wrong
        wb_value=32'd91; base_a=0; base_b=32'd9;
        #1;
        if (forward_a !== 2'b01 || a !== 91 || (a+b) !== 100)
            $fatal(1,"FAIL LW->ADD: expected 91 + 9 = 100, got %d",a+b);
        checks=checks+1;
        $display("PASS LW->ADD: forwarded loaded data 91, ADD result 100");

        // SW consumes rt (store-data) via the same forwarding mux B.
        ex_rs=5'd0;ex_rt=5'd7;base_b=0;
        #1;
        if (forward_b !== 2'b01 || b !== 91)
            $fatal(1,"FAIL store-data forwarding: got %d",b);
        checks=checks+1;
        $display("PASS store-data forwarding: data to store is 91");
        $display("PASS tb_dependency_paths: %0d checks",checks);
        $finish;
    end
endmodule
