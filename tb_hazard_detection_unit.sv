`timescale 1ns/1ps
module tb_hazard_detection_unit;
    reg ex_mem_read;
    reg [4:0] ex_load_rt;
    reg [31:0] id_instruction;
    wire [4:0] id_rs = id_instruction[25:21];
    wire [4:0] id_rt = id_instruction[20:16];
    wire id_uses_rs, id_uses_rt, stall;
    integer cases;

    mips_source_usage usage (
        .instruction(id_instruction), .uses_rs(id_uses_rs), .uses_rt(id_uses_rt)
    );
    hazard_detection_unit dut (
        .ex_mem_read(ex_mem_read), .ex_load_rt(ex_load_rt),
        .id_rs(id_rs), .id_rt(id_rt),
        .id_uses_rs(id_uses_rs), .id_uses_rt(id_uses_rt), .stall(stall)
    );

    // MIPS 32-bit I-type instruction encoding for test purposes.
    function automatic [31:0] I(input [5:0] opcode,
                                 input [4:0] rs, input [4:0] rt,
                                 input [15:0] imm);
        I = {opcode,rs,rt,imm};
    endfunction
    function automatic [31:0] R(input [4:0] rs,input [4:0] rt,
                                 input [4:0] rd,input [5:0] funct);
        R = {6'b0,rs,rt,rd,5'b0,funct};
    endfunction
    task automatic check_case(input bit wanted, input string label_name);
        begin
            #1;
            if (stall !== wanted)
                $fatal(1, "FAIL %s: expected stall=%b got=%b", label_name, wanted, stall);
            cases = cases + 1;
            $display("PASS %s: stall=%b",label_name,stall);
        end
    endtask

    initial begin
        cases=0;
        ex_mem_read=0; ex_load_rt=5'd1;
        id_instruction=R(5'd1,5'd4,5'd3,6'h20); // ADD R3,R1,R4
        check_case(0,"No load in EX means no stall");
        ex_mem_read=1;
        check_case(1,"LW R1 followed by ADD using R1 as rs");
        id_instruction=R(5'd4,5'd1,5'd3,6'h20);
        check_case(1,"LW R1 followed by ADD using R1 as rt");
        id_instruction=R(5'd2,5'd3,5'd4,6'h22);
        check_case(0,"Independent SUB does not stall");
        id_instruction=I(6'h08,5'd2,5'd1,16'd1); // ADDI rt is DESTINATION
        check_case(0,"ADDI has destination rt and must NOT false-stall");
        id_instruction=I(6'h23,5'd2,5'd1,16'd0); // LW rt is destination
        check_case(0,"LW destination rt must NOT false-stall");
        id_instruction=I(6'h2b,5'd2,5'd1,16'd0); // SW uses rt as data
        check_case(1,"SW consumes its rt value as store data");
        id_instruction=I(6'h04,5'd1,5'd2,16'd2); // BEQ uses both
        check_case(1,"BEQ consumes both register values");
        id_instruction=32'b0;
        check_case(0,"NOP must not stall");
        ex_load_rt=5'd0;
        id_instruction=R(5'd0,5'd1,5'd3,6'h20);
        check_case(0,"LW to register zero never produces stall");
        $display("PASS tb_hazard_detection_unit: %0d checks",cases);
        $finish;
    end
endmodule
