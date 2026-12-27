#include "uac2_usb_dsd.h"

#include <android/log.h>
#include <cerrno>
#include <cstring>
#include <linux/usbdevice_fs.h>
#include <sstream>
#include <sys/ioctl.h>
#include <sys/resource.h>
#include <unistd.h>

#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, "AllToDSD-USB", __VA_ARGS__)
#define LOGW(...) __android_log_print(ANDROID_LOG_WARN, "AllToDSD-USB", __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, "AllToDSD-USB", __VA_ARGS__)

namespace {

static inline uint8_t bitrev8(uint8_t b) {
    b = (uint8_t)(((b & 0xF0u) >> 4) | ((b & 0x0Fu) << 4));
    b = (uint8_t)(((b & 0xCCu) >> 2) | ((b & 0x33u) << 2));
    b = (uint8_t)(((b & 0xAAu) >> 1) | ((b & 0x55u) << 1));
    return b;
}

static inline uint16_t rd16(const uint8_t* p) {
    return (uint16_t)p[0] | ((uint16_t)p[1] << 8);
}

static inline uint32_t rd32(const uint8_t* p) {
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}

} // namespace

Uac2DeviceInfo parseUac2Descriptors(const uint8_t* raw, size_t len) {
    Uac2DeviceInfo info;
    if (!raw || len < 9) {
        info.summary = "无效的 USB 描述符";
        return info;
    }

    int curIface = -1;
    int curAlt = 0;
    int curClass = 0;
    int curSubClass = 0;
    int curProto = 0;

    UacAltSetting* activeAlt = nullptr;

    size_t pos = 0;
    while (pos + 2 <= len) {
        uint8_t dLen = raw[pos];
        uint8_t dType = raw[pos + 1];
        if (dLen < 2 || pos + dLen > len) break;

        if (dType == 0x04 && dLen >= 9) { // INTERFACE descriptor
            curIface    = raw[pos + 2];
            curAlt      = raw[pos + 3];
            curClass    = raw[pos + 5];
            curSubClass = raw[pos + 6];
            curProto    = raw[pos + 7];
            activeAlt   = nullptr;

            if (curClass == 0x01 && curSubClass == 0x01) { // AudioControl
                info.controlIface = curIface;
                if (curProto == 0x20) info.isUac2 = true;
            } else if (curClass == 0x01 && curSubClass == 0x02 && curAlt > 0) { // AudioStreaming
                if (curProto == 0x20) info.isUac2 = true;
                UacAltSetting a;
                a.ifaceNum = curIface;
                a.altSetting = curAlt;
                info.altSettings.push_back(a);
                activeAlt = &info.altSettings.back();
            }
        } else if (dType == 0x24 && dLen >= 4) { // CS_INTERFACE
            uint8_t sub = raw[pos + 2];
            if (curClass == 0x01 && curSubClass == 0x01) {
                // UAC2 Clock Source descriptor: subtype 0x0A, bClockID at +3
                if (sub == 0x0A && dLen >= 8 && info.clockSourceId == 0) {
                    info.clockSourceId = raw[pos + 3];
                }
            } else if (curClass == 0x01 && curSubClass == 0x02 && activeAlt != nullptr) {
                if (sub == 0x01) { // AS_GENERAL
                    if (info.isUac2 && dLen >= 16) {
                        activeAlt->bmFormats = rd32(raw + pos + 6);
                        activeAlt->channels = raw[pos + 10] ? raw[pos + 10] : 2;
                        if (activeAlt->bmFormats & 0x80000000u) activeAlt->isRawDsd = true;
                        if (activeAlt->bmFormats & 0x00000001u) activeAlt->isPcm = true;
                    } else if (!info.isUac2 && dLen >= 7) {
                        uint16_t tag = rd16(raw + pos + 5);
                        activeAlt->bmFormats = tag;
                        if (tag == 0x0001) activeAlt->isPcm = true;
                    }
                } else if (sub == 0x02) { // FORMAT_TYPE
                    if (info.isUac2 && dLen >= 6) {
                        activeAlt->subslotBytes  = raw[pos + 4];
                        activeAlt->bitResolution = raw[pos + 5];
                    } else if (!info.isUac2 && dLen >= 7) {
                        activeAlt->channels      = raw[pos + 4] ? raw[pos + 4] : 2;
                        activeAlt->subslotBytes  = raw[pos + 5];
                        activeAlt->bitResolution = raw[pos + 6];
                    }
                }
            }
        } else if (dType == 0x05 && dLen >= 7 && activeAlt != nullptr) { // ENDPOINT
            uint8_t epAddr = raw[pos + 2];
            uint8_t attr   = raw[pos + 3];
            uint16_t maxPkt = rd16(raw + pos + 4) & 0x07FFu;
            uint8_t interval = raw[pos + 6];
            if ((attr & 0x03u) == 0x01u) { // Isochronous
                if ((epAddr & 0x80u) == 0) { // OUT
                    activeAlt->epOutAddr = epAddr;
                    activeAlt->epOutMaxPkt = maxPkt;
                    activeAlt->epOutInterval = interval;
                } else { // IN (feedback)
                    activeAlt->epFbAddr = epAddr;
                }
            }
        }

        pos += dLen;
    }

    int nativeCount = 0, pcmCount = 0;
    std::ostringstream ss;
    ss << (info.isUac2 ? "UAC 2.0" : "UAC 1.0")
       << " | 控制接口 #" << info.controlIface
       << " | 时钟源 ID=" << info.clockSourceId << "\n";

    for (const auto& a : info.altSettings) {
        if (a.epOutAddr == 0) continue;
        if (a.isRawDsd) nativeCount++;
        if (a.isPcm) pcmCount++;
        ss << "  · IF#" << a.ifaceNum << " Alt=" << a.altSetting
           << " EP=0x" << std::hex << a.epOutAddr << std::dec
           << " MaxPkt=" << a.epOutMaxPkt
           << " " << a.channels << "ch/" << (a.subslotBytes * 8) << "bit(" << a.bitResolution << ")"
           << (a.isRawDsd ? " [★ Native DSD RAW]" : a.isPcm ? " [PCM / DoP]" : " [Other]")
           << "\n";
    }
    if (nativeCount > 0) {
        ss << "结论：支持真 Native DSD 独占直出！";
    } else if (pcmCount > 0) {
        ss << "结论：未声明 UAC2 RAW_DATA 端点，将支持 DoP v1.1 或 32-bit 兼容直出。";
    } else {
        ss << "结论：未找到可用的 USB AudioStreaming OUT 端点。";
    }

    info.valid = (nativeCount + pcmCount) > 0;
    info.summary = ss.str();
    return info;
}

