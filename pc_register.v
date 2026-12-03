// OPTIONAL integration helper. Member 1 can use this PC register or add
// exactly the same enable/branch-priority logic to their existing PC.
module pc_register (
    input  wire        clk,
    input  wire        reset,
    input  wire        pc_write,
    input  wire        branch_taken_ex,
    input  wire [31:0] branch_target_ex,
    output reg  [31:0] pc
);
    always @(posedge clk or posedge reset) begin
        if (reset)
            pc <= 32'b0;
        else if (pc_write) begin
            if (branch_taken_ex)
                pc <= branch_target_ex;
            else
                pc <= pc + 32'd4;
        end
    end
endmodule
