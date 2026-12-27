#include "realtime_dsp.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <numeric>
#include <sys/resource.h>

#if defined(__aarch64__)
#include <arm_neon.h>
#endif

namespace {

constexpr double kPi = 3.14159265358979323846;

constexpr double kBq9  = -0.34248937610183422;
constexpr double kBq10 = -0.27017927898059091;
constexpr double kBq11 =  0.1643776559745414;
constexpr double kBq12 =  6.0156802007622421;
constexpr double kBq13 = 12.031360401524484;
constexpr double kBq14 =  0.22458342437552717;
constexpr double kBq15 = -0.10166630249789134;

static const double kJmA0[8] = {
    0.80365231044305308, -5.2944845485449221, 14.974123863329551, -23.566583305754548,
    22.28874261804205,  -12.667230388774531,   4.0052976502491759, -0.54351772971672307
};
static const double kJmB0[8] = {
    7.1931457765999998, -22.686306858611161, 40.977858981271901, -46.36939574322227,
    33.663240226559381, -15.31356101838154,   3.991500436793876,  -0.45648227028327693
};
static const double kJmA1[6] = {
    0.816548258445458, -3.739348270553497, 6.876758658077048,
    -6.345865412531847, 2.937512250132895, -0.5455108751771455
};
static const double kJmB1[6] = {
    5.1812493674, -11.25184316831121, 13.11002896796145,
    -8.64532602633286, 3.060285375712562, -0.4544891248228545
};
static const double kJmA2[4] = {
    0.802319609916744, -2.100688172255984, 1.8589343651600601, -0.55437442828602768
};
static const double kJmB2[4] = {
    3.1969667828000001, -3.8978846131775038, 2.1403520275566841, -0.44562557171397232
};

static inline double hwFma(double a, double b, double c) {
#if defined(__aarch64__)
    double r;
    __asm__("fmadd %d0, %d1, %d2, %d3" : "=w"(r) : "w"(a), "w"(b), "w"(c));
    return r;
#else
    return __builtin_fma(a, b, c);
#endif
}

static double besselI0(double x) {
    double s = 1.0, t = 1.0;
    for (int k = 1; k < 80; ++k) {
        double r = x / (2.0 * k);
        t *= r * r;
        s += t;
        if (t < 1e-18 * s) break;
    }
    return s;
}

} // namespace

void RealtimeDsdEngine::StreamResampler::init(int inRate, int outRate, int channels) {
    ch = channels;
    nIn = 0;
    k = 0;
    if (inRate == outRate) {
        bypass = true;
        return;
    }
    bypass = false;
    int g = (int)std::gcd((unsigned)inRate, (unsigned)outRate);
    L = outRate / g;
    M = inRate / g;
    T = 32; // power of 2
    const int N = L * T;
    D = (N - 1) / 2;
    const double fce = std::min(0.96, (double)L / (double)M);
    const double center = (N - 1) * 0.5;
    const double beta = 9.0;
    const double i0b = besselI0(beta);
    std::vector<double> h((size_t)N);
    for (int m = 0; m < N; ++m) {
        const double t = fce * (m - center) / (double)L;
        const double s = (std::fabs(t) < 1e-12) ? 1.0 : std::sin(kPi * t) / (kPi * t);
        const double r = (N > 1) ? (2.0 * m / (N - 1) - 1.0) : 0.0;
        h[(size_t)m] = s * (besselI0(beta * std::sqrt(std::max(0.0, 1.0 - r * r))) / i0b);
    }
    c.assign((size_t)N, 0.0);
    for (int r = 0; r < L; ++r) {
        double sum = 0.0;
        for (int j = 0; j < T; ++j) sum += h[(size_t)(r + j * L)];
        if (std::fabs(sum) > 1e-30) {
            const double inv = 1.0 / sum;
            for (int j = 0; j < T; ++j) c[(size_t)(r * T + j)] = h[(size_t)(r + j * L)] * inv;
        } else {
            c[(size_t)(r * T)] = 1.0;
        }
    }
    ring.assign((size_t)T * 2, 0.0);
}

