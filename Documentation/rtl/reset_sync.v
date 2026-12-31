`timescale 1ns/1fs

// ============================================================================
// Module : reset_sync
// Purpose:
//   Asynchronous assertion and two-clock synchronous deassertion of reset.
//   The ASYNC_REG attributes guide synthesis/place-and-route tools to preserve
//   and physically cluster the synchronizer stages.
// ============================================================================
module reset_sync (
    input  wire clk,
    input  wire arst_n,
    output wire srst
);
    (* async_reg = "true" *) reg sync_ff1;
    (* async_reg = "true" *) reg sync_ff2;

    always @(posedge clk or negedge arst_n) begin
        if (!arst_n) begin
            sync_ff1 <= 1'b1;
            sync_ff2 <= 1'b1;
        end else begin
            sync_ff1 <= 1'b0;
            sync_ff2 <= sync_ff1;
        end
    end

    assign srst = sync_ff2;
endmodule
