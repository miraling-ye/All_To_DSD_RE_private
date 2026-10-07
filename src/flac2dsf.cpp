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

#include "flacdec.h"
#include "dsf.h"
#include "f2d.h"
#include "wpath.h"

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
    void runStages(int n) {
        // src must hold the widest stage output (32n) because each stage's
        // result is fed to the next one; clamping the copy-back to src.size()
        // silently truncated the chain whenever src held only n samples.
        const size_t srcCap = (size_t)n * 32 + 64;
        if (buf.size() < srcCap + 64) buf.resize(srcCap + 64);
        if (src.size() < srcCap) src.resize(srcCap);
        if (out.size() < (size_t)n * kOver + 64) out.resize((size_t)n * kOver + 64);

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

// resample every channel of an interleaved buffer
static bool resamplePCM(std::vector<double>& data, int ch, int inRate, int outRate,
                        int tapsPerPhase, double cutoffFactor, double beta,
                        const std::function<bool(double, const char*)>& tick) {
    if (inRate == outRate) return true;
    int g = (int)std::gcd((unsigned)inRate, (unsigned)outRate);
    Resampler rs;
    rs.design(outRate / g, inRate / g, tapsPerPhase, cutoffFactor, beta);

    const size_t nIn = data.size() / (size_t)ch;
    const size_t nOut = rs.outLen(nIn);
    if (nOut == 0) return false;
    std::vector<double> res(nOut * (size_t)ch, 0.0);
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
    for (int b = 0; b < bps; ++b) {
        const uint8_t by = le ? p[b] : p[bps - 1 - b];   // AIFF is big-endian
        acc = (acc << 8) | (int64_t)by;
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
    std::vector<double> hi;                 // interleaved, L x audio rate
    if (o.jm21) {
        const int K = (int)Jm21Core::kOver;
        const int kBlk = 4096;
        std::vector<std::vector<double>> perCh((size_t)ch);
        for (size_t i = 0; i < pcm.data.size(); i += (size_t)kBlk) {
            const int n = (int)std::min((size_t)kBlk, pcm.data.size() - i);
            for (int cc = 0; cc < ch; ++cc) {
                Jm21Core c;
                c.init(ch); c.setMode(o.jm21Mode); c.setArg6(o.arg6);
                std::vector<double> in((size_t)n);
                for (int k = 0; k < n; ++k)
                    in[(size_t)k] = pcm.data[(i + (size_t)k) * (size_t)ch + (size_t)cc]
                                   * std::fabs(o.gainLin);
                c.src.assign(in.begin(), in.end());
                c.runStages(n);
                for (int q = 0; q < c.nOut; ++q) perCh[(size_t)cc].push_back(c.out[(size_t)q]);
            }
        }
        size_t nOut = perCh.empty() ? 0 : perCh[0].size();
        for (size_t cc = 1; cc < perCh.size(); ++cc) nOut = std::min(nOut, perCh[cc].size());
        nOut = (nOut / (size_t)K) * (size_t)K;
        hi.reserve(nOut * (size_t)ch);
        for (size_t s = 0; s < nOut; ++s)
            for (int cc = 0; cc < ch; ++cc) hi.push_back(perCh[(size_t)cc][s]);
    } else {
        const int L = o.L;
        std::vector<Interpolator> ip((size_t)ch);
        for (int cc = 0; cc < ch; ++cc) ip[(size_t)cc].design(L, 48, o.beta, o.cutoff);
        for (size_t k = 0; k * (size_t)ch < pcm.data.size(); ++k) {
            for (int cc = 0; cc < ch; ++cc)
                ip[(size_t)cc].push(pcm.data[k * (size_t)ch + (size_t)cc] * o.gainLin);
            for (int q = 0; q < L; ++q)
                for (int cc = 0; cc < ch; ++cc) hi.push_back(ip[(size_t)cc].phase(q));
        }
    }
    if (hi.empty()) { r.err = "empty interpolation output"; return false; }

    const int hiRate = outRate * (o.jm21 ? (int)Jm21Core::kOver : o.L);
    std::vector<double> out = hi;
    if (hiRate != outRate) {
        if (!resamplePCM(out, ch, hiRate, outRate, 96, 0.95, o.beta,
                         [](double, const char*) { return true; })) {
            r.err = "decimation failed";
            return false;
        }
    }
    std::string path = o.out;
    const std::string e = lowerExt(path);
    if (e != "wav" && e != "wave") path += ".wav";
    if (!writeWav24(path, out, ch, outRate)) { r.err = "cannot write " + path; return false; }
    r.pcmRate = (uint32_t)outRate;
    r.dsdRate = 0;
    r.frames = out.size() / (size_t)ch;
    r.dsdSamples = 0;
    r.note = "no-1-bit output: interpolation stage only, decimated to "
             + std::to_string(outRate) + " Hz (24-bit WAV)";
    FILE* f = std::fopen(path.c_str(), "rb");
    if (f) { std::fseek(f, 0, SEEK_END); r.bytes = (uint64_t)std::ftell(f); std::fclose(f); }
    return true;
}

bool convertFile(Options& o, Result& r, const std::function<bool(double, const char*)>& progress) {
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
            if (!resamplePCM(pcm.data, ch, pcm.rate, pcmRate, 48, 0.96, o.beta, tick)) {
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
            if (!resamplePCM(pcm.data, ch, pcm.rate, pcmRate, 32, 0.96, o.beta, tick)) {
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
    const size_t kDithLen = 1u << 20;
    std::vector<double> dithBuf(kDithLen);
    size_t dithPos = 0;
    unsigned seed = 0x2545f491u;
    // uniform in [-0.5, 0.5): the divisor must match the modulus, otherwise the
    // sequence carries a DC offset straight into the quantiser
    auto rnd = [&]() { seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5;
                       return (double)(seed % 2000001u) * (1.0 / 2000001.0) - 0.5; };
    if (dithAmp > 0) {
        for (size_t i = 0; i < dithBuf.size(); ++i)
            dithBuf[i] = dithAmp * (rnd() + rnd());          // TPDF, peak +/- dithAmp
        // The buffer is replayed cyclically, so its (small) sample mean would be
        // replayed as a standing DC offset through the unity-DC shaper.
        double mean = 0.0;
        for (size_t i = 0; i < dithBuf.size(); ++i) mean += dithBuf[i];
        mean /= (double)dithBuf.size();
        for (size_t i = 0; i < dithBuf.size(); ++i) dithBuf[i] -= mean;
    }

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

for (size_t i = 0; i < frames; i += (size_t)kBlk) {
        const int n = (int)((frames - i) < (size_t)kBlk ? (frames - i) : (size_t)kBlk);
        if (o.jm21) {
            // Run every channel's interpolator over the whole block first,
            // then emit the quantiser output interleaved per sample.
            //
            // Looping channels on the OUTSIDE (as this used to) concatenates
            // L's whole block and then R's whole block in time, so the two
            // channels were serialised instead of interleaved.  That was
            // invisible to mono tests, which is why the docs' C++ comparison
            // never caught it.
            for (int c = 0; c < ch; ++c) {
                jmIn.assign((size_t)n, 0.0);
                for (int k = 0; k < n; ++k)
                    // gainLin carries polarity in its SIGN (see f2d.h); the FIR
                    // modulator absorbs it, but the firmware's --jm21 path does
                    // not: get_pcm2dsd_data does a plain `scvtf d0, w11` with no
                    // negation (RE doc sec.78/80).  Use the magnitude here so the
                    // jm21 path feeds the core the same values the device does.
                    jmIn[(size_t)k] = pcm.data[(i + (size_t)k) * (size_t)ch + (size_t)c]
                                     * (o.jm21 ? std::fabs(o.gainLin) : o.gainLin);
                if (jmDumpPcm) {
                    // the exact doubles handed to runStages, so an external
                    // reference can be computed from the same input
                    FILE *fh = (c == 0) ? jmDumpPcm : jmDumpPcmCh1;
                    for (int k = 0; k < n; ++k) {
                        uint64_t bb;
                        std::memcpy(&bb, &jmIn[(size_t)k], 8);
                        std::fprintf(fh, "%016llx\n", (unsigned long long)bb);
                    }
                }
                jm[c].src.assign(jmIn.begin(), jmIn.end());
                jm[c].runStages(n);
                if (c == 0 && !o.jm21Dump.empty() && jmDumpFh) {
                    for (int q = 0; q < jm[c].nOut; ++q) {
                        uint64_t bits;
                        std::memcpy(&bits, &jm[c].out[(size_t)q], 8);
                        std::fprintf(jmDumpFh, "%016llx\n", (unsigned long long)bits);
                    }
                }
            }
            // JM21 packing contract (REVERSE_ENGINEERING.md sec. 67):
            //   8 samples per channel -> one byte, MSB-first (earliest sample in
            //   bit 7), and the channel-0 byte is emitted before the channel-1
            //   byte, so the packed stream is [A][B][A][B]...  The firmware
            //   always packs BOTH channel buffers (handle+0x1203A0 and
            //   handle+0x1303A0); for a mono stream only A is emitted here.
            //   Invariant for any block k:
            //       packed[2k+0] = pack_msb(A[8k : 8k+8])
            //       packed[2k+1] = pack_msb(B[8k : 8k+8])
            //
            // Each channel's packed byte stream is accumulated into its own
            // 4096-byte block, because DSF declares block_size_per_channel and
            // stores those blocks channel by channel.  Feeding the byte-
            // interleaved [A][B] stream to writeBlock() produced blocks that
            // mixed both channels, which made DsfWriter::transposeData()
            // reorder mixed blocks -- i.e. the --planar layout was meaningless
            // on this path.  The byte-interleaved stream is still recorded in
            // jmDumpStream, which is the form section 67 verified against the
            // firmware and the form --jm21-dump-packed must keep emitting.
            const int total = n * Jm21Core::kOver;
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
    r.ok = true;
    return true;
}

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
        "  -q, --quiet\n"
        "  -h, --help\n",
        20.0 * std::log10(std::fabs(kJm21DeltaGain)));
}

int main(int argc, char** argv) {
    // paths are handled as UTF-8 internally, so the console has to agree
    SetConsoleOutputCP(CP_UTF8);
    Options o;
    int quiet = 0, web = 0, port = 8765, noOpen = 0;
    int stream = 0, pcmBits = 16, pcmCh = 2, pcmRateIn = 44100;
    std::string dir;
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
        else if (a == "--pcm-bits") pcmBits = std::atoi(need("--pcm-bits"));
        else if (a == "--pcm-channels") pcmCh = std::atoi(need("--pcm-channels"));
        else if (a == "--pcm-rate") pcmRateIn = std::atoi(need("--pcm-rate"));
        else if (a == "--web") web = 1;
        else if (a == "--port") port = std::atoi(need("--port"));
        else if (a == "--no-open") noOpen = 1;
        else if (a == "--dir") dir = need("--dir");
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
    }
    return 0;
}
