`timescale 1ns/1ps
module instruction_memory #(
    parameter integer DEPTH = 256,
    parameter INIT_FILE = ""
) (
    input  wire [31:0] address,
    output wire [31:0] instruction
);
    reg [31:0] mem [0:DEPTH-1];
    integer i;

    initial begin
        for (i = 0; i < DEPTH; i = i + 1)
            mem[i] = 32'h00000000; // NOP (SLL $0,$0,0)
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
    end

    // Word-aligned MIPS instruction memory.
    assign instruction = mem[address[31:2]];
endmodule
