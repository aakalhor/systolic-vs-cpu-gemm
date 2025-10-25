import numpy as np
import argparse, csv

class SystolicArraySim:
    def __init__(self, P:int): self.P = P

    def _run_single_tile(self, A, B):
        # Model: 2P-1 cycles for one P×P tile (weight-stationary, output-streaming)
        P = self.P
        assert A.shape == (P,P) and B.shape == (P,P)
        C_true = A.astype(np.int64) @ B.astype(np.int64)
        cycles = 2*P - 1
        return C_true, cycles

    def multiply(self, A, B):
        M,K = A.shape
        K2,N = B.shape
        assert K == K2, "Inner dims must match"
        P = self.P
        assert M%P==0 and N%P==0 and K%P==0, "Use sizes multiple of P"

        C = np.zeros((M,N), dtype=np.int64)
        total_cycles = 0
        for i0 in range(0, M, P):
            for j0 in range(0, N, P):
                acc = np.zeros((P,P), dtype=np.int64)
                for k0 in range(0, K, P):
                    Ct, cyc = self._run_single_tile(
                        A[i0:i0+P, k0:k0+P],
                        B[k0:k0+P, j0:j0+P]
                    )
                    acc += Ct
                    total_cycles += cyc
                C[i0:i0+P, j0:j0+P] = acc
        return C, total_cycles

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--p", type=int, default=8)
    ap.add_argument("--n", type=int, default=16)
    ap.add_argument("--seed", type=int, default=42)
    ap.add_argument("--csv", type=str, default="cycles.csv")
    args = ap.parse_args()

    rng = np.random.default_rng(args.seed)
    A = rng.integers(-(1<<11), 1<<11, size=(args.n,args.n), dtype=np.int32)
    B = rng.integers(-(1<<11), 1<<11, size=(args.n,args.n), dtype=np.int32)

    sim = SystolicArraySim(args.p)
    C, cycles = sim.multiply(A, B)
    ref = A.astype(np.int64) @ B.astype(np.int64)
    ok = np.array_equal(C, ref)

    print(f"N={args.n}  P={args.p}  cycles={cycles}  OK={ok}")
    with open(args.csv, "a", newline="") as f:
        w = csv.writer(f)
        w.writerow([args.n, args.p, cycles, ok])

if __name__ == "__main__":
    main()