template <typename SampleT>
static void pushResamplerImpl(
    bool bypass, int ch, int L, int M, int T, int D,
    const double* __restrict cPtr, double* __restrict ringPtr,
    int64_t& nIn, int64_t& k,
    const SampleT* __restrict inInterleaved, size_t nFrames,
    std::vector<double>& outCh0, std::vector<double>& outCh1)
{
    outCh0.clear();
    outCh1.clear();
    if (nFrames == 0) return;

    if (bypass) {
        outCh0.resize(nFrames);
        outCh1.resize(nFrames);
        double* __restrict o0 = outCh0.data();
        double* __restrict o1 = outCh1.data();
        if (ch >= 2) {
            for (size_t i = 0; i < nFrames; ++i) {
                o0[i] = (double)inInterleaved[i * (size_t)ch];
                o1[i] = (double)inInterleaved[i * (size_t)ch + 1];
            }
        } else {
            for (size_t i = 0; i < nFrames; ++i) {
                double v = (double)inInterleaved[i];
                o0[i] = v; o1[i] = v;
            }
        }
        return;
    }

    const size_t estOut = (size_t)(((int64_t)nFrames * L) / M) + 16;
    if (outCh0.capacity() < estOut) { outCh0.reserve(estOut); outCh1.reserve(estOut); }
    const int mask = T - 1;

    for (size_t i = 0; i < nFrames; ++i) {
        const size_t slot = ((size_t)nIn & (size_t)mask) << 1;
        if (ch >= 2) {
            ringPtr[slot]     = (double)inInterleaved[i * (size_t)ch];
            ringPtr[slot + 1] = (double)inInterleaved[i * (size_t)ch + 1];
        } else {
            double v = (double)inInterleaved[i];
            ringPtr[slot]     = v;
            ringPtr[slot + 1] = v;
        }
        ++nIn;
        for (;;) {
            const int64_t a = k * (int64_t)M + (int64_t)D;
            const int64_t q = a / (int64_t)L;
            if (q >= nIn) break;
            const int r = (int)(a - q * (int64_t)L);
            const double* __restrict cc = cPtr + (size_t)r * (size_t)T;
            const int jhi = (q < (int64_t)(T - 1)) ? (int)q : (T - 1);
#if defined(__aarch64__)
            float64x2_t acc = vdupq_n_f64(0.0);
            int idx = (int)(q - jhi);
            for (int j = jhi; j >= 0; --j) {
                const size_t rOff = ((size_t)idx & (size_t)mask) << 1;
                float64x2_t samp = vld1q_f64(ringPtr + rOff);
                acc = vfmaq_n_f64(acc, samp, cc[j]);
                ++idx;
            }
            outCh0.push_back(vgetq_lane_f64(acc, 0));
            outCh1.push_back(vgetq_lane_f64(acc, 1));
#else
            double s0 = 0.0, s1 = 0.0;
            int idx = (int)(q - jhi);
            for (int j = jhi; j >= 0; --j) {
                const double w = cc[j];
                const size_t rOff = ((size_t)idx & (size_t)mask) << 1;
                s0 += w * ringPtr[rOff];
                s1 += w * ringPtr[rOff + 1];
                ++idx;
            }
            outCh0.push_back(s0);
            outCh1.push_back(s1);
#endif
            ++k;
        }
    }
}

void RealtimeDsdEngine::StreamResampler::push(
    const float* inInterleaved, size_t nFrames,
    std::vector<double>& outCh0, std::vector<double>& outCh1)
{
    pushResamplerImpl(bypass, ch, L, M, T, D, c.data(), ring.data(), nIn, k, inInterleaved, nFrames, outCh0, outCh1);
}

void RealtimeDsdEngine::StreamResampler::pushDouble(
    const double* inInterleaved, size_t nFrames,
    std::vector<double>& outCh0, std::vector<double>& outCh1)
{
    pushResamplerImpl(bypass, ch, L, M, T, D, c.data(), ring.data(), nIn, k, inInterleaved, nFrames, outCh0, outCh1);
}

void RealtimeDsdEngine::Jm21Ch::init(int mode) {
    std::memset(st, 0, sizeof(st));
    std::memset(qs, 0, sizeof(qs));
    d8 = 16.0;
    switch (mode) {
    case 1:  A = kJmA1; B = kJmB1; taps = 6; break;
    case 2:  A = kJmA2; B = kJmB2; taps = 4; break;
    default: A = kJmA0; B = kJmB0; taps = 8; break;
    }
}

