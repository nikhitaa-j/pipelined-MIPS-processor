`timescale 1ns/1ps
// 1 KiB byte-addressed data space implemented as 256 x 32-bit words.
// Addressing convention matches the project's instruction-memory style:
// byte address bits [9:2] select the word. Reads are combinational and writes
// occur on the rising clock edge. mem_read/mem_write gate the operations.
module data_memory (
    input  wire        clk,
    input  wire        reset,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [31:0] address,
    input  wire [31:0] write_data,
    output reg  [31:0] read_data
);
    reg [31:0] memory [0:255];
    integer i;
    wire [7:0] word_index;

    assign word_index = address[9:2];

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i = 0; i < 256; i = i + 1)
                memory[i] <= 32'd0;
        end else if (mem_write) begin
            memory[word_index] <= write_data;
        end
    end

    always @(*) begin
        if (mem_read)
            read_data = memory[word_index];
        else
            read_data = 32'd0;
    end
endmodule
