# Systolic Array GEMM — CPU Baselines + Verilog (Verilator/GTKWave)

This project implements:
- An **8×8 systolic array** for matrix multiplication in SystemVerilog (`Array8x8.sv` + `PE.sv`)
- A **full tiled GEMM testbench** (`tb_top.sv`) that prints total **cycles, runtime, and GOPS**
- A **small identity testbench** (`old_tp.sv`) for waveform visualization and correctness
- **CPU GEMM baselines** (`cpu_gemm.cpp`) with **naive** and **8×8‑tiled** implementations

You can run:
| Testbench | Purpose |
|-----------|---------|
| `old_tp.sv` | Small identity multiply, clean waveform, easy visualization |
| `tb_top.sv` | Full GEMM (N=256/512/1024), prints performance (cycles + GOPS) |

---

## 📁 Directory Structure
```
cpu_baseline/
  cpu_gemm.cpp              # CPU baseline (naive + 8x8 tile)
  gemm_results.csv          # output (appends new rows per run)

sv/
  PE.sv
  Array8x8.sv
  old_tp.sv                 # small waveform test
  tb_top.sv                 # full GEMM perf test
  wave.vcd                  # waveform created after simulation
  obj_dir/                  # Verilator build output (auto-generated)
```
---

## ✅ 1) Run CPU Baselines (g++)

### Linux / macOS
```bash
cd cpu_baseline
g++ -O3 -std=c++17 cpu_gemm.cpp -o cpu_gemm
./cpu_gemm 256      # N = 256 (or 512, 1024, ...)
```

### Windows (MinGW / MSYS2)
```bash
cd cpu_baseline
g++ -O3 -std=c++17 cpu_gemm.cpp -o cpu_gemm.exe
./cpu_gemm.exe 256
```

**Output:** `gemm_results.csv`

---

## ✅ 2) Run Verilog Simulations (Verilator)

### Install tools

**Linux (Ubuntu)**
```bash
sudo apt update
sudo apt install verilator gtkwave make g++
```

**Windows (MSYS2 / mingw64 shell)**
```bash
pacman -Syu
pacman -S verilator gtkwave make gcc
```

> Open the **MSYS2 MinGW x64** shell (not the plain MSYS shell) before running the commands below.

---

### ▶ Option A — Run `old_tp.sv` (waveform + identity test)

```bash
cd sv
verilator -Wall --trace --sv --cc old_tp.sv PE.sv Array8x8.sv --top-module tb_top
make -C obj_dir -f Vtb_top.mk -j
./obj_dir/Vtb_top
```

- Produces a clear wavefront animation of the systolic array doing an identity multiply.
- Writes `wave.vcd` (if `$dumpfile` is present in the testbench).

---

### ▶ Option B — Run `tb_top.sv` (full GEMM performance)

```bash
cd sv
verilator -Wall --trace --sv --cc tb_top.sv PE.sv Array8x8.sv --top-module tb_top
make -C obj_dir -f Vtb_top.mk -j
./obj_dir/Vtb_top
```

**Expected console output (example):**
```
==================================================
N=256, P=8, Fclk=100000000 Hz
Total cycles = XXXXX
Runtime (ms) = YYYYY
Throughput   = Z.ZZZ GOPS
==================================================
```

---

## ✅ 3) View Waveforms (GTKWave)
```bash
cd sv
gtkwave wave.vcd
```

`old_tp.sv` produces the most readable wavefront for presentation screenshots.

---

## 📝 Notes
- `tb_top.sv` uses tiling (P=8) and supports **N = 256, 512, 1024, ...** (multiples of 8).
- `wave.vcd` is generated automatically if `$dumpfile`/`$dumpvars` are present in your testbench.
- CPU vs FPGA comparison is easy using:
  - `gemm_results.csv` (CPU)
  - `tb_top.sv` console output (GOPS for systolic)
- If your Verilator build stops on warnings during bring‑up, you can temporarily add `-Wno-fatal` to the command.

---

## ✅ Summary
| Component | Tool | Goal |
|-----------|------|------|
| `cpu_gemm.cpp` | `g++` | CPU baseline runtime + GOPS |
| `old_tp.sv` | `verilator + gtkwave` | Visualize systolic wavefront & verify correctness |
| `tb_top.sv` | `verilator` | Full GEMM + cycle count + GOPS |

---
\