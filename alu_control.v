`timescale 1ns/1ps
// Converts the main control unit's ALUOp plus R-type funct field
// into the 4-bit ALU control used by alu.v.
// Main control convention (matches Pranaya's control_unit.v):
//   ALUOp 00 -> ADD  (LW, SW, ADDI)
//   ALUOp 01 -> SUB  (BEQ)
//   ALUOp 10 -> decode funct (R-type)
module alu_control (
    input  wire [1:0] alu_op,
    input  wire [5:0] funct,
    output reg  [3:0] alu_control_out
);
    always @(*) begin
        case (alu_op)
            2'b00: alu_control_out = 4'b0010; // ADD
            2'b01: alu_control_out = 4'b0110; // SUB
            2'b10: begin
                case (funct)
                    6'b100000: alu_control_out = 4'b0010; // ADD
                    6'b100010: alu_control_out = 4'b0110; // SUB
                    6'b100100: alu_control_out = 4'b0000; // AND
                    6'b100101: alu_control_out = 4'b0001; // OR
                    6'b101010: alu_control_out = 4'b0111; // SLT
                    default:   alu_control_out = 4'b1111; // unsupported funct
                endcase
            end
            default: alu_control_out = 4'b1111;
        endcase
    end
endmodule
