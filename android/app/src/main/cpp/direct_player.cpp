#include "direct_player.h"
#include "realtime_dsp.h"

#include <android/log.h>
#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstring>
#include <sstream>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#include <vector>

#define DLOGI(...) __android_log_print(ANDROID_LOG_INFO, "AllToDSD-Direct", __VA_ARGS__)
#define DLOGE(...) __android_log_print(ANDROID_LOG_ERROR, "AllToDSD-Direct", __VA_ARGS__)

namespace {

static inline uint16_t rd16(const uint8_t* p) { return (uint16_t)(p[0] | (p[1] << 8)); }
static inline uint32_t rd32(const uint8_t* p) {
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}

// Streaming MSB-first FLAC bit reader over mmap'd memory (zero copy, zero Android MediaCodec)
struct FlacBR {
    const uint8_t* p = nullptr;
    const uint8_t* e = nullptr;
    uint64_t acc = 0;
    int nbits = 0;
    bool bad = false;

    inline void refill() { while (nbits <= 56 && p < e) { acc = (acc << 8) | *p++; nbits += 8; } }
    inline uint32_t u(int n) {
        if (n <= 0) return 0;
        if (nbits < n) refill();
        if (nbits < n) { bad = true; return 0; }
        nbits -= n;
        uint64_t mask = (n >= 32) ? 0xFFFFFFFFull : ((1ull << n) - 1);
        return (uint32_t)((acc >> nbits) & mask);
    }
    inline uint64_t u64(int n) {
        if (n <= 32) return u(n);
        uint64_t hi = u(n - 32);
        return (hi << 32) | u(32);
    }
    inline int64_t s(int n) {
        if (n == 0) return 0;
        uint64_t v = u64(n);
        if (v & (1ull << (n - 1))) v |= ~((1ull << n) - 1);
        return (int64_t)v;
    }
    inline int64_t unary() {
        int64_t c = 0;
        for (;;) {
            if (nbits == 0) refill();
            if (nbits == 0) { bad = true; return c; }
            nbits--;
            if ((acc >> nbits) & 1) return c;
            c++;
            if (c > (1 << 24)) { bad = true; return c; }
        }
    }
    void utf8Number(uint64_t& val) {
        uint32_t x = u(8);
        if ((x & 0x80) == 0) { val = x; return; }
        int extra = 0; uint64_t v = 0;
        if      ((x & 0xE0) == 0xC0) { extra = 1; v = x & 0x1F; }
        else if ((x & 0xF0) == 0xE0) { extra = 2; v = x & 0x0F; }
        else if ((x & 0xF8) == 0xF0) { extra = 3; v = x & 0x07; }
        else if ((x & 0xFC) == 0xF8) { extra = 4; v = x & 0x03; }
        else if ((x & 0xFE) == 0xFC) { extra = 5; v = x & 0x01; }
        else if (x == 0xFE)          { extra = 6; v = 0; }
        else { bad = true; val = 0; return; }
        for (int i = 0; i < extra; ++i) {
            uint32_t c = u(8);
            if ((c & 0xC0) != 0x80) { bad = true; val = 0; return; }
            v = (v << 6) | (c & 0x3F);
        }
        val = v;
    }
};

static const int kSampleRateTable[16] = {
    0, 88200, 176400, 192000, 8000, 16000, 22050, 24000, 32000, 44100, 48000, 96000, 0, 0, 0, 0
};
static const int kBlocksizeTable[16] = {
    0, 192, 576, 1152, 2304, 4608, 0, 0, 256, 512, 1024, 2048, 4096, 8192, 16384, 32768
};

struct FlacMeta {
    bool ok = false;
    size_t audioOffset = 0;
    uint32_t rate = 44100;
    int channels = 2;
    int bps = 16;
    uint32_t maxBlock = 4096;
    uint64_t totalSamples = 0;
};

static bool findFlacStart(const uint8_t* data, size_t size, size_t& startOut) {
    size_t start = 0;
    if (size >= 10 && std::memcmp(data, "ID3", 3) == 0) {
        uint32_t sz = ((uint32_t)(data[6] & 0x7F) << 21) | ((uint32_t)(data[7] & 0x7F) << 14) |
                      ((uint32_t)(data[8] & 0x7F) << 7)  | (uint32_t)(data[9] & 0x7F);
        start = 10 + sz;
        if (start + 4 > size) return false;
    }
    if (start + 4 <= size && std::memcmp(data + start, "fLaC", 4) == 0) {
        startOut = start; return true;
    }
    const size_t limit = std::min(size, (size_t)(1u << 20));
    for (size_t i = start; i + 4 <= limit; ++i) {
        if (std::memcmp(data + i, "fLaC", 4) == 0) { startOut = i; return true; }
    }
    return false;
}

static FlacMeta parseFlacMeta(const uint8_t* data, size_t size, size_t flacStart) {
    FlacMeta m;
    size_t pos = flacStart + 4;
    for (;;) {
        if (pos + 4 > size) return m;
        uint8_t last = data[pos] & 0x80;
        int type = data[pos] & 0x7F;
        uint32_t len = ((uint32_t)data[pos + 1] << 16) | ((uint32_t)data[pos + 2] << 8) | data[pos + 3];
        size_t body = pos + 4;
        if (body + len > size) return m;
        if (type == 0 && len >= 34) {
            const uint8_t* p = data + body;
            m.maxBlock = ((uint32_t)p[2] << 8) | p[3];
            m.rate = ((uint32_t)p[10] << 12) | ((uint32_t)p[11] << 4) | (p[12] >> 4);
            m.channels = (int)((p[12] >> 1) & 0x07) + 1;
            m.bps = (int)(((p[12] & 1) << 4) | (p[13] >> 4)) + 1;
            m.totalSamples = ((uint64_t)(p[13] & 0x0F) << 32) | ((uint64_t)p[14] << 24) |
                             ((uint64_t)p[15] << 16) | ((uint64_t)p[16] << 8) | p[17];
            if (!m.rate) m.rate = 44100;
            m.ok = true;
        }
        pos = body + len;
        if (last) break;
    }
    m.audioOffset = pos;
    return m;
}

struct WavMeta {
    bool ok = false;
    int fmt = 0;
    int channels = 2;
    int rate = 44100;
    int bits = 16;
    size_t dataOffset = 0;
    size_t dataLen = 0;
    uint64_t totalFrames = 0;
};

static WavMeta parseWavMeta(const uint8_t* data, size_t size) {
    WavMeta m;
    if (size < 44 || std::memcmp(data, "RIFF", 4) != 0 || std::memcmp(data + 8, "WAVE", 4) != 0)
        return m;
    size_t pos = 12;
    while (pos + 8 <= size) {
        uint32_t sz = rd32(data + pos + 4);
        size_t body = pos + 8;
        if (body > size) break;
        if (std::memcmp(data + pos, "fmt ", 4) == 0 && body + 16 <= size) {
            m.fmt      = rd16(data + body);
            m.channels = rd16(data + body + 2);
            m.rate     = (int)rd32(data + body + 4);
            m.bits     = rd16(data + body + 14);
            if (m.fmt == 0xFFFE && body + 26 <= size) m.fmt = rd16(data + body + 24);
        } else if (std::memcmp(data + pos, "data", 4) == 0) {
            m.dataOffset = body;
            m.dataLen = std::min((size_t)sz, size - body);
        }
        pos = body + sz + (sz & 1u);
    }
    if (m.dataOffset > 0 && m.channels > 0 && m.rate > 0 && m.bits > 0 && (m.bits & 7) == 0) {
        size_t frameBytes = (size_t)(m.bits / 8) * (size_t)m.channels;
        m.totalFrames = m.dataLen / frameBytes;
        m.ok = m.totalFrames > 0;
    }
    return m;
}

} // namespace

