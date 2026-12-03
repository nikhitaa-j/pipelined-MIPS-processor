`timescale 1ns/1ps
module testbench;
    reg clk = 1'b0;
    reg reset = 1'b1;
    integer cycles = 0;
    integer stall_count = 0;
    integer branch_count = 0;
    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (!reset) begin
            if (dut.load_use_stall) stall_count <= stall_count + 1;
            if (dut.branch_taken_ex) branch_count <= branch_count + 1;
        end
    end

    mips_pipeline dut(.clk(clk), .reset(reset));

    // Program encodings are loaded directly to keep this test independent
    // of simulator working-directory/readmemh settings.
    initial begin
        dut.u_imem.mem[0]  = 32'h2001000A; // ADDI R1,R0,10
        dut.u_imem.mem[1]  = 32'h00211020; // ADD  R2,R1,R1 => 20 (EX forwarding)
        dut.u_imem.mem[2]  = 32'h00411822; // SUB  R3,R2,R1 => 10
        dut.u_imem.mem[3]  = 32'hAC020000; // SW   R2,0(R0)
        dut.u_imem.mem[4]  = 32'h8C040000; // LW   R4,0(R0) => 20
        dut.u_imem.mem[5]  = 32'h00842820; // ADD  R5,R4,R4 => 40 (one stall)
        dut.u_imem.mem[6]  = 32'h10A50002; // BEQ  R5,R5,+2 (taken)
        dut.u_imem.mem[7]  = 32'h20060064; // wrong path: ADDI R6,R0,100
        dut.u_imem.mem[8]  = 32'h200600C8; // wrong path: ADDI R6,R0,200
        dut.u_imem.mem[9]  = 32'h20070032; // target: ADDI R7,R0,50
        dut.u_imem.mem[10] = 32'h00214824; // AND  R9,R1,R1 => 10
        dut.u_imem.mem[11] = 32'h00225025; // OR   R10,R1,R2 => 30
        dut.u_imem.mem[12] = 32'h0022582A; // SLT  R11,R1,R2 => 1

        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 1'b0;

        repeat (35) begin
            @(posedge clk);
            cycles = cycles + 1;
        end
        #1;

        $display("---- Integrated MIPS pipeline checks ----");
        $display("R1=%0d R2=%0d R3=%0d R4=%0d R5=%0d", dut.u_regfile.regs[1],
                 dut.u_regfile.regs[2], dut.u_regfile.regs[3],
                 dut.u_regfile.regs[4], dut.u_regfile.regs[5]);
        $display("R6=%0d R7=%0d R9=%0d R10=%0d R11=%0d", dut.u_regfile.regs[6],
                 dut.u_regfile.regs[7], dut.u_regfile.regs[9],
                 dut.u_regfile.regs[10], dut.u_regfile.regs[11]);
        $display("Memory[0]=%0d, cycles=%0d, stalls=%0d, taken-branch cycles=%0d", dut.u_dmem.memory[0], cycles, stall_count, branch_count);

        if (dut.u_regfile.regs[1] !== 32'd10) $fatal(1, "FAIL: R1 expected 10");
        if (dut.u_regfile.regs[2] !== 32'd20) $fatal(1, "FAIL: R2 expected 20 (forwarding)");
        if (dut.u_regfile.regs[3] !== 32'd10) $fatal(1, "FAIL: R3 expected 10");
        if (dut.u_regfile.regs[4] !== 32'd20) $fatal(1, "FAIL: R4 expected 20 (LW)");
        if (dut.u_regfile.regs[5] !== 32'd40) $fatal(1, "FAIL: R5 expected 40 (load-use interlock)");
        if (dut.u_regfile.regs[6] !== 32'd0)  $fatal(1, "FAIL: wrong-path R6 write was not flushed");
        if (dut.u_regfile.regs[7] !== 32'd50) $fatal(1, "FAIL: branch target instruction did not execute");
        if (dut.u_regfile.regs[9] !== 32'd10) $fatal(1, "FAIL: AND result");
        if (dut.u_regfile.regs[10] !== 32'd30) $fatal(1, "FAIL: OR result");
        if (dut.u_regfile.regs[11] !== 32'd1) $fatal(1, "FAIL: SLT result");
        if (dut.u_dmem.memory[0] !== 32'd20) $fatal(1, "FAIL: SW/LW memory value");
        if (stall_count !== 1) $fatal(1, "FAIL: expected exactly one load-use stall, got %0d", stall_count);
        if (branch_count !== 1) $fatal(1, "FAIL: expected one taken-branch cycle, got %0d", branch_count);

        $display("PASS: integrated pipeline arithmetic, memory, forwarding, load-use stall, branch flush, AND/OR/SLT");
        $finish;
    end

    initial begin
        #1000;
        $fatal(1, "TIMEOUT: testbench did not finish");
    end
endmodule
