`timescale 1ns/1ps
module control_unit (
    input  wire [5:0] opcode,
    output reg        reg_dst,
    output reg        alu_src,
    output reg        mem_to_reg,
    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg        branch,
    output reg  [1:0] alu_op
);
    // alu_op: 00 = ADD (address/addi), 01 = SUB (BEQ), 10 = funct field (R-type)
    always @(*) begin
        reg_dst   = 1'b0;
        alu_src   = 1'b0;
        mem_to_reg= 1'b0;
        reg_write = 1'b0;
        mem_read  = 1'b0;
        mem_write = 1'b0;
        branch    = 1'b0;
        alu_op    = 2'b00;

        case (opcode)
            6'b000000: begin // R-type
                reg_dst   = 1'b1;
                reg_write = 1'b1;
                alu_op    = 2'b10;
            end
            6'b100011: begin // LW
                alu_src   = 1'b1;
                mem_to_reg= 1'b1;
                reg_write = 1'b1;
                mem_read  = 1'b1;
                alu_op    = 2'b00;
            end
            6'b101011: begin // SW
                alu_src   = 1'b1;
                mem_write = 1'b1;
                alu_op    = 2'b00;
            end
            6'b001000: begin // ADDI
                alu_src   = 1'b1;
                reg_write = 1'b1;
                alu_op    = 2'b00;
            end
            6'b000100: begin // BEQ
                branch = 1'b1;
                alu_op = 2'b01;
            end
            default: begin
                // Unsupported instructions act as NOPs.
            end
        endcase
    end
endmodule