bool DirectUsbPlayer::start(
    int fileFd, int usbFd, const uint8_t* rawDesc, size_t descLen,
    int dsdMult, int jm21Mode, bool useJm21, UsbDsdWireFormat wireFmt,
    std::string* errOut)
{
    stop();

    ownedFileFd_ = dup(fileFd);
    if (ownedFileFd_ < 0) {
        if (errOut) *errOut = "无法复制音频文件描述符";
        return false;
    }

    struct stat st {};
    if (fstat(ownedFileFd_, &st) < 0 || st.st_size < 44) {
        close(ownedFileFd_); ownedFileFd_ = -1;
        if (errOut) *errOut = "音频文件无效或为空";
        return false;
    }

    mapSize_ = (size_t)st.st_size;
    mapPtr_ = mmap(nullptr, mapSize_, PROT_READ, MAP_PRIVATE, ownedFileFd_, 0);
    if (mapPtr_ == MAP_FAILED) {
        mapPtr_ = nullptr;
        close(ownedFileFd_); ownedFileFd_ = -1;
        if (errOut) *errOut = "mmap 映射无损音频文件失败";
        return false;
    }

    const auto* bytes = reinterpret_cast<const uint8_t*>(mapPtr_);
    size_t flacStart = 0;
    bool isFlac = findFlacStart(bytes, mapSize_, flacStart);
    WavMeta wm;
    FlacMeta fm;

    if (isFlac) {
        fm = parseFlacMeta(bytes, mapSize_, flacStart);
        if (!fm.ok) {
            stop();
            if (errOut) *errOut = "FLAC 元数据解析失败";
            return false;
        }
        srcCodec_ = "FLAC";
        srcRate_ = (int)fm.rate;
        srcBits_ = fm.bps;
        srcCh_ = fm.channels;
        totalFrames_.store(fm.totalSamples);
    } else {
        wm = parseWavMeta(bytes, mapSize_);
        if (!wm.ok) {
            stop();
            if (errOut) *errOut = "零 SRC 直通播放仅原生支持无损 FLAC / WAV 文件（其他格式请使用离线转换或全局接管）";
            return false;
        }
        srcCodec_ = (wm.fmt == 3) ? "WAV-Float" : "WAV-PCM";
        srcRate_ = wm.rate;
        srcBits_ = wm.bits;
        srcCh_ = wm.channels;
        totalFrames_.store(wm.totalFrames);
    }

    // Start exclusive USB UAC2 Native DSD output
    if (!usbOut_.start(usbFd, rawDesc, descLen, dsdMult, wireFmt, useJm21, errOut)) {
        stop();
        return false;
    }

    playedFrames_.store(0);
    paused_.store(false);
    running_.store(true);

    std::ostringstream ss;
    ss << srcCodec_ << " " << srcBits_ << "-bit / " << srcRate_ << " Hz (" << srcCh_
       << "ch) [零系统SRC直通]\n→ " << usbOut_.activeInfo();
    activeSummary_ = ss.str();
    DLOGI("Direct USB DSD started: %s", activeSummary_.c_str());

    if (isFlac) {
        playThread_ = std::thread(&DirectUsbPlayer::playFlacLoop, this,
                                  bytes, mapSize_, flacStart, dsdMult, jm21Mode, useJm21, wireFmt);
    } else {
        playThread_ = std::thread(&DirectUsbPlayer::playWavLoop, this,
                                  bytes, mapSize_, dsdMult, jm21Mode, useJm21, wireFmt);
    }
    return true;
}

