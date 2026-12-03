`timescale 1ns/1ps
// ID/EX pipeline register.
// The 16-bit instruction field is sign-extended here, satisfying the
// immediate sign-extension requirement without an extra production file.
// id_ex_flush inserts a bubble (NOP) for a load-use stall or taken branch.
module id_ex (
    input  wire        clk,
    input  wire        reset,
    input  wire        flush,

    input  wire [31:0] pc_plus4_in,
    input  wire [31:0] read_data1_in,
    input  wire [31:0] read_data2_in,
    input  wire [15:0] immediate_in,
    input  wire [4:0]  rs_in,
    input  wire [4:0]  rt_in,
    input  wire [4:0]  rd_in,
    input  wire [5:0]  funct_in,

    input  wire        reg_dst_in,
    input  wire        alu_src_in,
    input  wire [1:0]  alu_op_in,
    input  wire        branch_in,
    input  wire        mem_read_in,
    input  wire        mem_write_in,
    input  wire        mem_to_reg_in,
    input  wire        reg_write_in,

    output reg  [31:0] pc_plus4_out,
    output reg  [31:0] read_data1_out,
    output reg  [31:0] read_data2_out,
    output reg  [31:0] immediate_out,
    output reg  [4:0]  rs_out,
    output reg  [4:0]  rt_out,
    output reg  [4:0]  rd_out,
    output reg  [5:0]  funct_out,

    output reg         reg_dst_out,
    output reg         alu_src_out,
    output reg  [1:0]  alu_op_out,
    output reg         branch_out,
    output reg         mem_read_out,
    output reg         mem_write_out,
    output reg         mem_to_reg_out,
    output reg         reg_write_out
);
    always @(posedge clk or posedge reset) begin
        if (reset || flush) begin
            pc_plus4_out    <= 32'd0;
            read_data1_out  <= 32'd0;
            read_data2_out  <= 32'd0;
            immediate_out   <= 32'd0;
            rs_out          <= 5'd0;
            rt_out          <= 5'd0;
            rd_out          <= 5'd0;
            funct_out       <= 6'd0;
            reg_dst_out     <= 1'b0;
            alu_src_out     <= 1'b0;
            alu_op_out      <= 2'b00;
            branch_out      <= 1'b0;
            mem_read_out    <= 1'b0;
            mem_write_out   <= 1'b0;
            mem_to_reg_out  <= 1'b0;
            reg_write_out   <= 1'b0;
        end else begin
            pc_plus4_out    <= pc_plus4_in;
            read_data1_out  <= read_data1_in;
            read_data2_out  <= read_data2_in;
            immediate_out   <= {{16{immediate_in[15]}}, immediate_in};
            rs_out          <= rs_in;
            rt_out          <= rt_in;
            rd_out          <= rd_in;
            funct_out       <= funct_in;
            reg_dst_out     <= reg_dst_in;
            alu_src_out     <= alu_src_in;
            alu_op_out      <= alu_op_in;
            branch_out      <= branch_in;
            mem_read_out    <= mem_read_in;
            mem_write_out   <= mem_write_in;
            mem_to_reg_out  <= mem_to_reg_in;
            reg_write_out   <= reg_write_in;
        end
    end
endmodule
