// 32-bit 3:1 operand forwarding multiplexer.
module forwarding_mux (
    input  wire [31:0] original_data,
    input  wire [31:0] ex_mem_alu_result,
    input  wire [31:0] mem_wb_write_data,
    input  wire [1:0]  select,
    output reg  [31:0] result
);
    always @(*) begin
        case (select)
            2'b10: result = ex_mem_alu_result;
            2'b01: result = mem_wb_write_data;
            default: result = original_data;
        endcase
    end
endmodule