void DirectUsbPlayer::playWavLoop(
    const uint8_t* data, size_t size,
    int dsdMult, int jm21Mode, bool useJm21, UsbDsdWireFormat)
{
    WavMeta wm = parseWavMeta(data, size);
    RealtimeDsdEngine dsp;
    dsp.init(wm.rate, wm.channels, dsdMult, jm21Mode, useJm21);

    const size_t bps = (size_t)(wm.bits / 8);
    const size_t frameBytes = bps * (size_t)wm.channels;
    const double norm = (wm.fmt == 3) ? 1.0 : std::pow(2.0, -(wm.bits - 1));
    const size_t chunkFrames = 2048;

    std::vector<double> pcm(chunkFrames * (size_t)wm.channels);
    std::vector<uint8_t> outL, outR;

    size_t pos = wm.dataOffset;
    const size_t end = wm.dataOffset + wm.dataLen;

    while (running_.load() && pos + frameBytes <= end) {
        while (running_.load() && paused_.load()) {
            std::this_thread::sleep_for(std::chrono::milliseconds(15));
        }
        // Backpressure: keep ~1 MiB buffered in USB ring (~0.35s @ DSD256)
        while (running_.load() && usbOut_.bufferedBytes() > (1u << 20)) {
            std::this_thread::sleep_for(std::chrono::milliseconds(8));
        }
        if (!running_.load()) break;

        size_t availFrames = (end - pos) / frameBytes;
        size_t take = std::min(chunkFrames, availFrames);
        size_t nSamples = take * (size_t)wm.channels;

        for (size_t i = 0; i < nSamples; ++i) {
            const uint8_t* p = data + pos + i * bps;
            double v = 0.0;
            if (wm.fmt == 3) {
                if (wm.bits == 32) { float fv; std::memcpy(&fv, p, 4); v = fv; }
                else if (wm.bits == 64) { std::memcpy(&v, p, 8); }
            } else if (wm.bits == 8) {
                v = ((int)p[0] - 128) * norm;
            } else if (wm.bits == 16) {
                int16_t sv; std::memcpy(&sv, p, 2); v = (double)sv * norm;
            } else if (wm.bits == 24) {
                int32_t iv = (int32_t)((uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16));
                if (iv & 0x800000) iv |= ~0xFFFFFF;
                v = (double)iv * norm;
            } else if (wm.bits == 32) {
                int32_t iv; std::memcpy(&iv, p, 4); v = (double)iv * norm;
            }
            pcm[i] = v;
        }
        pos += take * frameBytes;

        size_t bytesPerCh = dsp.processDouble(pcm.data(), take, outL, outR);
        if (bytesPerCh > 0) usbOut_.pushDsd(outL.data(), outR.data(), bytesPerCh);
        playedFrames_.fetch_add(take);
    }

    // Let remaining buffered audio drain smoothly
    while (running_.load() && usbOut_.bufferedBytes() > 0) {
        std::this_thread::sleep_for(std::chrono::milliseconds(15));
    }
    running_.store(false);
}

