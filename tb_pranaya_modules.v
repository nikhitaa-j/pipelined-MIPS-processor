`timescale 1ns/1ps
module tb_pranaya_modules;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg reset = 1'b1;
    reg pc_write = 1'b0;
    reg branch_taken = 1'b0;
    reg [31:0] branch_target = 32'd0;
    wire [31:0] pc;

    program_counter pc_unit(
        .clk(clk), .reset(reset), .pc_write(pc_write),
        .branch_taken(branch_taken), .branch_target(branch_target), .pc(pc)
    );

    wire [31:0] instruction;
    instruction_memory #(.INIT_FILE("programs/program.hex")) imem(
        .address(pc), .instruction(instruction)
    );

    reg reg_write = 1'b0;
    reg [4:0] read_reg1 = 5'd0, read_reg2 = 5'd0, write_reg = 5'd0;
    reg [31:0] write_data = 32'd0;
    wire [31:0] read_data1, read_data2;
    register_file rf(
        .clk(clk), .reset(reset), .reg_write(reg_write),
        .read_reg1(read_reg1), .read_reg2(read_reg2),
        .write_reg(write_reg), .write_data(write_data),
        .read_data1(read_data1), .read_data2(read_data2)
    );

    reg [5:0] opcode = 6'b000000;
    wire reg_dst, alu_src, mem_to_reg, control_reg_write;
    wire mem_read, mem_write, branch;
    wire [1:0] alu_op;
    control_unit cu(
        .opcode(opcode), .reg_dst(reg_dst), .alu_src(alu_src),
        .mem_to_reg(mem_to_reg), .reg_write(control_reg_write),
        .mem_read(mem_read), .mem_write(mem_write), .branch(branch), .alu_op(alu_op)
    );

    reg enable = 1'b1, flush = 1'b0;
    reg [31:0] pc_in = 32'd0, instruction_in = 32'd0;
    wire [31:0] pc_out, instruction_out;
    if_id pipe_reg(
        .clk(clk), .reset(reset), .enable(enable), .flush(flush),
        .pc_in(pc_in), .instruction_in(instruction_in),
        .pc_out(pc_out), .instruction_out(instruction_out)
    );

    initial begin
        $dumpfile("build/pranaya_modules.vcd");
        $dumpvars(0, tb_pranaya_modules);

        repeat (2) @(posedge clk);
        #1 reset = 1'b0;

        // Register-file write/read check: R3 <- 42.
        @(negedge clk);
        reg_write = 1'b1; write_reg = 5'd3; write_data = 32'd42;
        @(negedge clk);
        reg_write = 1'b0; read_reg1 = 5'd3; read_reg2 = 5'd0;
        #1;
        if (read_data1 !== 32'd42 || read_data2 !== 32'd0)
            $fatal(1, "Register file test failed");
        $display("PASS: register file read/write");

        // Control decoding check: LW.
        opcode = 6'b100011; #1;
        if (!(alu_src && mem_to_reg && control_reg_write && mem_read) || mem_write)
            $fatal(1, "Control unit LW decode failed");
        $display("PASS: control unit LW decode");

        // IF/ID register load and hold check.
        @(negedge clk);
        pc_in = 32'd12; instruction_in = 32'h2001000A; enable = 1'b1;
        @(posedge clk); #1;
        if (pc_out !== 32'd12 || instruction_out !== 32'h2001000A)
            $fatal(1, "IF/ID load failed");
        @(negedge clk);
        pc_in = 32'd16; instruction_in = 32'hFFFFFFFF; enable = 1'b0;
        @(posedge clk); #1;
        if (pc_out !== 32'd12 || instruction_out !== 32'h2001000A)
            $fatal(1, "IF/ID hold failed");
        $display("PASS: IF/ID load and stall hold");

        // PC increment and branch test.
        @(negedge clk);
        pc_write = 1'b1; branch_taken = 1'b0;
        @(posedge clk); #1;
        if (pc !== 32'd4) $fatal(1, "PC increment failed: %0d", pc);
        @(negedge clk);
        branch_taken = 1'b1; branch_target = 32'd40;
        @(posedge clk); #1;
        if (pc !== 32'd40) $fatal(1, "PC branch redirect failed: %0d", pc);
        $display("PASS: PC increment and branch redirect");

        $display("ALL PRANAYA MODULE TESTS PASSED");
        $finish;
    end
endmodule
