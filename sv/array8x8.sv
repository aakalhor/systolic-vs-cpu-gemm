`timescale 1ns/1ps
/* verilator lint_off DECLFILENAME */
module Array8x8 #(parameter W=16, ACC=32) (
    input  logic clk, input  logic rst,
    input  logic                     load_en,

    input  logic signed [W-1:0]      w_row   [0:7][0:7],
    input  logic signed [W-1:0]      a_row_in[0:7],
    output logic signed [ACC-1:0]    c_col_out[0:7],        // bottom row (as before)
    output logic signed [ACC-1:0]    c_full   [0:7][0:7]    // <-- NEW: mirror full C
);
    // Horizontal data (A) and vertical partial sums (C)
    logic signed [W-1:0]   a_bus [0:7][0:7];
    logic signed [ACC-1:0] ps_bus[0:7][0:7];

    genvar r,c;
    generate
      for (r=0; r<8; r++) begin: ROW
        for (c=0; c<8; c++) begin: COL
          logic signed [W-1:0]   a_in;
          logic signed [ACC-1:0] ps_in;
          assign a_in  = (c==0) ? a_row_in[r] : a_bus[r][c-1];
          assign ps_in = (r==0) ? '0          : ps_bus[r-1][c];

          PE #(W,ACC) pe(
            .clk(clk),
            .rst(rst),
            .a_in(a_in),
            .w_load(w_row[r][c]),
            .load_en(load_en),
            .ps_in(ps_in),
            .a_out(a_bus[r][c]),
            .ps_out(ps_bus[r][c])
          );
        end
      end
    endgenerate

    // Bottom row view (unchanged)
    always_comb begin
      for (int cc=0; cc<8; cc++) begin
        c_col_out[cc] = ps_bus[7][cc];
      end
    end

    // Mirror full ps_bus -> c_full for snapshot at end of run
    always_comb begin
      for (int rr=0; rr<8; rr++) begin
        for (int cc=0; cc<8; cc++) begin
          c_full[rr][cc] = ps_bus[rr][cc];
        end
      end
    end
endmodule
/* verilator lint_on DECLFILENAME */
