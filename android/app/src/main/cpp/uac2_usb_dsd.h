#ifndef ALLTODSD_UAC2_USB_DSD_H
#define ALLTODSD_UAC2_USB_DSD_H

#include <atomic>
#include <cstddef>
#include <cstdint>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

enum class UsbDsdWireFormat {
    NativeU32BE = 0,  // 32-bit big-endian Native DSD (XMOS / FiiO / iBasso / CS43131 default)
    NativeU32LE = 1,  // 32-bit little-endian Native DSD (Savitech / Comtrue / some ES9038 DACs)
    DoP_v11     = 2,  // DSD-over-PCM v1.1 (0x05 / 0xFA markers in 32-bit PCM slot)
};

struct UacAltSetting {
    int ifaceNum = -1;
    int altSetting = 0;
    int epOutAddr = 0;
    int epOutMaxPkt = 0;
    int epOutInterval = 1;
    int epFbAddr = 0;        // optional async feedback IN endpoint
    int channels = 2;
    int subslotBytes = 4;    // 3 or 4 bytes per channel sample
    int bitResolution = 32;
    uint32_t bmFormats = 0;
    bool isRawDsd = false;   // bmFormats & 0x80000000 (UAC2 RAW_DATA / Native DSD)
    bool isPcm = false;
};

struct Uac2DeviceInfo {
    bool valid = false;
    bool isUac2 = false;
    int controlIface = 0;
    int clockSourceId = 0;
    std::vector<UacAltSetting> altSettings;
    std::string summary;
};

// Parse raw USB descriptors (from UsbDeviceConnection.getRawDescriptors())
Uac2DeviceInfo parseUac2Descriptors(const uint8_t* raw, size_t len);

// Direct Linux usbdevfs Isochronous UAC2 Native DSD streamer (no root required;
// uses the authorized file descriptor from Android UsbManager / UsbDeviceConnection).
class UsbNativeDsdOut {
public:
    UsbNativeDsdOut() = default;
    ~UsbNativeDsdOut() { stop(); }

    // Open USB DAC stream using authorized usbdevfs fd and raw descriptors.
    bool start(int usbFd, const uint8_t* rawDesc, size_t descLen,
               int dsdMult, UsbDsdWireFormat fmt, bool inputMsbFirst,
               std::string* errOut);

    // Push per-channel packed DSD bytes (left.size() == right.size()).
    // Converts into the DAC's exact wire format (DSD_U32_BE / LE / DoP) and
    // enqueues into the lock-free/ring buffer consumed by the ISO URB thread.
    void pushDsd(const uint8_t* left, const uint8_t* right, size_t bytesPerCh);

    void stop();

    bool isRunning() const { return running_.load(); }
    uint64_t bytesSent() const { return bytesSent_.load(); }
    uint64_t underruns() const { return underruns_.load(); }
    size_t bufferedBytes() const;
    std::string activeInfo() const { return activeInfo_; }

private:
    void isoLoop();
    bool setUac2SampleRate(int controlIf, int clockId, uint32_t rateHz);
    bool setUac1EndpointRate(int epAddr, uint32_t rateHz);

    int usbFd_ = -1;
    Uac2DeviceInfo info_;
    UacAltSetting activeAlt_;
    UsbDsdWireFormat wireFmt_ = UsbDsdWireFormat::NativeU32BE;
    bool inputMsbFirst_ = true;
    uint32_t usbSlotRateHz_ = 352800; // 32-bit slot rate on USB wire
    int bytesPerFrame_ = 8;           // 2 ch * 4 bytes
    uint8_t dopMarker_ = 0x05;

    std::atomic<bool> running_{false};
    std::atomic<uint64_t> bytesSent_{0};
    std::atomic<uint64_t> underruns_{0};
    std::thread isoThread_;
    std::string activeInfo_;

    // Circular byte buffer holding ready-to-transmit USB wire frames
    mutable std::mutex ringMu_;
    std::vector<uint8_t> ring_;
    std::vector<uint8_t> wireTmp_;    // pre-allocated scratch buffer (zero malloc per push)
    size_t rHead_ = 0;
    size_t rTail_ = 0;
    size_t rCount_ = 0;
    size_t prebufTarget_ = 0;
    bool primed_ = false;
};

#endif // ALLTODSD_UAC2_USB_DSD_H
