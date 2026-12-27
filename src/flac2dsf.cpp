// ---------------------------------------------------------------------------
// flac2dsf -- FLAC/PCM  ->  DSF (DSD bitstream) converter
//
// The PCM->DSD core reproduces the structure of the FiiO JM21 "All To DSD"
// implementation found in vendor/lib64/libfiioaudio.so (get_pcm2dsd_data @
// 0x19d90):  polyphase interpolation  ->  1-bit noise-shaping quantiser whose
// feedback coefficients are taken verbatim from the library's .rodata.
//
// Command line tool, or "flac2dsf --web" for a local web UI.
// ---------------------------------------------------------------------------
#define _CRT_SECURE_NO_WARNINGS
#include <cstdio>
#include <io.h>
#include <windows.h>
#include <fcntl.h>
#include <cstdlib>
#include <cstring>
#include <cstdint>
#include <cctype>
#include <cmath>
#include <string>
#include <vector>
#include <map>
#include <algorithm>
#include <numeric>
#include <mutex>
#include <thread>
#include <atomic>
#include <chrono>

#include "flacdec.h"
#include "dsf.h"
#include "f2d.h"
#include "wpath.h"
#include "hw_accel.h"

// ===========================================================================
//  1.  Noise shaper recovered from libfiioaudio.so
// ---------------------------------------------------------------------------
//  get_pcm2dsd_data() (0x19d90) selects one of three 1-bit quantiser branches
//  on the shaper id (system property "persist.sys.dsd.shaper.coeffs",
//  factory default = 2):
//      shaper 0 -> 8 error taps   @ 0x1a448
//      shaper 1 -> 6 error taps   @ 0x1a388
//      shaper 2 -> 4 error taps   @ 0x1a544   <-- factory default
//
//  Each branch feeds one shared quantisation-error delay line through two FIRs,
//  H and A, taken verbatim from the library's .rodata:
//
//   shaper 2 (factory default)
//     H = [ 3.1969667828000001, -3.8978846131775038,  2.1403520275566841,
//           -0.44562557171397232 ]
//     A = [ 0.802319609916744,  -2.100688172255984,   1.8589343651600601,
//           -0.55437442828602768 ]
//
//  Per output sample the device computes
//      total = g*u[n] + SUM_k (H[k]+A[k]) * e[n-1-k]
//      bit   = (total >= 0.0) ? 1 : 0
//      e[n]  = total - (2*bit - 1)
//  and g is the "delta gain" (rodata 0x7ee8 = -0.10166630249789134).
//
//  The combined coefficients are *exactly*
//        B(z) = 1 - (1 - z^-1)^N          (N = 8 / 6 / 4)
//  i.e. NTF(z) = (1 - z^-1)^N with SUM(B) = 1  ->  unity DC gain, NTF(0) = 0.
//
//  Those poles then sit exactly on z = 1, so the realisation is an N-fold
//  integrator and diverges in finite precision; we realise the same NTF family
//  with a leaky integrator, B(z) = 1 - (1 - a*z^-1)^N, a < 1.
//  Measured DSD64 SFSR (1 kHz full scale, 20 kHz analysis band): ~46 dB.
// ===========================================================================

static const double kJm21H_A[3][8] = {
    {  3.999286392716744, -5.998572785433488,  3.999286392716744, -1.0 },
    {  5.1812493674000004, -11.251843168311209, 13.110028967961449,
       -8.6453260263328602,  3.0602853757125619, -0.45448912482285447,
       0.0000948564594446, 0.0 },
    {  7.99675, -27.98079, 55.95198, -69.93598, 55.95193, -27.98079,
       7.99680, -0.45648227028327693 },
};

static const double kJm21DeltaGain = -0.10166630249789134;   // rodata .rodata:0x7ee8

// feedback taps for NTF(z) = (1 - a z^-1)^N :  B(z) = 1 - (1 - a z^-1)^N
static void leaky_ntf_taps(int N, double a, double* f) {
    double binom = 1.0;
    for (int j = 1; j <= N; ++j) {
        binom = binom * (N - j + 1) / j;                 // C(N,j)
        f[j - 1] = ((j & 1) ? 1.0 : -1.0) * binom * std::pow(a, j);
    }
}

struct Modulator {
    double f[10];
    int    n = 4;
    double gain = -1.0;
    double e[10];

    void init(int order, double leak, double g) {
        if (leak >= 1.0) {                     // literal FiiO coefficients
            static const int ord[3] = { 4, 6, 8 };
            int idx = (order == 6) ? 1 : (order == 8) ? 2 : 0;
            for (int k = 0; k < 8; ++k) f[k] = kJm21H_A[idx][k];
            n = ord[idx];
        } else {
            n = order;
            leaky_ntf_taps(order, leak, f);
        }
        gain = g;
        std::memset(e, 0, sizeof(e));
    }
    inline int bit(double u, double dith) {
        double t = gain * u + dith;
        for (int k = 0; k < n; ++k) t += f[k] * e[k];
        int b = (t >= 0.0) ? 1 : 0;
        double en = t - (double)(2 * b - 1);
        for (int k = n - 1; k > 0; --k) e[k] = e[k - 1];
        e[0] = en;
        return b;
    }
};

// ===========================================================================
//  1b. JM21 All-To-DSD core, reconstructed from libfiioaudio.so
// ---------------------------------------------------------------------------
//  Verified against the firmware by emulating get_pcm2dsd_data (0x19d90) under
//  Unicorn: all five interpolation stages reproduce bit-exactly (0 differing
//  words out of 32/64/128/256/512, both for a constant input and for a
//  non-constant one spanning +-2^22).  See REVERSE_ENGINEERING.md sec. 64.
//
//  Structure (0x1a1a8 - 0x1a30c), five cascaded stages:
//
//      for stage = 0..4:
//          count = n << stage
//          zero stuffing   table[2k] = src[k], table[2k+1] = 0
//          one recursive section, 2*count iterations, shared coefficients
//          src = out
//
//  i.e. 2x zero-stuffing followed by five cascaded sections, 32x total.  The
//  real caller at 0x1305c passes w3 = 0x20, so the input record is 16 bytes
//  (4 x int32, see 0x19e80) and pcm = int32 / 2^31 (plain 32-bit full scale).  Overall DC gain is
//  exactly 1/32 = 2^-5, which is precisely the product of the five zero
//  stuffings - the recursive section itself has unity DC gain.  The quantiser
//  then consumes 32*n doubles, so the PCM->DSD ratio of this core is 32:1.
//
//  Every accumulate is a single-rounding fmadd on AArch64.  Plain a*b+c rounds
//  twice and drifts by ~1 ULP per sample, which is audible as a dither floor,
//  so the ordering below matters.
// ---------------------------------------------------------------------------
//  Recursive-section coefficients, .rodata 0x7e90 / 0x7eb8 / 0x7f30 / 0x7fe0 /
//  0x7f70 / 0x7ee0 / 0x7ee8 = d9 / d10 / d11 / d12 / d13 / d14 / d15.
//  d13 == 2*d12 exactly.  All five stages share these values; only the state
//  slots differ (x19 = 0x30 stride per stage, offsets 0x090..0x238).
static const double kBq9 = -0.34248937610183422, kBq10 = -0.27017927898059091,
                    kBq11 = 0.1643776559745414, kBq12 = 6.0156802007622421,
                    kBq13 = 12.031360401524484, kBq14 = 0.22458342437552717,
                    kBq15 = -0.10166630249789134;

// Correctly-rounded fused multiply-add.
//
// std::fma cannot be used here: with this MinGW toolchain GCC expands it to a
// sequence that double-rounds (measured: 375 mismatches out of 4000 random
// triples against exact rational arithmetic, i.e. worse than plain a*b+c at
// 26).  Every accumulate below is on the firmware's critical path, so the
// result has to be the correctly rounded a*b+c -- the firmware runs these on
// hardware FMA.  Dekker's split plus Knuth's two-sum gives exactly that, using
// only correctly-rounded double operations.
static const double kSplit = 134217729.0;            // 2^27 + 1

static inline double jfma(double a, double b, double c) {
    const double p = a * b;
    if (!std::isfinite(p)) return p + c;
    // exact error of a*b:  p + err == a*b, err representable in a double
    const double ca = kSplit * a, ah = ca - (ca - a), al = a - ah;
    const double cb = kSplit * b, bh = cb - (cb - b), bl = b - bh;
    const double err = ((ah * bh - p) + ah * bl + al * bh) + al * bl;
    // Knuth TwoSum: s == p + c exactly, and r == (p + c) - s is representable
    const double s  = p + c;
    const double bv = s - p;
    const double av = s - bv;
    const double r  = (p - av) + (c - bv);
    // Boldo-Muller: one rounding on the correction
    return s + (err + r);
}

// ---------------------------------------------------------------------------
//  NTF coefficients, one table per shaper mode reached from w26 @ 0x1a434.
//    mode 0 -> 0x1a448 : 8 taps
//    mode 1 -> 0x1a388 : 6 taps
//    mode 2 -> 0x1a544 : 4 taps
//  Slot 0 is the newest quantiser sample; the delay line is shifted right by
//  the block at 0x1a410-0x1a420.  These are the raw rows recovered from the
//  firmware immediates and kept in lockstep with MODE0/MODE1/MODE2 in
//  tools/jm21_ntf.py, which is what verified them against the device NTF
//  (zero pairs at 25.42 / 21.08 / 12.00 kHz @DSD64).  Do not renormalise.
//
//  Every literal below must round-trip: the exact 64-bit pattern has to occur
//  in libfiioaudio.so.  Nine of the mode-1 literals were originally short by
//  1-2 ULP, which mode 1's heavy cancellation (coefficients to +-13 summing to
//  ~1e-5) turned into 254 flipped bits out of 1024.  tools/check_ntf_literals.py
//  re-checks all 34 by content search against the binary.
static const double kJmA0[8] = { 0.80365231044305308, -5.2944845485449221, 14.974123863329551,
                                -23.566583305754548,  22.28874261804205,   -12.667230388774531,
                                 4.0052976502491759,  -0.54351772971672307 };
static const double kJmB0[8] = { 7.1931457765999998, -22.686306858611161, 40.977858981271901,
                                -46.36939574322227,   33.663240226559381, -15.31356101838154,
                                 3.991500436793876,   -0.45648227028327693 };
static const double kJmA1[6] = { 0.816548258445458,   -3.739348270553497,  6.876758658077048,
                                -6.345865412531847,    2.937512250132895, -0.5455108751771455 };
static const double kJmB1[6] = { 5.1812493674,       -11.25184316831121, 13.11002896796145,
                                 -8.64532602633286,    3.060285375712562, -0.4544891248228545 };
static const double kJmA2[4] = { 0.802319609916744, -2.100688172255984, 1.8589343651600601,
                                -0.55437442828602768 };
static const double kJmB2[4] = { 3.1969667828000001, -3.8978846131775038, 2.1403520275566841,
                                -0.44562557171397232 };

struct Jm21Core {
    static const int kStages = 5;
    static const int kOver = 32;                  // quantiser samples per input sample
    static const int kMaxTaps = 8;

    std::vector<double> buf, src, out;
    double st[kStages][3] = {};                   // p, q, r per stage
    double qs[kMaxTaps] = {};                     // quantiser delay line
                                                  // (slot0 newest; 0x1a410-0x1a420
                                                  //  shifts the whole line right)
    const double *A = kJmA0, *B = kJmB0;
    int    taps = kMaxTaps;                        // quantiser taps for the mode
    double d8 = 12.0;                             // (double)(16 - arg6)
    int    nOut = 0;                              // samples ready in out
    int    nPos = 0;

    void init(int channels) {
        d8 = 12.0;
        for (int i = 0; i < kMaxTaps; ++i) qs[i] = 0.0;
        for (int s = 0; s < kStages; ++s) st[s][0] = st[s][1] = st[s][2] = 0.0;
        (void)channels;
    }
    void setArg6(int a6) { d8 = (double)(16 - a6); }

    //  mode 0/1/2 select the 8/6/4-tap NTF.  Default is mode 0 because
    //  handle+0x68 has no writer in libfiioaudio.so, so w26 @ 0x1a434 is
    //  always 0 on a device (see REVERSE_ENGINEERING.md section 41).
    void setMode(int mode) {
        switch (mode) {
        case 1:  A = kJmA1; B = kJmB1; taps = 6; break;
        case 2:  A = kJmA2; B = kJmB2; taps = 4; break;
        default: A = kJmA0; B = kJmB0; taps = kMaxTaps; break;
        }
    }

    // ---- stage: zero insertion + one recursive section ---------------------
    //  Per iteration k, with A_k = the zero-stuffed table entry:
    //
    //      d1_k = fma(d1_{k-1}, d15, A_{k-1}*d14)     [x10] <- d0, so d1 lags A
    //      d0_k = fma(d1_k,     d15, A_k  *d14)
    //      d5_k = d1_k + d0_k
    //      D_k  = fma(d5_k, d11, fma(D_{k-1}, d10, D_{k-2}*d9))
    //      y_k  = fma(D_{k-2}, d12, fma(D_{k-1}, d13, D_k*d12))
    //
    //  d2 = [x15] lags d4 = [x13] by one, so d2 is D_{k-2} and d4 is D_{k-1}.
    //  All four state values persist in the handle across calls.
    void runStages(int n, bool useHwFma3 = true) {
        // src must hold the widest stage output (32n) because each stage's
        // result is fed to the next one; clamping the copy-back to src.size()
        // silently truncated the chain whenever src held only n samples.
        const size_t srcCap = (size_t)n * 32 + 64;
        if (buf.size() < srcCap + 64) buf.resize(srcCap + 64);
        if (src.size() < srcCap) src.resize(srcCap);
        if (out.size() < (size_t)n * kOver + 64) out.resize((size_t)n * kOver + 64);

        if (useHwFma3 && hwGetCaps().fma3) {
            hwJm21RunStagesFma3(n, kStages, kOver, src.data(), buf.data(), out.data(),
                                st, kBq9, kBq10, kBq11, kBq12, kBq13, kBq14, kBq15);
            nOut = n * kOver;
            nPos = 0;
            return;
        }

        for (int x8 = 0; x8 < kStages; ++x8) {
            const int thr = n << x8;
            const size_t have = (size_t)n << x8;          // valid input samples
            for (int k = 0; k < thr; ++k) {
                buf[2 * k]     = (size_t)k < have ? src[k] : 0.0;
                buf[2 * k + 1] = 0.0;
            }
            double d1 = st[x8][0], Dm2 = st[x8][1], Dm1 = st[x8][2];
            double Aprev = 0.0;
            const int cnt = 2 * thr;
            for (int i = 0; i < cnt; ++i) {
                const double A = buf[i];
                const double u  = A * kBq14;
                const double d1k = jfma(d1, kBq15, Aprev * kBq14);
                const double d0  = jfma(d1k, kBq15, u);
                const double s   = d1k + d0;
                const double v1  = Dm2 * kBq9;
                const double v2  = jfma(Dm1, kBq10, v1);
                const double Dk  = jfma(s, kBq11, v2);
                const double o1  = Dk * kBq12;
                const double o2  = jfma(Dm1, kBq13, o1);
                buf[i] = jfma(Dm2, kBq12, o2);
                d1 = d1k; Dm2 = Dm1; Dm1 = Dk; Aprev = A;
            }
            st[x8][0] = d1; st[x8][1] = Dm2; st[x8][2] = Dm1;
            for (int i = 0; i < cnt; ++i) src[(size_t)i] = buf[(size_t)i];
        }
        const int total = n * kOver;
        for (int i = 0; i < total && (size_t)i < buf.size(); ++i) out[i] = buf[i];
        nOut = total;
        nPos = 0;
    }

    // ---- one quantiser sample ---------------------------------------------
    //  All three branches fold the input into the A chain just before the last
    //  A tap, and take the decision on that chain:
//      A = s0*A0 + s1*A1 .. s(T-2)*A(T-2) + tbl*d8 + s(T-1)*A(T-1)
//      B = s0*B0 + s1*B1 .. s(T-1)*B(T-1)
//      bit = (A >= 0),  q = (A < 0) ? +1 : -1,  s0 <- (B + A) + q
//  Verified per mode at the fcmp sites: 0x1a504 (mode 0, fcmp d0), 0x1a3f4
//  (mode 1, fcmp d2), 0x1a578 (mode 2, fcmp d1) -- the register holding the
//  decision always carries the A chain including tbl*d8.
    inline int bit() {
        const double tbl = (nPos < nOut) ? out[nPos] : 0.0;
        double v = qs[0] * A[0];
        for (int i = 1; i < taps - 1; ++i) v = jfma(qs[i], A[i], v);
        v = jfma(tbl, d8, v);
        v = jfma(qs[taps - 1], A[taps - 1], v);

        double u = qs[0] * B[0];
        for (int i = 1; i < taps; ++i) u = jfma(qs[i], B[i], u);

        const int b = (v >= 0.0) ? 1 : 0;
        const double qq = (v < 0.0) ? 1.0 : -1.0;
        const double tot = (u + v) + qq;

        for (int i = taps - 1; i > 0; --i) qs[i] = qs[i - 1];
        qs[0] = tot;
        ++nPos;
        return b;
    }
};

// ===========================================================================
//  2.  Interpolating FIR (polyphase windowed-sinc, Kaiser window)
// ===========================================================================
struct Interpolator {
    int L = 0, M = 0;
    std::vector<double> c;      // L*M, c[p*M+j]
    std::vector<double> h;      // delay line, newest first
    static constexpr double PI = 3.14159265358979323846;

    static double bessel_i0(double x) {
        double s = 1.0, t = 1.0;
        for (int k = 1; k < 80; ++k) { t *= (x / (2.0 * k)) * (x / (2.0 * k)); s += t; if (t < 1e-18 * s) break; }
        return s;
    }

    void design(int factor, int tapsPerPhase, double cutoff, double beta) {
        L = factor; M = tapsPerPhase;
        c.assign((size_t)L * M, 0.0);
        const int N = L * M;
        const double center = (N - 1) * 0.5;
        const double i0b = bessel_i0(beta);
        std::vector<double> hh(N);
        double sum = 0.0;
        for (int k = 0; k < N; ++k) {
            double t = cutoff * (k - center) / (double)L;
            double s = (std::fabs(t) < 1e-12) ? 1.0 : std::sin(PI * t) / (PI * t);
            double r = (N > 1) ? (2.0 * k / (N - 1) - 1.0) : 0.0;
            double w = bessel_i0(beta * std::sqrt(std::max(0.0, 1.0 - r * r))) / i0b;
            hh[k] = s * w; sum += s * w;
        }
        if (std::fabs(sum) > 1e-30) { double g = (double)L / sum; for (int k = 0; k < N; ++k) hh[k] *= g; }
        for (int p = 0; p < L; ++p)
            for (int j = 0; j < M; ++j)
                c[(size_t)p * M + j] = hh[p + j * L];
        h.assign(M, 0.0);
    }
    inline void reset() { std::fill(h.begin(), h.end(), 0.0); }
    inline void push(double x) {
        double* p = &h[0];
        for (int j = M - 1; j > 0; --j) p[j] = p[j - 1];
        p[0] = x;
    }
    inline double phase(int p) const {
        const double* q = &c[(size_t)p * M];
        const double* d = &h[0];
        double s0 = 0, s1 = 0;
        int j = 0;
        for (; j + 3 < M; j += 4) { s0 += q[j] * d[j]; s1 += q[j + 1] * d[j + 1]; s0 += q[j + 2] * d[j + 2]; s1 += q[j + 3] * d[j + 3]; }
        for (; j < M; ++j) s0 += q[j] * d[j];
        return s0 + s1;
    }
};

// ===========================================================================
//  2b.  Rational resampler (44.1 kHz base for standard DSF rates)
// ===========================================================================
// A DSF file may only carry 2822400 / 5644800 / 11289600 / 22579200 Hz, i.e.
// 44100 Hz * {64,128,256,512}. `rate * L` only lands on one of those when the
// source sits on the 44100 Hz family, so a 48 kHz source has to be converted.
// The conversion is an interpolate-by-L / decimate-by-M polyphase filter with a
// Kaiser-windowed sinc prototype, run once over the decoded PCM.
struct Resampler {
    int L = 1, M = 1, T = 0, D = 0;
    std::vector<double> c;      // L*T, phase-major: c[r*T + j]

