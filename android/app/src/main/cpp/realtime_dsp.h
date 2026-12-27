#ifndef ALLTODSD_REALTIME_DSP_H
#define ALLTODSD_REALTIME_DSP_H

#include <cstddef>
#include <cstdint>
#include <vector>

// Realtime streaming All-To-DSD processor for Android ARM64/x86_64.
// Takes interleaved float PCM (e.g. 48 kHz / 44.1 kHz stereo from AudioPlaybackCapture),
// resamples on the fly to the target JM21/DSD base rate (e.g. 352.8 kHz for DSD256),
// runs the exact JM21 5-stage biquad + 8/6/4-tap 1-bit noise shaper using native
// single-rounding ARM64 fmadd instructions, and emits packed DSD bytes per channel.
class RealtimeDsdEngine {
public:
    void init(int inRate, int channels, int dsdMult, int jm21Mode, bool useJm21);

    // Feed interleaved float PCM frames (`inFrames * channels` floats).
    size_t process(const float* pcmInterleaved, size_t inFrames,
                   std::vector<uint8_t>& outLeft, std::vector<uint8_t>& outRight);

    // Feed interleaved 64-bit double PCM frames directly (zero float truncation,
    // used by zero-SRC native FLAC/WAV direct USB player).
    size_t processDouble(const double* pcmInterleaved, size_t inFrames,
                         std::vector<uint8_t>& outLeft, std::vector<uint8_t>& outRight);

    int targetDsdRate() const { return dsdRate_; }
    int targetPcmRate() const { return targetPcmRate_; }
    bool isMsbFirst() const { return useJm21_; }

private:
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
        std::vector<double> src, buf;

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
};

#endif // ALLTODSD_REALTIME_DSP_H
