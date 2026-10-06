// ---------------------------------------------------------------------------
// Minimal but complete FLAC decoder (subset-free: all subframe types, all
// block sizes, all channel assignments, rice/rice2 with escape codes,
// 8/16/24-bit and 32-bit streams, Vorbis comments -> PcmData::tags).
// ---------------------------------------------------------------------------
#include "flacdec.h"
#include "wpath.h"
#include <cstdlib>
#include <cstring>
#include <cmath>
#include <cctype>

namespace {

// Straightforward MSB-first bit reader -------------------------------------------------
struct BR {
    const uint8_t* p;
    const uint8_t* e;
    uint64_t acc = 0;
    int nbits = 0;
    bool bad = false;

    void begin(const uint8_t* d, size_t n) { p = d; e = d + n; acc = 0; nbits = 0; bad = false; }
    inline void refill() { while (nbits <= 56 && p < e) { acc = (acc << 8) | *p++; nbits += 8; } }
    inline uint32_t u(int n) {                       // 0 <= n <= 32, MSB first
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
    inline int64_t s(int n) {                        // signed, two's complement
        if (n == 0) return 0;
        uint64_t v = u64(n);
        if (v & (1ull << (n - 1))) v |= ~((1ull << n) - 1);
        return (int64_t)v;
    }
    inline bool eod() const { return nbits >= 64 || p >= e; }
    inline void align() { nbits = 0; acc = 0; }
    // unary: count zero bits until a 1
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
};

static inline int ilog2(uint32_t v) { int n = 0; while (v >>= 1) ++n; return n; }

struct FrameHeader {
    uint32_t blocksize = 0, rate = 0;
    int channels = 0, bps = 0, chAssign = 0;
    bool variable = false;
    uint64_t frameNumber = 0;
    uint64_t samplePos = 0;
    size_t   headStart = 0;   // offset of the sync code, for bit-reset
};

struct Decoder {
    std::vector<uint8_t> buf;
    BR br;
    uint32_t minBlock = 4096, maxBlock = 4096;
    uint32_t minFrame = 0, maxFrame = 0;
    int bps = 16, channels = 2;
    uint32_t rate = 44100;
    uint64_t totalSamples = 0;
    bool gotStreamInfo = false;
    std::map<std::string, std::string>* tags = nullptr;

    size_t   headStart = 0;
    uint32_t blocksize = 0;
    int      chAssign = 0;
    bool     variable = false;
    uint64_t frameNumber = 0;

    std::vector<double> out;
    std::string err;
    size_t offset = 0;          // position of the fLaC marker inside buf
    std::vector<int64_t> chbuf;
    std::vector<double> coefs;
    int32_t lpc[32];