    void design(int up, int down, int tapsPerPhase, double cutoffFactor, double beta) {
        static const double PI = 3.14159265358979323846;
        L = up; M = down; T = tapsPerPhase;
        const int N = L * T;
        D = (N - 1) / 2;                       // cancels the filter's group delay
        c.assign((size_t)N, 0.0);
        // Cutoff is limited by whichever of fs_in/2 and fs_out/2 is lower. As in
        // Interpolator::design the sinc argument is scaled by 1/L, i.e. the
        // filter is specified on the interpolated (L*fs_in) time grid.
        const double fce = std::min(cutoffFactor, (double)L / (double)M);
        const double center = (N - 1) * 0.5;
        double i0b = 1.0;                       // I0(beta)
        { double s = 1.0, t = 1.0;
          for (int k = 1; k < 80; ++k) { t *= (beta / (2.0 * k)) * (beta / (2.0 * k)); s += t; if (t < 1e-18 * s) break; }
          i0b = s; }
        std::vector<double> h(N);
        for (int m = 0; m < N; ++m) {
            const double t = fce * (m - center) / (double)L;
            const double s = (std::fabs(t) < 1e-12) ? 1.0 : std::sin(PI * t) / (PI * t);
            const double r = (N > 1) ? (2.0 * m / (N - 1) - 1.0) : 0.0;
            const double w = Interpolator::bessel_i0(beta * std::sqrt(std::max(0.0, 1.0 - r * r))) / i0b;
            h[m] = s * w;
        }
        // Only one phase contributes to any given output sample, so each phase
        // has to sum to 1 on its own - normalising the whole prototype would
        // leave a phase-rate ripple that lands straight in the DC/low bands.
        for (int r = 0; r < L; ++r) {
            double sum = 0.0;
            for (int j = 0; j < T; ++j) sum += h[r + j * L];
            if (std::fabs(sum) > 1e-30) {
                const double g = 1.0 / sum;
                for (int j = 0; j < T; ++j) c[(size_t)r * T + j] = h[r + j * L] * g;
            } else {
                c[(size_t)r * T] = 1.0;
            }
        }
    }

    size_t outLen(size_t nIn) const {
        if (nIn == 0) return 0;
        long long a = (long long)nIn * L - D;
        if (a <= 0) return 0;
        return (size_t)(a / M) + 1;
    }

    // `stride` lets the caller write straight into an interleaved buffer
    void run(const double* x, size_t nIn, double* y, int stride = 1) const {
        const long long last = nIn ? (long long)nIn - 1 : -1;
        const size_t total = outLen(nIn);
        for (size_t k = 0; k < total; ++k) {
            const long long a = (long long)k * M + D;
            const int r = (int)(a % L);
            const long long q = a / L;
            const double* cc = &c[(size_t)r * (size_t)T];
            long long jlo = std::max(0LL, q - last);
            long long jhi = std::min((long long)T - 1, q);
            double s = 0.0;
            const double* xp = &x[q - jhi];             // x[q-j] == xp[jhi-j]
            for (long long j = jhi; j >= jlo; --j) s += cc[j] * xp[jhi - j];
            y[(size_t)k * (size_t)stride] = s;
        }
    }
};

// Pick (pcmRate, L) so that pcmRate * L is one of the four standard DSF rates,
// keeping L as large as the source rate allows (that preserves bandwidth).
// e.g. 48000 Hz, L=64 -> 44100, 64      (DSD64  = 2822400)
//      96000 Hz, L=128 -> 88200, 64     (DSD128 = 5644800)
//      192000 Hz, L=512 -> 176400, 128  (DSD512 = 22579200)
static void planRate(int inRate, int& pcmRate, int& L) {
    static const int kBase = 44100;
    int bestT = 0;
    for (int t = 0; t < 8; ++t) {
        const int div = 1 << t;
        if (L % div) continue;
        const int l2 = L / div;
        if (l2 < 64) break;
        const int rate = kBase << t;
        if (rate > inRate && t > 0) continue;   // never upsample to a higher base
        bestT = t;
    }
    pcmRate = kBase << bestT;
    L >>= bestT;
    if (pcmRate == inRate) { pcmRate = inRate; return; }   // nothing to do
}

// Streaming form of Resampler::run.
//
// The one-shot version needs the whole L-times-upsampled signal resident: at
// L=32 a 3.5 min track is 6.7 GiB on its own, and wavOut additionally held a
// second copy (perCh) and a third (out = hi).  Measured peak working set was
// 32.5 GiB, which is what killed the web server on long jobs.  Peak memory now
// scales with the OUTPUT rate (1/L of the input) instead.
//
// The filter is an ordinary polyphase FIR -- output k reads x[q-j] with
// q = (k*M + D)/L -- so it only needs the last T-1 input frames.  finish()
// pads the tail to outLen(nIn) so the streamed frame count matches run()'s.
struct StreamingDecimator {
    Resampler rs;
    int ch = 1;
    std::vector<double> ring;        // last T frames, interleaved
    long long nIn = 0;
    long long k = 0;                 // next output frame index
    std::vector<double> out;

    void init(const Resampler& r, int channels) {
        rs = r; ch = channels;
        ring.assign((size_t)rs.T * (size_t)ch, 0.0);
        nIn = 0; k = 0; out.clear();
    }

    double at(long long idx, int c) const {
        const long long T = rs.T;
        const long long slot = ((idx % T) + T) % T;
        return ring[(size_t)slot * (size_t)ch + (size_t)c];
    }

    void emitOne() {
        const long long T = rs.T;
        const long long a = k * rs.M + rs.D;
        const int r = (int)(a % rs.L);
        const long long q = a / rs.L;
        const double* cc = &rs.c[(size_t)r * (size_t)T];
        const long long jhi = std::min(T - 1, q);
        for (int c = 0; c < ch; ++c) {
            double s = 0.0;
            for (long long j = jhi; j >= 0; --j) {
                const long long idx = q - j;
                if (idx < 0) break;
                s += cc[j] * at(idx, c);
            }
            out.push_back(s);
        }
        ++k;
    }

    void push(const double* x, size_t nFrames) {
        const long long T = rs.T;
        for (size_t i = 0; i < nFrames; ++i) {
            const long long slot = nIn % T;
            std::memcpy(&ring[(size_t)slot * (size_t)ch], x + i * (size_t)ch,
                        sizeof(double) * (size_t)ch);
            ++nIn;
            for (;;) {
                const long long q = (k * rs.M + rs.D) / rs.L;
                if (q >= nIn) break;
                emitOne();
            }
        }
    }

    void finish() {
        // run() clamps jlo to q-last, so the final outputs -- the ones whose
        // window reaches past the end of the signal -- sum only the taps that
        // still land inside the data.  Padding with zeros here instead produced
        // a block of pure silence at the tail: invisible when L<=M, but worth
        // several percent of the whole stream for a decimating FIR.
        const size_t want = rs.outLen((size_t)nIn);
        const long long T = rs.T;
        const long long last = nIn ? nIn - 1 : -1;
        while (out.size() / (size_t)ch < want) {
            const long long a = k * rs.M + rs.D;
            const int r = (int)(a % rs.L);
            const long long q = a / rs.L;
            const double* cc = &rs.c[(size_t)r * (size_t)T];
            const long long jlo = std::max(0LL, q - last);
            const long long jhi = std::min(T - 1, q);
            for (int c = 0; c < ch; ++c) {
                double s = 0.0;
                for (long long j = jhi; j >= jlo; --j) s += cc[j] * at(q - j, c);
                out.push_back(s);
            }
            ++k;
        }
        out.resize(want * (size_t)ch);
    }
};

// resample every channel of an interleaved buffer (with optional GPU / multi-thread acceleration)
static bool resamplePCM(std::vector<double>& data, int ch, int inRate, int outRate,
                        int tapsPerPhase, double cutoffFactor, double beta,
                        const std::function<bool(double, const char*)>& tick,
                        HwMode hwMode = HwMode::Auto, int reqThreads = 0) {
    if (inRate == outRate) return true;
    int g = (int)std::gcd((unsigned)inRate, (unsigned)outRate);
    Resampler rs;
    rs.design(outRate / g, inRate / g, tapsPerPhase, cutoffFactor, beta);

    const size_t nIn = data.size() / (size_t)ch;
    const size_t nOut = rs.outLen(nIn);
    if (nOut == 0) return false;
    std::vector<double> res(nOut * (size_t)ch, 0.0);

    const bool tryGpu = (hwMode == HwMode::Gpu || (hwMode == HwMode::Auto && nOut >= 65536))
                        && hwGetCaps().openclAvailable && hwGetCaps().openclFp64;
    const int nThreads = hwEffectiveThreads(hwMode, reqThreads, ch);

    if (tryGpu) {
        std::vector<double> mono(nIn);
        bool allGpuOk = true;
        for (int c = 0; c < ch; ++c) {
            for (size_t i = 0; i < nIn; ++i) mono[i] = data[i * (size_t)ch + (size_t)c];
            if (!hwGpuResample(mono.data(), nIn, rs.c.data(), rs.L, rs.M, rs.T, rs.D,
                               &res[(size_t)c], nOut, ch)) {
                allGpuOk = false;
                rs.run(mono.data(), nIn, &res[(size_t)c], ch);
            }
            if (!tick(0.02, "resampling")) return false;
        }
        (void)allGpuOk;
        data.swap(res);
        return true;
    }

    if (nThreads >= 2 && ch >= 2) {
        std::vector<std::thread> workers;
        workers.reserve((size_t)ch);
        for (int c = 0; c < ch; ++c) {
            workers.emplace_back([&, c]() {
                std::vector<double> mono(nIn);
                for (size_t i = 0; i < nIn; ++i) mono[i] = data[i * (size_t)ch + (size_t)c];
                rs.run(mono.data(), nIn, &res[(size_t)c], ch);
            });
        }
        for (auto& th : workers) th.join();
        if (!tick(0.02, "resampling")) return false;
        data.swap(res);
        return true;
    }

    std::vector<double> mono(nIn);
    for (int c = 0; c < ch; ++c) {
        for (size_t i = 0; i < nIn; ++i) mono[i] = data[i * (size_t)ch + (size_t)c];
        rs.run(mono.data(), nIn, &res[(size_t)c], ch);   // interleaved destination
        if (!tick(0.02, "resampling")) return false;
    }
    data.swap(res);
    return true;
}

// ===========================================================================
//  3.  Decoders
// ===========================================================================
static inline uint32_t rd32(const uint8_t* p) { return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24); }
static inline uint16_t rd16(const uint8_t* p) { return (uint16_t)(p[0] | (p[1] << 8)); }
// Big-endian readers for the AIFF/CAF families (WAV/W64/CAF use little-endian).
static inline uint16_t be16(const uint8_t* p) { return (uint16_t)((p[0] << 8) | p[1]); }
static inline uint32_t be32(const uint8_t* p) {
    return ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) | ((uint32_t)p[2] << 8) | (uint32_t)p[3];
}
static inline uint64_t be64(const uint8_t* p) {
    uint64_t v = 0; for (int i = 0; i < 8; ++i) v = (v << 8) | p[i]; return v;
}

static bool load_wav(const std::string& path, PcmData& out) {
    FILE* f = std::fopen(path.c_str(), "rb"); if (!f) return false;
    std::fseek(f, 0, SEEK_END); long n = std::ftell(f); std::fseek(f, 0, SEEK_SET);
    std::vector<uint8_t> buf((size_t)(n > 0 ? n : 0));
    if (n > 0 && std::fread(buf.data(), 1, (size_t)n, f) != (size_t)n) { std::fclose(f); return false; }
    std::fclose(f);
    if (buf.size() < 44 || std::memcmp(buf.data(), "RIFF", 4) || std::memcmp(buf.data() + 8, "WAVE", 4)) return false;

    size_t pos = 12; int fmt = 0, ch = 0, bits = 0; uint32_t rate = 0;
    const uint8_t* data = nullptr; size_t dataLen = 0;
    while (pos + 8 <= buf.size()) {
        const char* id = (const char*)&buf[pos];
        uint32_t sz = rd32(&buf[pos + 4]); size_t body = pos + 8;
        if (body > buf.size()) break;
        if (!std::memcmp(id, "fmt ", 4) && body + 16 <= buf.size()) {
            fmt = rd16(&buf[body + 0]); ch = rd16(&buf[body + 2]); rate = rd32(&buf[body + 4]); bits = rd16(&buf[body + 14]);
            if (fmt == 0xFFFE && body + 26 <= buf.size()) fmt = rd16(&buf[body + 24]);
        } else if (!std::memcmp(id, "data", 4)) { data = &buf[body]; dataLen = std::min((size_t)sz, buf.size() - body); }
        pos = body + sz + (sz & 1);
    }
    if (!data || ch <= 0 || bits <= 0 || (bits & 7)) return false;

    size_t bps = (size_t)bits / 8, frameBytes = bps * (size_t)ch;
    size_t frames = dataLen / frameBytes;
    out.channels = ch; out.rate = (int)rate; out.data.resize(frames * (size_t)ch);
    double norm = (fmt == 3) ? 1.0 : std::pow(2.0, -(bits - 1));
    for (size_t i = 0; i < frames * (size_t)ch; ++i) {
        const uint8_t* p = data + i * bps;
        double v;
        if (fmt == 3) {
            if (bits == 32) { float fv; std::memcpy(&fv, p, 4); v = fv; }
            else if (bits == 64) { double dv; std::memcpy(&dv, p, 8); v = dv; }
            else v = 0;
        } else {
            int64_t acc = 0;
            if (bits == 8) acc = (int64_t)p[0] - 128;
            else {
                // WAV integers are little-endian: assemble LSB first. Building
                // them big-endian swaps every sample's bytes, which turns the
                // whole file into noise.
                for (size_t b = 0; b < bps; ++b) acc |= (int64_t)p[b] << (8 * b);
                int sh = (int)(8 * bps - bits);
                if (sh > 0) acc >>= sh;
                // sign-extend from bps*8 bits
                const int w = (int)(bps * 8);
                if (acc & ((int64_t)1 << (w - 1))) acc -= ((int64_t)1 << w);
            }
            v = (double)acc * norm;
        }
        out.data[i] = v;
    }
    return true;
}

// Decode one PCM sample.  `le` selects byte order, `isFloat` the IEEE branch,
// and `bits` may be narrower than the container width (the surplus high bits
// are padding and get shifted out, as in RIFF/WAVE).
static inline double decodeSample(const uint8_t* p, int bits, bool isFloat, bool le) {
    if (isFloat) {
        if (bits == 32) { float v; std::memcpy(&v, p, 4); return (double)v; }
        if (bits == 64) { double v; std::memcpy(&v, p, 8); return v; }
        return 0.0;
    }
    const int bps = bits / 8;
    int64_t acc = 0;
    // Byte order: for LE the first byte is the LEAST significant, for BE the
    // first byte is the MOST significant.  This used to shift-and-or in b
    // order regardless, which silently reads every little-endian sample
    // byte-swapped -- FF FF 7F became 16777087 instead of 8388607.  Nothing in
    // the gate suite caught it because the gates only load WAV, and load_wav
    // has its own decoder; W64/RF64/CAF were the only callers of this path.
    for (int b = 0; b < bps; ++b) {
        const int shift = le ? (8 * b) : (8 * (bps - 1 - b));
        acc |= (int64_t)p[b] << shift;
    }
    if (bits == 8) acc -= 128;                          // 8-bit PCM is unsigned
    const int w = bps * 8;
    if (acc & ((int64_t)1 << (w - 1))) acc -= ((int64_t)1 << w);   // sign-extend
    if (bits != w) acc >>= (w - bits);
    return (double)acc / std::pow(2.0, bits - 1);
}

static bool readWhole(const std::string& path, std::vector<uint8_t>& buf) {
    FILE* f = std::fopen(path.c_str(), "rb"); if (!f) return false;
    std::fseek(f, 0, SEEK_END); long n = std::ftell(f); std::fseek(f, 0, SEEK_SET);
    buf.assign((size_t)(n > 0 ? n : 0), 0);
    const bool ok = (n <= 0) || (std::fread(buf.data(), 1, (size_t)n, f) == (size_t)n);
    std::fclose(f);
    return ok;
}

// ---------------------------------------------------------------- AIFF / AIFC
// Big-endian IFF: "FORM"..."AIFF"/"AIFC", COMM chunk (channels, 80-bit
// extended sample size, 10-byte extended rate) and SSND (offset + data).
static bool load_aiff(const std::string& path, PcmData& out) {
    std::vector<uint8_t> buf;
    if (!readWhole(path, buf)) return false;
    if (buf.size() < 12 || std::memcmp(buf.data(), "FORM", 4)) return false;
    if (std::memcmp(buf.data() + 8, "AIFF", 4) && std::memcmp(buf.data() + 8, "AIFC", 4)) return false;

    int ch = 0, bits = 0; double rate = 0; bool flt = false;
    const uint8_t* data = nullptr; size_t dataLen = 0;
    for (size_t pos = 12; pos + 8 <= buf.size();) {
        const char* id = (const char*)&buf[pos];
        uint32_t sz = be32(&buf[pos + 4]);
        size_t body = pos + 8;
        if (body > buf.size()) break;
        if (body + sz > buf.size()) sz = (uint32_t)(buf.size() - body);
        if (!std::memcmp(id, "COMM", 4) && body + 18 <= buf.size()) {
            ch = be16(&buf[body + 0]);
            bits = be16(&buf[body + 6]);
            // 80-bit IEEE 754 extended, big-endian: 1 sign bit, 15-bit
            // exponent (bias 16383), 64-bit integer mantissa with an explicit
            // leading 1, so the value is mantissa * 2^(exp - 16383 - 63).
            const int sign = (buf[body + 8] & 0x80) ? -1 : 1;
            const int ebits = ((buf[body + 8] & 0x7f) << 8) | buf[body + 9];
            uint64_t mant = 0;
            for (int i = 0; i < 8; ++i) mant = (mant << 8) | buf[body + 10 + i];
            const int e = ebits - 16383;
            if (e == 0 && ebits != 0) {
                double m = 0; uint64_t t = mant;                 // subnormal
                for (int i = 0; i < 64; ++i) { m += (double)(t & 1); t >>= 1; m *= 2.0; }
                rate = m;
            } else if (ebits == 0) {
                rate = 0.0;
            } else if (e > -1022 && e < 1024) {
                rate = (double)sign * std::ldexp((double)mant, e - 63);
            } else {
                rate = 0.0;
            }
            if (body + 22 <= buf.size() &&
                (std::memcmp(&buf[body + 18], "fl32", 4) == 0 || std::memcmp(&buf[body + 18], "FL32", 4) == 0))
                flt = true;
        } else if (!std::memcmp(id, "SSND", 4) && body + 8 <= buf.size()) {
            const uint32_t off = be32(&buf[body + 0]);
            if (body + 8 + off < buf.size()) {
                data = &buf[body + 8 + off];
                const size_t avail = buf.size() - (size_t)(data - buf.data());
                dataLen = std::min((size_t)sz - 8 - off, avail);
            }
        }
        pos = body + sz + (sz & 1);
    }
    if (std::getenv("F2D_DBG"))
        std::fprintf(stderr, "[aiff] ch=%d bits=%d rate=%f flt=%d data=%p dataLen=%zu\n",
                     ch, bits, rate, (int)flt, (const void*)data, dataLen);
    if (!data || ch <= 0 || bits <= 0 || (bits & 7) || rate <= 0) return false;
    const size_t bps = (size_t)bits / 8, frameBytes = bps * (size_t)ch;
    const size_t frames = dataLen / frameBytes;
    out.channels = ch; out.rate = (int)(rate + 0.5); out.data.resize(frames * (size_t)ch);
    for (size_t i = 0; i < frames * (size_t)ch; ++i)
        out.data[i] = decodeSample(data + i * bps, bits, flt, false);
    return true;
}

