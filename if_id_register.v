// OPTIONAL integration helper. IF/ID flush has priority over hold.
// On stall, keep both instruction and PC+4 unchanged.
module if_id_register (
    input  wire        clk,
    input  wire        reset,
    input  wire        if_id_write,
    input  wire        if_id_flush,
    input  wire [31:0] fetched_instruction,
    input  wire [31:0] fetched_pc_plus4,
    output reg  [31:0] if_id_instruction,
    output reg  [31:0] if_id_pc_plus4
);
    always @(posedge clk or posedge reset) begin
        if (reset || if_id_flush) begin
            if_id_instruction <= 32'b0;  // NOP
            if_id_pc_plus4    <= 32'b0;
        end else if (if_id_write) begin
            if_id_instruction <= fetched_instruction;
            if_id_pc_plus4    <= fetched_pc_plus4;
        end
    end
endmodule
