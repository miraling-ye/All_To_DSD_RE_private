// ---------------------------------------------------------------------------
// flac2dsf -- FLAC/PCM  ->  DSF (DSD bitstream) converter
//
// The PCM->DSD core reproduces the structure of the FiiO JM21 "All To DSD"
// implementation found in vendor/lib64/libfiioaudio.so (get_pcm2dsd_data @
// 0x19d90):  polyphase interpolation  ->  1-bit noise-shaping quantiser whose
// feedback coefficients are taken verbatim from the library's .rodata.
//
// Can be used as a plain command line tool, or with --web as a local web UI.
// ---------------------------------------------------------------------------
#ifndef F2D_H
#define F2D_H

#include <cstdint>
#include <functional>
#include <string>

#include "hw_accel.h"

struct Options {
    int    L   = 256;                 // DSD256 is the default output rate              // DSD multiplier: 64 / 128 / 256 / 512
    int    shaperOrder = 4;     // NTF order (number of error taps), 1..8
    int    taps = 16;           // interpolator taps per phase
    double beta = 9.0;          // Kaiser window beta
    double cutoff = 0.90;       // interpolator cutoff, fraction of fs/2/L
    // The resampler overshoots by 0.94 dB and the interpolator by 0.97 dB, so a
    // full-scale transient reaches 1.25 FS before the 1-bit stage; driving it
    // past full scale is what makes vocals pop. -3 dB covers that plus the
    // headroom the error feedback needs (measured optimum: SFSR 32.4 dB at
    // -3 dB versus 29.5 dB at unity for a 0 dBFS tone).
    double gainLin = -0.707946;  // -3 dB, negative by convention
    double ditherLsb = 0.05;    // TPDF dither, in quantiser steps (peak 2*this)
    double leak = 0.60;         // integrator leak, (0,1]
    // OPT-IN experimental path: the reverse-engineered JM21 core -- five 2x
    // zero-stuff + biquad stages (32x/channel, bit-exact 4096/4096 against the
    // firmware under Unicorn) followed by the device's own error-feedback
    // quantiser (4 or 6 taps, slot0 = newest, +-1 feedback, coefficients read
    // straight out of .rodata).
    //
    // It DOES modulate: signal gain is exactly d8/32 (unity at d8 = 32), flat
    // from DC to 20 kHz, state bounded, bit density 0.5, and the noise is pushed
    // out of band the way a delta-sigma should.  Earlier "it emits a constant
    // bitstream" claims were artefacts of a wrapper bug that returned a
    // zero-padded 2x-long buffer; see REVERSE_ENGINEERING.md sec. 31.
    //
    // Still NOT the default: 19.3 dB SFSR is a *model simulation* number, not a
    // measurement of the real device.  Keep opt-in until a USB-DAC -> analog
    // capture confirms the device behaves this way.
    bool   jm21 = false;
    // arg6 sets the quantiser drive gain d8 = (double)(16 - arg6).  The real
    // caller at 0x13058 passes w7 = w6 = mode, and mode defaults to 0 because
    // handle+0x68 has no writer in libfiioaudio.so, so d8 = 16 on a device.
    // The previous default of 4 gave d8 = 12 and made every --jm21 payload
    // differ from the reference; verified in REVERSE_ENGINEERING.md sec. 71.
    int    arg6 = 0;
    // NTF mode for --jm21 only: 0 = 8 taps, 1 = 6 taps, 2 = 4 taps.
    // Default 0 because handle+0x68 has no writer in libfiioaudio.so, so the
    // device always reaches 0x1a448 (8 taps).  See REVERSE_ENGINEERING.md 41.
    int    jm21Mode = 0;
    // Debug: dump the interpolation chain output (kOver doubles per input
    // sample) as hex bit patterns, one per line, for pointwise comparison
    // against the firmware.  Off unless the option is given.
    std::string jm21Dump;
    std::string jm21DumpPacked;
    std::string jm21DumpPcm;
    bool   noTags = false;
    std::string ffmpegPath;   // explicit ffmpeg path; empty = auto-probe
    // >0 -> emit a 24-bit WAV built from the interpolation stage only
    // (no 1-bit quantiser), decimated to this rate.  Set when L < 256.
    int    waveOutRate = 0;
    bool   forceDsf = false;   // --force-dsf: keep DSF even when -r < 256
    // Raw headerless PCM input (--stream): consumed incrementally from a file
    // or stdin ("-") so a live pipe can be converted without buffering the
    // whole track.  Format is declared via --pcm-bits/-channels/-rate.
    bool   streamPcm = false;
    int    streamBits = 16;
    int    streamChannels = 2;
    int    streamRate = 44100;
    // DSF only defines four sample rates: 2822400 / 5644800 / 11289600 /
    // 22579200 Hz, all on a 44100 Hz base. A 48 kHz source would need
    // 48000*L, which no player accepts, so by default the PCM is resampled to
    // the 44100 Hz base (times a power of two) that keeps the requested DSD
    // level and preserves as much bandwidth as possible.
    bool   standardRate = true; // false = keep the source rate (may be rejected)
    // Players disagree on two DSF details; both are switchable so a file can be
    // produced for whichever convention the target player expects.
    bool   dataSizeHeader = true;  // data chunk size includes its 12-byte header
    bool   planarBlocks = false;   // per-channel blocks stored channel by channel
    bool   forceStereo = false;    // duplicate a mono source into both channels
    HwMode hwMode = HwMode::Auto;  // hardware acceleration mode: auto / gpu / cpu / off
    int    threads = 0;            // worker threads (0 = auto)
    std::string in, out;
};