// ------------------------------------------------------------------- W64 / RF64
// 64-bit RIFF: 16-byte GUIDs, 64-bit little-endian sizes; RF64 stores the real
// data size in a `ds64` chunk and leaves the data size at 0xFFFFFFFFFFFFFFFF.
static bool load_riff64(const std::string& path, PcmData& out) {
    static const uint8_t g_riff[16] = {0x72,0x69,0x66,0x66,0x2E,0x91,0xCF,0x11,
                                      0xA5,0xD6,0x28,0xDB,0x04,0xC1,0x00,0x00};
    static const uint8_t g_wave[16] = {0x77,0x61,0x76,0x65,0xF3,0xAC,0xD3,0x11,
                                      0x8C,0xD1,0x00,0xC0,0x4F,0x8E,0xDB,0x8A};
    static const uint8_t g_fmt[16]  = {0x66,0x6D,0x74,0x20,0xF3,0xAC,0xD3,0x11,
                                      0x8C,0xD1,0x00,0xC0,0x4F,0x8E,0xDB,0x8A};
    static const uint8_t g_data[16] = {0x64,0x61,0x74,0x61,0xF3,0xAC,0xD3,0x11,
                                      0x8C,0xD1,0x00,0xC0,0x4F,0x8E,0xDB,0x8A};
    static const uint8_t g_ds64[16] = {0x64,0x73,0x36,0x34,0xF3,0xAC,0xD3,0x11,
                                      0x8C,0xD1,0x00,0xC0,0x4F,0x8E,0xDB,0x8A};
    std::vector<uint8_t> buf;
    if (!readWhole(path, buf)) return false;
    if (buf.size() < 80) return false;
    if (std::memcmp(buf.data(), g_riff, 16) || std::memcmp(buf.data() + 24, g_wave, 16)) return false;

    int fmt = 0, ch = 0, bits = 0; uint32_t rate = 0;
    const uint8_t* data = nullptr; size_t dataLen = 0;
    size_t pos = 40;
    while (pos + 24 <= buf.size()) {
        const uint8_t* id = &buf[pos];
        uint64_t sz = 0;
        for (int i = 0; i < 8; ++i) sz |= (uint64_t)buf[pos + 8 + i] << (8 * i);
        const size_t body = pos + 24;
        if (body > buf.size()) break;
        size_t use = (sz > buf.size() - body) ? (buf.size() - body) : (size_t)sz;
        if (!std::memcmp(id, g_fmt, 16) && body + 16 <= buf.size()) {
            fmt = rd16(&buf[body + 0]); ch = rd16(&buf[body + 2]);
            rate = rd32(&buf[body + 4]); bits = rd16(&buf[body + 14]);
        } else if (!std::memcmp(id, g_data, 16)) {
            data = &buf[body];
            dataLen = use;
            if (sz == 0xFFFFFFFFFFFFFFFFull) {            // RF64: size lives in ds64
                for (size_t d = 40; d + 32 <= buf.size(); d += 24) {
                    if (std::memcmp(&buf[d], g_ds64, 16)) continue;
                    uint64_t r2 = 0;
                    for (int i = 0; i < 8; ++i) r2 |= (uint64_t)buf[d + 24 + i] << (8 * i);
                    dataLen = (size_t)std::min<uint64_t>(r2, buf.size() - body);
                    break;
                }
            }
        }
        pos = body + use;
    }
    if (!data || ch <= 0 || bits <= 0 || (bits & 7)) return false;
    const size_t bps = (size_t)bits / 8, frameBytes = bps * (size_t)ch;
    const size_t frames = dataLen / frameBytes;
    out.channels = ch; out.rate = (int)rate; out.data.resize(frames * (size_t)ch);
    for (size_t i = 0; i < frames * (size_t)ch; ++i)
        out.data[i] = decodeSample(data + i * bps, bits, fmt == 3, true);
    return true;
}

// ------------------------------------------------------------------------ CAF
// Apple Core Audio Format: "caff" + little-endian chunks.  `lpcm` gives the
// channel count and bit depth, `data` is big-endian 32/64-bit float, and the
// sample rate is a little-endian 64-bit float in `desc`.
static bool load_caf(const std::string& path, PcmData& out) {
    std::vector<uint8_t> buf;
    if (!readWhole(path, buf)) return false;
    if (buf.size() < 40 || std::memcmp(buf.data(), "caff", 4)) return false;

    int ch = 0, bits = 0; double rate = 0;
    const uint8_t* data = nullptr; size_t dataLen = 0;
    for (size_t pos = 8; pos + 12 <= buf.size();) {
        const char* id = (const char*)&buf[pos];
        uint64_t sz = 0;                    // CAF stores sizes BIG-endian
        for (int i = 0; i < 8; ++i) sz = (sz << 8) | (uint64_t)buf[pos + 4 + i];
        const size_t body = pos + 12;
        if (body > buf.size()) break;
        const size_t use = (sz > buf.size() - body) ? (buf.size() - body) : (size_t)sz;
        if (!std::memcmp(id, "desc", 4) && body + 12 <= buf.size()) {
            uint64_t rb = 0;                 // desc rate is big-endian float64
            for (int i = 0; i < 8; ++i) rb = (rb << 8) | (uint64_t)buf[body + 8 + i];
            double rs; std::memcpy(&rs, &rb, 8);
            rate = rs;
        } else if (!std::memcmp(id, "lpcm", 4) && body + 20 <= buf.size()) {
            ch = rd32(&buf[body + 8]); bits = rd32(&buf[body + 12]);
        } else if (!std::memcmp(id, "data", 4)) {
            uint32_t editCount = rd32(&buf[body]);
            const size_t off = (editCount == 0xffffffffu) ? 16u : 8u;
            if (body + off <= buf.size()) {
                data = &buf[body + off];
                dataLen = (size_t)std::min<uint64_t>(use > off ? use - off : 0,
                                                     buf.size() - (size_t)(data - buf.data()));
            }
        }
        pos = body + use;
    }
    if (!data || ch <= 0 || bits <= 0 || (bits & 7) || rate <= 0) return false;
    const size_t bps = (size_t)bits / 8, frameBytes = bps * (size_t)ch;
    const size_t frames = dataLen / frameBytes;
    out.channels = ch; out.rate = (int)(rate + 0.5); out.data.resize(frames * (size_t)ch);
    for (size_t i = 0; i < frames * (size_t)ch; ++i)
        out.data[i] = decodeSample(data + i * bps, bits, bits > 24, true);
    return true;
}

// ------------------------------------------------------------ ffmpeg bridge
// Decode anything ffmpeg understands by shelling out to raw s32le on stdout.
// Only used after the built-in loaders decline the file, so the dependency-free
// formats keep their exact, fully in-process path.
static std::string findFfmpeg(const std::string& hint) {
    if (!hint.empty()) {
        FILE* t = std::fopen(hint.c_str(), "rb");
        if (t) { std::fclose(t); return hint; }
    }
    const char* env = std::getenv("FFMPEG_PATH");
    if (env && *env) {
        FILE* t = std::fopen(env, "rb");
        if (t) { std::fclose(t); return env; }
    }
    static const char* kCand[] = {
        "ffmpeg.exe", "ffmpeg",
        "C:/Program Files/BiliLiveDM/tools/ffmpeg.exe",
        "C:/ffmpeg/bin/ffmpeg.exe",
        "C:/ProgramData/chocolatey/bin/ffmpeg.exe",
    };
    for (const char* c : kCand) {
        FILE* t = std::fopen(c, "rb");
        if (t) { std::fclose(t); return c; }
    }
    return std::string();
}

static std::wstring widen(const std::string& s) {
    if (s.empty()) return std::wstring();
    const int n = MultiByteToWideChar(CP_UTF8, 0, s.c_str(), (int)s.size(), nullptr, 0);
    std::wstring w((size_t)n, 0);
    MultiByteToWideChar(CP_UTF8, 0, s.c_str(), (int)s.size(), &w[0], n);
    return w;
}

// MinGW/MSVC have no memmem(); scan the atom table ourselves instead.
static const char* findAtom(const char* p, size_t n, const char* tag) {
    const size_t tl = 4;
    for (size_t i = 0; i + tl <= n; ++i)
        if (std::memcmp(p + i, tag, tl) == 0) return p + i;
    return nullptr;
}

// Apple Music downloads that still carry FairPlay mark the track as `enca`
// inside `sinf`/`schm` in the moov.  ffmpeg can parse the container, then
// hands AES ciphertext to the AAC decoder and dies after ~1 s of garbage.
// Nothing can read that payload without the account key, so the only useful
// thing to do is name the reason instead of "cannot decode".
static bool m4aLooksEncrypted(const std::string& path) {
    FILE* f = std::fopen(path.c_str(), "rb");
    if (!f) return false;
    bool found = false;
    for (;;) {
        unsigned char h[8];
        if (std::fread(h, 1, 8, f) != 8) break;
        const unsigned long asz = ((unsigned long)h[0] << 24) | ((unsigned long)h[1] << 16)
                                | ((unsigned long)h[2] << 8) | (unsigned long)h[3];
        if (asz < 8) break;
        if (std::memcmp(h + 4, "moov", 4) == 0) {
            const unsigned long cap = asz < 8u * 1024 * 1024 ? asz : 8u * 1024 * 1024;
            std::vector<char> buf(cap);
            const size_t got = std::fread(buf.data(), 1, buf.size(), f);
            found = got > 16 && findAtom(buf.data(), got, "sinf") && findAtom(buf.data(), got, "enca");
            break;
        }
        if (std::fseek(f, (long)asz - 8, SEEK_CUR) != 0) break;
    }
    std::fclose(f);
    return found;
}

// ffmpeg is chatty about *why* it gave up; keep the tail so the caller can put
// a real cause in front of the user.  stderr goes to a temp file rather than a
// pipe: a second pipe would need a concurrent reader, and a full stderr buffer
// while we are blocked on stdout deadlocks the child.
static bool readTailFile(const std::string& path, std::string& out, size_t maxChars) {
    FILE* f = std::fopen(path.c_str(), "rb");
    if (!f) return false;
    fseek(f, 0, SEEK_END);
    const long sz = ftell(f);
    fseek(f, sz > (long)maxChars ? sz - (long)maxChars : 0, SEEK_SET);
    char b[4096];
    size_t n;
    while ((n = fread(b, 1, sizeof b, f)) > 0) out.append(b, n);
    std::fclose(f);
    return true;
}

static bool ffmpeg_decode(const std::string& ff, const std::string& path,
                          PcmData& out, std::string* ffErr) {
    if (ff.empty()) return false;
    if (ffErr) ffErr->clear();
    std::string cmd = "\"" + ff + "\" -hide_banner -nostdin -loglevel error -i \"" + path
                    + "\" -f s32le -acodec pcm_s32le -ac 2 -ar 88200 -";
    SECURITY_ATTRIBUTES sa; sa.nLength = sizeof sa;
    sa.lpSecurityDescriptor = nullptr; sa.bInheritHandle = TRUE;
    HANDLE rd = nullptr, wr = nullptr;
    // 1 MiB pipe: large enough that ffmpeg never stalls on a full buffer
    if (!CreatePipe(&rd, &wr, &sa, 1 << 20)) return false;
    SetHandleInformation(rd, HANDLE_FLAG_INHERIT, 0);

    char tmp[MAX_PATH + 1] = {0};
    const DWORD tl = GetTempPathA(MAX_PATH, tmp);
    const std::string errPath = std::string(tmp, tl) + "flac2dsf-ffmpeg.err";
    HANDLE eh = CreateFileA(errPath.c_str(), GENERIC_WRITE,
                            FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr,
                            CREATE_ALWAYS, FILE_ATTRIBUTE_TEMPORARY, nullptr);
    HANDLE nul = CreateFileA("NUL", GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE,
                             nullptr, OPEN_EXISTING, 0, nullptr);
    SetHandleInformation(eh, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT);
    SetHandleInformation(nul, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT);

    STARTUPINFOW si; std::memset(&si, 0, sizeof si); si.cb = sizeof si;
    si.hStdInput = nul; si.hStdOutput = wr; si.hStdError = eh;
    si.dwFlags = STARTF_USESTDHANDLES;
    PROCESS_INFORMATION pi; std::memset(&pi, 0, sizeof pi);

    const std::wstring wcmd = widen(cmd);
    std::vector<wchar_t> mutableCmd(wcmd.begin(), wcmd.end());
    mutableCmd.push_back(0);
    if (!CreateProcessW(nullptr, mutableCmd.data(), nullptr, nullptr, TRUE,
                        CREATE_NO_WINDOW, nullptr, nullptr, &si, &pi)) {
        CloseHandle(rd); CloseHandle(wr);
        if (eh != INVALID_HANDLE_VALUE) CloseHandle(eh);
        if (nul != INVALID_HANDLE_VALUE) CloseHandle(nul);
        return false;
    }
    CloseHandle(wr);                       // child keeps the write end

    std::vector<uint8_t> raw;
    uint8_t buf[1 << 16];
    DWORD got = 0;
    for (;;) {
        if (!ReadFile(rd, buf, sizeof buf, &got, nullptr) || got == 0) break;
        raw.insert(raw.end(), buf, buf + got);
    }
    CloseHandle(rd);
    WaitForSingleObject(pi.hProcess, INFINITE);
    DWORD code = 0; GetExitCodeProcess(pi.hProcess, &code);
    CloseHandle(pi.hProcess); CloseHandle(pi.hThread);
    if (eh != INVALID_HANDLE_VALUE) CloseHandle(eh);
    if (nul != INVALID_HANDLE_VALUE) CloseHandle(nul);

    if (ffErr) readTailFile(errPath, *ffErr, 1200);
    DeleteFileA(errPath.c_str());

    const size_t total = raw.size() - (raw.size() % 8);
    if (!total || code != 0) return false;
    out.channels = 2;
    out.rate = 88200;                      // ffmpeg is always asked for 88200
    out.data.resize(total / 4);
    for (size_t i = 0; i < out.data.size(); ++i) {
        int32_t v; std::memcpy(&v, &raw[i * 4], 4);
        out.data[i] = (double)v / 2147483648.0;
    }
    return true;
}

// First line of ffmpeg's own complaint, which is the one that names the cause
// ("Invalid data found...", "moov atom not found", "Unknown decoder", ...).
static std::string firstMeaningfulLine(const std::string& s) {
    size_t i = 0;
    while (i < s.size()) {
        size_t e = s.find('\n', i);
        if (e == std::string::npos) e = s.size();
        std::string ln = s.substr(i, e - i);
        while (!ln.empty() && (ln.back() == '\r' || ln.back() == ' ')) ln.pop_back();
        size_t a = ln.find_first_not_of(" \t");
        if (a != std::string::npos) ln = ln.substr(a);
        if (!ln.empty()) return ln;
        i = e + 1;
    }
    return std::string();
}

static std::string lowerExt(const std::string& in) {
    size_t dot = in.find_last_of('.');
    if (dot == std::string::npos) return "";
    std::string e = in.substr(dot + 1);
    for (auto& c : e) c = (char)std::tolower((unsigned char)c);
    return e;
}

// Turn "cannot decode" into something the person holding the file can act on.
static std::string decodeFailure(const Options& o, const std::string& ffErr) {
    const std::string ext = lowerExt(o.in);
    if ((ext == "m4a" || ext == "mp4" || ext == "aac" || ext == "m4b") && m4aLooksEncrypted(o.in))
        return "该文件带 Apple Music (FairPlay) 加密：音轨标记为 enca，mdat 里是密文，"
               "任何解码器都读不出来。需要先用解密工具导出成普通 m4a/FLAC 再转。";
    if (findFfmpeg(o.ffmpegPath).empty())
        return "内置解码器不认识该格式，且没有找到 ffmpeg。请用 --ffmpeg <ffmpeg.exe 路径> "
               "或设置 FFMPEG_PATH 环境变量。";
    const std::string ln = firstMeaningfulLine(ffErr);
    if (ln.empty())
        return "ffmpeg 未能解码该文件（它没有给出原因）。";
    return "ffmpeg 解码失败：" + ln;
}

// ===========================================================================
//  4.  The conversion itself
// ===========================================================================
// ---------------------------------------------------------------- streaming
//  Read raw headerless PCM from a file or stdin.  This is the input side of
//  --stream: the audio is consumed incrementally so a live pipe (ffmpeg,
//  a recorder, another program) can be converted without buffering the whole
//  track in RAM.  Format must be declared with --pcm-bits.
static bool read_raw_pcm(FILE* f, int channels, int bits, PcmData& pcm) {
    if (channels < 1 || channels > 8) return false;
    if (bits != 8 && bits != 16 && bits != 24 && bits != 32) return false;
    const int bps = bits / 8;
    const double norm = (bits == 32) ? (1.0 / 2147483648.0) : std::pow(2.0, -(bits - 1));
    // grow geometrically; a 10x rate on chunks keeps realloc cost off the hot path
    pcm.channels = channels;
    pcm.rate = 0;                       // caller fills from --pcm-rate
    pcm.data.clear();
    pcm.data.reserve(1 << 20);
    std::vector<uint8_t> buf(65536);
    for (;;) {
        const size_t got = std::fread(buf.data(), 1, buf.size(), f);
        if (got == 0) break;
        if (got % (size_t)(bps * channels)) {           // drop a ragged tail
            const size_t whole = got - (got % (size_t)(bps * channels));
            if (!whole) break;
            for (size_t i = 0; i + (size_t)(bps * channels) <= whole; ++i) {
                double v;
                if (bits == 8)       v = (double)buf[i] - 128.0;
                else if (bits == 16) { int16_t t; std::memcpy(&t, &buf[i], 2); v = (double)t; }
                else if (bits == 24) { int32_t t = (int32_t)((uint32_t)buf[i] |
                                        ((uint32_t)buf[i+1] << 8) | ((uint32_t)buf[i+2] << 16));
                                       if (t & 0x800000) t -= 0x1000000; v = (double)t; }
                else                { int32_t t; std::memcpy(&t, &buf[i], 4); v = (double)t; }
                pcm.data.push_back(v * norm);
            }
            break;
        }
        for (size_t i = 0; i < got; i += (size_t)bps) {
            double v;
            if (bits == 8)       v = (double)buf[i] - 128.0;
            else if (bits == 16) { int16_t t; std::memcpy(&t, &buf[i], 2); v = (double)t; }
            else if (bits == 24) { int32_t t = (int32_t)((uint32_t)buf[i] |
                                    ((uint32_t)buf[i+1] << 8) | ((uint32_t)buf[i+2] << 16));
                                   if (t & 0x800000) t -= 0x1000000; v = (double)t; }
            else                { int32_t t; std::memcpy(&t, &buf[i], 4); v = (double)t; }
            pcm.data.push_back(v * norm);
        }
    }
    return !pcm.data.empty();
}


// ------------------------------------------------------- 24-bit WAV writer
static bool writeWav24(const std::string& path, const std::vector<double>& d,
                       int channels, int rate) {
    FILE* f = std::fopen(path.c_str(), "wb"); if (!f) return false;
    const uint32_t bytes = (uint32_t)d.size() * 3u;
    const uint32_t dataSize = (uint32_t)d.size() * 3u;
    std::fwrite("RIFF", 1, 4, f);
    const uint32_t riff = 36u + dataSize;
    std::fwrite(&riff, 4, 1, f);
    std::fwrite("WAVEfmt ", 1, 8, f);
    const uint32_t fmtSz = 16;
    std::fwrite(&fmtSz, 4, 1, f);
    const uint16_t tag = 1, ch = (uint16_t)channels;
    const uint32_t sr = (uint32_t)rate, br = (uint32_t)rate * channels * 3u;
    const uint16_t ba = (uint16_t)(channels * 3), bps = 24;
    std::fwrite(&tag, 2, 1, f); std::fwrite(&ch, 2, 1, f);
    std::fwrite(&sr, 4, 1, f); std::fwrite(&br, 4, 1, f);
    std::fwrite(&ba, 2, 1, f); std::fwrite(&bps, 2, 1, f);
    std::fwrite("data", 1, 4, f);
    std::fwrite(&dataSize, 4, 1, f);
    std::vector<uint8_t> buf;
    buf.reserve(3u * 65536u);
    for (size_t i = 0; i < d.size(); ++i) {
        double v = d[i];
        if (v > 0.999999) v = 0.999999;
        if (v < -1.0) v = -1.0;
        int32_t q = (int32_t)std::llround(v * 8388607.0);
        buf.push_back((uint8_t)(q & 0xFF));
        buf.push_back((uint8_t)((q >> 8) & 0xFF));
        buf.push_back((uint8_t)((q >> 16) & 0xFF));
        if (buf.size() >= 3u * 65536u) {
            std::fwrite(buf.data(), 1, buf.size(), f);
            buf.clear();
        }
    }
    if (!buf.empty()) std::fwrite(buf.data(), 1, buf.size(), f);
    std::fclose(f);
    (void)bytes;
    return true;
}


