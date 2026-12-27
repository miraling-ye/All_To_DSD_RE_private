#ifndef ALLTODSD_DIRECT_PLAYER_H
#define ALLTODSD_DIRECT_PLAYER_H

#include <atomic>
#include <cstdint>
#include <string>
#include <thread>

#include "uac2_usb_dsd.h"

// Zero-SRC Bit-Perfect Direct USB DSD Player.
// Reads original lossless FLAC (8/16/24/32-bit) or WAV (8/16/24/32-bit/float)
// directly via POSIX mmap, completely bypassing Android AudioFlinger, system SRC,
// and MediaCodec 16-bit truncation, then runs native ARM64 All-To-DSD and streams
// Native DSD / DoP directly to the authorized external USB DAC.
class DirectUsbPlayer {
public:
    DirectUsbPlayer() = default;
    ~DirectUsbPlayer() { stop(); }

    bool start(int fileFd, int usbFd, const uint8_t* rawDesc, size_t descLen,
               int dsdMult, int jm21Mode, bool useJm21, UsbDsdWireFormat wireFmt,
               std::string* errOut);

    void setPaused(bool p) { paused_.store(p); }
    bool isPaused() const { return paused_.load(); }
    bool isRunning() const { return running_.load(); }
    int srcRate() const { return srcRate_; }
    int srcBits() const { return srcBits_; }
    std::string srcCodec() const { return srcCodec_; }
    void stop();

    std::string statsText() const;

private:
    void playFlacLoop(const uint8_t* data, size_t size, size_t flacStart,
                      int dsdMult, int jm21Mode, bool useJm21, UsbDsdWireFormat wireFmt);
    void playWavLoop(const uint8_t* data, size_t size,
                     int dsdMult, int jm21Mode, bool useJm21, UsbDsdWireFormat wireFmt);

    UsbNativeDsdOut usbOut_;
    std::thread playThread_;
    std::atomic<bool> running_{false};
    std::atomic<bool> paused_{false};
    std::atomic<uint64_t> playedFrames_{0};
    std::atomic<uint64_t> totalFrames_{0};
    int srcRate_ = 0;
    int srcBits_ = 0;
    int srcCh_ = 2;
    std::string srcCodec_;
    std::string activeSummary_;

    void* mapPtr_ = nullptr;
    size_t mapSize_ = 0;
    int ownedFileFd_ = -1;
};

#endif // ALLTODSD_DIRECT_PLAYER_H