struct Result {
    bool     ok = false;
    std::string err;
    double   seconds = 0.0;
    double   elapsedSec = 0.0;  // wall-clock conversion time
    std::string hwBackend;      // active hardware acceleration description
    uint32_t inRate = 0;        // source rate
    uint32_t pcmRate = 0;       // rate actually fed to the interpolator
    uint32_t dsdRate = 0;
    int      channels = 0;
    uint64_t frames = 0;
    uint64_t dsdSamples = 0;    // per channel
    uint64_t bytes = 0;         // output file size
    std::string outPath;        // the file actually written.  Differs from
                                // o.out on the -r<256 WAV path, which appends
                                // ".wav"; anything offering a download has to
                                // use this, not o.out.
    std::string note;           // e.g. "resampled 48000 -> 44100 Hz"
};

// progress(0..1, stage) ; return false to cancel
bool convertFile(Options& o, Result& r,
                 const std::function<bool(double, const char*)>& progress);

// starts the local web UI; blocks until the server stops
int runWeb(int port, const std::string& dir, bool openBrowser);

// ---------------------------------------------------------------------------
//  Streaming DSD core
//
//  Same DSP as convertFile(), but PCM goes in in arbitrary chunks and DSF
//  blocks come out, so a live source never has to be buffered.  Output is
//  byte-for-byte identical to convertFile() on the same samples -- that is
//  asserted by gate6_stream.py, not assumed.
//
//  The sink is a plain C struct of function pointers so this header stays
//  free of C++ types.  patch() is how the DSF header gets its final sizes;
//  a sink that cannot seek reports seekable = 0 and then refuses to open,
//  because a DSF whose declared length is wrong will not play.
// ---------------------------------------------------------------------------
struct StreamSink {
    // write n bytes; return false on error
    bool (*write)(void* ctx, const void* data, size_t n);
    // overwrite n bytes already written at absolute offset (needs seekable)
    bool (*patch)(void* ctx, uint64_t offset, const void* data, size_t n);
    int  seekable;                      // 1 if patch() is implemented
    // 1 = emit no DSF header and skip the finish() fixups; the sink receives
    // the raw 4096-byte DSD blocks only.  Required when the consumer is a DAC
    // rather than a file -- a DSD header is meaningless to IAudioClient, and a
    // live sink has nothing to seek back and patch.
    int  rawPayload;
};

struct StreamDsf;

StreamDsf* streamDsfOpen(const Options& o, int channels, int srcRate, int pcmRate,
                         const StreamSink* sink, void* ctx, std::string* err);
bool        streamDsfPush(StreamDsf* s, const double* interleaved, size_t frames);
bool        streamDsfFinish(StreamDsf* s);
void        streamDsfClose(StreamDsf* s);

// progress so far, for a live UI; framesOut is per channel
uint64_t    streamDsfFramesOut(const StreamDsf* s);
uint64_t    streamDsfBytesOut(const StreamDsf* s);
const std::string& streamDsfLatency(const StreamDsf* s);

#endif
