`timescale 1ns/1ps
module program_counter (
    input  wire        clk,
    input  wire        reset,
    input  wire        pc_write,
    input  wire        branch_taken,
    input  wire [31:0] branch_target,
    output reg  [31:0] pc
);
    always @(posedge clk or posedge reset) begin
        if (reset)
            pc <= 32'd0;
        else if (pc_write) begin
            if (branch_taken)
                pc <= branch_target;
            else
                pc <= pc + 32'd4;
        end
    end
endmodule
