`timescale 1ns/1ps
module tb_top;
  localparam int W   = 16;
  localparam int ACC = 32;
  localparam int N   = 8;

  // DUT I/O
  logic clk = 0, rst = 1, load_en = 0;
  logic signed [W-1:0]   w_row   [0:N-1][0:N-1];
  logic signed [W-1:0]   a_row_in[0:N-1];
  logic signed [ACC-1:0] c_col_out[0:N-1];

  Array8x8 #(W,ACC) dut(.clk, .rst, .load_en, .w_row, .a_row_in, .c_col_out);

  // 100 MHz clock
  always #5 clk <= ~clk;

  // Helpers
  task clear_a(); for (int r=0; r<N; r++) a_row_in[r] = '0; endtask

  // Pretty time in prints
  initial $timeformat(-9, 0, " ns", 8);

  // ============= PRESENTATION-FRIENDLY MONITORS =============
  // Print when any column output becomes nonzero (good for screenshots)
  always @(posedge clk) if (!rst) begin
    for (int cc=0; cc<N; cc++) begin
      if (c_col_out[cc] !== '0)
        $display("[t=%0t] VALID: C[%0d] = %0d", $time, cc, c_col_out[cc]);
    end
  end

  // ============= SIMPLE SELF-CHECK FOR THIS TEST =============
  // Expect exactly one single-cycle pulse of value 1 per column,
  // in order C[0], C[1], ..., C[7] (since B=I and A is streamed as I).
  bit seen_one [0:N-1];
  int expected_col = 0;

  always @(posedge clk) if (!rst) begin
    int pulses = 0, pulse_col = -1;
    for (int cc=0; cc<N; cc++) begin
      // Only 0/1 should appear in this identity test
      assert (c_col_out[cc] == 0 || c_col_out[cc] == 1)
        else $fatal(1, "[t=%0t] ERROR: C[%0d]=%0d (expected 0/1)", $time, cc, c_col_out[cc]);
      if (c_col_out[cc] == 1) begin pulses++; pulse_col = cc; end
    end
    assert (pulses <= 1)
      else $fatal(1, "[t=%0t] ERROR: Multiple columns pulsed in same cycle", $time);
    if (pulses == 1) begin
      assert (pulse_col == expected_col)
        else $fatal(1, "[t=%0t] ERROR: Out of order. Got C[%0d], expected C[%0d]",
                    $time, pulse_col, expected_col);
      assert (!seen_one[pulse_col])
        else $fatal(1, "[t=%0t] ERROR: Column %0d pulsed twice", $time, pulse_col);
      seen_one[pulse_col] = 1;
      expected_col++;
    end
  end

  // ============= TEST SEQUENCE =============
  initial begin
    $dumpfile("wave.vcd"); $dumpvars(0, tb_top);

    // Hold reset 4 cycles
    repeat (4) @(posedge clk);
    rst = 0;

    // Load B = Identity (one cycle)
    load_en = 1;
    for (int r=0; r<N; r++)
      for (int c=0; c<N; c++)
        w_row[r][c] = (r==c) ? 1 : 0;
    @(posedge clk);
    load_en = 0;

    // Stream A = Identity (N cycles)
    for (int t=0; t<N; t++) begin
      for (int r=0; r<N; r++) a_row_in[r] = (t==r) ? 1 : 0;
      @(posedge clk);
      $display("[t=%0t] A injected row=%0d, C=%p", $time, t, c_col_out);
    end

    // Drain (N-1 cycles)
    for (int t=0; t<N-1; t++) begin
      clear_a();
      @(posedge clk);
      $display("[t=%0t] Drain %0d, C=%p", $time, t, c_col_out);
    end

    // Final: each column must have pulsed exactly once
    for (int cc=0; cc<N; cc++)
      assert (seen_one[cc]) else $fatal(1, "Column %0d never pulsed", cc);

    $display("[t=%0t] ✅ TEST PASS: Identity multiply C = A, in order.", $time);
    $finish;
  end
endmodule