// Run only the interpolation stage and decimate back to the PCM rate, so the
// result keeps the algorithm's filter character without the 1-bit stage.
static bool wavOut(const Options& o, const PcmData& pcm, Result& r) {
    const int ch = pcm.channels;
    const int outRate = o.waveOutRate;
    const int K = o.jm21 ? (int)Jm21Core::kOver : o.L;
    const long long hiRate = (long long)outRate * (long long)K;

    // Decimator state lives across the whole track; the interpolated signal is
    // produced and consumed one block at a time and never fully materialised.
    Resampler rs;
    {
        const int g = (int)std::gcd((unsigned)outRate, (unsigned)hiRate);
        rs.design(outRate / g, (int)(hiRate / g), 96, 0.95, o.beta);
    }
    StreamingDecimator dec;
    dec.init(rs, ch);

    const size_t nFramesIn = pcm.data.size() / (size_t)ch;
    const int kBlk = 4096;
    std::vector<double> blk;
    if (o.jm21) {
        // NOTE: a fresh Jm21Core per block is deliberate and unchanged -- the
        // filter state does not carry across block boundaries.  Preserved
        // verbatim so this memory fix cannot alter a single output sample.
        std::vector<std::vector<double>> perCh((size_t)ch);
        for (size_t i = 0; i < nFramesIn; i += (size_t)kBlk) {
            const size_t n = std::min((size_t)kBlk, nFramesIn - i);
            for (int cc = 0; cc < ch; ++cc) {
                Jm21Core c;
                c.init(ch); c.setMode(o.jm21Mode); c.setArg6(o.arg6);
                std::vector<double> in(n);
                for (size_t k = 0; k < n; ++k)
                    in[k] = pcm.data[(i + k) * (size_t)ch + (size_t)cc] * std::fabs(o.gainLin);
                c.src.assign(in.begin(), in.end());
                c.runStages((int)n);
                perCh[(size_t)cc].assign(c.out.data(), c.out.data() + c.nOut);
            }
            size_t nOut = perCh[0].size();
            for (size_t cc = 1; cc < perCh.size(); ++cc) nOut = std::min(nOut, perCh[cc].size());
            nOut = (nOut / (size_t)K) * (size_t)K;
            blk.assign(nOut * (size_t)ch, 0.0);
            for (size_t s = 0; s < nOut; ++s)
                for (int cc = 0; cc < ch; ++cc)
                    blk[s * (size_t)ch + (size_t)cc] = perCh[(size_t)cc][s];
            dec.push(blk.data(), nOut);
        }
    } else {
        std::vector<Interpolator> ip((size_t)ch);
        for (int cc = 0; cc < ch; ++cc) ip[(size_t)cc].design(o.L, 48, o.beta, o.cutoff);
        for (size_t k0 = 0; k0 < nFramesIn; k0 += (size_t)kBlk) {
            const size_t n = std::min((size_t)kBlk, nFramesIn - k0);
            blk.assign(n * (size_t)o.L * (size_t)ch, 0.0);
            for (size_t k = 0; k < n; ++k) {
                for (int cc = 0; cc < ch; ++cc)
                    ip[(size_t)cc].push(pcm.data[(k0 + k) * (size_t)ch + (size_t)cc] * o.gainLin);
                for (int q = 0; q < o.L; ++q)
                    for (int cc = 0; cc < ch; ++cc)
                        blk[(k * (size_t)o.L + (size_t)q) * (size_t)ch + (size_t)cc] =
                            ip[(size_t)cc].phase(q);
            }
            dec.push(blk.data(), n * (size_t)o.L);
        }
    }

    dec.finish();
    std::vector<double>& out = dec.out;
    if (out.empty()) { r.err = "empty interpolation output"; return false; }
    std::string path = o.out;
    const std::string e = lowerExt(path);
    if (e != "wav" && e != "wave") {
        // replace the extension, don't append to it: "song.dsf" -> "song.wav"
        const size_t dot = path.find_last_of('.');
        const size_t sep = path.find_last_of("\\/");
        if (dot != std::string::npos && (sep == std::string::npos || dot > sep)) path.erase(dot);
        path += ".wav";
    }
    if (!writeWav24(path, out, ch, outRate)) { r.err = "cannot write " + path; return false; }
    r.pcmRate = (uint32_t)outRate;
    r.dsdRate = 0;
    r.frames = out.size() / (size_t)ch;
    r.dsdSamples = 0;
    r.note = "no-1-bit output: interpolation stage only, decimated to "
             + std::to_string(outRate) + " Hz (24-bit WAV)";
    // f2d_fopen, not fopen: this is the only writer in the program still on
    // the narrow ANSI API, and a narrow fopen cannot represent a CJK path on a
    // GBK system -- every -r<256 conversion of a Chinese-named file failed with
    // "cannot write".  The DSF writer has always used the UTF-8 wrapper, which
    // is why only this path was affected.
    FILE* f = f2d_fopen(path, "rb");
    if (f) { std::fseek(f, 0, SEEK_END); r.bytes = (uint64_t)std::ftell(f); std::fclose(f); }
    r.outPath = path;
    return true;
}

// TPDF dither as a fixed cyclic waveform.  convertFile and the streaming core
// MUST call this one function: the sequence is PRNG-driven from a fixed seed,
// so a second copy is a silent-divergence hazard even when it looks identical.
// (It did diverge -- streaming matched batch byte-for-byte at -d 0 and differed
// from the first dithered bit onward at -d 0.05.)
//
// Replayed cyclically, so its (small) sample mean would return as a standing DC
// offset through the unity-DC shaper; hence the mean removal.
static void buildDitherBuffer(double dithAmp, std::vector<double>& buf) {
    const size_t kDithLen = 1u << 20;
    buf.assign(kDithLen, 0.0);
    if (!(dithAmp > 0.0)) return;
    unsigned seed = 0x2545f491u;
    // uniform in [-0.5, 0.5): the divisor must match the modulus, otherwise the
    // sequence carries a DC offset straight into the quantiser
    auto rnd = [&]() { seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5;
                       return (double)(seed % 2000001u) * (1.0 / 2000001.0) - 0.5; };
    double mean = 0.0;
    for (size_t i = 0; i < kDithLen; ++i) { buf[i] = dithAmp * (rnd() + rnd()); mean += buf[i]; }
    mean /= (double)kDithLen;
    for (size_t i = 0; i < kDithLen; ++i) buf[i] -= mean;
}

bool convertFile(Options& o, Result& r, const std::function<bool(double, const char*)>& progress) {
    const auto tStart = std::chrono::steady_clock::now();
    r.hwBackend = hwSummary(o.hwMode, o.threads);
    auto tick = [&](double v, const char* stage) { return !progress || progress(v, stage); };

    if (!tick(0.0, "decoding")) return false;

    PcmData pcm;
    std::string ext = lowerExt(o.in);
    std::string ffErr;
    bool ok;
    if (o.streamPcm) {
        // raw headerless PCM: file or stdin ("-"), format given by --pcm-*
        std::FILE* in = nullptr;
        bool fromStdin = (o.in == "-");
        if (fromStdin) {
            // Windows opens stdin in TEXT mode, which would eat CR/LF and
            // corrupt the sample stream.  Force binary.
            _setmode(_fileno(stdin), _O_BINARY);
            in = stdin;
        } else {
            in = std::fopen(o.in.c_str(), "rb");
        }
        if (!in) { r.err = "cannot open " + o.in; return false; }
        ok = read_raw_pcm(in, o.streamChannels, o.streamBits, pcm);
        if (!fromStdin) std::fclose(in); else std::fflush(in);
        if (ok) pcm.rate = o.streamRate;
        if (ok && pcm.rate <= 0) { r.err = "--pcm-rate required for --stream"; return false; }
    } else {
        // built-in, dependency-free first
        if (ext == "flac")                              ok = flac_decode_file(o.in.c_str(), pcm);
        else if (ext == "wav" || ext == "wave")         ok = load_wav(o.in, pcm);
        else if (ext == "aif" || ext == "aiff" || ext == "aifc") ok = load_aiff(o.in, pcm);
        else if (ext == "w64" || ext == "rf64")         ok = load_riff64(o.in, pcm);
        else ok = flac_decode_file(o.in.c_str(), pcm) || load_wav(o.in, pcm)
                  || load_aiff(o.in, pcm) || load_riff64(o.in, pcm)
                  || load_caf(o.in, pcm);
        // fallback: let ffmpeg handle anything else (mp3, m4a/aac, caf, w64, ...)
        if (!ok || pcm.data.empty()) {
            const std::string ff = findFfmpeg(o.ffmpegPath);
            if (!ff.empty() && ffmpeg_decode(ff, o.in, pcm, &ffErr)) ok = true;
        }
    }
    if (!ok) { r.err = decodeFailure(o, ffErr); return false; }
    if (pcm.channels < 1 || pcm.data.empty()) { r.err = "empty input"; return false; }

    // PotPlayer parses a 1-channel DSF correctly (it shows DSD / 2822 kbps / the
    // right duration) but then stalls at 00:00 and never starts; the same file as
    // 2 channels plays.  The header is byte-identical apart from chType/channels,
    // and stereo output is what music needs anyway, so offer to duplicate mono
    // into both channels rather than emit a file PotPlayer will not play.
    if (pcm.channels == 1 && o.forceStereo) {
        std::vector<double> dup(pcm.data.size() * 2);
        for (size_t i = 0, n = pcm.data.size(); i < n; ++i) {
            dup[i * 2] = pcm.data[i];
            dup[i * 2 + 1] = pcm.data[i];
        }
        pcm.data.swap(dup);
        pcm.channels = 2;
        r.note = "mono duplicated to 2 channels (--force-stereo)";
    }

    const size_t framesIn = pcm.data.size() / (size_t)pcm.channels;
    const int ch = pcm.channels;
    r.inRate = (uint32_t)pcm.rate;

    if (!tick(0.02, "designing filter")) return false;

    // DSF only allows 44100 Hz * {64,128,256,512}. Resample onto that base
    // unless the user asked to keep the source rate.
    int pcmRate = pcm.rate;
    int L = o.L;
    if (o.jm21) {
        // The core interpolates 32:1 (five zero-stuffing stages = 2^5;
        // the real caller at 0x1305c passes w3 = 0x20), so pick the PCM rate
        // lands on a standard DSF rate: 2822400/32 = 88200 for DSD64, etc.
        // The device selects the DSD rate through persist.sys.pcm2dsd.level:
        //   level 0/1/2/3 -> input PCM 88200/176400/352800/705600 Hz
        // and the core always interpolates 32:1, so DSD = 2822400 * 2^level.
        // o.L is that multiplier (64/128/256/512), i.e. level = o.L / 64.
        // (The previous test compared o.L against kStd/L, i.e. 64 vs 88200,
        //  which can never match -- -r was silently ignored in --jm21 mode.)
        L = Jm21Core::kOver;
        // o.L 64/128/256/512 == DSD64/128/256/512 == level 0/1/2/3
        // o.L 64/128/256/512 == DSD64/128/256/512 == level 0/1/2/3,
        // so level = log2(o.L / 64) (integer log: 0,1,2,3).
        int level = 0;
        for (int v = 64; v < o.L && level < 3; v <<= 1) ++level;
        if (level < 0) level = 0;
        if (level > 3) level = 3;
        const uint32_t dsd = 2822400u << level;
        pcmRate = (int)(dsd / (uint32_t)L);
        if (pcmRate != pcm.rate) {
            r.note = "resampled " + std::to_string(pcm.rate) + " -> " +
                     std::to_string(pcmRate) + " Hz (DSF rate " +
                     std::to_string((uint32_t)((uint64_t)pcmRate * (uint64_t)L)) + " Hz)";
            if (!tick(0.02, "resampling")) return false;
            if (!resamplePCM(pcm.data, ch, pcm.rate, pcmRate, 48, 0.96, o.beta, tick, o.hwMode, o.threads)) {
                r.err = "resampling failed"; return false;
            }
        }
    } else if (o.standardRate) {
        planRate(pcm.rate, pcmRate, L);
        if (pcmRate != pcm.rate) {
            r.note = "resampled " + std::to_string(pcm.rate) + " -> " +
                     std::to_string(pcmRate) + " Hz (DSF rate " +
                     std::to_string((uint32_t)((uint64_t)pcmRate * (uint64_t)L)) + " Hz)";
            if (!tick(0.02, "resampling")) return false;
            if (!resamplePCM(pcm.data, ch, pcm.rate, pcmRate, 32, 0.96, o.beta, tick, o.hwMode, o.threads)) {
                r.err = "resampling failed"; return false;
            }
        }
    } else {
        static const uint32_t kStd[4] = { 2822400u, 5644800u, 11289600u, 22579200u };
        uint32_t dsd = (uint32_t)((uint64_t)pcm.rate * (uint64_t)L);
        bool std_ = false;
        for (uint32_t v : kStd) if (v == dsd) std_ = true;
        if (!std_)
            r.note = "WARNING: " + std::to_string(dsd) + " Hz is not a standard DSF rate "
                     "(2822400/5644800/11289600/22579200); players may reject the file";
    }

    // Low DSD rates skip the destructive 1-bit stage and emit the
    // interpolation output as 24-bit WAV instead (see wavOut()).
    o.waveOutRate = (!o.forceDsf && o.L < 256) ? pcmRate : 0;

    const size_t frames = pcm.data.size() / (size_t)ch;
    r.pcmRate = (uint32_t)pcmRate;
    r.dsdRate = (uint32_t)((uint64_t)pcmRate * (uint64_t)L);
    r.channels = ch;
    r.frames = frames;
    r.dsdSamples = (uint64_t)frames * (uint64_t)L;

    std::vector<Interpolator> interpCh(ch);
    std::vector<Modulator>    modCh(ch);
    for (int c = 0; c < ch; ++c) {
        interpCh[c].design(L, o.taps, o.cutoff, o.beta);
        modCh[c].init(o.shaperOrder, o.leak, o.gainLin);
    }

    DsfWriter w(o.out.c_str(), ch, r.dsdRate);
    w.setCompat(o.dataSizeHeader, o.planarBlocks);
    if (!w.ok()) { r.err = "cannot open " + o.out + " for writing"; return false; }

    const size_t kBlockBits = 4096u * 8u;
    std::vector<std::vector<uint8_t>> blk(ch, std::vector<uint8_t>(4096, 0));
    const double dithAmp = o.ditherLsb * 2.0;
    // The dither is a *fixed* waveform replayed cyclically, so the buffer length
    // is directly visible in the spectrum as a comb. At 4096 samples it repeated
    // every 689 Hz (2822400/4096) and put >1100 lines - harmonics of 689 Hz -
    // across the whole spectrum: audible as harsh buzz. 2^20 samples pushes the
    // repetition down to 2.7 Hz, where it is inaudible.
    std::vector<double> dithBuf;
    buildDitherBuffer(dithAmp, dithBuf);
    size_t dithPos = 0;

    // Bit position is PER CHANNEL.  A single shared counter was the second half
    // of the stereo x2 bug: it advanced once per emitted sample regardless of
    // which channel produced that sample, so a stereo stream reached kBlockBits
    // twice as fast and every channel block was written at half the sample rate.
    std::vector<size_t> bitPos(ch, 0);
    const size_t reportEvery = 4096;

    // The JM21 core needs a block of frames before it can interpolate (the
    // thresholds are derived from the frame count), so it is fed in blocks and
    // carries its state across them.
    const int kBlk = 4096;
    std::vector<Jm21Core> jm(ch);
    std::vector<double> jmIn;
    if (o.jm21) for (int c = 0; c < ch; ++c) { jm[c].init(ch); jm[c].setMode(o.jm21Mode); jm[c].setArg6(o.arg6); }
    FILE* jmDumpFh = o.jm21Dump.empty() ? nullptr : std::fopen(o.jm21Dump.c_str(), "wb");
    // the JM21 packed byte stream is [A][B] interleaved, so it does NOT go straight
    // into the writer as 4096-byte blocks; each channel gets its own blocks and
    // jmDumpStream keeps the firmware-facing interleaved form for --jm21-dump-packed
    std::vector<uint8_t> jmDumpStream;
    FILE* jmDumpPacked = o.jm21DumpPacked.empty() ? nullptr
                                                  : std::fopen(o.jm21DumpPacked.c_str(), "wb");
    FILE* jmDumpPcm = o.jm21DumpPcm.empty() ? nullptr
                                            : std::fopen(o.jm21DumpPcm.c_str(), "wb");
    FILE* jmDumpPcmCh1 = jmDumpPcm ? std::fopen((o.jm21DumpPcm + ".ch1").c_str(), "wb")
                                  : nullptr;

    const bool useFma3 = (o.hwMode != HwMode::Off) && hwGetCaps().fma3;
    const bool useGpuFir = (o.hwMode == HwMode::Gpu) && hwGetCaps().openclAvailable && hwGetCaps().openclFp64;
    const int  nThreads = hwEffectiveThreads(o.hwMode, o.threads, ch);

    for (size_t i = 0; i < frames; i += (size_t)kBlk) {
        const int n = (int)((frames - i) < (size_t)kBlk ? (frames - i) : (size_t)kBlk);
        if (o.jm21) {
            const int total = n * Jm21Core::kOver;
            const int nBytesPerCh = (total + 7) / 8;
            const bool canParallel = (nThreads >= 2 && ch >= 2 && !jmDumpFh && !jmDumpPcm);

            if (canParallel) {
                // Hardware-accelerated parallel channel pipeline:
                // Each channel runs its 5-stage biquad + FMA3 quantiser independently
                // on its own thread; results are strictly byte-exact with the serial path.
                std::vector<std::vector<uint8_t>> chPacked((size_t)ch, std::vector<uint8_t>((size_t)nBytesPerCh, 0));
                std::vector<std::thread> workers;
                workers.reserve((size_t)ch);
                const double gainMag = std::fabs(o.gainLin);
                for (int c = 0; c < ch; ++c) {
                    workers.emplace_back([&, c]() {
                        std::vector<double> localIn((size_t)n);
                        for (int k = 0; k < n; ++k)
                            localIn[(size_t)k] = pcm.data[(i + (size_t)k) * (size_t)ch + (size_t)c] * gainMag;
                        jm[c].src.assign(localIn.begin(), localIn.end());
                        jm[c].runStages(n, useFma3);
                        if (useFma3) {
                            hwJm21QuantizeFma3(jm[c].out.data(), total, jm[c].A, jm[c].B,
                                               jm[c].taps, jm[c].d8, jm[c].qs, chPacked[(size_t)c].data());
                            jm[c].nPos = total;
                        } else {
                            int bIdx = 0;
                            for (int p = 0; p < total; p += 8) {
                                const int m = (total - p) < 8 ? (total - p) : 8;
                                uint8_t v = 0;
                                for (int k = 0; k < m; ++k)
                                    if (jm[c].bit()) v |= (uint8_t)(1u << (7 - k));
                                chPacked[(size_t)c][(size_t)bIdx++] = v;
                            }
                        }
                    });
                }
                for (auto& th : workers) th.join();

                for (int bIdx = 0; bIdx < nBytesPerCh; ++bIdx) {
                    for (int c = 0; c < ch; ++c) {
                        const uint8_t v = chPacked[(size_t)c][(size_t)bIdx];
                        if (jmDumpPacked) jmDumpStream.push_back(v);
                        blk[c][bitPos[c] >> 3] = v;
                        bitPos[c] += 8;
                        if (bitPos[c] == kBlockBits) {
                            w.writeBlock(blk[c].data());
                            std::fill(blk[c].begin(), blk[c].end(), (uint8_t)0);
                            bitPos[c] = 0;
                        }
                    }
                }
            } else {
                for (int c = 0; c < ch; ++c) {
                    jmIn.assign((size_t)n, 0.0);
                    for (int k = 0; k < n; ++k)
                        jmIn[(size_t)k] = pcm.data[(i + (size_t)k) * (size_t)ch + (size_t)c]
                                         * (o.jm21 ? std::fabs(o.gainLin) : o.gainLin);
                    if (jmDumpPcm) {
                        FILE *fh = (c == 0) ? jmDumpPcm : jmDumpPcmCh1;
                        for (int k = 0; k < n; ++k) {
                            uint64_t bb;
                            std::memcpy(&bb, &jmIn[(size_t)k], 8);
                            std::fprintf(fh, "%016llx\n", (unsigned long long)bb);
                        }
                    }
                    jm[c].src.assign(jmIn.begin(), jmIn.end());
                    jm[c].runStages(n, useFma3);
                    if (c == 0 && !o.jm21Dump.empty() && jmDumpFh) {
                        for (int q = 0; q < jm[c].nOut; ++q) {
                            uint64_t bits;
                            std::memcpy(&bits, &jm[c].out[(size_t)q], 8);
                            std::fprintf(jmDumpFh, "%016llx\n", (unsigned long long)bits);
                        }
                    }
                }
                if (useFma3 && !jmDumpPacked) {
                    std::vector<std::vector<uint8_t>> chPacked((size_t)ch, std::vector<uint8_t>((size_t)nBytesPerCh, 0));
                    for (int c = 0; c < ch; ++c) {
                        hwJm21QuantizeFma3(jm[c].out.data(), total, jm[c].A, jm[c].B,
                                           jm[c].taps, jm[c].d8, jm[c].qs, chPacked[(size_t)c].data());
                        jm[c].nPos = total;
                    }
                    for (int bIdx = 0; bIdx < nBytesPerCh; ++bIdx) {
                        for (int c = 0; c < ch; ++c) {
                            blk[c][bitPos[c] >> 3] = chPacked[(size_t)c][(size_t)bIdx];
                            bitPos[c] += 8;
                            if (bitPos[c] == kBlockBits) {
                                w.writeBlock(blk[c].data());
                                std::fill(blk[c].begin(), blk[c].end(), (uint8_t)0);
                                bitPos[c] = 0;
                            }
                        }
                    }
                } else {
                    for (int p = 0; p < total; p += 8) {
                        const int m = (total - p) < 8 ? (total - p) : 8;
                        for (int c = 0; c < ch; ++c) {
                            uint8_t v = 0;
                            for (int k = 0; k < m; ++k)
                                if (jm[c].bit()) v |= (uint8_t)(1u << (7 - k));
                            jmDumpStream.push_back(v);
                            blk[c][bitPos[c] >> 3] = v;      // full byte, MSB-first
                            bitPos[c] += 8;                  // one byte = 8 bit positions
                            if (bitPos[c] == kBlockBits) {
                                w.writeBlock(blk[c].data());
                                std::fill(blk[c].begin(), blk[c].end(), (uint8_t)0);
                                bitPos[c] = 0;
                            }
                        }
                    }
                }
            }
        } else {
            if (nThreads >= 2 && ch >= 2) {
                // Parallel per-channel FIR interpolation + 1-bit noise shaping.
                // Each channel reads the exact same read-only dithBuf positions and
                // emits complete 4096-byte blocks in a per-channel queue, which are
                // then flushed to DsfWriter in strict channel-interleaved order.
                const size_t baseDithPos = dithPos;
                const size_t dithSz = dithBuf.size();
                std::vector<std::vector<std::vector<uint8_t>>> readyBlocks((size_t)ch);
                std::vector<std::thread> workers;
                workers.reserve((size_t)ch);

                for (int c = 0; c < ch; ++c) {
                    workers.emplace_back([&, c]() {
                        size_t localDith = baseDithPos;
                        if (useGpuFir) {
                            // Prepare contiguous history + block samples for GPU FIR kernel
                            const int M = interpCh[c].M;
                            std::vector<double> xHist((size_t)(M - 1) + (size_t)n, 0.0);
                            for (int j = 0; j < M - 1; ++j) xHist[(size_t)(M - 2 - j)] = interpCh[c].h[(size_t)j];
                            for (int k = 0; k < n; ++k) xHist[(size_t)(M - 1 + k)] = pcm.data[(i + (size_t)k) * (size_t)ch + (size_t)c];
                            // Update interpolator delay line for next block
                            for (int j = 0; j < M; ++j) {
                                const size_t idx = (size_t)(M - 1 + n - 1 - j);
                                interpCh[c].h[(size_t)j] = xHist[idx];
                            }
                            std::vector<double> gpuOut((size_t)n * (size_t)L);
                            if (hwGpuFirInterpolate(xHist.data(), (size_t)n, interpCh[c].c.data(), L, M, gpuOut.data())) {
                                const size_t totalS = (size_t)n * (size_t)L;
                                for (size_t s = 0; s < totalS; ++s) {
                                    double d = 0.0;
                                    if (dithAmp > 0) { d = dithBuf[localDith]; if (++localDith == dithSz) localDith = 0; }
                                    if (modCh[c].bit(gpuOut[s], d))
                                        blk[c][bitPos[c] >> 3] |= (uint8_t)(1u << (bitPos[c] & 7));
                                    if (++bitPos[c] == kBlockBits) {
                                        readyBlocks[(size_t)c].push_back(blk[c]);
                                        std::fill(blk[c].begin(), blk[c].end(), (uint8_t)0);
                                        bitPos[c] = 0;
                                    }
                                }
                                return;
                            }
                        }
                        if (hwGetCaps().avx2) {
                            auto emit = [](void* ctx, const uint8_t* data) {
                                auto* q = (std::vector<std::vector<uint8_t>>*)ctx;
                                q->emplace_back(data, data + 4096);
                            };
                            hwFirChannelBlockAvx2(
                                pcm.data.data(), i, n, ch, c,
                                interpCh[c].c.data(), L, interpCh[c].M, interpCh[c].h.data(),
                                modCh[c].f, modCh[c].n, modCh[c].gain, modCh[c].e,
                                dithBuf.data(), dithSz, dithAmp, localDith,
                                blk[c].data(), bitPos[c], kBlockBits,
                                &readyBlocks[(size_t)c], emit);
                            return;
                        }
                        for (int k = 0; k < n; ++k) {
                            const size_t fr = i + (size_t)k;
                            interpCh[c].push(pcm.data[fr * (size_t)ch + (size_t)c]);
                            for (int p = 0; p < L; ++p) {
                                double d = 0.0;
                                if (dithAmp > 0) { d = dithBuf[localDith]; if (++localDith == dithSz) localDith = 0; }
                                if (modCh[c].bit(interpCh[c].phase(p), d))
                                    blk[c][bitPos[c] >> 3] |= (uint8_t)(1u << (bitPos[c] & 7));
                                if (++bitPos[c] == kBlockBits) {
                                    readyBlocks[(size_t)c].push_back(blk[c]);
                                    std::fill(blk[c].begin(), blk[c].end(), (uint8_t)0);
                                    bitPos[c] = 0;
                                }
                            }
                        }
                    });
                }
                for (auto& th : workers) th.join();
                if (dithAmp > 0) dithPos = (baseDithPos + (size_t)n * (size_t)L) % dithSz;

                const size_t nReady = readyBlocks[0].size();
                for (size_t b = 0; b < nReady; ++b) {
                    for (int c = 0; c < ch; ++c) {
                        w.writeBlock(readyBlocks[(size_t)c][b].data());
                    }
                }
            } else {
                for (int k = 0; k < n; ++k) {
                    const size_t fr = i + (size_t)k;
                    for (int c = 0; c < ch; ++c) interpCh[c].push(pcm.data[fr * (size_t)ch + (size_t)c]);
                    for (int p = 0; p < L; ++p) {
                        double d = 0.0;
                        if (dithAmp > 0) { d = dithBuf[dithPos]; if (++dithPos == dithBuf.size()) dithPos = 0; }
                        for (int c = 0; c < ch; ++c) {
                            if (modCh[c].bit(interpCh[c].phase(p), d))
                                blk[c][bitPos[c] >> 3] |= (uint8_t)(1u << (bitPos[c] & 7));   // LSB first
                        }
                        for (int c = 0; c < ch; ++c) {
                            if (++bitPos[c] == kBlockBits) {
                                w.writeBlock(blk[c].data());
                                std::fill(blk[c].begin(), blk[c].end(), (uint8_t)0);
                                bitPos[c] = 0;
                            }
                        }
                    }
                }
            }
        }
        if ((i % reportEvery) == 0 && i) {
            double pc = 0.02 + 0.95 * ((double)i / (double)(frames ? frames : 1));
            if (!tick(pc, "converting")) return false;
        }
    }
    if (jmDumpFh) std::fclose(jmDumpFh);
    if (jmDumpPcmCh1) std::fclose(jmDumpPcmCh1);
if (o.jm21) {
            for (int c = 0; c < ch; ++c) if (bitPos[c] > 0) w.writeBlock(blk[c].data());   // zero-padded tail
            if (jmDumpPacked) std::fwrite(jmDumpStream.data(), 1, jmDumpStream.size(), jmDumpPacked);
        } else {
        for (int c = 0; c < ch; ++c) if (bitPos[c] > 0) w.writeBlock(blk[c].data());   // zero-padded tail
    }

    // Low DSD rates: emit the interpolation stage only (no 1-bit stage).
    // See writeWav24() for why; the decimated result is the high-precision
    // output of the same filter the DSD path uses, minus the quantiser.
    if (o.waveOutRate > 0) {
        if (!wavOut(o, pcm, r)) return false;
        r.ok = true;
        tick(1.0, "done");
        return true;
    }

    w.setFrameCount(r.dsdSamples);
    if (!o.noTags) w.writeId3(pcm.tags);
    if (!w.finish()) { r.err = "write failed: " + w.error(); return false; }

    FILE* f = f2d_fopen(o.out, "rb");
    if (f) { std::fseek(f, 0, SEEK_END); r.bytes = (uint64_t)std::ftell(f); std::fclose(f); }

    tick(1.0, "done");
    r.seconds = r.pcmRate ? (double)r.frames / (double)r.pcmRate : 0.0;
    r.elapsedSec = std::chrono::duration<double>(std::chrono::steady_clock::now() - tStart).count();
    r.ok = true;
    r.outPath = o.out;
    return true;
}