void RealtimeDsdEngine::Jm21Ch::processBlock(const double* in, int n, std::vector<uint8_t>& outBytes) {
    if (n <= 0) return;
    const size_t cap = (size_t)n * 32 + 64;
    if (bufA.size() < cap) bufA.resize(cap);
    if (bufB.size() < cap) bufB.resize(cap);

    // Zero-copy ping-pong 5-stage 2x zero-insertion + biquad.
    // Even/odd unrolling eliminates writing & reading interleaved zeros and
    // skips multiplications by 0.0 while keeping bit-exact IEEE-754 rounding.
    const double* curIn = in;
    double* curOut = bufA.data();

    for (int stage = 0; stage < 5; ++stage) {
        const int thr = n << stage;
        double d1 = st[stage][0], Dm2 = st[stage][1], Dm1 = st[stage][2];

        for (int k = 0; k < thr; ++k) {
            // Even sample (2k): input = curIn[k], Aprev = 0.0
            const double A0  = curIn[k];
            const double u0  = A0 * kBq14;
            const double d1e = d1 * kBq15;                  // hwFma(d1, kBq15, 0.0)
            const double d0e = hwFma(d1e, kBq15, u0);
            const double se  = d1e + d0e;
            const double v2e = hwFma(Dm1, kBq10, Dm2 * kBq9);
            const double Dke = hwFma(se, kBq11, v2e);
            const double o2e = hwFma(Dm1, kBq13, Dke * kBq12);
            curOut[2 * k] = hwFma(Dm2, kBq12, o2e);

            // Odd sample (2k+1): input = 0.0, Aprev = A0 (so Aprev * kBq14 == u0)
            const double d1o = hwFma(d1e, kBq15, u0);
            const double d0o = d1o * kBq15;                 // hwFma(d1o, kBq15, 0.0)
            const double so  = d1o + d0o;
            const double v2o = hwFma(Dke, kBq10, Dm1 * kBq9);
            const double Dko = hwFma(so, kBq11, v2o);
            const double o2o = hwFma(Dke, kBq13, Dko * kBq12);
            curOut[2 * k + 1] = hwFma(Dm1, kBq12, o2o);

            d1  = d1o;
            Dm2 = Dke;
            Dm1 = Dko;
        }
        st[stage][0] = d1; st[stage][1] = Dm2; st[stage][2] = Dm1;

        // Ping-pong buffers with ZERO memcpy!
        curIn = curOut;
        curOut = (curOut == bufA.data()) ? bufB.data() : bufA.data();
    }

    const int total = n * 32;
    const size_t nBytes = (size_t)(total >> 3);
    const size_t oldSz = outBytes.size();
    outBytes.resize(oldSz + nBytes);
    uint8_t* __restrict dst = outBytes.data() + oldSz;
    const double* __restrict inBuf = curIn;

#if defined(__aarch64__)
    if (taps == 8) {
        // ARM64 NEON float64x2_t dual-chain quantiser: computes v (lane 0) and u (lane 1)
        // simultaneously with single-rounding vfmaq_f64 — cuts FMA instructions in HALF!
        double s0 = qs[0], s1 = qs[1], s2 = qs[2], s3 = qs[3];
        double s4 = qs[4], s5 = qs[5], s6 = qs[6], s7 = qs[7];
        const float64x2_t ab0 = { A[0], B[0] };
        const float64x2_t ab1 = { A[1], B[1] };
        const float64x2_t ab2 = { A[2], B[2] };
        const float64x2_t ab3 = { A[3], B[3] };
        const float64x2_t ab4 = { A[4], B[4] };
        const float64x2_t ab5 = { A[5], B[5] };
        const float64x2_t ab6 = { A[6], B[6] };
        const float64x2_t ab7 = { A[7], B[7] };

        for (size_t bi = 0; bi < nBytes; ++bi) {
            uint8_t packed = 0;
            const double* blkIn = inBuf + (bi << 3);
            for (int k = 0; k < 8; ++k) {
                float64x2_t vu = vmulq_n_f64(ab0, s0);
                vu = vfmaq_n_f64(vu, ab1, s1);
                vu = vfmaq_n_f64(vu, ab2, s2);
                vu = vfmaq_n_f64(vu, ab3, s3);
                vu = vfmaq_n_f64(vu, ab4, s4);
                vu = vfmaq_n_f64(vu, ab5, s5);
                vu = vfmaq_n_f64(vu, ab6, s6);

                // Fold tbl * d8 into lane 0 (v) before final tap 7, exact firmware order
                double v = hwFma(blkIn[k], d8, vgetq_lane_f64(vu, 0));
                double u = vgetq_lane_f64(vu, 1);
                float64x2_t vuFinal = { v, u };
                vuFinal = vfmaq_n_f64(vuFinal, ab7, s7);

                v = vgetq_lane_f64(vuFinal, 0);
                u = vgetq_lane_f64(vuFinal, 1);

                const int bit = (v >= 0.0) ? 1 : 0;
                const double qq = (v < 0.0) ? 1.0 : -1.0;
                const double tot = (u + v) + qq;
                s7 = s6; s6 = s5; s5 = s4; s4 = s3; s3 = s2; s2 = s1; s1 = s0; s0 = tot;
                if (bit) packed |= (uint8_t)(1u << (7 - k));
            }
            dst[bi] = packed;
        }
        qs[0] = s0; qs[1] = s1; qs[2] = s2; qs[3] = s3;
        qs[4] = s4; qs[5] = s5; qs[6] = s6; qs[7] = s7;
        return;
    }
#endif

    // General / non-ARM64 path
    for (size_t bi = 0; bi < nBytes; ++bi) {
        uint8_t packed = 0;
        const int base = (int)(bi << 3);
        for (int k = 0; k < 8; ++k) {
            const double tbl = inBuf[base + k];
            double v = qs[0] * A[0];
            for (int i = 1; i < taps - 1; ++i) v = hwFma(qs[i], A[i], v);
            v = hwFma(tbl, d8, v);
            v = hwFma(qs[taps - 1], A[taps - 1], v);

            double u = qs[0] * B[0];
            for (int i = 1; i < taps; ++i) u = hwFma(qs[i], B[i], u);

            const int bit = (v >= 0.0) ? 1 : 0;
            const double qq = (v < 0.0) ? 1.0 : -1.0;
            const double tot = (u + v) + qq;
            for (int i = taps - 1; i > 0; --i) qs[i] = qs[i - 1];
            qs[0] = tot;
            if (bit) packed |= (uint8_t)(1u << (7 - k));
        }
        dst[bi] = packed;
    }
}

