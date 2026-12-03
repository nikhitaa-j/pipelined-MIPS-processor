`timescale 1ns/1ps
module tb_data_memory;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg reset = 1'b1;
    reg mem_read = 1'b0;
    reg mem_write = 1'b0;
    reg [31:0] address = 32'd0;
    reg [31:0] write_data = 32'd0;
    wire [31:0] read_data;

    data_memory dut(
        .clk(clk), .reset(reset), .mem_read(mem_read), .mem_write(mem_write),
        .address(address), .write_data(write_data), .read_data(read_data)
    );

    initial begin
        $dumpfile("build/tb_data_memory.vcd");
        $dumpvars(0, tb_data_memory);

        repeat (2) @(posedge clk);
        #1 reset = 1'b0;

        // SW: memory byte address 8 (word index 2) <- 0x12345678
        @(negedge clk);
        address = 32'd8;
        write_data = 32'h1234_5678;
        mem_write = 1'b1;
        @(posedge clk); #1;
        mem_write = 1'b0;

        // LW from same address
        mem_read = 1'b1; #1;
        if (read_data !== 32'h1234_5678)
            $fatal(1, "LW/SW test failed: got %h", read_data);
        $display("PASS: SW then LW at address 8");

        // Another word must stay independent.
        address = 32'd12; #1;
        if (read_data !== 32'd0)
            $fatal(1, "Memory address isolation failed: got %h", read_data);
        $display("PASS: independent word addressing");

        // Disabled read is deterministic zero.
        mem_read = 1'b0; #1;
        if (read_data !== 32'd0)
            $fatal(1, "mem_read gate failed");
        $display("PASS: mem_read gating");

        $display("ALL DATA MEMORY TESTS PASSED");
        $finish;
    end
endmodule
