`timescale 1ns/1ps
module tb_top;
  // ========= Parameters =========
  localparam int  W        = 16;
  localparam int  ACC      = 48;          // safe accumulator width for large N
  localparam int  P        = 8;           // array dimension (fixed 8x8)
  parameter int   N        = 256;         // set 256/512/1024 (multiple of P)
  localparam real F_CLK_HZ = 100e6;       // 100 MHz

  // ========= DUT I/O =========
  logic clk = 0, rst = 1, load_en = 0;
  logic signed [W-1:0]      w_row    [0:P-1][0:P-1];
  logic signed [W-1:0]      a_row_in [0:P-1];
  logic signed [ACC-1:0]    c_col_out[0:P-1];
  logic signed [ACC-1:0]    c_full   [0:P-1][0:P-1];

  Array8x8 #(W,ACC) dut(
    .clk, .rst, .load_en,
    .w_row, .a_row_in,
    .c_col_out,
    .c_full
  );

  // ========= Clock =========
  always #5 clk <= ~clk;   // 100 MHz

  // ========= Cycle counter & perf =========
  longint unsigned cycles;

  always_ff @(posedge clk) begin
    if (!rst) cycles <= cycles + 1;
  end

  function automatic real runtime_sec();
    return cycles / F_CLK_HZ;
  endfunction

  function automatic real gops();
    real ops = 2.0 * N * N * N;     // 2*N^3 (mul+add)
    real rt  = runtime_sec();
    if (rt == 0.0) return 0.0;
    return (ops / rt) / 1e9;
  endfunction

  // ========= Pretty time =========
  initial $timeformat(-9, 0, " ns", 8);

  // ========= Test data (A,B) =========
  // Keep magnitudes small to avoid overflow even though ACC=48.
  int signed A [0:N-1][0:N-1];
  int signed B [0:N-1][0:N-1];

  initial begin
    for (int i=0; i<N; i++) begin
      for (int k=0; k<N; k++) begin
        A[i][k] = ((i + 3*k) % 7) - 3;       // ∈ [-3..3]
      end
    end
    for (int k=0; k<N; k++) begin
      for (int j=0; j<N; j++) begin
        B[k][j] = ((2*k + j) % 9) - 4;       // ∈ [-4..4]
      end
    end
  end

  // ========= Helpers =========
  task automatic clear_a();
    for (int r=0; r<P; r++) a_row_in[r] = '0;
  endtask

  // Reuse rst to zero PE state between (i,j) tiles (weights reloaded each step).
  task automatic reset_tile();
    rst = 1; load_en = 0; clear_a(); @(posedge clk);
    rst = 0; @(posedge clk);
  endtask

  // One 8-wide K-block contribution for tile (i,j) with base k0.
  // Steps s = 0 .. (2P-2):
  //  - Inject A with index kA = k0 + s (same kA for every row)
  //  - Load skewed B into columns with kB = k0 + (s - c)
  task automatic kblock_contribute(input int i, input int j, input int k0);
    int S = 2*P - 1;  // number of steps in this K-block
    for (int s = 0; s < S; s++) begin
      // Left-edge A injection (row-wise)
      for (int r = 0; r < P; r++) begin
        int kA = k0 + s;
        logic signed [W-1:0] a_val;
        if (kA >= k0 && kA < k0 + P) begin
          a_val = $signed(A[i + r][kA]);   // auto-truncate to W bits
        end else begin
          a_val = '0;
        end
        a_row_in[r] = a_val;
      end

      // Skewed B loading into each column
      for (int r = 0; r < P; r++) begin
        for (int c = 0; c < P; c++) begin
          int kB = k0 + (s - c);
          logic signed [W-1:0] b_val;
          if (kB >= k0 && kB < k0 + P) begin
            b_val = $signed(B[kB][j + c]); // auto-truncate to W bits
          end else begin
            b_val = '0;
          end
          w_row[r][c] = b_val;  // broadcast same B to all rows in this column
        end
      end

      load_en = 1;
      @(posedge clk);
    end
    load_en = 0;
  endtask

  // Drain wavefront at end of last K-block for a tile
  task automatic drain();
    for (int t = 0; t < P-1; t++) begin
      clear_a();
      load_en = 0;
      @(posedge clk);
    end
  endtask

  // ========= Optional: progress prints (lightweight) =========
  //always_ff @(posedge clk) if (!rst) begin
   // for (int cc = 0; cc < P; cc++) begin
    //  if (c_col_out[cc] !== '0)
     //   $display("[t=%0t] bottom C[%0d] = %0d", $time, cc, c_col_out[cc]);
    //end
  //end

  // ========= Main sequence =========
  initial begin
    $dumpfile("wave.vcd"); $dumpvars(0, tb_top);

    // Global warmup reset
    repeat (4) @(posedge clk);
    rst    = 0;
    cycles = 0;

    // Tiled GEMM over C = A*B
    for (int i = 0; i < N; i += P) begin
      for (int j = 0; j < N; j += P) begin
        reset_tile();                 // zero accumulators for new tile
        for (int k0 = 0; k0 < N; k0 += P) begin
          kblock_contribute(i, j, k0);
        end
        drain();                      // finalize this tile
      end
    end

    // ========= Perf report =========
    $display("==================================================");
    $display("N=%0d, P=%0d, Fclk=%0.0f Hz", N, P, F_CLK_HZ);
    $display("Total cycles = %0d", cycles);
    $display("Runtime (ms) = %f", runtime_sec() * 1000.0);
    $display("Throughput   = %f GOPS", gops());
    $display("==================================================");
    $finish;
  end
endmodule
