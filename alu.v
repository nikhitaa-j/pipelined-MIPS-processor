`timescale 1ns/1ps
// 32-bit ALU for the supported MIPS subset.
// Control encoding follows the common single-cycle/pipelined MIPS convention:
//   0000 AND, 0001 OR, 0010 ADD, 0110 SUB, 0111 signed SLT.
module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  alu_control,
    output reg  [31:0] result,
    output wire        zero
);
    always @(*) begin
        case (alu_control)
            4'b0000: result = a & b;                         // AND
            4'b0001: result = a | b;                         // OR
            4'b0010: result = a + b;                         // ADD
            4'b0110: result = a - b;                         // SUB
            4'b0111: result = ($signed(a) < $signed(b))      // SLT (signed)
                              ? 32'd1 : 32'd0;
            default: result = 32'd0;                         // safe value for unsupported op
        endcase
    end

    assign zero = (result == 32'd0);
endmodule