// ===========================================================================
//  4b.  Streaming DSD core
//
//  Same DSP as convertFile(), but PCM arrives in arbitrary chunks and whole
//  4096-byte DSF blocks leave as soon as they are complete, so a live source is
//  never buffered.  gate6_stream.py asserts the result is byte-for-byte
//  identical to convertFile() on the same samples -- asserted, not assumed.
//
//  Two properties make that possible:
//    * Jm21Core carries its state in st[][] / qs[], so feeding it 4096 frames
//      at a time is the same computation as feeding it the whole track.
//    * both paths keep convertFile's exact call order -- jm21 in 4096-frame
//      blocks, the FIR path one frame at a time -- instead of an "equivalent"
//      restructuring.  Anything cleverer here would need re-deriving.
//
//  Two things it cannot do:
//    * a DSF is not a pipe -- its header declares the total length, so the sink
//      must be seekable and the header is patched in finish().
//    * --planar reorders every block at the end of the file, which cannot be
//      streamed.  Refused, not silently ignored.
// ===========================================================================

static const size_t  kStreamBlockBits  = 4096u * 8u;
static const uint64_t kStreamPayloadAt = 92;

// Polyphase interpolation with a T-frame ring, so resampling never sees more
// than tapsPerPhase past samples.  Output k is produced as soon as its last
// input sample arrives, with the same accumulation order as Resampler::run --
// that ordering is what keeps it bit-identical to the batch call.
struct StreamingUp {
    Resampler rs;
    int ch = 1;
    std::vector<double> ring;          // T frames, interleaved
    long long nIn = 0;
    long long emitted = 0;
    std::vector<double> out;

    void init(const Resampler& r, int channels) {
        rs = r; ch = channels;
        ring.assign((size_t)rs.T * (size_t)ch, 0.0);
        nIn = 0; emitted = 0; out.clear();
    }

    double at(long long idx, int c) const {
        const long long T = rs.T;
        const long long slot = ((idx % T) + T) % T;
        return ring[(size_t)slot * (size_t)ch + (size_t)c];
    }

    long long want() const { return (long long)rs.outLen((size_t)nIn); }

    void emitAvailable(bool flushing) {
        const long long T = rs.T, L = rs.L, M = rs.M, D = rs.D;
        const long long w = want();
        while (emitted < w) {
            const long long a = emitted * M + D;
            const int r = (int)(a % L);
            const long long q = a / L;
            // The end-of-signal clamp in run() is jlo = max(0, q - last), where
            // last = nIn - 1 of the WHOLE signal.  Evaluating it against the
            // running nIn answers differently whenever q == nIn_now: the running
            // value drops the j=0 tap that the batch reference keeps, because
            // its `last` is larger.  So any output still waiting on a sample is
            // held back until finish(), where nIn is final and the clamp
            // matches exactly.  This was worth 986 413 differing bytes on a 10 s
            // 48 kHz track -- and ZERO on digital silence, which is why neither
            // the gates nor an impulse test caught it.
            if (!flushing && q >= nIn) break;
            const double* cc = &rs.c[(size_t)r * (size_t)T];
            const long long last = nIn - 1;
            const long long jhi = std::min(T - 1, q);
            const long long jlo = std::max(0LL, q - last);
            for (int c = 0; c < ch; ++c) {
                double s = 0.0;
                for (long long j = jhi; j >= jlo; --j) s += cc[j] * at(q - j, c);
                out.push_back(s);
            }
            ++emitted;
        }
    }

    void push(const double* x, size_t n) {
        const long long T = rs.T;
        for (size_t i = 0; i < n; ++i) {
            const long long slot = nIn % T;
            for (int c = 0; c < ch; ++c) ring[(size_t)slot * (size_t)ch + (size_t)c] = x[i * (size_t)ch + (size_t)c];
            ++nIn;
            emitAvailable(false);
        }
    }
    void finish() { emitAvailable(true); }     // trailing history flushes out here
};

struct StreamDsdImpl {
    StreamSink sink{};
    void* ctx = nullptr;
    Options o;
    int ch = 2, srcRate = 48000, pcmRate = 48000, L = 64;
    uint32_t dsdRate = 0;
    bool resampling = false;
    StreamingUp up;
    std::vector<double> scratch;

    std::vector<Jm21Core> jm;                        // --jm21
    std::vector<Interpolator> interpCh;              // FIR path
    std::vector<Modulator> modCh;
    std::vector<double> dithBuf; size_t dithPos = 0; double dithAmp = 0.0;

    std::vector<double> stage;                       // 4096-frame staging
    size_t staged = 0;
    std::vector<std::vector<uint8_t>> blk;
    std::vector<size_t> bitPos;

    uint64_t chainFrames = 0;
    uint64_t dsdSamples = 0;      // per channel, == chainFrames * L
    uint64_t blocks = 0;
    uint64_t bytesOut = 0;
    bool closed = false;
    std::string err;

    bool emitBlock(const std::vector<uint8_t>& b) {
        if (!sink.write || !sink.write(ctx, b.data(), b.size())) { err = "sink write failed"; return false; }
        bytesOut += b.size();
        ++blocks;
        return true;
    }

    // ---- the packing loop, verbatim from convertFile ----
    bool packBlock(int n) {
        if (o.jm21) {
            // The interpolation chain MUST run here, not in the caller: batch
            // does both halves inside the block loop.  Omitting runStages left
            // jm[c].out all zeros, so bit() emitted the idle pattern and the
            // streaming output was identical for every input -- impulse and
            // digital silence produced the same 8.4 Mbit file.
            for (int c = 0; c < ch; ++c) {
                jm[(size_t)c].src.resize((size_t)n);
                for (int k = 0; k < n; ++k)
                    jm[(size_t)c].src[(size_t)k] =
                        stage[(staged - (size_t)n + (size_t)k) * (size_t)ch + (size_t)c];
                jm[(size_t)c].runStages(n);
            }
            const int total = n * Jm21Core::kOver;
            for (int p = 0; p < total; p += 8) {
                const int m = (total - p) < 8 ? (total - p) : 8;
                for (int c = 0; c < ch; ++c) {
                    uint8_t v = 0;
                    for (int k = 0; k < m; ++k)
                        if (jm[(size_t)c].bit()) v |= (uint8_t)(1u << (7 - k));
                    blk[(size_t)c][bitPos[(size_t)c] >> 3] = v;
                    bitPos[(size_t)c] += 8;
                    if (bitPos[(size_t)c] == kStreamBlockBits) {
                        if (!emitBlock(blk[(size_t)c])) return false;
                        std::fill(blk[(size_t)c].begin(), blk[(size_t)c].end(), (uint8_t)0);
                        bitPos[(size_t)c] = 0;
                    }
                }
            }
            dsdSamples += (uint64_t)total;
        } else {
            for (int k = 0; k < n; ++k) {
                const double* fr = &stage[(staged - (size_t)n + (size_t)k) * (size_t)ch];
                for (int c = 0; c < ch; ++c) interpCh[(size_t)c].push(fr[c]);
                for (int p = 0; p < L; ++p) {
                    double d = 0.0;
                    if (dithAmp > 0) { d = dithBuf[dithPos]; if (++dithPos == dithBuf.size()) dithPos = 0; }
                    for (int c = 0; c < ch; ++c) {
                        if (modCh[(size_t)c].bit(interpCh[(size_t)c].phase(p), d))
                            blk[(size_t)c][bitPos[(size_t)c] >> 3] |= (uint8_t)(1u << (bitPos[(size_t)c] & 7));  // LSB first
                    }
                    for (int c = 0; c < ch; ++c) {
                        if (++bitPos[(size_t)c] == kStreamBlockBits) {
                            if (!emitBlock(blk[(size_t)c])) return false;
                            std::fill(blk[(size_t)c].begin(), blk[(size_t)c].end(), (uint8_t)0);
                            bitPos[(size_t)c] = 0;
                        }
                    }
                }
            }
            dsdSamples += (uint64_t)n * (uint64_t)L;
        }
        return true;
    }

    bool pushResampled() {
        static const int dbg = std::getenv("F2D_DBG_STREAM") ? 1 : 0;
        static int dbgCalls = 0;
        // StreamingUp accumulates into its own buffer; hand that to the DSP.
        // On --jm21 the firmware does a plain scvtf with no negation, so the
        // core is fed |gainLin| (same as convertFile).
        if (o.jm21) {
            const double g = std::fabs(o.gainLin);
            for (size_t i = 0; i < up.out.size(); ++i) up.out[i] *= g;
        }
        if (up.out.empty()) return true;
        if (dbg && dbgCalls < 3) {
            ++dbgCalls;
            double mx = 0.0; for (double v : up.out) mx = std::max(mx, std::fabs(v));
            std::fprintf(stderr, "[dbg] pushResampled #%d frames=%zu ch=%d first=%g max=%g L=%d M=%d T=%d D=%d nIn=%lld emitted=%lld\n",
                         dbgCalls, up.out.size() / (size_t)ch, ch, up.out.empty() ? 0.0 : up.out[0], mx,
                         up.rs.L, up.rs.M, up.rs.T, up.rs.D, up.nIn, up.emitted);
        }
        const size_t f = up.out.size() / (size_t)ch;
        const bool ok = pushChain(up.out.data(), f);
        up.out.clear();          // bounded: never more than one push resident
        return ok;
    }

    bool pushChain(const double* x, size_t frames) {
        chainFrames += frames;
        size_t got = 0;
        while (got < frames) {
            const size_t room = 4096 - staged;
            const size_t take = std::min(room, frames - got);
            for (size_t i = 0; i < take; ++i)
                for (int c = 0; c < ch; ++c)
                    stage[((staged + i) * (size_t)ch) + (size_t)c] = x[(got + i) * (size_t)ch + (size_t)c];
            staged += take;
            got += take;
            if (staged == 4096) { if (!packBlock(4096)) return false; staged = 0; }
        }
        return true;
    }