bool UsbNativeDsdOut::setUac2SampleRate(int controlIf, int clockId, uint32_t rateHz) {
    uint8_t data[4] = {
        (uint8_t)(rateHz & 0xFFu),
        (uint8_t)((rateHz >> 8) & 0xFFu),
        (uint8_t)((rateHz >> 16) & 0xFFu),
        (uint8_t)((rateHz >> 24) & 0xFFu)
    };
    struct usbdevfs_ctrltransfer ctrl {};
    ctrl.bRequestType = 0x21; // Host-to-device | Class | Interface
    ctrl.bRequest     = 0x01; // CUR (SET_CUR)
    ctrl.wValue       = 0x0100; // CS_SAM_FREQ_CONTROL (0x01) << 8 | channel 0
    ctrl.wIndex       = (uint16_t)((clockId << 8) | (controlIf & 0xFF));
    ctrl.wLength      = 4;
    ctrl.timeout      = 1000;
    ctrl.data         = data;
    int r = ioctl(usbFd_, USBDEVFS_CONTROL, &ctrl);
    if (r < 0) {
        LOGW("UAC2 SET_CUR clock=%d rate=%u failed: errno=%d (%s)", clockId, rateHz, errno, strerror(errno));
        return false;
    }
    LOGI("UAC2 SET_CUR clock=%d rate=%u Hz OK", clockId, rateHz);
    return true;
}

bool UsbNativeDsdOut::setUac1EndpointRate(int epAddr, uint32_t rateHz) {
    uint8_t data[3] = {
        (uint8_t)(rateHz & 0xFFu),
        (uint8_t)((rateHz >> 8) & 0xFFu),
        (uint8_t)((rateHz >> 16) & 0xFFu)
    };
    struct usbdevfs_ctrltransfer ctrl {};
    ctrl.bRequestType = 0x22; // Host-to-device | Class | Endpoint
    ctrl.bRequest     = 0x01; // SET_CUR
    ctrl.wValue       = 0x0100; // SAMPLING_FREQ_CONTROL
    ctrl.wIndex       = (uint16_t)epAddr;
    ctrl.wLength      = 3;
    ctrl.timeout      = 1000;
    ctrl.data         = data;
    return ioctl(usbFd_, USBDEVFS_CONTROL, &ctrl) >= 0;
}

