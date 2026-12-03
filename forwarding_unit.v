// Forwarding Unit - MIPS 5-stage pipeline
// Forward codes: 00=ID/EX register value, 01=MEM/WB write-back value,
//                10=EX/MEM ALU result.
// In this design branch comparison and store-data selection happen in EX.
module forwarding_unit (
    input  wire [4:0] ex_rs,
    input  wire [4:0] ex_rt,
    input  wire [4:0] mem_write_reg,
    input  wire [4:0] wb_write_reg,
    input  wire       mem_reg_write,
    input  wire       mem_mem_read,
    input  wire       wb_reg_write,
    output reg  [1:0] forward_a,
    output reg  [1:0] forward_b
);
    always @(*) begin
        forward_a = 2'b00;
        forward_b = 2'b00;

        // Newest producer wins. A load in MEM does not yet have its data
        // available on the EX/MEM ALU-result forwarding bus.
        if (mem_reg_write && !mem_mem_read &&
            (mem_write_reg != 5'd0) && (mem_write_reg == ex_rs))
            forward_a = 2'b10;
        else if (wb_reg_write && (wb_write_reg != 5'd0) &&
                 (wb_write_reg == ex_rs))
            forward_a = 2'b01;

        if (mem_reg_write && !mem_mem_read &&
            (mem_write_reg != 5'd0) && (mem_write_reg == ex_rt))
            forward_b = 2'b10;
        else if (wb_reg_write && (wb_write_reg != 5'd0) &&
                 (wb_write_reg == ex_rt))
            forward_b = 2'b01;
    end
endmodule