    bool writeHeader() {
        // rawPayload: the consumer is a DAC, not a file.  A DSF header means
        // nothing to IAudioClient and there is nothing to seek back and patch,
        // so emit the 4096-byte blocks alone.
        if (sink.rawPayload) return true;
        uint8_t h[92];
        std::memset(h, 0, sizeof h);
        size_t p = 0;
        auto u32 = [&](uint32_t v) { for (int i = 0; i < 4; ++i) h[p++] = (uint8_t)(v >> (8 * i)); };
        auto u64 = [&](uint64_t v) { for (int i = 0; i < 8; ++i) h[p++] = (uint8_t)(v >> (8 * i)); };
        std::memcpy(h + p, "DSD ", 4); p += 4;   u64(28);
        u64(0);                                  // total size   (patch @12)
        u64(0);                                  // metadata off (patch @20)
        std::memcpy(h + p, "fmt ", 4); p += 4;   u64(52);
        u32(1);                                  // format version
        u32(0);                                  // format id: DSD raw
        u32((uint32_t)(ch == 1 ? 1 : ch));
        u32((uint32_t)ch);
        u32(dsdRate);
        u32(1);                                  // bits per sample -> LSB first
        u64(0);                                  // sample count (patch @64)
        u32(4096);                               // block size per channel
        u32(0);                                  // reserved
        std::memcpy(h + p, "data", 4); p += 4;
        u64(o.dataSizeHeader ? 12u : 0u);         // chunk size  (patch @84)
        if (p != kStreamPayloadAt) { err = "internal: header size"; return false; }
        if (!sink.write || !sink.write(ctx, h, sizeof h)) { err = "sink write failed"; return false; }
        bytesOut += sizeof h;
        return true;
    }

    bool patch(uint64_t off, const void* d, size_t n) {
        if (!sink.seekable || !sink.patch) { err = "sink cannot patch"; return false; }
        if (!sink.patch(ctx, off, d, n)) { err = "sink patch failed"; return false; }
        return true;
    }
};

// These offsets must match DsfWriter::finish(); the streaming writer emits the
// header up front because a stream cannot seek back over gigabytes to transpose.
static const uint64_t kOffTotalSize  = 12;
static const uint64_t kOffMetaOffset = 20;
static const uint64_t kOffSampleCnt  = 64;
static const uint64_t kOffDataSize   = 84;

StreamDsf* streamDsfOpen(const Options& o, int channels, int srcRate, int pcmRate,
                         const StreamSink* sink, void* ctx, std::string* errOut) {
    auto fail = [&](const std::string& m) -> StreamDsf* {
        if (errOut) *errOut = m;
        return nullptr;
    };
    if (!sink || !sink->write) return fail("no sink");
    if (sink->rawPayload) {
        // no header, no fixups -- nothing to seek and nothing to patch
    } else {
        if (!sink->seekable || !sink->patch)
            return fail("streaming DSF needs a seekable sink (a pipe cannot carry a patched header)");
    }
    if (o.planarBlocks)
        return fail("--planar reorders every block at the end of the file, which cannot be streamed");
    if (channels < 1 || channels > 2) return fail("streaming core handles 1-2 channels");
    if (!o.forceDsf && o.L < 256)
        return fail("below DSD256 the batch path emits WAV, not DSF; pass --force-dsf");

    StreamDsdImpl* s = new StreamDsdImpl();
    s->sink = *sink;
    s->ctx = ctx;
    s->o = o;
    s->ch = channels;
    s->srcRate = srcRate;

    // Rate planning must stay identical to convertFile(); pcmRate==0 derives it.
    int L = o.L;
    if (o.jm21) {
        L = Jm21Core::kOver;
        int level = 0;
        for (int v = 64; v < o.L && level < 3; v <<= 1) ++level;
        const uint32_t dsd = 2822400u << level;
        pcmRate = (int)(dsd / (uint32_t)L);
    } else if (o.standardRate && pcmRate <= 0) {
        // Mirror convertFile(): under --keep-rate the batch path does NOT resample,
        // it keeps the source rate and warns that the DSF rate may be non-standard.
        // Streaming used to call planRate() unconditionally, silently ignoring
        // --keep-rate and diverging from the batch output for those sources.
        planRate(srcRate, pcmRate, L);
    }
    s->L = L;
    s->pcmRate = pcmRate;
    s->dsdRate = (uint32_t)pcmRate * (uint32_t)L;
    if (s->dsdRate != 2822400u && s->dsdRate != 5644800u &&
        s->dsdRate != 11289600u && s->dsdRate != 22579200u) {
        char b[128];
        std::snprintf(b, sizeof b, "streaming needs a standard DSF rate, got %u Hz", s->dsdRate);
        delete s;
        return fail(b);
    }

    s->resampling = (srcRate != pcmRate);
    if (s->resampling) {
        const int g = (int)std::gcd((unsigned)pcmRate, (unsigned)srcRate);
        Resampler rs;
        // Taps per phase must equal the branch convertFile() took: 48 under --jm21,
        // 32 on the FIR / standard-rate path.  Hardcoding 48 here built a different
        // filter from the batch reference for every FIR source, which stayed
        // invisible on 44.1 kHz material because no resampling happens at all there.
        const int tapsPerPhase = o.jm21 ? 48 : 32;
        rs.design(pcmRate / g, srcRate / g, tapsPerPhase, 0.96, o.beta);
        s->up.init(rs, channels);
    }

    if (o.jm21) {
        s->jm.resize((size_t)channels);
        for (int c = 0; c < channels; ++c) {
            s->jm[(size_t)c].init(channels);
            s->jm[(size_t)c].setMode(o.jm21Mode);
            s->jm[(size_t)c].setArg6(o.arg6);
        }
    } else {
        s->interpCh.resize((size_t)channels);
        s->modCh.resize((size_t)channels);
        for (int c = 0; c < channels; ++c) {
            s->interpCh[(size_t)c].design(L, o.taps, o.cutoff, o.beta);
            s->modCh[(size_t)c].init(o.shaperOrder, o.leak, o.gainLin);
        }
        s->dithAmp = o.ditherLsb * 2.0;
        buildDitherBuffer(s->dithAmp, s->dithBuf);
    }
    s->stage.assign(4096 * (size_t)channels, 0.0);
    s->blk.assign((size_t)channels, std::vector<uint8_t>(4096, 0));
    s->bitPos.assign((size_t)channels, 0);

    if (!s->writeHeader()) { std::string e = s->err; delete s; if (errOut) *errOut = e; return nullptr; }
    return (StreamDsf*)s;
}

bool streamDsfPush(StreamDsf* h, const double* interleaved, size_t frames) {
    StreamDsdImpl* s = (StreamDsdImpl*)h;
    if (!s || s->closed) return false;
    if (!frames) return true;
    if (!s->resampling) {
        if (s->o.jm21) {
            // firmware does a plain scvtf with no negation -> feed |gainLin|
            const double g = std::fabs(s->o.gainLin);
            s->scratch.resize(frames * (size_t)s->ch);
            for (size_t i = 0; i < frames; ++i)
                for (int c = 0; c < s->ch; ++c)
                    s->scratch[i * (size_t)s->ch + (size_t)c] = interleaved[i * (size_t)s->ch + (size_t)c] * g;
            return s->pushChain(s->scratch.data(), frames);
        }
        return s->pushChain(interleaved, frames);
    }
    s->up.push(interleaved, frames);
    return s->pushResampled();
}

bool streamDsfFinish(StreamDsf* h) {
    StreamDsdImpl* s = (StreamDsdImpl*)h;
    if (!s || s->closed) return false;
    bool ok = true;
    if (s->resampling) { s->up.finish(); ok = s->pushResampled(); }
    if (ok && s->staged) { ok = s->packBlock((int)s->staged); s->staged = 0; }
    if (ok) {
        for (int c = 0; c < s->ch && ok; ++c)
            if (s->bitPos[(size_t)c] > 0) ok = s->emitBlock(s->blk[(size_t)c]);   // zero-padded tail
    }
    if (ok && !s->sink.rawPayload) {
        const uint64_t payload = s->blocks * 4096ull;
        uint64_t v = s->o.dataSizeHeader ? payload + 12 : payload;
        ok = s->patch(kOffDataSize, &v, 8);
        uint64_t cnt = s->dsdSamples;
        if (ok) ok = s->patch(kOffSampleCnt, &cnt, 8);
        uint64_t meta = 0;
        if (ok) ok = s->patch(kOffMetaOffset, &meta, 8);
        uint64_t total = s->bytesOut;
        if (ok) ok = s->patch(kOffTotalSize, &total, 8);
    }
    s->closed = true;
    return ok;
}

void streamDsfClose(StreamDsf* h) { delete (StreamDsdImpl*)h; }
uint64_t streamDsfFramesOut(const StreamDsf* h) { return ((const StreamDsdImpl*)h)->dsdSamples; }
uint64_t streamDsfBytesOut(const StreamDsf* h) { return ((const StreamDsdImpl*)h)->bytesOut; }
const std::string& streamDsfLatency(const StreamDsf*) {
    static const std::string s;
    return s;
}

// ===========================================================================
//  4c.  System audio -> streaming DSD core -> exclusive WASAPI output
//
//  Captures whatever Windows is playing (AUDCLNT_STREAMFLAGS_LOOPBACK on the
//  default render endpoint), runs it through the streaming core above, and
//  writes raw DSD blocks to a device opened in exclusive mode.
//
//  Two things make this harder than it looks, and both are stated rather than
//  hidden:
//
//   1. Loopback capture is a SHARED-mode feature.  The capture client cannot be
//      exclusive, so the *input* side is never exclusive -- that is a Windows
//      limitation, not a shortcut.
//
//   2. Exclusive DSD output is a per-endpoint negotiation.  Whether a given DAC
//      accepts 11 289 600 Hz in exclusive mode is a property of that DAC's
//      driver, and this code cannot know it in advance.  --probe reports the
//      HRESULT verbatim so the answer is measured, not guessed.
//
//  MinGW header defects worked around here:
//    * IMMDeviceEnumerator has no callback-based EnumAudioEndpoints.
//    * IMMDevice::OpenPropertyStore is declared without its REFIID parameter,
//      which does not match the vtable, so friendly names are not read here.
// ===========================================================================
#ifdef _WIN32
#include <mmdeviceapi.h>
#include <audioclient.h>
#pragma comment(lib, "ole32.lib")

static const GUID kSubtypeIeeeFloat =
    {0x00000003, 0x0000, 0x0010, {0x80, 0x00, 0x00, 0xAA, 0x00, 0x38, 0x9B, 0x71}};
// This is KSDATAFORMAT_SUBTYPE_PCM.  There is no separate "DSD" subformat in the
// Windows SDK: native DSD reaches a USB DAC as raw one-bit PCM, and RAW mode is
// what stops the audio engine from touching it.
static const GUID kSubtypePcm =
    {0x00000001, 0x0000, 0x0010, {0x80, 0x00, 0x00, 0xAA, 0x00, 0x38, 0x9B, 0x71}};
static const DWORD kEUDNActive = 0x1;          // EUDN_ACTIVE_DEVICES
static const DWORD kLoopback    = 0x00020000;  // AUDCLNT_STREAMFLAGS_LOOPBACK

// __uuidof(IAudioCaptureClient) does not yield the right GUID under this MinGW
// toolchain -- QueryInterface for it fails with E_NOINTERFACE -- so spell the
// interface id out.  Value matches DEFINE_GUID(IID_IAudioCaptureClient, ...) in
// mingw audioclient.h and the MIDL_INTERFACE string in the real SDK.
static const GUID kIidCaptureClient =
    {0xc8adbd64, 0xe71e, 0x48a0, {0xa4, 0xde, 0x18, 0x5c, 0x39, 0x5c, 0xd3, 0x17}};

static std::string dsdErr(HRESULT hr) {
    char b[160];
    const char* nm = nullptr;
    switch ((unsigned)hr) {
    case 0x88890001: nm = "AUDCLNT_E_NOT_INITIALIZED";          break;
    case 0x88890002: nm = "AUDCLNT_E_ALREADY_INITIALIZED";      break;
    case 0x88890003: nm = "AUDCLNT_E_WRONG_ENDPOINT_TYPE";      break;
    case 0x88890004: nm = "AUDCLNT_E_DEVICE_INVALIDATED";       break;
    case 0x88890005: nm = "AUDCLNT_E_NOT_STOPPED";              break;
    case 0x88890006: nm = "AUDCLNT_E_BUFFER_TOO_LARGE";         break;
    case 0x88890007: nm = "AUDCLNT_E_OUT_OF_ORDER";             break;
    case 0x88890008: nm = "AUDCLNT_E_UNSUPPORTED_FORMAT";       break;
    case 0x88890009: nm = "AUDCLNT_E_INVALID_SIZE";             break;
    case 0x8889000a: nm = "AUDCLNT_E_DEVICE_IN_USE";            break;
    case 0x8889000b: nm = "AUDCLNT_E_BUFFER_OPERATION_PENDING"; break;
    case 0x8889000c: nm = "AUDCLNT_E_THREAD_NOT_REGISTERED";    break;
    case 0x8889000e: nm = "AUDCLNT_E_EXCLUSIVE_MODE_NOT_ALLOWED"; break;
    case 0x8889000f: nm = "AUDCLNT_E_ENDPOINT_CREATE_FAILED";   break;
    case 0x88890010: nm = "AUDCLNT_E_SERVICE_NOT_RUNNING";      break;
    case 0x88890012: nm = "AUDCLNT_E_EXCLUSIVE_MODE_ONLY";      break;
    case 0x88890013: nm = "AUDCLNT_E_BUFDURATION_PERIOD_NOT_EQUAL"; break;
    case 0x88890014: nm = "AUDCLNT_E_EVENTHANDLE_NOT_SET";      break;
    case 0x88890015: nm = "AUDCLNT_E_INCORRECT_BUFFER_SIZE";    break;
    case 0x88890016: nm = "AUDCLNT_E_BUFFER_SIZE_ERROR";        break;
    case 0x88890018: nm = "AUDCLNT_E_BUFFER_ERROR";             break;
    case 0x88890019: nm = "AUDCLNT_E_BUFFER_SIZE_NOT_ALIGNED";  break;
    case 0x88890020: nm = "AUDCLNT_E_INVALID_DEVICE_PERIOD";    break;
    case 0x88890021: nm = "AUDCLNT_E_INVALID_STREAM_FLAG";      break;
    case 0x88890022: nm = "AUDCLNT_E_ENDPOINT_OFFLOAD_NOT_CAPABLE"; break;
    case 0x88890024: nm = "AUDCLNT_E_OFFLOAD_MODE_ONLY";        break;
    case 0x88890025: nm = "AUDCLNT_E_NONOFFLOAD_MODE_ONLY";     break;
    case 0x88890027: nm = "AUDCLNT_E_RAW_MODE_UNSUPPORTED";     break;
    case 0x80070057: nm = "E_INVALIDARG";                       break;
    case 0x80004003: nm = "E_POINTER";                          break;
    case 0x80070005: nm = "E_ACCESSDENIED";                     break;
    case 0x8007000E: nm = "E_OUTOFMEMORY";                      break;
    default: break;
    }
    if (nm) _snprintf_s(b, sizeof b, _TRUNCATE, "%s (0x%08lX)", nm, (unsigned long)hr);
    else    _snprintf_s(b, sizeof b, _TRUNCATE, "0x%08lX", (unsigned long)hr);
    return b;
}

static std::string toUtf8(const wchar_t* w)
{
    if (!w || !*w) return std::string();
    const int n = WideCharToMultiByte(CP_UTF8, 0, w, -1, nullptr, 0, nullptr, nullptr);
    if (n <= 1) return std::string();
    std::string s((size_t)n, '\0');
    WideCharToMultiByte(CP_UTF8, 0, w, -1, &s[0], n, nullptr, nullptr);
    s.resize((size_t)n - 1);
    return s;
}

// ---- friendly names ---------------------------------------------------------
// MinGW-w64's IMMDevice matches the real SDK vtable exactly: OpenPropertyStore
// really does take (DWORD, IPropertyStore**) with no REFIID, and GetId really
// does take LPWSTR* as a COM-style out-parameter.  Verified against Windows Kits
// 10.0.26100 mmdeviceapi.h and against a reference program built with the real
// SDK headers.
//
// An earlier hand-written re-declaration of this interface added a REFIID that
// the real interface does not have; that extra argument is what made every
// endpoint name come back as "?".  Use the stock declaration.
static const PROPERTYKEY kPKEY_FriendlyName =
    {{0xa45c254e, 0xdf1c, 0x4efd, {0x80, 0x20, 0x67, 0xd1, 0x46, 0xa8, 0x50, 0xe0}}, 14};

static std::string endpointName(IMMDevice* dev)
{
    if (!dev) return "(null)";
    IPropertyStore* ps = nullptr;
    HRESULT hr = dev->OpenPropertyStore(STGM_READ, &ps);
    if (FAILED(hr) || !ps) return "?";
    PROPVARIANT pv;
    PropVariantInit(&pv);
    std::string out = "?";
    if (SUCCEEDED(ps->GetValue(kPKEY_FriendlyName, &pv)) && pv.vt == VT_LPWSTR && pv.pwszVal)
        out = toUtf8(pv.pwszVal);
    PropVariantClear(&pv);
    ps->Release();
    return out;
}

// ---- endpoints -------------------------------------------------------------
struct AudEndpoint {
    IMMDevice* dev = nullptr;
    std::string id;     // "{flow}.{guid}"
    std::string name;
};

static bool enumEndpoints(EDataFlow flow, std::vector<AudEndpoint>& out)
{
    out.clear();
    IMMDeviceEnumerator* en = nullptr;
    if (FAILED(CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL,
                               __uuidof(IMMDeviceEnumerator), (void**)&en)))
        return false;
    IMMDeviceCollection* col = nullptr;
    if (SUCCEEDED(en->EnumAudioEndpoints(flow, kEUDNActive, &col)) && col) {
        UINT n = 0;
        col->GetCount(&n);
        for (UINT i = 0; i < n; ++i) {
            IMMDevice* d = nullptr;
            if (FAILED(col->Item(i, &d)) || !d) continue;
            LPWSTR wid = nullptr;
            AudEndpoint e;
            e.dev = d;
            if (SUCCEEDED(d->GetId(&wid)) && wid) {
                int k = WideCharToMultiByte(CP_UTF8, 0, wid, -1, nullptr, 0, nullptr, nullptr);
                if (k > 1) { e.id.resize((size_t)k - 1);
                             WideCharToMultiByte(CP_UTF8, 0, wid, -1, &e.id[0], k, nullptr, nullptr); }
                CoTaskMemFree(wid);
                e.name = endpointName(d);
            }
            out.push_back(e);
        }
        col->Release();
    }
    en->Release();
    return true;
}

static void releaseEndpoints(std::vector<AudEndpoint>& v)
{
    for (auto& e : v) if (e.dev) e.dev->Release();
    v.clear();
}

// ---- exclusive DSD output --------------------------------------------------
// Audited against Windows Kits 10.0.26100 and cross-checked against a reference
// program built from the real SDK headers.  MinGW-w64's IAudioClient, IMMDevice,
// IAudioClient2 and AudioClientProperties all match the real vtables and struct
// layouts exactly, so no hand-declared interface is needed here any more.
//
// Two mistakes this code used to carry, both silent:
//
//   * A hand-written IAudioClient2 placed SetClientProperties in slot 0.  The real
//     vtable begins with IsOffloadCapable, and SetClientProperties takes a single
//     AudioClientProperties* -- there is no (format, options) pair anywhere.
//     Calling through that declaration actually invoked IsOffloadCapable with a
//     DWORD where a BOOL* was expected.
//   * AUDCLNT_STREAMOPTIONS_RAW is 0x1 and _MATCH_FORMAT is 0x2.  The values used
//     here previously were 0x4 and 0x1, i.e. both wrong.
static const DWORD kOptRaw         = 0x1;   // AUDCLNT_STREAMOPTIONS_RAW
static const DWORD kOptMatchFormat = 0x2;   // AUDCLNT_STREAMOPTIONS_MATCH_FORMAT

// Round a duration to a whole number of frames at the given rate.  WASAPI times
// are in 100 ns units; at DSD rates a single frame is a small fraction of one
// tick, and exclusive-mode drivers reject a period that does not land exactly on
// a frame boundary with E_INVALIDARG.
static REFERENCE_TIME snapToFrames(REFERENCE_TIME t, uint32_t rate)
{
    if (rate == 0 || t <= 0) return t;
    const double frames = (double)t * (double)rate / 1e7;   // ticks -> frames
    if (frames < 1.0) return 10000;                          // at least one frame
    const double snapped = frames * 1e7 / (double)rate;
    return (REFERENCE_TIME)(snapped + 0.5);
}