bool UsbNativeDsdOut::start(
    int usbFd, const uint8_t* rawDesc, size_t descLen,
    int dsdMult, UsbDsdWireFormat fmt, bool inputMsbFirst,
    std::string* errOut)
{
    stop();
    if (usbFd < 0) {
        if (errOut) *errOut = "无效的 USB 文件描述符";
        return false;
    }

    info_ = parseUac2Descriptors(rawDesc, descLen);
    if (!info_.valid) {
        if (errOut) *errOut = "未在 USB 设备中发现 UAC 音频输出端点：\n" + info_.summary;
        return false;
    }

    wireFmt_ = fmt;
    inputMsbFirst_ = inputMsbFirst;
    usbFd_ = usbFd;
    dopMarker_ = 0x05;

    int level = 0;
    for (int v = 64; v < dsdMult && level < 3; v <<= 1) ++level;
    const uint32_t dsdBitRate = 2822400u << level;

    // Select matching AltSetting
    const UacAltSetting* chosen = nullptr;
    if (fmt == UsbDsdWireFormat::NativeU32BE || fmt == UsbDsdWireFormat::NativeU32LE) {
        // 1. Prefer explicit UAC2 RAW_DATA (bmFormats & 0x80000000) with 32-bit subslot
        for (const auto& a : info_.altSettings) {
            if (a.epOutAddr != 0 && a.isRawDsd && a.subslotBytes == 4) {
                chosen = &a; break;
            }
        }
        // 2. Fallback: any RAW_DATA alt setting
        if (!chosen) {
            for (const auto& a : info_.altSettings) {
                if (a.epOutAddr != 0 && a.isRawDsd) { chosen = &a; break; }
            }
        }
        // 3. Fallback: auto-switch to DoP if DAC only exposes PCM endpoints
        if (!chosen) {
            LOGW("No explicit UAC2 RAW_DATA AltSetting found; falling back to DoP v1.1 on 32-bit PCM");
            wireFmt_ = UsbDsdWireFormat::DoP_v11;
        }
    }

    if (wireFmt_ == UsbDsdWireFormat::DoP_v11) {
        for (const auto& a : info_.altSettings) {
            if (a.epOutAddr != 0 && a.isPcm && a.subslotBytes >= 3 && a.bitResolution >= 24) {
                if (!chosen || a.subslotBytes > chosen->subslotBytes) chosen = &a;
            }
        }
    }

    if (!chosen) {
        if (errOut) *errOut = "外置解码器不支持当前 DSD 模式（未找到匹配的 AltSetting）";
        return false;
    }
    activeAlt_ = *chosen;

    // Compute USB wire slot rate
    if (wireFmt_ == UsbDsdWireFormat::DoP_v11) {
        // DoP carries 16 DSD bits per PCM frame -> rate = dsdBitRate / 16
        usbSlotRateHz_ = dsdBitRate / 16u;
    } else {
        // Native DSD carries (subslotBytes * 8) DSD bits per USB frame (usually 32 -> /32)
        const uint32_t bitsPerSlot = (uint32_t)(activeAlt_.subslotBytes > 0 ? activeAlt_.subslotBytes * 8 : 32);
        usbSlotRateHz_ = dsdBitRate / bitsPerSlot;
    }
    bytesPerFrame_ = activeAlt_.channels * activeAlt_.subslotBytes;

    // 1. Switch USB interface alternate setting via usbdevfs
    struct usbdevfs_setinterface setif {};
    setif.interface  = (unsigned int)activeAlt_.ifaceNum;
    setif.altsetting = (unsigned int)activeAlt_.altSetting;
    if (ioctl(usbFd_, USBDEVFS_SETINTERFACE, &setif) < 0) {
        if (errOut) *errOut = std::string("切换 USB AltSetting 失败: ") + strerror(errno);
        return false;
    }

    // 2. Configure UAC2 clock source or UAC1 endpoint sample rate
    bool rateOk = false;
    if (info_.isUac2 && info_.clockSourceId > 0) {
        rateOk = setUac2SampleRate(info_.controlIface, info_.clockSourceId, usbSlotRateHz_);
    } else {
        rateOk = setUac1EndpointRate(activeAlt_.epOutAddr, usbSlotRateHz_);
    }
    if (!rateOk) {
        LOGW("Clock SET_CUR returned error for %u Hz (some DACs auto-lock; continuing)", usbSlotRateHz_);
    }

    // 3. Initialize 4 MiB wire ring buffer + 120 ms pre-buffering threshold
    {
        std::lock_guard<std::mutex> lk(ringMu_);
        ring_.assign(4u << 20, 0x69);
        rHead_ = rTail_ = rCount_ = 0;
        const size_t bytesPerSec = (size_t)usbSlotRateHz_ * (size_t)bytesPerFrame_;
        prebufTarget_ = std::min((size_t)(1u << 20), std::max<size_t>(65536u, (bytesPerSec * 120u) / 1000u));
        primed_ = false;
    }

    bytesSent_.store(0);
    underruns_.store(0);
    running_.store(true);

    const char* fmtStr = (wireFmt_ == UsbDsdWireFormat::NativeU32BE) ? "Native DSD_U32_BE"
                       : (wireFmt_ == UsbDsdWireFormat::NativeU32LE) ? "Native DSD_U32_LE"
                       : "DoP v1.1";
    std::ostringstream ss;
    ss << fmtStr << " | DSD" << dsdMult << " (" << usbSlotRateHz_ << " Hz slot)"
       << " | IF#" << activeAlt_.ifaceNum << " Alt=" << activeAlt_.altSetting
       << " EP=0x" << std::hex << activeAlt_.epOutAddr;
    activeInfo_ = ss.str();
    LOGI("USB DSD stream started: %s", activeInfo_.c_str());

    isoThread_ = std::thread(&UsbNativeDsdOut::isoLoop, this);
    return true;
}

