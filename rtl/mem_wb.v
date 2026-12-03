`timescale 1ns/1ps
// MEM/WB pipeline register plus the write-back selection logic.
// wb_write_data is the FINAL value that must be sent both to the register file
// and to the hazard member's MEM/WB forwarding input.
module mem_wb (
    input  wire        clk,
    input  wire        reset,

    input  wire [31:0] memory_data_in,
    input  wire [31:0] alu_result_in,
    input  wire [4:0]  write_reg_in,
    input  wire        mem_to_reg_in,
    input  wire        reg_write_in,

    output reg  [31:0] memory_data_out,
    output reg  [31:0] alu_result_out,
    output reg  [4:0]  write_reg_out,
    output reg         mem_to_reg_out,
    output reg         reg_write_out,

    output wire [31:0] wb_write_data,
    output wire [4:0]  wb_write_reg,
    output wire        wb_reg_write
);
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            memory_data_out <= 32'd0;
            alu_result_out  <= 32'd0;
            write_reg_out   <= 5'd0;
            mem_to_reg_out  <= 1'b0;
            reg_write_out   <= 1'b0;
        end else begin
            memory_data_out <= memory_data_in;
            alu_result_out  <= alu_result_in;
            write_reg_out   <= write_reg_in;
            mem_to_reg_out  <= mem_to_reg_in;
            reg_write_out   <= reg_write_in;
        end
    end

    assign wb_write_data = mem_to_reg_out ? memory_data_out : alu_result_out;
    assign wb_write_reg  = write_reg_out;
    assign wb_reg_write  = reg_write_out;
endmodule
