// ---------------------------------------------------------------------------
// hw_accel.h -- Runtime hardware acceleration for flac2dsf
//
// Backends (all zero external runtime link dependencies):
//   1. CPU FMA3 (x86-64 hardware vfmadd213sd, IEEE-754 single-rounding,
//      bit-exact with AArch64 firmware fmadd)
//   2. CPU AVX2 SIMD (256-bit 4x double vector dot products)
//   3. Multi-core channel parallelism (std::thread)
//   4. OpenCL GPU compute (dynamically loaded OpenCL.dll at runtime,
//      fp64 polyphase FIR resampling & interpolation on GPU)
// ---------------------------------------------------------------------------
#ifndef F2D_HW_ACCEL_H
#define F2D_HW_ACCEL_H

#include <cstddef>
#include <cstdint>
#include <string>

enum class HwMode {
    Auto = 0,   // auto-select best available (AVX2/FMA3 + multi-thread + GPU when beneficial)
    Cpu  = 1,   // force CPU hardware acceleration (AVX2/FMA3 + multi-thread, no GPU)
    Gpu  = 2,   // prefer OpenCL GPU for FIR / resampling + CPU AVX2/FMA3 + multi-thread
    Off  = 3,   // disable all hardware acceleration (scalar single-thread reference)
};

struct HwCaps {
    bool        avx2 = false;
    bool        fma3 = false;
    int         cpuThreads = 1;
    bool        openclAvailable = false;
    bool        openclFp64 = false;
    std::string gpuName;
    std::string gpuVendor;
};

// Probe CPU SIMD features, logical cores, and OpenCL GPU availability.
const HwCaps& hwGetCaps();

// Format a human-readable summary string for CLI / Web UI display.
std::string hwSummary(HwMode mode, int requestedThreads);

// Print detailed hardware probe report to stdout (--hw-info).
void hwPrintInfo();

// Effective worker thread count for channel parallelism.
int hwEffectiveThreads(HwMode mode, int requestedThreads, int channels);

// ---- AVX2 SIMD dot product & FIR block (4x double) -----------------------
// Computes sum_{j=0..n-1} a[j] * b[j] using AVX2 when available and enabled.
double hwDotAvx2(const double* a, const double* b, int n);

// AVX2-accelerated FIR polyphase interpolation + 1-bit noise-shaping modulator
// for one channel over `n` frames.  Writes completed 4096-byte blocks via
// `emitBlock(const uint8_t*)`.  Strictly IEEE-754 multiply-then-add (no FMA
// contraction) so output is bit-exact with scalar reference when M is even.
void hwFirChannelBlockAvx2(
    const double* pcmInterleaved, size_t startFrame, int n, int ch, int c,
    const double* coeffs, int L, int M, double* h,
    double* modF, int modN, double modGain, double* modE,
    const double* dithBuf, size_t dithSz, double dithAmp, size_t localDith,
    uint8_t* blk, size_t& bitPos, size_t kBlockBits,
    void* emitCtx, void (*emitBlock)(void*, const uint8_t*));

// ---- Hardware FMA3 JM21 core kernels (bit-exact with ARM64 fmadd) --------
void hwJm21RunStagesFma3(
    int n, int kStages, int kOver,
    double* src, double* buf, double* out,
    double st[][3],
    double kBq9, double kBq10, double kBq11,
    double kBq12, double kBq13, double kBq14, double kBq15);

// Quantize `total` interpolated samples (multiple of 8 or arbitrary) into
// MSB-first packed bytes (`packedOut` must hold (total + 7) / 8 bytes).
void hwJm21QuantizeFma3(
    const double* inOut, int total,
    const double* A, const double* B, int taps,
    double d8, double* qs, uint8_t* packedOut);

// ---- OpenCL GPU compute (polyphase resampler & FIR interpolator) ---------
// Resample mono signal `x[0..nIn-1]` to `y[0..total-1]` (with output stride).
// Returns true if executed on GPU, false if unavailable (caller falls back to CPU).
bool hwGpuResample(
    const double* x, size_t nIn,
    const double* coeffs, int L, int M, int T, int D,
    double* y, size_t total, int stride);

// Polyphase FIR interpolate a block of `nFrames` mono samples (preceded by
// `M-1` history samples in `xHist`, so `xHist` has length `(M-1) + nFrames`
// with newest sample at `xHist[(M-1) + k]`) into `out[nFrames * L]`.
// Returns true if executed on GPU, false if unavailable.
bool hwGpuFirInterpolate(
    const double* xHist, size_t nFrames,
    const double* coeffs, int L, int M,
    double* out);

#endif // F2D_HW_ACCEL_H