// ---- exclusive DSD output --------------------------------------------------
class DsdDeviceOut {
public:
    ~DsdDeviceOut() { close(); }

    // Returns "" on success, else a message carrying the HRESULT verbatim.
    // Nothing is guessed: the path that actually worked is reported, so a
    // fallback is never mistaken for a clean exclusive negotiation.
    WORD forceBits = 0;        // 0 = default (1); probe overrides to try both encodings

// Drivers disagree on how raw DSD is spelled in a WAVEFORMATEX: some want one
    // bit per sample packed a byte per channel, others want 8 bits per sample
    // carrying eight DSD bits each.  Ask rather than assume.  Initialize may be
    // called only once per client, so every shape needs a freshly activated one.
    struct Shape { WORD bits; const char* label; };

    std::string open(IMMDevice* dev, int channels, uint32_t dsdRate)
    {
        static const Shape kShapes[] = { { 1, "1-bit" }, { 8, "8-bit" } };
        static const int kShapeCount = (int)(sizeof(kShapes) / sizeof(kShapes[0]));

        close();
        channels_ = channels;

        WAVEFORMATEXTENSIBLE fx;
        std::memset(&fx, 0, sizeof fx);
        fx.Format.wFormatTag      = WAVE_FORMAT_EXTENSIBLE;
        fx.Format.nChannels       = (WORD)channels;
        fx.Format.nSamplesPerSec  = dsdRate;
        fx.Format.nBlockAlign     = (WORD)channels;        // one packed DSD byte per channel
        fx.Format.cbSize          = 22;
        fx.dwChannelMask          = (channels >= 2) ? 0x3 : 0x4;
        fx.SubFormat              = kSubtypePcm;           // drivers take DSD as raw PCM

        int first = 0, last = kShapeCount;
        if (forceBits) {
            first = last = 0;
            for (int i = 0; i < kShapeCount; ++i)
                if (kShapes[i].bits == forceBits) { first = i; last = i + 1; }
        }

        std::string tried;
        for (int si = first; si < last; ++si) {
            const WORD bits = kShapes[si].bits;
            fx.Format.wBitsPerSample       = bits;
            fx.Format.nAvgBytesPerSec      = dsdRate * (DWORD)channels;
            fx.Samples.wValidBitsPerSample = bits;          // 0 here is E_INVALIDARG

            if (client_) { client_->Release(); client_ = nullptr; }
            if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, nullptr, (void**)&client_)))
                return "Activate(IAudioClient) failed";

            // Exclusive mode REQUIRES a non-zero periodicity.  Passing 0 -- which
            // this code used to do -- is rejected before the format is ever
            // examined, so it made every DSD attempt look like a format problem.
            REFERENCE_TIME defPer = 0, minPer = 0;
            client_->GetDevicePeriod(&defPer, &minPer);
            REFERENCE_TIME per = minPer > 0 ? minPer : defPer;
            if (per <= 0) per = 10000;                      // 1 ms fallback
            // Exclusive mode validates the periodicity against the driver's frame
            // grid.  At DSD rates one frame is well under one 100 ns tick
            // (DSD256: 0.886 ticks), so a period straight from GetDevicePeriod
            // almost never lands on a whole frame and comes back E_INVALIDARG.
            per     = snapToFrames(per, dsdRate);
            const REFERENCE_TIME bufDur = snapToFrames(per * 2, dsdRate);

            // RAW mode: the DSD bits must reach the DAC untouched.  The
            // properties struct carries only stream options and offload
            // category -- the format itself still goes to Initialize.
            IAudioClient2* c2 = nullptr;
            if (SUCCEEDED(client_->QueryInterface(__uuidof(IAudioClient2), (void**)&c2)) && c2) {
                AudioClientProperties props;
                std::memset(&props, 0, sizeof props);
                props.cbSize     = sizeof props;
                props.bIsOffload = FALSE;
                props.eCategory  = AudioCategory_Other;
                props.Options    = (AUDCLNT_STREAMOPTIONS)(kOptRaw | kOptMatchFormat);
                HRESULT hrProp = c2->SetClientProperties(&props);
                if (FAILED(hrProp))
                    tried += std::string("SetClientProperties(") + dsdErr(hrProp) + "); ";
                c2->Release();
            }

            // StreamFlags takes AUDCLNT_STREAMFLAGS_* only (LOOPBACK 0x20000,
            // EVENTCALLBACK 0x40000, AUTOCONVERTPCM 0x80000000, ...).  There is
            // no raw flag for Initialize: passing AUDCLNT_STREAMOPTIONS_RAW
            // (0x1) lands in an unassigned bit and comes back as
            // AUDCLNT_E_INVALID_STREAM_FLAG.  Raw is carried solely above.
            HRESULT hr = client_->Initialize(AUDCLNT_SHAREMODE_EXCLUSIVE, 0,
                                             bufDur, per, (const WAVEFORMATEX*)&fx, nullptr);
            tried += std::string(kShapes[si].label) + "=" + dsdErr(hr) + "; ";
            if (FAILED(hr)) {
                client_->Release(); client_ = nullptr;
                continue;
            }

            exclusive_ = true;
            via_ = std::string("Initialize(EXCLUSIVE, RAW, ") + kShapes[si].label +
                   ", per=" + std::to_string((long long)per / 10000) + "us)";
            if (FAILED(client_->QueryInterface(__uuidof(IAudioRenderClient), (void**)&render_)))
                return "QueryInterface(IAudioRenderClient) failed";
            return "";
        }
        return "exclusive DSD " + std::to_string(dsdRate) + " refused [" + tried + "]";
    }
    // got < n means the DAC buffer was not ready yet, which is normal while the
    // pipeline fills; only a hard failure returns false.
    bool write(const uint8_t* d, uint32_t n, uint32_t* got)
    {
        *got = 0;
        if (!render_) return false;
        UINT32 frames = 0;
        BYTE* buf = nullptr;
        HRESULT hr = render_->GetBuffer(frames, &buf);   // NumFramesRequested is by value
        if (hr == AUDCLNT_S_BUFFER_EMPTY || hr == AUDCLNT_E_OUT_OF_ORDER) return true;
        if (FAILED(hr)) return false;
        if (frames == 0) { render_->ReleaseBuffer(0, 0); return true; }
        const uint32_t room = frames * (uint32_t)channels_;
        const uint32_t take = (n < room) ? n : room;
        if (take) std::memcpy(buf, d, take);
        render_->ReleaseBuffer(frames, 0);
        *got = take;
        return true;
    }

    bool start() { return SUCCEEDED(client_->Start()); }
    void stop()  { if (client_) client_->Stop(); }
    bool exclusive() const { return exclusive_; }
    const std::string& via() const { return via_; }
    UINT32 bufferFrames() const { return frames_; }
    void close()
    {
        if (render_) { render_->Release(); render_ = nullptr; }
        if (client_) { client_->Stop(); client_->Release(); client_ = nullptr; }
        exclusive_ = false;
    }

private:
    IAudioClient* client_ = nullptr;
    IAudioRenderClient* render_ = nullptr;
    bool exclusive_ = false;
    int channels_ = 2;
    UINT32 frames_ = 0;
    std::string via_;
};

// ---- system-audio loopback capture ----------------------------------------
class LoopbackCapture {
public:
    ~LoopbackCapture() { close(); }

uint32_t rate()     const { return rate_; }
    int      channels() const { return channels_; }

    // A loopback stream must be opened in the RENDER endpoint's own mix format.
    // Asking for a rate of our own choosing is rejected with
    // AUDCLNT_E_UNSUPPORTED_FORMAT: the FiiO M series mixes at 384 kHz, so the
    // hardcoded 48 kHz this used to request could never open on it.  The true
    // rate and channel count come from GetMixFormat and are handed back so the
    // DSD pipeline resamples from the right place.
    std::string open(IMMDevice* dev)
    {
        close();
        if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, nullptr, (void**)&client_)))
            return "Activate(IAudioClient) failed";

        WAVEFORMATEX* mix = nullptr;
        HRESULT hr = client_->GetMixFormat(&mix);
        if (FAILED(hr) || !mix) return "GetMixFormat " + dsdErr(hr);

        rate_     = mix->nSamplesPerSec;
        channels_ = (int)mix->nChannels;
        if (channels_ < 1 || channels_ > 2) {
            char b[128];
            _snprintf_s(b, sizeof b, _TRUNCATE,
                        "mix format has %d channels, the streaming core handles 1-2",
                        channels_);
            CoTaskMemFree(mix);
            return b;
        }
        // WAVEFORMATEXTENSIBLE keeps the real subformat at offset 24.
        const bool mixIsFloat =
            (mix->wFormatTag == WAVE_FORMAT_IEEE_FLOAT) ||
            (mix->wFormatTag == WAVE_FORMAT_EXTENSIBLE && mix->wBitsPerSample == 32 &&
             std::memcmp((const char*)mix + 24, &kSubtypeIeeeFloat, 16) == 0);

        // Ask for IEEE float at the mix rate; let the engine convert when the mix
        // format is not already float.  This must be a real
        // WAVEFORMATEXTENSIBLE -- declaring a WAVEFORMATEX and casting it writes
        // dwChannelMask and SubFormat past the end of an 18-byte stack object.
        WAVEFORMATEXTENSIBLE fx;
        std::memset(&fx, 0, sizeof fx);
        fx.Format.wFormatTag      = WAVE_FORMAT_EXTENSIBLE;
        fx.Format.nChannels       = (WORD)channels_;
        fx.Format.nSamplesPerSec  = rate_;
        fx.Format.wBitsPerSample  = 32;
        fx.Format.nBlockAlign     = (WORD)(channels_ * 4);
        fx.Format.nAvgBytesPerSec = rate_ * (DWORD)(channels_ * 4);
        fx.Format.cbSize          = 22;
        fx.Samples.wValidBitsPerSample = 32;
        fx.dwChannelMask          = (channels_ >= 2) ? 0x3 : 0x4;
        fx.SubFormat              = kSubtypeIeeeFloat;

        // LOOPBACK only exists in shared mode; that is a Windows constraint.
        // No EVENTCALLBACK: this path polls GetNextPacketSize rather than waiting
        // on an event, and asking for callback mode without ever calling
        // SetEventHandle fails with AUDCLNT_E_EVENTHANDLE_NOT_SET.
        DWORD flags = AUDCLNT_STREAMFLAGS_LOOPBACK;
        if (!mixIsFloat) flags |= AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM;
        hr = client_->Initialize(AUDCLNT_SHAREMODE_SHARED, flags, 0, 0,
                                 (const WAVEFORMATEX*)&fx, nullptr);
        if (FAILED(hr)) {
            char b[224];
            _snprintf_s(b, sizeof b, _TRUNCATE,
                        "Initialize(loopback) %s [mix: tag=0x%04X %u ch %u Hz %u-bit]",
                        dsdErr(hr).c_str(), mix->wFormatTag, mix->nChannels,
                        mix->nSamplesPerSec, mix->wBitsPerSample);
            CoTaskMemFree(mix);
            return b;
        }
        CoTaskMemFree(mix);

        if (FAILED(client_->GetBufferSize(&bufFrames_))) return "GetBufferSize failed";
        HRESULT hq = client_->QueryInterface(kIidCaptureClient, (void**)&cap_);
        if (FAILED(hq) || !cap_)
            return std::string("QueryInterface(IAudioCaptureClient) ") + dsdErr(hq) +
                   " -- the endpoint opened but exposes no capture interface, so this\n"
                   "                 render endpoint cannot be loopback-captured at all.\n"
                   "                 Verify with tools/sdk_loopback.exe (real SDK reference).";
        if (FAILED(client_->Start())) return "Start failed";
        return "";
    }

    // Reads whatever is available and appends float samples into dst (interleaved).
    bool read(std::vector<double>& dst)
    {
        for (;;) {
            BYTE* p = nullptr;
            UINT32 avail = 0;
            DWORD flags = 0;
            if (FAILED(cap_->GetBuffer(&p, &avail, &flags, nullptr, nullptr))) return false;
            if (avail) {
                const uint32_t n = avail * (uint32_t)channels_;
                for (uint32_t i = 0; i < n; ++i) {
                    float f;
                    std::memcpy(&f, p + i * 4, 4);
                    dst.push_back((double)f);
                }
                cap_->ReleaseBuffer(avail);
                if (dst.size() >= 32768) return true;     // enough to hand over
            }
            if (!avail) return true;                     // nothing more right now
        }
    }
    void close()
    {
        if (client_) client_->Stop();
        if (cap_) cap_->Release();
        if (client_) client_->Release();
        cap_ = nullptr; client_ = nullptr;
    }

private:
    IAudioClient* client_ = nullptr;
    IAudioCaptureClient* cap_ = nullptr;
    UINT32 bufFrames_ = 0;
    int channels_ = 2;
    uint32_t rate_ = 48000;      // from the endpoint mix format, not assumed
};
#endif

// ---- ring between the capture thread and the DAC writer -------------------
// The capture thread drives the streaming core, whose sink lands here; a
// separate thread drains into the device.  8 MiB is ~2.8 s of DSD256, so a
// scheduling hiccup does not turn into an audible gap.
struct ByteRing {
    std::vector<uint8_t> b;
    size_t r = 0, w = 0, n = 0;
    std::mutex m;
    void init(size_t cap) { b.resize(cap ? cap : 1); }
    bool put(const uint8_t* d, size_t k) {
        std::lock_guard<std::mutex> lk(m);
        if (k > b.size() - n) return false;
        for (size_t i = 0; i < k; ++i) { b[w] = d[i]; w = (w + 1) % b.size(); }
        n += k; return true;
    }
    size_t take(uint8_t* d, size_t k) {
        std::lock_guard<std::mutex> lk(m);
        const size_t t = (k < n) ? k : n;
        for (size_t i = 0; i < t; ++i) { d[i] = b[r]; r = (r + 1) % b.size(); }
        n -= t; return t;
    }
    size_t avail() { std::lock_guard<std::mutex> lk(m); return n; }
};

static bool ringWrite(void* c, const void* d, size_t k) {
    ByteRing* r = (ByteRing*)c;
    for (int i = 0; i < 4000; ++i) {          // block; the DAC is the slow side
        if (r->put((const uint8_t*)d, k)) return true;
        ::Sleep(1);
    }
    return false;                             // hard backpressure failure
}

static std::atomic<bool> g_stop{ false };
static BOOL WINAPI onCtrlC(DWORD) { g_stop.store(true); return TRUE; }
// ===========================================================================
//  5.  CLI
// ===========================================================================
static void usage() {
    std::printf(
        "flac2dsf -- FLAC/PCM to DSF converter (FiiO JM21 \"All To DSD\" DSP core)\n"
        "            + built-in local web UI (--web)\n"
        "\n"
        "usage: flac2dsf [options] <in.flac|in.wav> [out.dsf]\n"
        "       flac2dsf --web [--port N] [--dir <folder>]\n"
        "\n"
        "options:\n"
        "  -r, --rate N     DSD multiplier: 64 (default), 128, 256, 512\n"
        "                   the source is resampled onto the 44100 Hz base so the\n"
        "                   result is always a standard DSF rate (see --keep-rate)\n"
        "      --data-size-payload\n"
        "                   write the data chunk size as the payload length\n"
        "                   only, without its own 12-byte header. Sony, MPD and\n"
        "                   ffmpeg all include the header; a few players\n"
        "                   assume the payload length instead.\n"
        "      --force-stereo duplicate a mono source into both channels;\n"
        "                   only if a player rejects 1-channel DSF\n"
        "      --planar       store the per-channel 4096-byte blocks channel by\n"
        "                   channel instead of frame-interleaved. Only for a\n"
        "                   player documented to want this: PotPlayer produces\n"
        "                   continuous crackling, most players expect interleaved.\n"
        "      --keep-rate   do not resample; a 48 kHz source then yields\n"
        "                   3072000 Hz, which most players reject\n"
        "  -s, --shaper N   NTF order, 1..8   (default 4 = JM21 factory default)\n"
        "  -l, --leak X     integrator leak, 0<X<=1   (default 0.60)\n"
        "      --jm21       the reverse-engineered JM21 All-To-DSD chain:\n"
        "                   int32 stereo /2^31 -> 5-stage FIR x32 -> firmware\n"
        "                   N-tap quantiser (d8 = 16); bit-exact vs the\n"
        "                   firmware on the real playback path (verified byte-exact)\n"
      "                   implies --layout=planar (DSF is channel-planar); use\n"
      "                   --layout=interleaved afterwards to override\n"
        "      --jm21-mode N  shaper tap set: 0=8 taps, 1=6 taps, 2=4 taps.\n"
        "                   The device runs mode 0 at level<2 and mode 2 at\n"
        "                   level>=2; d8 stays 16 for all\n"
        "                   modes - it is 16-arg6, and arg6 is always 0 there.\n"
        "  -g, --gain X     delta gain; 'db' suffix (default) or 'x' linear\n"
        "      --gain-jm21  JM21's internal delta gain (%.3f dB)\n"
        "      --gain-unity 0 dBFS PCM -> 0 dBFS DSD (no headroom; the\n"
        "                   filters overshoot ~1.9 dB, so transients\n"
        "                   overload the 1-bit stage and pop)\n"
        "                   default is -3 dB: see the note in f2d.h\n"
        "  -d, --dither X   TPDF dither before the 1-bit quantiser, in quantiser\n"
        "                   steps (1 step = 2.0).  default 0.05, 0 disables.\n"
        "                   Measured optimum on a 1 kHz tone: 0.05 gives\n"
        "                   29.9 dB in-band SFSR at DSD64 (0.1 -> 25.6 dB,\n"
        "                   0.5 -> 17.7 dB) while still keeping the worst\n"
        "                   spur below the no-dither case.\n"
        "  -t, --taps N     interpolator taps per phase (default 16, 4..256)\n"
        "  -b, --beta X     Kaiser window beta (default 9.0)\n"
        "      --cutoff X   interpolator cutoff, fraction of fs/2/L (default 0.90)\n"
        "      --no-tags    do not copy tags into the DSF ID3v2 tag\n"
        "      --web        start the local web UI on http://127.0.0.1:8765\n"
        "      --port N     web UI port (default 8765)\n"
        "      --dir DIR    let the web UI also convert files from DIR in place\n"
        "      --no-open    do not launch a browser when --web starts\n"
        "      --stream        raw headerless PCM input; use - for stdin so a\n"
        "                   live pipe converts as it arrives, e.g.:\n"
        "                     ffmpeg ... -f s32le - | flac2dsf --stream - \\\n"
        "                       --pcm-bits 32 --pcm-channels 2 --pcm-rate 48000 out.dsf\n"
        "      --pcm-bits N     sample width of --stream input: 8/16/24/32 (def 16)\n"
        "      --pcm-channels N channels of --stream input (default 2)\n"
        "      --pcm-rate N     sample rate of --stream input (default 44100)\n"
        "\n"
        "streaming output (see STREAMING_DSD.md)\n"
        "      --stream-out FILE  write the DSF as it is produced instead of\n"
        "                   buffering the whole track.  Byte-identical to the\n"
        "                   batch path; end-to-end latency is about 12 ms.\n"
        "      --stream-out-chunk N\n"
        "                   input frames per push (default 4096).  Affects only\n"
        "                   latency granularity, never the output bytes.\n"
        "\n"
        "exclusive DSD output to a sound card\n"
        "      --dsf-play      capture system audio and stream DSD straight to a\n"
        "                   render endpoint in exclusive RAW mode\n"
        "      --dev N         index of the render endpoint to open (default 0)\n"
        "      --dsd-level N   64/128/256/512, used with --dsf-play (default 256)\n"
        "      --probe         list render endpoints, report whether each opens in\n"
        "                   shared mode and whether exclusive DSD is accepted.\n"
        "                   Prints the HRESULT verbatim -- no guessing.\n"
        "                   Exclusive mode requires an elevated process and a\n"
        "                   driver that allows it.\n"
        "  --hw MODE        hardware acceleration: auto (default) | gpu | cpu | off\n"
        "                   (runtime CPU AVX2/FMA3 + multi-thread + OpenCL GPU)\n"
        "  --threads N      worker threads for parallel channel processing (0=auto)\n"
        "  --hw-info        print detected CPU SIMD / OpenCL GPU capabilities and exit\n"
        "  -q, --quiet\n"
        "  -h, --help\n",
        20.0 * std::log10(std::fabs(kJm21DeltaGain)));
}

