// Decode which register fields are actually READ by instructions in ID.
// Supported: R-type ADD/SUB/AND/OR/SLT, ADDI, LW, SW, BEQ, NOP.
module mips_source_usage (
    input  wire [31:0] instruction,
    output reg         uses_rs,
    output reg         uses_rt
);
    wire [5:0] opcode = instruction[31:26];
    always @(*) begin
        uses_rs = 1'b0;
        uses_rt = 1'b0;
        case (opcode)
            6'b000000: begin  // R-type; zero word is the NOP
                if (instruction != 32'b0) begin
                    uses_rs = 1'b1;
                    uses_rt = 1'b1;
                end
            end
            6'b001000: uses_rs = 1'b1; // ADDI
            6'b100011: uses_rs = 1'b1; // LW (rt is destination)
            6'b101011: begin uses_rs = 1'b1; uses_rt = 1'b1; end // SW
            6'b000100: begin uses_rs = 1'b1; uses_rt = 1'b1; end // BEQ
            default: begin uses_rs = 1'b0; uses_rt = 1'b0; end
        endcase
    end
endmodule
