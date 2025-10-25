`timescale 1ns/1ps
/* verilator lint_off DECLFILENAME */
module PE #(parameter W=16, ACC=32) (
    input  logic                     clk,
    input  logic                     rst,
    input  logic signed [W-1:0]      a_in,
    input  logic signed [W-1:0]      w_load,
    input  logic                     load_en,

    input  logic signed [ACC-1:0]    ps_in,
    output logic signed [W-1:0]      a_out,
    output logic signed [ACC-1:0]    ps_out
);
    logic signed [W-1:0] w_reg;
    always_ff @(posedge clk) begin
        if (rst)          w_reg <= '0;
        else if (load_en) w_reg <= w_load;
    end
    always_ff @(posedge clk) begin
        if (rst) begin
            a_out  <= '0;
            ps_out <= '0;
        end else begin
            a_out  <= a_in;                 // pass A right
            ps_out <= ps_in + (a_in * w_reg);
        end
    end
endmodule
/* verilator lint_on DECLFILENAME */
