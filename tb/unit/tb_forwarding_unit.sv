`timescale 1ns/1ps
module tb_forwarding_unit;
    reg [4:0] ex_rs, ex_rt, mem_write_reg, wb_write_reg;
    reg mem_reg_write, mem_mem_read, wb_reg_write;
    wire [1:0] forward_a, forward_b;
    reg [31:0] original_a, original_b, mem_result, wb_result;
    wire [31:0] alu_a, alu_b;
    integer cases;

    forwarding_unit dut (
        .ex_rs(ex_rs), .ex_rt(ex_rt),
        .mem_write_reg(mem_write_reg), .wb_write_reg(wb_write_reg),
        .mem_reg_write(mem_reg_write), .mem_mem_read(mem_mem_read),
        .wb_reg_write(wb_reg_write), .forward_a(forward_a), .forward_b(forward_b)
    );
    forwarding_mux mux_a (
        .original_data(original_a), .ex_mem_alu_result(mem_result),
        .mem_wb_write_data(wb_result), .select(forward_a), .result(alu_a)
    );
    forwarding_mux mux_b (
        .original_data(original_b), .ex_mem_alu_result(mem_result),
        .mem_wb_write_data(wb_result), .select(forward_b), .result(alu_b)
    );

    task automatic check_case(input [1:0] a, input [1:0] b,
                          input [31:0] av, input [31:0] bv,
                          input string label_name);
        begin
            #1;
            if (forward_a !== a || forward_b !== b || alu_a !== av || alu_b !== bv)
                $fatal(1, "FAIL %s: forwarding A=%b B=%b, mux A=%d B=%d", label_name,
                       forward_a, forward_b, alu_a, alu_b);
            cases = cases + 1;
            $display("PASS %s: A=%b B=%b", label_name, forward_a, forward_b);
        end
    endtask

    initial begin
        cases=0;
        ex_rs=5'd1; ex_rt=5'd2; mem_write_reg=5'd0; wb_write_reg=5'd0;
        mem_reg_write=0; mem_mem_read=0; wb_reg_write=0;
        original_a=32'd11; original_b=32'd22;
        mem_result=32'd42; wb_result=32'd77;
        check_case(2'b00,2'b00,11,22,"No dependency / normal register values");

        mem_write_reg=5'd1; mem_reg_write=1;
        check_case(2'b10,2'b00,42,22,"EX/MEM forwarding to ALU A");

        mem_write_reg=5'd3; wb_write_reg=5'd2; wb_reg_write=1;
        check_case(2'b00,2'b01,11,77,"MEM/WB forwarding to ALU B");

        mem_write_reg=5'd1; wb_write_reg=5'd1;
        check_case(2'b10,2'b00,42,22,"EX/MEM wins over older MEM/WB");

        mem_write_reg=5'd2; wb_write_reg=5'd1;
        check_case(2'b01,2'b10,77,42,"Two different forwarding sources at once");

        mem_write_reg=5'd1; wb_write_reg=5'd0; wb_reg_write=0;
        mem_mem_read=1;
        check_case(2'b00,2'b00,11,22,"Never forward load address from EX/MEM");

        mem_mem_read=0; mem_reg_write=0; wb_write_reg=5'd1; wb_reg_write=1;
        check_case(2'b01,2'b00,77,22,"MEM/WB works when EX/MEM does not write");

        ex_rs=5'd0; ex_rt=5'd0; mem_write_reg=5'd0; wb_write_reg=5'd0;
        mem_reg_write=1; wb_reg_write=1;
        check_case(2'b00,2'b00,11,22,"Register zero is never forwarded");

        $display("PASS tb_forwarding_unit: %0d checks", cases);
        $finish;
    end
endmodule