void DirectUsbPlayer::playFlacLoop(
    const uint8_t* data, size_t size, size_t flacStart,
    int dsdMult, int jm21Mode, bool useJm21, UsbDsdWireFormat)
{
    FlacMeta fm = parseFlacMeta(data, size, flacStart);
    RealtimeDsdEngine dsp;
    dsp.init((int)fm.rate, fm.channels, dsdMult, jm21Mode, useJm21);

    const double norm = std::pow(2.0, -(fm.bps - 1));
    std::vector<int64_t> chbuf((size_t)std::max<uint32_t>(fm.maxBlock, 4096) + 64, 0);
    std::vector<int64_t> sub[8];
    for (int i = 0; i < 8; ++i) sub[i].resize(chbuf.size(), 0);
    int32_t lpc[32];
    std::vector<double> pcm;
    std::vector<uint8_t> outL, outR;

    FlacBR br;
    size_t pos = fm.audioOffset;

    auto readResidual = [&](int64_t* dst, int bs, int predOrder) -> bool {
        int method = (int)br.u(2);
        if (method > 1) return false;
        int pbits = (method == 0) ? 4 : 5;
        uint32_t esc = (method == 0) ? 15u : 31u;
        int porder = (int)br.u(4);
        if (porder > 15) return false;
        int nparts = 1 << porder;
        if (bs % nparts) return false;
        int idx = 0;
        for (int p = 0; p < nparts; ++p) {
            int cnt = bs / nparts - (p == 0 ? predOrder : 0);
            if (cnt < 0) return false;
            uint32_t param = br.u(pbits);
            if (param == esc) {
                int rb = (int)br.u(5);
                for (int i = 0; i < cnt; ++i) {
                    uint64_t r = rb ? br.u64(rb) : 0;
                    dst[idx++] = (int64_t)((r & 1) ? -(int64_t)(r >> 1) - 1 : (int64_t)(r >> 1));
                }
            } else {
                if (param > 31) return false;
                for (int i = 0; i < cnt; ++i) {
                    int64_t q = br.unary();
                    uint32_t rem = param ? br.u((int)param) : 0;
                    uint64_t v = ((uint64_t)q << param) | rem;
                    dst[idx++] = (int64_t)((v & 1) ? -(int64_t)(v >> 1) - 1 : (int64_t)(v >> 1));
                }
            }
            if (br.bad) return false;
        }
        return idx == bs - predOrder;
    };

    auto decodeSubframe = [&](int bps_, int bs) -> bool {
        int zero = (int)br.u(1);
        int type = (int)br.u(6);
        int wasted = 0;
        if (zero) { std::memset(chbuf.data(), 0, sizeof(int64_t) * (size_t)bs); return true; }
        if (br.u(1)) wasted = (int)br.unary() + 1;
        int effBits = bps_ - wasted;
        if (effBits <= 0) return false;
        if (type == 0) {
            int64_t v = br.s(effBits);
            for (int i = 0; i < bs; ++i) chbuf[i] = v;
        } else if (type == 1) {
            for (int i = 0; i < bs; ++i) chbuf[i] = br.s(effBits);
        } else if (type >= 8 && type <= 12) {
            int order = type - 8;
            for (int i = 0; i < order; ++i) chbuf[i] = br.s(effBits);
            if (!readResidual(chbuf.data() + order, bs, order)) return false;
            switch (order) {
            case 1: for (int i = 1; i < bs; ++i) chbuf[i] += chbuf[i - 1]; break;
            case 2: for (int i = 2; i < bs; ++i) chbuf[i] += 2 * chbuf[i - 1] - chbuf[i - 2]; break;
            case 3: for (int i = 3; i < bs; ++i) chbuf[i] += 3 * chbuf[i - 1] - 3 * chbuf[i - 2] + chbuf[i - 3]; break;
            case 4: for (int i = 4; i < bs; ++i) chbuf[i] += 4 * chbuf[i - 1] - 6 * chbuf[i - 2] + 4 * chbuf[i - 3] - chbuf[i - 4]; break;
            default: break;
            }
        } else if (type >= 32) {
            int order = (type & 31) + 1;
            if (order > 32) return false;
            for (int i = 0; i < order; ++i) chbuf[i] = br.s(effBits);
            int prec = (int)br.u(4) + 1;
            if (prec == 16) return false;
            int shift = (int)br.s(5);
            if (shift < 0) return false;
            for (int i = 0; i < order; ++i) lpc[i] = (int32_t)br.s(prec);
            if (!readResidual(chbuf.data() + order, bs, order)) return false;
            for (int i = order; i < bs; ++i) {
                int64_t sum = 0;
                for (int j = 0; j < order; ++j) sum += (int64_t)lpc[j] * chbuf[i - 1 - j];
                chbuf[i] += (sum >> shift);
            }
        } else return false;
        if (br.bad) return false;
        if (wasted) for (int i = 0; i < bs; ++i) chbuf[i] = (int64_t)((uint64_t)chbuf[i] << wasted);
        return true;
    };

    while (running_.load() && pos + 6 < size) {
        while (running_.load() && paused_.load()) {
            std::this_thread::sleep_for(std::chrono::milliseconds(15));
        }
        while (running_.load() && usbOut_.bufferedBytes() > (1u << 20)) {
            std::this_thread::sleep_for(std::chrono::milliseconds(8));
        }
        if (!running_.load()) break;

        // Locate frame sync 0xFFF8..0xFFF9
        if (!(data[pos] == 0xFF && (data[pos + 1] & 0xFC) == 0xF8)) {
            bool found = false;
            for (size_t k = pos + 1; k + 6 < size; ++k) {
                if (data[k] == 0xFF && (data[k + 1] & 0xFC) == 0xF8) { pos = k; found = true; break; }
            }
            if (!found) break;
        }

        br.p = data + pos; br.e = data + size; br.acc = 0; br.nbits = 0; br.bad = false;
        if (br.u(14) != 0x3FFE || br.u(1) != 0) { pos++; continue; }
        br.u(1); // variable blocksize
        int bsb = (int)br.u(4);
        int srb = (int)br.u(4);
        int ca  = (int)br.u(4);
        int ssz = (int)br.u(3);
        if (br.u(1) != 0) { pos++; continue; }
        uint64_t num = 0; br.utf8Number(num);

        uint32_t bs = 0;
        if (bsb == 0) bs = (uint32_t)num;
        else if (bsb == 6) bs = br.u(8) + 1;
        else if (bsb == 7) bs = br.u(16) + 1;
        else bs = (uint32_t)kBlocksizeTable[bsb];
        if (bs == 0 || bs > 65536) { pos++; continue; }

        if (srb == 12) br.u(8);
        else if (srb == 13 || srb == 14) br.u(16);
        int bpsHere = fm.bps;
        if (ssz == 1) bpsHere = 8; else if (ssz == 2) bpsHere = 12;
        else if (ssz == 4) bpsHere = 16; else if (ssz == 5) bpsHere = 20;
        else if (ssz == 6) bpsHere = 24; else if (ssz == 7) bpsHere = 32;
        br.u(8); // CRC-8
        if (br.bad) break;

        int ch = (ca < 8) ? ca + 1 : 2;
        if ((size_t)bs > chbuf.size()) {
            chbuf.resize((size_t)bs + 64, 0);
            for (int c = 0; c < ch; ++c) sub[c].resize(chbuf.size(), 0);
        }

        bool okSub = true;
        for (int c = 0; c < ch; ++c) {
            int subBps = bpsHere;
            if ((ca == 8 && c == 1) || (ca == 9 && c == 0) || (ca == 10 && c == 1)) subBps = bpsHere + 1;
            if (!decodeSubframe(subBps, (int)bs)) { okSub = false; break; }
            std::memcpy(sub[c].data(), chbuf.data(), (size_t)bs * sizeof(int64_t));
        }
        if (!okSub) { pos++; continue; }

        if (ca == 8) {
            for (uint32_t i = 0; i < bs; ++i) sub[1][i] = sub[0][i] - sub[1][i];
        } else if (ca == 9) {
            for (uint32_t i = 0; i < bs; ++i) sub[0][i] += sub[1][i];
        } else if (ca == 10) {
            for (uint32_t i = 0; i < bs; ++i) {
                int64_t side = sub[1][i];
                int64_t mid = (sub[0][i] << 1) | (side & 1);
                sub[0][i] = (mid + side) >> 1;
                sub[1][i] = (mid - side) >> 1;
            }
        }

        pcm.resize((size_t)bs * (size_t)ch);
        for (uint32_t i = 0; i < bs; ++i)
            for (int c = 0; c < ch; ++c)
                pcm[(size_t)i * (size_t)ch + (size_t)c] = (double)sub[c][i] * norm;

        size_t bytesPerCh = dsp.processDouble(pcm.data(), bs, outL, outR);
        if (bytesPerCh > 0) usbOut_.pushDsd(outL.data(), outR.data(), bytesPerCh);
        playedFrames_.fetch_add(bs);

        pos = (size_t)(br.p - data);
        if (br.nbits >= 8) pos -= (size_t)(br.nbits / 8);
        pos += 2; // CRC-16
    }

    while (running_.load() && usbOut_.bufferedBytes() > 0) {
        std::this_thread::sleep_for(std::chrono::milliseconds(15));
    }
    running_.store(false);
}