void RealtimeDsdEngine::FirCh::init(int factor, int tapsPerPhase) {
    L = factor;
    M = tapsPerPhase;
    const int N = L * M;
    const double center = (N - 1) * 0.5;
    const double beta = 9.0, cutoff = 0.90;
    const double i0b = besselI0(beta);
    std::vector<double> hh((size_t)N);
    double sum = 0.0;
    for (int k = 0; k < N; ++k) {
        const double t = cutoff * (k - center) / (double)L;
        const double s = (std::fabs(t) < 1e-12) ? 1.0 : std::sin(kPi * t) / (kPi * t);
        const double r = (N > 1) ? (2.0 * k / (N - 1) - 1.0) : 0.0;
        const double w = besselI0(beta * std::sqrt(std::max(0.0, 1.0 - r * r))) / i0b;
        hh[(size_t)k] = s * w;
        sum += s * w;
    }
    if (std::fabs(sum) > 1e-30) {
        const double g = (double)L / sum;
        for (int k = 0; k < N; ++k) hh[(size_t)k] *= g;
    }
    c.assign((size_t)N, 0.0);
    for (int p = 0; p < L; ++p)
        for (int j = 0; j < M; ++j)
            c[(size_t)(p * M + j)] = hh[(size_t)(p + j * L)];
    h.assign((size_t)M, 0.0);
    double binom = 1.0;
    const double leak = 0.60;
    for (int j = 1; j <= 4; ++j) {
        binom = binom * (4 - j + 1) / j;
        f[j - 1] = ((j & 1) ? 1.0 : -1.0) * binom * std::pow(leak, j);
    }
    std::memset(e, 0, sizeof(e));
}

void RealtimeDsdEngine::FirCh::processBlock(const double* in, int n, std::vector<uint8_t>& outBytes) {
    if (n <= 0) return;
    const size_t totalBits = (size_t)n * (size_t)L;
    const size_t nBytes = totalBits >> 3;
    const size_t oldSz = outBytes.size();
    outBytes.resize(oldSz + nBytes, 0);
    uint8_t* dst = outBytes.data() + oldSz;

    auto rnd = [&]() -> double {
        rng ^= rng << 13; rng ^= rng >> 17; rng ^= rng << 5;
        return (double)(rng % 2000001u) * (1.0 / 2000001.0) - 0.5;
    };

    size_t bitIdx = 0;
    for (int k = 0; k < n; ++k) {
        for (int j = M - 1; j > 0; --j) h[(size_t)j] = h[(size_t)(j - 1)];
        h[0] = in[k];
        for (int p = 0; p < L; ++p) {
            const double* q = &c[(size_t)p * (size_t)M];
            double s0 = 0.0, s1 = 0.0;
            int j = 0;
            for (; j + 3 < M; j += 4) {
                s0 += q[j] * h[(size_t)j];
                s1 += q[j + 1] * h[(size_t)(j + 1)];
                s0 += q[j + 2] * h[(size_t)(j + 2)];
                s1 += q[j + 3] * h[(size_t)(j + 3)];
            }
            for (; j < M; ++j) s0 += q[j] * h[(size_t)j];
            const double u = s0 + s1;
            const double d = 0.10 * (rnd() + rnd());
            double t = gain * u + d + f[0] * e[0] + f[1] * e[1] + f[2] * e[2] + f[3] * e[3];
            const int b = (t >= 0.0) ? 1 : 0;
            const double en = t - (double)(2 * b - 1);
            e[3] = e[2]; e[2] = e[1]; e[1] = e[0]; e[0] = en;
            if (b) dst[bitIdx >> 3] |= (uint8_t)(1u << (bitIdx & 7));
            ++bitIdx;
        }
    }
}

