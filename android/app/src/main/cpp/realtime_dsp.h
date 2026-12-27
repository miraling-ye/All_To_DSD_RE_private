#ifndef ALLTODSD_REALTIME_DSP_H
#define ALLTODSD_REALTIME_DSP_H

#include <atomic>
#include <condition_variable>
#include <cstddef>
#include <cstdint>
#include <mutex>
#include <thread>
#include <vector>

// High-performance realtime All-To-DSD processor for Android ARM64/x86_64.
// Optimizations:
//   - Persistent dedicated right-channel worker thread (zero per-chunk pthread_create)
//   - Zero-copy ping-pong 5-stage even/odd unrolled biquad interpolator
//   - ARM64 NEON 128-bit float64x2_t (vfmaq_f64) dual-chain quantiser (2x fewer ops, bit-exact)
//   - Pre-allocated scratch buffers (zero heap allocation in audio callback)
class RealtimeDsdEngine {
public:
    RealtimeDsdEngine() = default;
    ~RealtimeDsdEngine() { shutdownWorker(); }

    void init(int inRate, int channels, int dsdMult, int jm21Mode, bool useJm21);

    size_t process(const float* pcmInterleaved, size_t inFrames,
                   std::vector<uint8_t>& outLeft, std::vector<uint8_t>& outRight);

    size_t processDouble(const double* pcmInterleaved, size_t inFrames,
                         std::vector<uint8_t>& outLeft, std::vector<uint8_t>& outRight);

    int targetDsdRate() const { return dsdRate_; }
    int targetPcmRate() const { return targetPcmRate_; }
    bool isMsbFirst() const { return useJm21_; }

private:
    void startWorker();
    void shutdownWorker();
    void runStereoBlocks(int n, std::vector<uint8_t>& outLeft, std::vector<uint8_t>& outRight);

    struct StreamResampler {
        int L = 1, M = 1, T = 32, D = 0;
        int ch = 2;
        std::vector<double> c;
        std::vector<double> ring;
        int64_t nIn = 0;
        int64_t k = 0;
        bool bypass = true;

        void init(int inRate, int outRate, int channels);
        void push(const float* inInterleaved, size_t nFrames,
                  std::vector<double>& outCh0, std::vector<double>& outCh1);
        void pushDouble(const double* inInterleaved, size_t nFrames,
                        std::vector<double>& outCh0, std::vector<double>& outCh1);
    };

    struct Jm21Ch {
        double st[5][3] = {};
        double qs[8] = {};
        const double* A = nullptr;
        const double* B = nullptr;
        int taps = 8;
        double d8 = 16.0;
        std::vector<double> bufA, bufB;

        void init(int mode);
        void processBlock(const double* in, int n, std::vector<uint8_t>& outBytes);
    };

    struct FirCh {
        int L = 256, M = 16;
        std::vector<double> c;
        std::vector<double> h;
        double f[4] = {};
        double e[4] = {};
        double gain = -0.707946;
        uint32_t rng = 0x2545f491u;

        void init(int factor, int tapsPerPhase);
        void processBlock(const double* in, int n, std::vector<uint8_t>& outBytes);
    };

    int inRate_ = 48000;
    int targetPcmRate_ = 352800;
    int dsdRate_ = 11289600;
    int channels_ = 2;
    bool useJm21_ = true;

    StreamResampler resampler_;
    Jm21Ch jm_[2];
    FirCh fir_[2];
    std::vector<double> tmpCh0_, tmpCh1_;

    // Persistent right-channel worker thread
    std::thread worker_;
    std::mutex workMu_;
    std::condition_variable workCv_;
    std::condition_variable doneCv_;
    bool workerStop_ = false;
    bool workerHasJob_ = false;
    bool workerDone_ = false;
    int jobN_ = 0;
    std::vector<uint8_t>* jobOutR_ = nullptr;
};

#endif // ALLTODSD_REALTIME_DSP_H