std::string DirectUsbPlayer::statsText() const {
    if (!running_.load()) return "已停止直通播放";
    uint64_t cur = playedFrames_.load();
    uint64_t tot = totalFrames_.load();
    int curSec = srcRate_ > 0 ? (int)(cur / (uint64_t)srcRate_) : 0;
    int totSec = srcRate_ > 0 ? (int)(tot / (uint64_t)srcRate_) : 0;
    double mb = (double)usbOut_.bytesSent() / 1048576.0;
    double bufKb = (double)usbOut_.bufferedBytes() / 1024.0;

    char tbuf[64];
    std::snprintf(tbuf, sizeof(tbuf), "%02d:%02d / %02d:%02d",
                  curSec / 60, curSec % 60, totSec / 60, totSec % 60);

    std::ostringstream ss;
    ss << (paused_.load() ? "⏸ 已暂停 | " : "▶ 直通播放中 | ") << tbuf << "\n"
       << activeSummary_ << "\n"
       << "已直出: " << (int)(mb * 100) / 100.0 << " MiB | 缓冲: " << (int)bufKb << " KiB";
    return ss.str();
}

void DirectUsbPlayer::stop() {
    running_.store(false);
    paused_.store(false);
    if (playThread_.joinable()) playThread_.join();
    usbOut_.stop();
    if (mapPtr_) { munmap(mapPtr_, mapSize_); mapPtr_ = nullptr; mapSize_ = 0; }
    if (ownedFileFd_ >= 0) { close(ownedFileFd_); ownedFileFd_ = -1; }
}
