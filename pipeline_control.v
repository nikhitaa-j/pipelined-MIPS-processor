// Pipeline control for a classic MIPS pipeline with BEQ resolved in EX.
// During load-use hazard: freeze PC and IF/ID and bubble ID/EX.
// During taken branch: redirect PC; clear IF/ID and ID/EX (wrong path).
// Branch has priority over stall. The EX-stage instruction is not discarded.
module pipeline_control (
    input  wire load_use_stall,
    input  wire branch_taken_ex,
    output reg  pc_write,
    output reg  if_id_write,
    output reg  if_id_flush,
    output reg  id_ex_flush
);
    always @(*) begin
        pc_write    = 1'b1;
        if_id_write = 1'b1;
        if_id_flush = 1'b0;
        id_ex_flush = 1'b0;

        if (branch_taken_ex) begin
            if_id_flush = 1'b1;
            id_ex_flush = 1'b1;
        end else if (load_use_stall) begin
            pc_write    = 1'b0;
            if_id_write = 1'b0;
            id_ex_flush = 1'b1;
        end
    end
endmodule
