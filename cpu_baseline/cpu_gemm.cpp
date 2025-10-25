#include <bits/stdc++.h>
using namespace std;

static void gemm_naive(const int32_t* A, const int32_t* B, int64_t* C, int N) {
    for (int i = 0; i < N; ++i)
        for (int j = 0; j < N; ++j) {
            int64_t sum = 0;
            for (int k = 0; k < N; ++k)
                sum += (int64_t)A[i*N + k] * (int64_t)B[k*N + j];
            C[i*N + j] = sum;
        }
}

static void gemm_blocked_8x8(const int32_t* A, const int32_t* B, int64_t* C, int N) {
    const int BS = 8;
    for (int ii = 0; ii < N; ii += BS) {
        for (int kk = 0; kk < N; kk += BS) {
            for (int jj = 0; jj < N; jj += BS) {
                for (int i = ii; i < min(ii+BS, N); ++i) {
                    for (int k = kk; k < min(kk+BS, N); ++k) {
                        int64_t aik = (int64_t)A[i*N + k];
                        for (int j = jj; j < min(jj+BS, N); ++j) {
                            C[i*N + j] += aik * (int64_t)B[k*N + j];
                        }
                    }
                }
            }
        }
    }
}

static void fill_rand(vector<int32_t>& M, int N, int seed=123) {
    mt19937 rng(seed);
    uniform_int_distribution<int32_t> dist(-(1<<11), (1<<11));
    for (auto &x : M) x = dist(rng);
}

static bool equal_vec(const vector<int64_t>& X, const vector<int64_t>& Y) {
    if (X.size() != Y.size()) return false;
    for (size_t i=0; i<X.size(); ++i)
        if (X[i] != Y[i]) return false;
    return true;
}

static void zero_vec(vector<int64_t>& V) {
    memset(V.data(), 0, V.size() * sizeof(int64_t));
}

int main(int argc, char** argv) {
    int N = (argc >= 2) ? atoi(argv[1]) : 256;

    vector<int32_t> A(N*N), B(N*N);
    vector<int64_t> Cnaive(N*N), Ctile(N*N);

    fill_rand(A, N, 123);
    fill_rand(B, N, 456);

    // --- naive ---
    auto t0 = chrono::high_resolution_clock::now();
    gemm_naive(A.data(), B.data(), Cnaive.data(), N);
    auto t1 = chrono::high_resolution_clock::now();
    double ms_naive = chrono::duration<double, milli>(t1 - t0).count();

    // --- 8x8 tiled ---
    zero_vec(Ctile);
    auto t2 = chrono::high_resolution_clock::now();
    gemm_blocked_8x8(A.data(), B.data(), Ctile.data(), N);
    auto t3 = chrono::high_resolution_clock::now();
    double ms_tile = chrono::duration<double, milli>(t3 - t2).count();

    // --- check correctness ---
    bool ok = equal_vec(Cnaive, Ctile);

    // --- GOPS ---
    double ops = 2.0 * N * N * N;
    double gops_naive = ops / (ms_naive * 1e6);
    double gops_tile  = ops / (ms_tile  * 1e6);

    // print
    cout << "N=" << N << "\n";
    cout << "8x8 Tile Correctness: " << (ok ? "OK" : "FAIL") << "\n";
    cout << "Naive(ms)=" << ms_naive << " GOPS=" << gops_naive << "\n";
    cout << "Tile8x8(ms)=" << ms_tile << " GOPS=" << gops_tile << "\n";

    // CSV
    ofstream csv("gemm_results.csv", ios::app);
    if (csv.tellp() == 0) {
        csv << "Method,N,Time_ms,GOPS,Correct\n";
    }
    csv << "naive," << N << "," << ms_naive << "," << gops_naive << ",OK\n";
    csv << "tile8x8," << N << "," << ms_tile << "," << gops_tile << "," << (ok ? "OK" : "FAIL") << "\n";

    return ok ? 0 : 1;
}
