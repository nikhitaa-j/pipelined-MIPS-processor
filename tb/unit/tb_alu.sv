`timescale 1ns/1ps
module tb_alu;
    reg  [31:0] a, b;
    reg  [1:0]  alu_op;
    reg  [5:0]  funct;
    wire [3:0]  ctrl;
    wire [31:0] result;
    wire        zero;

    alu_control ac(.alu_op(alu_op), .funct(funct), .alu_control_out(ctrl));
    alu dut(.a(a), .b(b), .alu_control(ctrl), .result(result), .zero(zero));

    task automatic expect_result(input [31:0] expected, input expected_zero, input [255:0] name);
        begin
            #1;
            if (result !== expected || zero !== expected_zero)
                $fatal(1, "FAIL %0s: result=%h expected=%h zero=%b expected_zero=%b", name, result, expected, zero, expected_zero);
            $display("PASS: %0s", name);
        end
    endtask

    initial begin
        $dumpfile("build/tb_alu.vcd");
        $dumpvars(0, tb_alu);

        // ADD via ALUOp=00 (ADDI/LW/SW address calculation)
        alu_op=2'b00; funct=6'd0; a=32'd10; b=32'd25;
        expect_result(32'd35, 1'b0, "ADD through ALUOp 00");

        // BEQ subtraction -> zero
        alu_op=2'b01; a=32'd42; b=32'd42;
        expect_result(32'd0, 1'b1, "SUB/BEQ zero detection");

        // R-type ADD
        alu_op=2'b10; funct=6'b100000; a=32'd7; b=32'd9;
        expect_result(32'd16, 1'b0, "R-type ADD");

        // R-type SUB
        funct=6'b100010; a=32'd20; b=32'd8;
        expect_result(32'd12, 1'b0, "R-type SUB");

        // AND
        funct=6'b100100; a=32'hF0F0_AA55; b=32'h0FF0_0F0F;
        expect_result(32'h00F0_0A05, 1'b0, "R-type AND");

        // OR
        funct=6'b100101; a=32'hF000_00F0; b=32'h0F00_0F00;
        expect_result(32'hFF00_0FF0, 1'b0, "R-type OR");

        // signed SLT: -1 < +1
        funct=6'b101010; a=32'hFFFF_FFFF; b=32'd1;
        expect_result(32'd1, 1'b0, "R-type signed SLT true");

        // signed SLT false
        a=32'd9; b=32'd3;
        expect_result(32'd0, 1'b1, "R-type signed SLT false");

        $display("ALL ALU TESTS PASSED");
        $finish;
    end
endmodule