    bool run(PcmData& o);
    bool readFrameHeader();
    bool decodeSubframe(int ch, int bps_, int blocksize);
    bool readResidual(int64_t* dst, int blocksize, int predOrder);
    void utf8Number(BR& b, uint64_t& val);
};

// UTF-8 coded number used for frame/sample numbers (and, in MD5, sample rate) --
void Decoder::utf8Number(BR& b, uint64_t& val) {
    uint32_t x = b.u(8);
    if ((x & 0x80) == 0) { val = x; return; }
    int extra;
    uint64_t v;
    // Test the longest patterns first: a 3-byte lead byte also satisfies
    // (x & 0xC0) == 0xC0, and the FLAC frame number switches from 2 to 3 bytes
    // UTF-8 at frame 2048.
    if      ((x & 0xE0) == 0xC0) { extra = 1; v = x & 0x1F; }
    else if ((x & 0xF0) == 0xE0) { extra = 2; v = x & 0x0F; }
    else if ((x & 0xF8) == 0xF0) { extra = 3; v = x & 0x07; }
    else if ((x & 0xFC) == 0xF8) { extra = 4; v = x & 0x03; }
    else if ((x & 0xFE) == 0xFC) { extra = 5; v = x & 0x01; }
    else if (x == 0xFE)           { extra = 6; v = 0; }
    else { b.bad = true; val = 0; return; }
    for (int i = 0; i < extra; ++i) {
        uint32_t c = b.u(8);
        if ((c & 0xC0) != 0x80) { b.bad = true; val = 0; return; }
        v = (v << 6) | (c & 0x3F);
    }
    val = v;
}

static const int kBitDepthTable[16] = { 0, 8, 12, 0, 16, 20, 24, 32, 0, 0, 0, 0, 0, 0, 0, 0 };
static const int kSampleRateTable[16] = {
    0, 88200, 176400, 192000, 8000, 16000, 22050, 24000, 32000, 44100, 48000, 96000,
    0, 0, 0, 0
};
static const int kBlocksizeTable[16] = {
    0, 192, 576, 1152, 2304, 4608, 0, 0, 256, 512, 1024, 2048, 4096, 8192, 16384, 32768
};

bool Decoder::readFrameHeader() {
    // resync: we start at headStart
    br.p = buf.data() + headStart; br.e = buf.data() + buf.size();
    br.acc = 0; br.nbits = 0; br.bad = false;

    uint32_t sync = br.u(14);
    if (sync != 0x3FFE) return false;
    if (br.u(1) != 0) return false;             // reserved
    bool variable = br.u(1) != 0;
    int bsb = (int)br.u(4);
    int srb = (int)br.u(4);
    int ca = (int)br.u(4);
    int ssz = (int)br.u(3);
    if (br.u(1) != 0) return false;             // reserved
    uint64_t num = 0;
    utf8Number(br, num);

    uint32_t bs;
    if (bsb == 0) bs = (uint32_t)num;                       // variable blocksize: frame number
    else if (bsb == 1) bs = 192;
    else if (bsb == 2) bs = 576;
    else if (bsb == 3) bs = 1152;
    else if (bsb == 4) bs = 2304;
    else if (bsb == 5) bs = 4608;
    else if (bsb == 6) bs = br.u(8) + 1;
    else if (bsb == 7) bs = br.u(16) + 1;
    else bs = (uint32_t)kBlocksizeTable[bsb];
    if (bs == 0) return false;

    uint32_t sr;
    if (srb == 0) sr = rate;
    else if (srb == 12) sr = br.u(8) * 1000u;
    else if (srb == 13) sr = br.u(16);
    else if (srb == 14) sr = br.u(16) * 10u;
    else sr = (uint32_t)kSampleRateTable[srb];
    if (sr == 0) return false;

    int bpsHere;
    if (ssz == 0) bpsHere = bps;
    else if (ssz == 1) bpsHere = 8;
    else if (ssz == 2) bpsHere = 12;
    else if (ssz == 4) bpsHere = 16;
    else if (ssz == 5) bpsHere = 20;
    else if (ssz == 6) bpsHere = 24;
    else if (ssz == 7) bpsHere = 32;
    else return false;

    br.u(8);                                      // CRC-8 of header

    chAssign = ca;
    channels = (ca < 8) ? ca + 1 : 2;
    blocksize = bs; rate = sr; bps = bpsHere; variable = variable;
    frameNumber = num;
    return !br.bad;
}

bool Decoder::readResidual(int64_t* dst, int blocksize, int predOrder) {
    int method = (int)br.u(2);
    if (method > 1) { err = "residual coding method " + std::to_string(method); return false; }
    int pbits = (method == 0) ? 4 : 5;
    uint32_t esc = (method == 0) ? 15u : 31u;
    int porder = (int)br.u(4);
    int nparts = 1 << porder;
    if (porder > 15) { err = "partition order out of range"; return false; }
    if (blocksize % nparts) { err = "blocksize " + std::to_string(blocksize) + " not divisible by " + std::to_string(nparts) + " partitions"; return false; }

    int idx = 0;
    for (int p = 0; p < nparts; ++p) {
        int cnt = blocksize / nparts;
        if (p == 0) cnt -= predOrder;
        if (cnt < 0) { err = "partition 0 shorter than the predictor order"; return false; }
        uint32_t param = br.u(pbits);
        if (param == esc) {
            int rb = (int)br.u(5);
            for (int i = 0; i < cnt; ++i) {
                uint64_t r = rb ? br.u64(rb) : 0;
                dst[idx++] = (int64_t)((r & 1) ? -(int64_t)(r >> 1) - 1 : (int64_t)(r >> 1));
            }
        } else {
            if (param > 31) { err = "rice parameter out of range"; return false; }
            for (int i = 0; i < cnt; ++i) {
                int64_t q = br.unary();
                uint32_t rem = param ? br.u((int)param) : 0;
                uint64_t v = ((uint64_t)q << param) | rem;
                dst[idx++] = (int64_t)((v & 1) ? -(int64_t)(v >> 1) - 1 : (int64_t)(v >> 1));
            }
        }
        if (br.bad) { err = "out of data in residual"; return false; }
    }
    if (idx != blocksize - predOrder) { err = "residual length mismatch"; return false; }
    return true;
}

bool Decoder::decodeSubframe(int ch, int bps_, int blocksize) {
    char tag[64];
    std::snprintf(tag, sizeof tag, "subframe ch%d type-raw", ch);
    int zero = (int)br.u(1);
    int type = (int)br.u(6);
    int wasted = 0;
    if (zero) {
        std::memset(chbuf.data(), 0, sizeof(int64_t) * (size_t)blocksize);
        return true;
    }
    if (br.u(1)) wasted = (int)br.unary() + 1;      // wasted bits flag + unary
    int effBits = bps_ - wasted;
    if (effBits <= 0) { err = std::string(tag) + ": wasted bits exceed sample size"; return false; }

    if (type == 0) {                                  // CONSTANT
        int64_t v = br.s(effBits);
        for (int i = 0; i < blocksize; ++i) chbuf[i] = v;
    } else if (type == 1) {                           // VERBATIM
        for (int i = 0; i < blocksize; ++i) chbuf[i] = br.s(effBits);
    } else if (type >= 8 && type <= 12) {             // FIXED, order 0..4
        int order = type - 8;
        for (int i = 0; i < order; ++i) chbuf[i] = br.s(effBits);
        if (!readResidual(chbuf.data() + order, blocksize, order)) return false;
        switch (order) {
            case 0: break;
            case 1: for (int i = 1; i < blocksize; ++i) chbuf[i] += chbuf[i - 1]; break;
            case 2: for (int i = 2; i < blocksize; ++i) chbuf[i] += 2 * chbuf[i - 1] - chbuf[i - 2]; break;
            case 3: for (int i = 3; i < blocksize; ++i) chbuf[i] += 3 * chbuf[i - 1] - 3 * chbuf[i - 2] + chbuf[i - 3]; break;
            case 4: for (int i = 4; i < blocksize; ++i) chbuf[i] += 4 * chbuf[i - 1] - 6 * chbuf[i - 2] + 4 * chbuf[i - 3] - chbuf[i - 4]; break;
        }
    } else if (type >= 32) {                          // LPC, order = (type & 31) + 1
        int order = (type & 31) + 1;
        if (order > 32) return false;
        for (int i = 0; i < order; ++i) chbuf[i] = br.s(effBits);
        int prec = (int)br.u(4) + 1;                  // 4 bits + 1 (0b1111 -> 16 is invalid)
        if (prec == 16) { err = std::string(tag) + ": LPC precision 15 is reserved"; return false; }
        int shift = (int)br.s(5);
        if (shift < 0) { err = std::string(tag) + ": negative LPC order shift " + std::to_string(shift); return false; }
        for (int i = 0; i < order; ++i) lpc[i] = (int32_t)br.s(prec);
        if (!readResidual(chbuf.data() + order, blocksize, order)) return false;
        for (int i = order; i < blocksize; ++i) {
            int64_t sum = 0;
            for (int j = 0; j < order; ++j) sum += (int64_t)lpc[j] * chbuf[i - 1 - j];
            chbuf[i] += (sum >> shift);
        }
    } else { err = std::string(tag) + ": unsupported subframe type " + std::to_string(type); return false; }

    if (br.bad) { err = std::string(tag) + ": out of data"; return false; }
    if (wasted) for (int i = 0; i < blocksize; ++i) chbuf[i] = (int64_t)((uint64_t)chbuf[i] << wasted);
    (void)ch;
    return true;
}

bool Decoder::run(PcmData& o) {
    size_t pos = offset + 4;                           // after the fLaC marker
    // ---- metadata blocks ----
    for (;;) {
        if (pos + 4 > buf.size()) { std::fprintf(stderr, "flac: truncated metadata\n"); return false; }
        uint8_t last = buf[pos] & 0x80;
        int type = buf[pos] & 0x7F;
        uint32_t len = ((uint32_t)buf[pos + 1] << 16) | ((uint32_t)buf[pos + 2] << 8) | (uint32_t)buf[pos + 3];
        size_t body = pos + 4;
        if (body + len > buf.size()) { std::fprintf(stderr, "flac: truncated metadata block\n"); return false; }

        if (type == 0) {                              // STREAMINFO
            if (len < 34) return false;
            const uint8_t* p = buf.data() + body;
            minBlock = ((uint32_t)p[0] << 8) | p[1];
            maxBlock = ((uint32_t)p[2] << 8) | p[3];
            minFrame = ((uint32_t)p[4] << 16) | ((uint32_t)p[5] << 8) | p[6];
            maxFrame = ((uint32_t)p[7] << 16) | ((uint32_t)p[8] << 8) | p[9];
            rate = ((uint32_t)p[10] << 12) | ((uint32_t)p[11] << 4) | (p[12] >> 4);
            channels = (int)((p[12] >> 1) & 0x07) + 1;
            bps = (int)(((p[12] & 1) << 4) | (p[13] >> 4)) + 1;
            uint64_t ts = ((uint64_t)(p[13] & 0x0F) << 32) | ((uint64_t)p[14] << 24) |
                          ((uint64_t)p[15] << 16) | ((uint64_t)p[16] << 8) | (uint64_t)p[17];
            totalSamples = ts;
            if (!rate) rate = 44100;
            gotStreamInfo = true;
        } else if (type == 4) {                       // VORBIS_COMMENT
            if (len >= 8 && tags) {
                const uint8_t* p = buf.data() + body;
                size_t n = len;
                uint32_t vl = (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
                size_t q = 4 + vl, cnt = 0;
                if (q + 4 > n) q = 4, cnt = 0;
                if (q + 4 <= n) {
                    cnt = (uint32_t)p[q] | ((uint32_t)p[q + 1] << 8) | ((uint32_t)p[q + 2] << 16) | ((uint32_t)p[q + 3] << 24);
                    q += 4;
                }
                for (uint32_t i = 0; i < cnt && q + 4 <= n; ++i) {
                    uint32_t l = (uint32_t)p[q] | ((uint32_t)p[q + 1] << 8) | ((uint32_t)p[q + 2] << 16) | ((uint32_t)p[q + 3] << 24);
                    q += 4;
                    if (q + l > n) break;
                    std::string s((const char*)p + q, l);
                    q += l;
                    size_t eq = s.find('=');
                    if (eq == std::string::npos) continue;
                    std::string k = s.substr(0, eq), v = s.substr(eq + 1);
                    for (auto& ch : k) ch = (char)toupper((unsigned char)ch);
                    if (!k.empty() && !(*tags)[k].empty()) (*tags)[k] += "; ";
                    (*tags)[k] += v;
                }
            }
        }
        pos = body + len;
        if (last) break;
    }
    if (!gotStreamInfo) { std::fprintf(stderr, "flac: no STREAMINFO\n"); return false; }
    if (channels < 1 || channels > 8) return false;

    o.channels = channels;
    o.rate = (int)rate;
    o.bits = bps;
    const double norm = std::pow(2.0, -(bps - 1));
    const int align = 8;
    const int maxCh = 8;
    chbuf.assign((size_t)maxBlock + 64, 0);
    std::vector<int64_t> sub[maxCh];
    for (int i = 0; i < maxCh; ++i) sub[i].assign((size_t)maxBlock + 64, 0);

    uint64_t written = 0;
    uint64_t framesWritten = 0;
    if (totalSamples) o.data.reserve((size_t)totalSamples * (size_t)channels);

    while (pos < buf.size()) {
        headStart = pos;
        if (!readFrameHeader()) {
            // resync: scan forward for the next sync code
            bool found = false;
            for (size_t k = pos + 1; k + 1 < buf.size(); ++k) {
                if (buf[k] == 0xFF && (buf[k + 1] & 0xFC) == 0xF8) { headStart = k; found = true; break; }
            }
            if (!found) break;
            if (!readFrameHeader()) break;
        }
        const int bs = (int)blocksize;
        const int ca = chAssign;

        for (int i = 0; i < channels; ++i) {
            int subBps = bps;
            if (ca == 8 && i == 1) subBps = bps + 1;
            else if (ca == 9 && i == 0) subBps = bps + 1;
            else if (ca == 10 && i == 1) subBps = bps + 1;
            chbuf.assign((size_t)bs, 0);
            err.clear();
            if (!decodeSubframe(i, subBps, bs)) {
                std::fprintf(stderr, "flac: %s (frame @%llu, blocksize %u, ch.assignment %d, %d bps, frame #%llu)\n",
                             err.c_str(), (unsigned long long)pos, blocksize, chAssign, bps,
                             (unsigned long long)framesWritten);
                return false;
            }
            sub[i].assign(chbuf.begin(), chbuf.begin() + bs);
        }

        // stereo decorrelation
        if (ca == 8) {                                // left / side
            for (int i = 0; i < bs; ++i) sub[1][i] = sub[0][i] - sub[1][i];
        } else if (ca == 9) {                         // side / right
            for (int i = 0; i < bs; ++i) sub[0][i] += sub[1][i];
        } else if (ca == 10) {                        // mid / side
            for (int i = 0; i < bs; ++i) {
                int64_t side = sub[1][i];
                int64_t mid = (sub[0][i] << 1) | (side & 1);
                sub[0][i] = (mid + side) >> 1;
                sub[1][i] = (mid - side) >> 1;
            }
        }

        size_t base = o.data.size();
        o.data.resize(base + (size_t)bs * (size_t)channels);
        for (int i = 0; i < bs; ++i)
            for (int c = 0; c < channels; ++c)
                o.data[base + (size_t)i * channels + c] = (double)sub[c][i] * norm;

        written += (uint64_t)bs;
        ++framesWritten;
        if (totalSamples && written >= totalSamples) break;

        pos = (size_t)(br.p - buf.data());
        if (br.nbits >= 8) pos -= (size_t)(br.nbits / 8);   // rewind to byte boundary
        pos += 2;                                            // skip CRC-16
        if (pos >= buf.size()) break;
    }
    if (totalSamples && written != totalSamples)
        std::fprintf(stderr, "flac: warning: decoded %llu of %llu samples\n",
                     (unsigned long long)written, (unsigned long long)totalSamples);
    if (o.data.empty()) { std::fprintf(stderr, "flac: no audio frames\n"); return false; }
    (void)align;
    return true;
}

} // namespace

bool flac_decode_file(const char* path, PcmData& out) {
    FILE* f = f2d_fopen(path, "rb");
    if (!f) return false;
    std::fseek(f, 0, SEEK_END); long n = std::ftell(f); std::fseek(f, 0, SEEK_SET);
    if (n <= 4) { std::fclose(f); return false; }
    Decoder d;
    d.buf.resize((size_t)n);
    bool okRead = std::fread(d.buf.data(), 1, (size_t)n, f) == (size_t)n;
    std::fclose(f);
    if (!okRead) return false;

    // Some taggers prepend an ID3v2 tag (or other junk) before the "fLaC"
    // marker.  Skip an ID3v2 tag by its declared size, otherwise look for the
    // marker near the start of the file.
    size_t start = 0;
    if (d.buf.size() >= 10 && !std::memcmp(d.buf.data(), "ID3", 3)) {
        const uint8_t* p = d.buf.data();
        uint32_t sz = ((uint32_t)(p[6] & 0x7F) << 21) | ((uint32_t)(p[7] & 0x7F) << 14) |
                      ((uint32_t)(p[8] & 0x7F) << 7) | (uint32_t)(p[9] & 0x7F);
        start = 10 + sz;
        if (start >= d.buf.size()) return false;
    }
    if (std::memcmp(d.buf.data() + start, "fLaC", 4) != 0) {
        const size_t limit = d.buf.size() < (1u << 20) ? d.buf.size() : (1u << 20);
        bool found = false;
        for (size_t i = start; i + 4 <= limit; ++i)
            if (d.buf[i] == 'f' && d.buf[i + 1] == 'L' && d.buf[i + 2] == 'a' && d.buf[i + 3] == 'C') { start = i; found = true; break; }
        if (!found) return false;
    }
    d.offset = start;
    d.tags = &out.tags;
    return d.run(out);
}