void UsbNativeDsdOut::pushDsd(const uint8_t* left, const uint8_t* right, size_t bytesPerCh) {
    if (!running_.load() || !left || !right || bytesPerCh == 0) return;

    wireTmp_.clear();
    if (wireFmt_ == UsbDsdWireFormat::NativeU32BE || wireFmt_ == UsbDsdWireFormat::NativeU32LE) {
        const size_t groups = bytesPerCh / 4;
        wireTmp_.resize(groups * 8);
        const bool isBE = (wireFmt_ == UsbDsdWireFormat::NativeU32BE);
        uint8_t* __restrict dstAll = wireTmp_.data();
        if (inputMsbFirst_) {
            if (isBE) {
                for (size_t g = 0; g < groups; ++g) {
                    const uint8_t* lp = left + (g << 2);
                    const uint8_t* rp = right + (g << 2);
                    uint8_t* dst = dstAll + (g << 3);
                    dst[0] = lp[3]; dst[1] = lp[2]; dst[2] = lp[1]; dst[3] = lp[0];
                    dst[4] = rp[3]; dst[5] = rp[2]; dst[6] = rp[1]; dst[7] = rp[0];
                }
            } else {
                for (size_t g = 0; g < groups; ++g) {
                    const uint8_t* lp = left + (g << 2);
                    const uint8_t* rp = right + (g << 2);
                    uint8_t* dst = dstAll + (g << 3);
                    std::memcpy(dst, lp, 4);
                    std::memcpy(dst + 4, rp, 4);
                }
            }
        } else {
            for (size_t g = 0; g < groups; ++g) {
                const uint8_t* lp = left + (g << 2);
                const uint8_t* rp = right + (g << 2);
                uint8_t* dst = dstAll + (g << 3);
                uint8_t lb[4] = { bitrev8(lp[0]), bitrev8(lp[1]), bitrev8(lp[2]), bitrev8(lp[3]) };
                uint8_t rb[4] = { bitrev8(rp[0]), bitrev8(rp[1]), bitrev8(rp[2]), bitrev8(rp[3]) };
                if (isBE) {
                    dst[0] = lb[3]; dst[1] = lb[2]; dst[2] = lb[1]; dst[3] = lb[0];
                    dst[4] = rb[3]; dst[5] = rb[2]; dst[6] = rb[1]; dst[7] = rb[0];
                } else {
                    std::memcpy(dst, lb, 4);
                    std::memcpy(dst + 4, rb, 4);
                }
            }
        }
    } else {
        const size_t groups = bytesPerCh / 2;
        const int sb = activeAlt_.subslotBytes;
        wireTmp_.resize(groups * 2 * (size_t)sb, 0);
        for (size_t g = 0; g < groups; ++g) {
            const uint8_t mk = dopMarker_;
            dopMarker_ = (dopMarker_ == 0x05) ? 0xFA : 0x05;
            uint8_t l0 = inputMsbFirst_ ? left[g * 2]     : bitrev8(left[g * 2]);
            uint8_t l1 = inputMsbFirst_ ? left[g * 2 + 1] : bitrev8(left[g * 2 + 1]);
            uint8_t r0 = inputMsbFirst_ ? right[g * 2]     : bitrev8(right[g * 2]);
            uint8_t r1 = inputMsbFirst_ ? right[g * 2 + 1] : bitrev8(right[g * 2 + 1]);
            uint8_t* dst = wireTmp_.data() + g * 2 * (size_t)sb;
            if (sb == 4) {
                dst[0] = 0x00; dst[1] = l1; dst[2] = l0; dst[3] = mk;
                dst[4] = 0x00; dst[5] = r1; dst[6] = r0; dst[7] = mk;
            } else {
                dst[0] = l1; dst[1] = l0; dst[2] = mk;
                dst[3] = r1; dst[4] = r0; dst[5] = mk;
            }
        }
    }

    const size_t n = wireTmp_.size();
    if (n == 0) return;

    // Fast two-segment memcpy under lock (< 2 us!) instead of byte-by-byte loop
    std::lock_guard<std::mutex> lk(ringMu_);
    const size_t cap = ring_.size();
    const uint8_t* src = wireTmp_.data();
    size_t toWrite = n;
    if (toWrite > cap) {
        src += (toWrite - cap);
        toWrite = cap;
    }
    const size_t freeSpace = cap - rCount_;
    if (toWrite > freeSpace) {
        // Drop oldest whole frames on overflow
        size_t drop = toWrite - freeSpace;
        drop = ((drop + (size_t)bytesPerFrame_ - 1) / (size_t)bytesPerFrame_) * (size_t)bytesPerFrame_;
        if (drop > rCount_) drop = rCount_;
        rHead_ = (rHead_ + drop) % cap;
        rCount_ -= drop;
    }
    const size_t first = std::min(toWrite, cap - rTail_);
    std::memcpy(ring_.data() + rTail_, src, first);
    if (toWrite > first) {
        std::memcpy(ring_.data(), src + first, toWrite - first);
    }
    rTail_ = (rTail_ + toWrite) % cap;
    rCount_ += toWrite;
    if (!primed_ && rCount_ >= prebufTarget_) {
        primed_ = true;
    }
}

