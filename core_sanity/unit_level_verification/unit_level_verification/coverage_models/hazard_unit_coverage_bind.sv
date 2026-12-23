`timescale 1ns/1fs

bind hazard_unit hazard_unit_coverage hazard_unit_coverage_i (
    .rs1_DE        (rs1_DE),
    .rs2_DE        (rs2_DE),
    .rd_MW         (rd_MW),
    .rf_en_MW      (rf_en_MW),
    .load_valid_WB (load_valid_WB),
    .forward_a     (forward_a),
    .forward_b     (forward_b),

    .inst_IF       (inst_IF),
    .rd_DE         (rd_DE),
    .wb_sel_DE     (wb_sel_DE),
    .br_taken      (br_taken),
    .stall_IF      (stall_IF),
    .flush_DE      (flush_DE),

    .uses_rs1_IF   (uses_rs1_IF),
    .uses_rs2_IF   (uses_rs2_IF)
);