void RealtimeDsdEngine::startWorker() {
    shutdownWorker();
    workerStop_ = false;
    workerHasJob_ = false;
    workerDone_ = false;
    worker_ = std::thread([this]() {
        setpriority(PRIO_PROCESS, 0, -16);
        std::unique_lock<std::mutex> lk(workMu_);
        for (;;) {
            workCv_.wait(lk, [&]() { return workerStop_ || workerHasJob_; });
            if (workerStop_) break;
            int n = jobN_;
            auto* outR = jobOutR_;
            workerHasJob_ = false;
            lk.unlock();

            if (useJm21_) jm_[1].processBlock(tmpCh1_.data(), n, *outR);
            else          fir_[1].processBlock(tmpCh1_.data(), n, *outR);

            lk.lock();
            workerDone_ = true;
            doneCv_.notify_one();
        }
    });
}

void RealtimeDsdEngine::shutdownWorker() {
    if (worker_.joinable()) {
        {
            std::lock_guard<std::mutex> lk(workMu_);
            workerStop_ = true;
        }
        workCv_.notify_one();
        worker_.join();
    }
}

void RealtimeDsdEngine::init(int inRate, int channels, int dsdMult, int jm21Mode, bool useJm21) {
    inRate_ = inRate > 0 ? inRate : 48000;
    channels_ = channels > 0 ? channels : 2;
    useJm21_ = useJm21;

    int level = 0;
    for (int v = 64; v < dsdMult && level < 3; v <<= 1) ++level;
    dsdRate_ = 2822400 << level;

    if (useJm21_) {
        targetPcmRate_ = dsdRate_ / 32;
        resampler_.init(inRate_, targetPcmRate_, channels_);
        jm_[0].init(jm21Mode);
        jm_[1].init(jm21Mode);
    } else {
        targetPcmRate_ = 44100;
        const int firL = dsdRate_ / targetPcmRate_;
        resampler_.init(inRate_, targetPcmRate_, channels_);
        fir_[0].init(firL, 16);
        fir_[1].init(firL, 16);
    }
    startWorker();
}

void RealtimeDsdEngine::runStereoBlocks(int n, std::vector<uint8_t>& outLeft, std::vector<uint8_t>& outRight) {
    // Dispatch right channel to persistent worker thread (zero pthread_create!)
    {
        std::lock_guard<std::mutex> lk(workMu_);
        jobN_ = n;
        jobOutR_ = &outRight;
        workerDone_ = false;
        workerHasJob_ = true;
    }
    workCv_.notify_one();

    // Process left channel on caller thread simultaneously
    if (useJm21_) jm_[0].processBlock(tmpCh0_.data(), n, outLeft);
    else          fir_[0].processBlock(tmpCh0_.data(), n, outLeft);

    std::unique_lock<std::mutex> lk(workMu_);
    doneCv_.wait(lk, [&]() { return workerDone_; });
}

size_t RealtimeDsdEngine::process(
    const float* pcmInterleaved, size_t inFrames,
    std::vector<uint8_t>& outLeft, std::vector<uint8_t>& outRight)
{
    outLeft.clear();
    outRight.clear();
    if (!pcmInterleaved || inFrames == 0) return 0;

    resampler_.push(pcmInterleaved, inFrames, tmpCh0_, tmpCh1_);
    const int n = (int)tmpCh0_.size();
    if (n <= 0) return 0;

    runStereoBlocks(n, outLeft, outRight);
    return std::min(outLeft.size(), outRight.size());
}

size_t RealtimeDsdEngine::processDouble(
    const double* pcmInterleaved, size_t inFrames,
    std::vector<uint8_t>& outLeft, std::vector<uint8_t>& outRight)
{
    outLeft.clear();
    outRight.clear();
    if (!pcmInterleaved || inFrames == 0) return 0;

    resampler_.pushDouble(pcmInterleaved, inFrames, tmpCh0_, tmpCh1_);
    const int n = (int)tmpCh0_.size();
    if (n <= 0) return 0;

    runStereoBlocks(n, outLeft, outRight);
    return std::min(outLeft.size(), outRight.size());
}