int main(int argc, char** argv) {
    // paths are handled as UTF-8 internally, so the console has to agree
    SetConsoleOutputCP(CP_UTF8);
    setvbuf(stdout, nullptr, _IONBF, 0);   // a crash must not swallow the log
    Options o;
    int quiet = 0, web = 0, port = 8765, noOpen = 0;
    int stream = 0, pcmBits = 16, pcmCh = 2, pcmRateIn = 44100;
    std::string dir;
    std::string streamOut;
    int streamChunk = 0;
    int dsfPlay = 0, probeOnly = 0, dsfDev = 0, dsdLevel = 256;
    std::vector<std::string> files;

    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        auto need = [&](const char* n) -> const char* {
            if (i + 1 >= argc) { std::fprintf(stderr, "%s requires an argument\n", n); std::exit(2); }
            return argv[++i];
        };
        if (a == "-h" || a == "--help") { usage(); return 0; }
        else if (a == "-r" || a == "--rate") o.L = std::atoi(need("--rate"));
        else if (a == "-s" || a == "--shaper") o.shaperOrder = std::atoi(need("--shaper"));
        else if (a == "-l" || a == "--leak") o.leak = std::atof(need("--leak"));
        else if (a == "--jm21") { o.jm21 = true; /* packed stream is already
            [A][B] byte-interleaved (firmware wire order), so the DSF data
            area must stay frame-interleaved.  Forcing planarBlocks here
            made the JM21 presets play at the wrong pitch/speed with noise
            (measured: 966 Hz instead of 1000 Hz on a 1 kHz tone,
            RE doc sec.114).  --layout still applies when given. */ }
        else if (a == "--fir") o.jm21 = false;
        else if (a == "--arg6") o.arg6 = std::atoi(need("--arg6"));
else if (a == "--jm21-mode") o.jm21Mode = std::atoi(need("--jm21-mode"));
        else if (a == "--jm21-dump") o.jm21Dump = need("--jm21-dump");
        else if (a == "--jm21-dump-packed") o.jm21DumpPacked = need("--jm21-dump-packed");
        else if (a == "--jm21-dump-pcm") o.jm21DumpPcm = need("--jm21-dump-pcm");
        else if (a == "-t" || a == "--taps") o.taps = std::atoi(need("--taps"));
        else if (a == "-b" || a == "--beta") o.beta = std::atof(need("--beta"));
        else if (a == "-d" || a == "--dither") o.ditherLsb = std::atof(need("--dither"));
        else if (a == "--cutoff") o.cutoff = std::atof(need("--cutoff"));
        else if (a == "--gain-jm21") o.gainLin = kJm21DeltaGain;
        else if (a == "--gain-unity") o.gainLin = -1.0;
        else if (a == "-g" || a == "--gain") {
            std::string g = need("--gain");
            if (g.size() > 2 && !g.compare(g.size() - 2, 2, "db")) o.gainLin = -std::pow(10.0, std::atof(g.substr(0, g.size() - 2).c_str()) / 20.0);
            else if (g.size() > 1 && !g.compare(g.size() - 1, 1, "x")) o.gainLin = -std::atof(g.substr(0, g.size() - 1).c_str());
            else o.gainLin = -std::pow(10.0, std::atof(g.c_str()) / 20.0);
        }
        else if (a == "--no-tags") o.noTags = true;
        else if (a == "--keep-rate") o.standardRate = false;
        else if (a == "--data-size-payload") o.dataSizeHeader = false;
        else if (a == "--planar" || a == "--layout=planar") o.planarBlocks = true;
    else if (a == "--force-stereo") o.forceStereo = true;
        else if (a == "--layout=interleaved") o.planarBlocks = false;
        else if (a == "--standard-rate") o.standardRate = true;
        else if (a == "--ffmpeg") o.ffmpegPath = need("--ffmpeg");
        else if (a == "--force-dsf") o.forceDsf = true;   // bypass the WAV
                                            // output for -r < 256 (sec.116)
        else if (a == "--stream") stream = 1;
        else if (a == "--dsf-play") dsfPlay = 1;
        else if (a == "--probe") probeOnly = 1;
        else if (a == "--dev") dsfDev = std::atoi(need("--dev"));
        else if (a == "--dsd-level") dsdLevel = std::atoi(need("--dsd-level"));
        else if (a == "--stream-out") streamOut = need("--stream-out");
        else if (a == "--stream-out-chunk") streamChunk = std::atoi(need("--stream-out-chunk"));
        else if (a == "--pcm-bits") pcmBits = std::atoi(need("--pcm-bits"));
        else if (a == "--pcm-channels") pcmCh = std::atoi(need("--pcm-channels"));
        else if (a == "--pcm-rate") pcmRateIn = std::atoi(need("--pcm-rate"));
        else if (a == "--web") web = 1;
        else if (a == "--port") port = std::atoi(need("--port"));
        else if (a == "--no-open") noOpen = 1;
        else if (a == "--dir") dir = need("--dir");
        else if (a == "--hw-info") { hwPrintInfo(); return 0; }
        else if (a == "--hw" || a == "--hw-accel") {
            std::string m = need("--hw");
            if (m == "auto") o.hwMode = HwMode::Auto;
            else if (m == "gpu" || m == "opencl") o.hwMode = HwMode::Gpu;
            else if (m == "cpu" || m == "simd") o.hwMode = HwMode::Cpu;
            else if (m == "off" || m == "none") o.hwMode = HwMode::Off;
            else { std::fprintf(stderr, "error: --hw must be auto|gpu|cpu|off\n"); return 2; }
        }
        else if (a == "--threads" || a == "-j") o.threads = std::atoi(need("--threads"));
        else if (a == "-q" || a == "--quiet") quiet = 1;
        else if (a.size() > 1 && a[0] == '-') { std::fprintf(stderr, "unknown option: %s\n", a.c_str()); return 2; }
        else files.push_back(f2d_fromLocalCp(a));
    }

    if (stream) { o.streamPcm = true; o.streamBits = pcmBits; o.streamChannels = pcmCh; o.streamRate = pcmRateIn; }
    if (o.L != 64 && o.L != 128 && o.L != 256 && o.L != 512) { std::fprintf(stderr, "error: --rate must be 64/128/256/512\n"); return 2; }
    if (o.shaperOrder < 1 || o.shaperOrder > 8) { std::fprintf(stderr, "error: --shaper must be 1..8\n"); return 2; }
    if (!(o.leak > 0.0 && o.leak <= 1.0)) { std::fprintf(stderr, "error: --leak must be in (0,1]\n"); return 2; }
    o.taps = std::max(4, std::min(256, o.taps));

    if (web) return runWeb(port, dir, !noOpen);

    // ---------------------------------------------------------------------
    //  Streaming DSF output: raw PCM in on stdin/file, DSF blocks out as they
    //  are produced.  Never buffers the track, so a live feed works:
    //
    //    ffmpeg -i song.flac -f s24le - | flac2dsf --stream-out song.dsf \
    //        --pcm-bits 24 --pcm-channels 2 --pcm-rate 44100 -r 256 --jm21 -
    // ---------------------------------------------------------------------
    if (!streamOut.empty()) {
        struct FileSink {
            FILE* f = nullptr;
            static bool wr(void* c, const void* d, size_t n) {
                FILE* f = (FILE*)c;
                return f && std::fwrite(d, 1, n, f) == n;
            }
            static bool pt(void* c, uint64_t off, const void* d, size_t n) {
                FILE* f = (FILE*)c;
                if (!f) return false;
                if (std::fseek(f, (long)off, SEEK_SET) != 0) return false;
                return std::fwrite(d, 1, n, f) == n;
            }
        };
        FileSink fs;
        fs.f = f2d_fopen(streamOut + ".part", "wb");
        if (!fs.f) { std::fprintf(stderr, "error: cannot create %s.part\n", streamOut.c_str()); return 1; }
        StreamSink sink{};
        sink.write = &FileSink::wr;
        sink.patch = &FileSink::pt;
        sink.seekable = 1;
        std::string err;
        // ctx must be the FILE* itself: the sink callbacks cast it straight to
        // FILE*.  Passing the FileSink wrapper dereferences garbage and every run
        // dies with an access violation on the first writeBlock().
        StreamDsf* core = streamDsfOpen(o, pcmCh, pcmRateIn, 0, &sink, fs.f, &err);
        if (!core) { std::fclose(fs.f); std::fprintf(stderr, "error: %s\n", err.c_str()); return 1; }

        std::FILE* in = nullptr;
        const bool fromStdin = (files.empty() || files[0] == "-");
        if (fromStdin) { _setmode(_fileno(stdin), _O_BINARY); in = stdin; }
        else in = f2d_fopen(files[0], "rb");
        if (!in) { std::fprintf(stderr, "error: cannot open input\n"); return 1; }

        const size_t frameBytes = (size_t)pcmBits / 8u * (size_t)pcmCh;
        const size_t chunkFrames = streamChunk > 0 ? (size_t)streamChunk : 1024;
        std::vector<uint8_t> raw(chunkFrames * frameBytes);
        std::vector<double> pcm(chunkFrames * (size_t)pcmCh);
        uint64_t frames = 0;
        bool aborted = false;
        for (;;) {
            const size_t want = raw.size();
            const size_t got = std::fread(raw.data(), 1, want, in);
            const size_t f = got / frameBytes;
            for (size_t i = 0; i < f * (size_t)pcmCh; ++i)
                pcm[i] = decodeSample(raw.data() + i * (pcmBits / 8), pcmBits, pcmBits > 24, true);
            if (f && !streamDsfPush(core, pcm.data(), f)) { aborted = true; break; }
            frames += f;
            if (f * frameBytes < want) break;              // short read => EOF
        }
        if (!fromStdin) std::fclose(in);
        if (!aborted && !streamDsfFinish(core)) aborted = true;
        const uint64_t outBytes = streamDsfBytesOut(core);
        streamDsfClose(core);
        std::fflush(fs.f);
        std::fclose(fs.f);
        if (aborted) { f2d_remove(streamOut + ".part"); std::fprintf(stderr, "error: streaming failed\n"); return 1; }
        if (f2d_rename(streamOut + ".part", streamOut) != 0) {
            std::fprintf(stderr, "error: cannot rename to %s\n", streamOut.c_str());
            return 1;
        }
        if (!quiet)
            std::printf("  streamed %llu frames @ %d Hz -> %s (%.2f MiB DSF)\n",
                        (unsigned long long)frames, pcmRateIn, streamOut.c_str(),
                        outBytes / 1048576.0);
        return 0;
    }

    #ifdef _WIN32
    // ---------------------------------------------------------------------
    //  System audio -> streaming DSD core -> exclusive device output
    // ---------------------------------------------------------------------
    if (dsfPlay || probeOnly) {
        if (FAILED(CoInitializeEx(nullptr, COINIT_MULTITHREADED))) {
            std::fprintf(stderr, "error: CoInitializeEx failed\n"); return 1;
        }
        std::vector<AudEndpoint> render, capture;
        enumEndpoints(eRender, render);
        enumEndpoints(eCapture, capture);

        // output endpoint
        if (render.empty()) {
            std::fprintf(stderr, "error: no active render endpoint\n"); return 1;
        }
        int devIdx = (dsfDev >= 0 && dsfDev < (int)render.size()) ? dsfDev : 0;
        const uint32_t rate = (dsdLevel == 64) ? 2822400u : (dsdLevel == 128) ? 5644800u
                            : (dsdLevel == 512) ? 22579200u : 11289600u;

        if (!quiet)
            for (size_t i = 0; i < render.size(); ++i)
                std::printf("  [%zu] %s\n", i, render[i].id.c_str());

        if (probeOnly) {
            // Control experiment.  We open each endpoint with its OWN mix format.
            //
            // Passing pFormat == nullptr instead does NOT mean "use the mix
            // format" on Windows 11 -- it fails with E_POINTER (0x80004003) on
            // every endpoint.  That is what made this probe report 0/N reachable
            // for so long and sent the investigation after device periods; a
            // reference build against the real SDK headers reproduces the same
            // E_POINTER and succeeds as soon as the mix format is passed.
            int pcmOk = 0;
            for (size_t i = 0; i < render.size(); ++i) {
                std::string r2;
                IMMDevice* d = render[i].dev;
                IAudioClient* c = nullptr;
                WAVEFORMATEX* mix = nullptr;
                if (FAILED(d->Activate(__uuidof(IAudioClient), CLSCTX_ALL, nullptr, (void**)&c)) || !c) {
                    r2 = "Activate failed";
                } else {
                    HRESULT hm = c->GetMixFormat(&mix);
                    if (FAILED(hm) || !mix) {
                        r2 = "GetMixFormat " + dsdErr(hm);
                        c->Release();
                    } else {
                        // Initialize may only be called once per client.
                        HRESULT hr = c->Initialize(AUDCLNT_SHAREMODE_SHARED, 0, 0, 0, mix, nullptr);
                        if (FAILED(hr)) r2 = "Initialize " + dsdErr(hr);
                        else {
                            UINT32 bf = 0;
                            if (FAILED(c->GetBufferSize(&bf)) || bf == 0) r2 = "opened, but no buffer";
                            else {
                                r2 = "SHARED OPEN OK, " + std::to_string(bf) + " frames";
                                ++pcmOk;
                            }
                        }
                        c->Release();
                    }
                }
                if (mix) CoTaskMemFree(mix);
                std::printf("  [%zu] %-28s %s\n", i, render[i].name.c_str(), r2.c_str());
                std::fflush(stdout);
            }
            std::printf("PCM reachable on %d / %zu endpoints\n\n", pcmOk, render.size());
            std::printf("--- DSD exclusive, both bit depths ---\n");
            int ok = 0;
            for (size_t i = 0; i < render.size(); ++i) {
                // Two encodings, because DAP USB drivers disagree about this and
                // the failure is indistinguishable from "no DSD support":
                //   bits=1  raw 1-bit packed, one byte = eight samples
                //   bits=8  same stream but the format advertises 8 bits, which
                //           is what several FiiO-class drivers require
                for (int bits = 1; bits <= 8; bits <<= 3) {
                    DsdDeviceOut d;
                    d.forceBits = (WORD)bits;
                    std::string e = d.open(render[i].dev, 2, rate);
                    std::printf("  [%zu] %-28s bits=%d %s\n", i, render[i].name.c_str(), bits,
                                e.empty() ? ("EXCLUSIVE OK via " + d.via()).c_str() : e.c_str());
                    std::fflush(stdout);
                    if (e.empty()) ++ok;
                }
            }
            // Print before releasing: releaseEndpoints() clears the vector, so reading
// render.size() afterwards reported 0 as the denominator.
            const size_t total = render.size();
            releaseEndpoints(render); releaseEndpoints(capture);
            CoUninitialize();
            std::printf("exclusive DSD%u usable on %d / %zu endpoints\n",
                        rate ? dsdLevel : 0, ok, total);
            return ok ? 0 : 1;
        }

        // loopback source: the capture endpoint's own mix format decides the
        // sample rate, so nothing about it may be assumed here.
        LoopbackCapture cap;
        std::string ce = cap.open(render.empty() ? nullptr : render[devIdx].dev);
        if (!ce.empty()) {
            std::fprintf(stderr, "error: loopback capture: %s\n", ce.c_str());
            releaseEndpoints(render); releaseEndpoints(capture); CoUninitialize(); return 1;
        }
        if (!quiet)
            std::printf("loopback: %u Hz, %d ch from the endpoint mix format\n",
                        cap.rate(), cap.channels());

        DsdDeviceOut out;
        std::string oe = out.open(render[devIdx].dev, 2, rate);
        if (!oe.empty()) {
            std::fprintf(stderr, "error: output: %s\n", oe.c_str());
            cap.close();
            releaseEndpoints(render); releaseEndpoints(capture); CoUninitialize(); return 1;
        }
        if (!quiet)
            std::printf("output: exclusive=%d via %s, DSD%u = %u Hz, buffer %u frames\n",
                        (int)out.exclusive(), out.via().c_str(), dsdLevel, rate, out.bufferFrames());

        // ring between the capture thread (which drives the streaming core)
        // and the DAC writer
        ByteRing ring;
        ring.init(8u << 20);            // 8 MiB ~= 2.8 s of DSD256
        StreamSink sink{};
        sink.write = &ringWrite;
        sink.patch = nullptr;
        sink.seekable = 0;
        sink.rawPayload = 1;              // a DSF header means nothing to a DAC

        std::string ce2;
        StreamDsf* core = streamDsfOpen(o, cap.channels(), cap.rate(), 0, &sink, &ring, &ce2);
        if (!core) {
            std::fprintf(stderr, "error: streaming core: %s\n", ce2.c_str());
            cap.close(); releaseEndpoints(render); releaseEndpoints(capture); CoUninitialize(); return 1;
        }

        std::atomic<bool> running{ true };
        std::thread writer([&]{
            std::vector<uint8_t> tmp(1 << 16);
            while (running.load()) {
                const size_t have = ring.avail();
                if (!have) { ::Sleep(2); continue; }
                const size_t want = (have < tmp.size()) ? have : tmp.size();
                const size_t got2 = ring.take(tmp.data(), want);
                uint32_t put = 0;
                if (!out.write(tmp.data(), (uint32_t)got2, &put)) break;
                if (put < got2) { /* underrun: the DAC is ahead; drop the rest */ }
            }
        });

        SetConsoleCtrlHandler(onCtrlC, TRUE);
        if (!quiet) std::printf("running -- press Ctrl-C to stop\n");
        out.start();
        std::vector<double> pcm;
        pcm.reserve(65536);
        while (running.load() && !g_stop.load()) {
            pcm.clear();
            cap.read(pcm);
            if (!pcm.empty() && !streamDsfPush(core, pcm.data(), pcm.size() / (size_t)cap.channels())) break;
            if (pcm.empty()) ::Sleep(3);
        }
        running.store(false);
        writer.join();
        out.stop();
        streamDsfClose(core);
        cap.close();
        releaseEndpoints(render); releaseEndpoints(capture);
        CoUninitialize();
        return 0;
    }
#endif

    if (files.empty()) { usage(); return 2; }
    o.in = files[0];
    o.out = (files.size() > 1) ? files[1]
          : (o.in.find_last_of('.') != std::string::npos ? o.in.substr(0, o.in.find_last_of('.')) : o.in) + ".dsf";

    if (!quiet) {
        std::printf("input      : %s\n", o.in.c_str());
        std::printf("options    : DSD x%d, NTF order %d, leak %.3f, delta gain %+.6f (%+.3f dB), dither %.2f, %d taps/phase\n",
                    o.L, o.shaperOrder, o.leak, o.gainLin, 20.0 * std::log10(std::fabs(o.gainLin)), o.ditherLsb, o.taps);
        std::printf("output     : %s\n", o.out.c_str());
    }

    Result r;
    bool done = convertFile(o, r, [&](double v, const char* stage) {
        if (!quiet) { std::printf("\r  %-12s %5.1f%%", stage, v * 100.0); std::fflush(stdout); }
        return true;
    });
    if (!quiet) std::printf("\n");
    if (!done) { std::fprintf(stderr, "error: %s\n", r.err.c_str()); return 1; }

    if (!quiet) {
        if (!r.note.empty()) std::printf("  %s\n", r.note.c_str());
        std::printf("  source     %u Hz\n", r.inRate);
        std::printf("  pcm        %u Hz%s, %d ch, %llu frames\n", r.pcmRate,
                    r.pcmRate != r.inRate ? " (resampled)" : "",
                    r.channels, (unsigned long long)r.frames);
        std::printf("  dsd        %u Hz, %llu samples/ch, %.2f MiB\n",
                    r.dsdRate, (unsigned long long)r.dsdSamples, r.bytes / 1048576.0);
        std::printf("  hw accel   %s\n", r.hwBackend.c_str());
        if (r.elapsedSec > 0.0 && r.seconds > 0.0) {
            std::printf("  elapsed    %.3f s (%.2fx realtime)\n", r.elapsedSec, r.seconds / r.elapsedSec);
        }
    }
    return 0;
}
