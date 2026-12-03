// Load-use hazard detection between the instruction in EX and one in ID.
// Actual EX destination for a MIPS LW instruction is its rt field.
// id_uses_rs/id_uses_rt prevent unnecessary stalls for immediate instructions.
module hazard_detection_unit (
    input  wire       ex_mem_read,
    input  wire [4:0] ex_load_rt,
    input  wire [4:0] id_rs,
    input  wire [4:0] id_rt,
    input  wire       id_uses_rs,
    input  wire       id_uses_rt,
    output wire       stall
);
    assign stall = ex_mem_read && (ex_load_rt != 5'd0) &&
                   ((id_uses_rs && (ex_load_rt == id_rs)) ||
                    (id_uses_rt && (ex_load_rt == id_rt)));
endmodule