size_t UsbNativeDsdOut::bufferedBytes() const {
    std::lock_guard<std::mutex> lk(ringMu_);
    return rCount_;
}

void UsbNativeDsdOut::isoLoop() {
    // Elevate USB ISO thread to urgent real-time audio priority
    setpriority(PRIO_PROCESS, 0, -19);

    const int intervalShift = (activeAlt_.epOutInterval >= 1 && activeAlt_.epOutInterval <= 4)
                            ? (activeAlt_.epOutInterval - 1) : 0;
    const uint32_t pktsPerSec = info_.isUac2 ? (8000u >> intervalShift) : 1000u;

    constexpr int kNumUrbs = 16;   // 16 in-flight URBs = 16 ms hardware queue for zero jitter
    constexpr int kPktsPerUrb = 8;
    const size_t maxPktBytes = (activeAlt_.epOutMaxPkt > 0) ? (size_t)activeAlt_.epOutMaxPkt : 1024u;
    const size_t urbBufSize = kPktsPerUrb * maxPktBytes;

    // Allocate raw usbdevfs_urb structs with trailing iso_frame_desc[kPktsPerUrb]
    const size_t urbStructSz = sizeof(struct usbdevfs_urb) + kPktsPerUrb * sizeof(struct usbdevfs_iso_packet_desc);
    std::vector<std::vector<uint8_t>> urbMem(kNumUrbs, std::vector<uint8_t>(urbStructSz, 0));
    std::vector<std::vector<uint8_t>> dataBufs(kNumUrbs, std::vector<uint8_t>(urbBufSize, 0x69));

    uint64_t fracAcc = 0;

    auto fillAndSubmit = [&](int idx) -> bool {
        auto* urb = reinterpret_cast<struct usbdevfs_urb*>(urbMem[(size_t)idx].data());
        std::memset(urb, 0, urbStructSz);
        urb->type = USBDEVFS_URB_TYPE_ISO;
        urb->endpoint = (unsigned char)activeAlt_.epOutAddr;
        urb->flags = USBDEVFS_URB_ISO_ASAP;
        urb->buffer = dataBufs[(size_t)idx].data();
        urb->number_of_packets = kPktsPerUrb;
        urb->usercontext = (void*)(intptr_t)idx;

        size_t totalBytes = 0;
        for (int p = 0; p < kPktsPerUrb; ++p) {
            fracAcc += usbSlotRateHz_;
            uint32_t framesThisPkt = (uint32_t)(fracAcc / pktsPerSec);
            fracAcc %= pktsPerSec;
            size_t pktBytes = (size_t)framesThisPkt * (size_t)bytesPerFrame_;
            if (pktBytes > maxPktBytes) pktBytes = (maxPktBytes / (size_t)bytesPerFrame_) * (size_t)bytesPerFrame_;
            urb->iso_frame_desc[p].length = (unsigned int)pktBytes;
            totalBytes += pktBytes;
        }
        urb->buffer_length = (int)totalBytes;

        // Pull from ring buffer once pre-buffer is primed, otherwise emit click-free 0x69 silence
        uint8_t* dst = dataBufs[(size_t)idx].data();
        size_t copied = 0;
        {
            std::lock_guard<std::mutex> lk(ringMu_);
            if (primed_) {
                const size_t cap = ring_.size();
                // Always consume whole frames to keep L/R channel alignment intact!
                const size_t availAligned = (rCount_ / (size_t)bytesPerFrame_) * (size_t)bytesPerFrame_;
                const size_t take = std::min(totalBytes, availAligned);
                if (take > 0) {
                    const size_t first = std::min(take, cap - rHead_);
                    std::memcpy(dst, ring_.data() + rHead_, first);
                    if (take > first) {
                        std::memcpy(dst + first, ring_.data(), take - first);
                    }
                    rHead_ = (rHead_ + take) % cap;
                    rCount_ -= take;
                    copied = take;
                } else {
                    // Buffer drained completely -> re-prime smoothly instead of rapid stutter
                    primed_ = false;
                }
            }
        }
        if (copied < totalBytes) {
            std::memset(dst + copied, 0x69, totalBytes - copied);
            if (copied == 0) underruns_.fetch_add(1);
        }

        if (ioctl(usbFd_, USBDEVFS_SUBMITURB, urb) < 0) {
            LOGE("USBDEVFS_SUBMITURB failed: errno=%d (%s)", errno, strerror(errno));
            return false;
        }
        return true;
    };

    int inFlight = 0;
    for (int i = 0; i < kNumUrbs; ++i) {
        if (fillAndSubmit(i)) ++inFlight;
        else break;
    }

    while (running_.load() && inFlight > 0) {
        struct usbdevfs_urb* reaped = nullptr;
        int r = ioctl(usbFd_, USBDEVFS_REAPURB, &reaped);
        if (r < 0) {
            if (errno == EINTR) continue;
            LOGE("USBDEVFS_REAPURB error: errno=%d (%s)", errno, strerror(errno));
            break;
        }
        --inFlight;
        if (!reaped) continue;
        bytesSent_.fetch_add((uint64_t)reaped->buffer_length);
        int idx = (int)(intptr_t)reaped->usercontext;
        if (running_.load() && idx >= 0 && idx < kNumUrbs) {
            if (fillAndSubmit(idx)) ++inFlight;
        }
    }

    // Discard any remaining URBs cleanly on shutdown
    for (int i = 0; i < kNumUrbs; ++i) {
        auto* urb = reinterpret_cast<struct usbdevfs_urb*>(urbMem[(size_t)i].data());
        ioctl(usbFd_, USBDEVFS_DISCARDURB, urb);
    }
    while (inFlight > 0) {
        struct usbdevfs_urb* reaped = nullptr;
        if (ioctl(usbFd_, USBDEVFS_REAPURBNDELAY, &reaped) < 0) break;
        --inFlight;
    }

    // Reset interface back to AltSetting 0 (idle) to release USB bandwidth cleanly
    struct usbdevfs_setinterface resetIf {};
    resetIf.interface  = (unsigned int)activeAlt_.ifaceNum;
    resetIf.altsetting = 0;
    ioctl(usbFd_, USBDEVFS_SETINTERFACE, &resetIf);
    LOGI("USB DSD ISO thread exited cleanly");
}

void UsbNativeDsdOut::stop() {
    running_.store(false);
    if (isoThread_.joinable()) {
        isoThread_.join();
    }
    usbFd_ = -1;
}
