#include "dsf.h"
#include "wpath.h"
#include <cstring>
#include <vector>
#include <cstdlib>
#include <cstdint>

// DSF layout (Sony "DSF File Format Specification"), all integers little endian:
//
//   DSD chunk   (28 bytes, size field counts the 8-byte size itself)
//     0   char[4]  "DSD "
//     4   u64      chunk size = 28
//    12   u64      total file size
//    20   u64      metadata (ID3v2) offset, 0 = none
//    24   char[4]  "DSD "
//   fmt chunk   (52 bytes)
//    28   char[4]  "fmt "
//    32   u64      chunk size = 52
//    40   u32      format version = 1
//    44   u32      format id = 0 (DSD raw)
//    48   u32      channel type   1=mono 2=stereo 3=3ch 4=quad 5=4ch 6=5ch 7=5.1
//    52   u32      channel num
//    56   u32      sampling frequency (2822400, 5644800, ...)
//    60   u32      bits per sample (1 => LSB first)
//    64   u64      sample count (per channel)
//    72   u32      block size per channel = 4096
//    76   u32      reserved = 0
//   data chunk
//    80   char[4]  "data"
//    84   u64      chunk size = payload + 12
//    92   payload: 4096-byte blocks, one block per channel, interleaved per
//         frame; 8 DSD samples per byte, least significant bit first.

static const uint64_t kPayloadOffset = 92;

static void wr32(FILE* f, uint32_t v) {
    uint8_t b[4] = { (uint8_t)(v & 255), (uint8_t)((v >> 8) & 255), (uint8_t)((v >> 16) & 255), (uint8_t)((v >> 24) & 255) };
    std::fwrite(b, 1, 4, f);
}
static void wr64(FILE* f, uint64_t v) {
    uint8_t b[8];
    for (int i = 0; i < 8; ++i) b[i] = (uint8_t)((v >> (8 * i)) & 255);
    std::fwrite(b, 1, 8, f);
}
static void wr32v(std::vector<uint8_t>& v, uint32_t x) { for (int i = 0; i < 4; ++i) v.push_back((uint8_t)((x >> (8 * i)) & 255)); }
static void wrv(std::vector<uint8_t>& v, const std::string& s) { v.insert(v.end(), s.begin(), s.end()); }

// Vorbis comments are UTF-8; ID3v2 needs to be told which encoding to use.
static bool isValidUtf8(const std::string& s) {
    size_t i = 0, n = s.size();
    while (i < n) {
        unsigned char c = (unsigned char)s[i];
        int extra;
        uint32_t cp;
        if (c < 0x80) { i++; continue; }
        else if ((c & 0xE0) == 0xC0) { extra = 1; cp = c & 0x1F; }
        else if ((c & 0xF0) == 0xE0) { extra = 2; cp = c & 0x0F; }
        else if ((c & 0xF8) == 0xF0) { extra = 3; cp = c & 0x07; }
        else return false;
        if (i + extra >= n) return false;
        for (int k = 1; k <= extra; ++k) {
            unsigned char t = (unsigned char)s[i + k];
            if ((t & 0xC0) != 0x80) return false;
            cp = (cp << 6) | (t & 0x3F);
        }
        if (extra == 1 && cp < 0x80) return false;
        if (extra == 2 && cp < 0x800) return false;
        if (extra == 3 && cp < 0x10000) return false;
        if (cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF)) return false;
        i += (size_t)extra + 1;
    }
    return true;
}

static uint32_t channelType(int ch) {
    switch (ch) {
        case 1: return 1;    // mono
        case 2: return 2;    // stereo
        case 3: return 3;    // 3 channels
        case 4: return 4;    // quad
        case 5: return 5;    // 4 channels (FL FR C LFE)
        case 6: return 6;    // 5 channels
        default: return 7;   // 5.1
    }
}

DsfWriter::DsfWriter(const char* path, int channels, uint32_t dsdRate) : channels_(channels), rate_(dsdRate) {
    finalPath_ = path;
    tmpPath_ = std::string(path) + ".part";
    f_ = f2d_fopen(tmpPath_, "wb");
    if (!f_) { err_ = "cannot create output"; return; }

    std::fwrite("DSD ", 1, 4, f_);
    wr64(f_, 28);
    wr64(f_, 0);                 // total file size, patched in finish()
    wr64(f_, 0);                 // metadata offset, patched in writeId3/finish()

    std::fwrite("fmt ", 1, 4, f_);
    wr64(f_, 52);
    wr32(f_, 1);                 // format version
    wr32(f_, 0);                 // format id: DSD raw
    wr32(f_, channelType(channels_));
    wr32(f_, (uint32_t)channels_);
    wr32(f_, rate_);
    wr32(f_, 1);                 // bits per sample -> LSB first
    wr64(f_, 0);                 // sample count, patched in finish()
    wr32(f_, 4096);              // block size per channel
    wr32(f_, 0);                 // reserved

    std::fwrite("data", 1, 4, f_);
    dataStart_ = kPayloadOffset;
    wr64(f_, 0);                 // chunk size, patched in finish()
}

DsfWriter::~DsfWriter() {
    if (f_) std::fclose(f_);
    if (!finished_ && !tmpPath_.empty()) f2d_remove(tmpPath_);
}

void DsfWriter::writeBlock(const uint8_t* b) {
    if (!f_) return;
    if (std::getenv("DSF_DEBUG_WRITE"))
        std::fprintf(stderr, "[writeBlock] block #%llu first4 = %02x %02x %02x %02x\n",
                     (unsigned long long)blocksWritten_, b[0], b[1], b[2], b[3]);
    if (std::fwrite(b, 1, 4096, f_) != 4096) { err_ = "short write"; return; }
    ++blocksWritten_;
}

void DsfWriter::setFrameCount(uint64_t frames) { frames_ = frames; }

void DsfWriter::writeId3(const std::map<std::string, std::string>& tags) {
    if (!f_ || tags.empty()) return;
    struct M { const char* id; const char* key; };
    static const M map[] = {
        { "TIT2", "TITLE" }, { "TPE1", "ARTIST" }, { "TPE2", "ALBUMARTIST" },
        { "TALB", "ALBUM" }, { "TCON", "GENRE" }, { "TRCK", "TRACKNUMBER" },
        { "TDRC", "DATE" }, { "TCOM", "COMPOSER" },
    };

    std::vector<uint8_t> frames;
    for (const M& m : map) {
        auto it = tags.find(m.key);
        if (it == tags.end() || it->second.empty()) continue;
        std::vector<uint8_t> body;
        // ID3v2.4 text encoding byte: 3 = UTF-8, 0 = ISO-8859-1.
        // Only the UTF-16 encodings carry a BOM/separator - not 0 and not 3.
        bool utf8 = isValidUtf8(it->second);
        body.push_back(utf8 ? 3 : 0);
        if (utf8) wrv(body, it->second);
        else {   // transcode UTF-8 to Latin-1, replacing what does not fit
            std::string out;
            size_t i = 0, n = it->second.size();
            while (i < n) {
                unsigned char c = (unsigned char)it->second[i];
                if (c < 0x80) { out += (char)c; i++; }
                else if ((c & 0xE0) == 0xC0 && i + 1 < n) { out += (char)(((c & 0x1F) << 6) | (it->second[i + 1] & 0x3F)); i += 2; }
                else { out += '?'; i++; }
            }
            wrv(body, out);
        }
        std::vector<uint8_t> fr;
        wrv(fr, std::string(m.id));
        // ID3v2 frame sizes are BIG endian (only the tag header uses syncsafe)
        uint32_t bs = (uint32_t)body.size();
        fr.push_back((uint8_t)((bs >> 24) & 255));
        fr.push_back((uint8_t)((bs >> 16) & 255));
        fr.push_back((uint8_t)((bs >> 8) & 255));
        fr.push_back((uint8_t)(bs & 255));
        fr.push_back(0); fr.push_back(0);                          // flags (2 bytes)
        fr.insert(fr.end(), body.begin(), body.end());
        frames.insert(frames.end(), fr.begin(), fr.end());
    }
    if (frames.empty()) return;

    std::vector<uint8_t> tag;
    wrv(tag, std::string("ID3"));
    tag.push_back(4); tag.push_back(0); tag.push_back(0);   // ID3v2.4.0
    tag.push_back(0);                                       // flags
    uint32_t sz = (uint32_t)frames.size();
    tag.push_back((uint8_t)((sz >> 21) & 0x7F));
    tag.push_back((uint8_t)((sz >> 14) & 0x7F));
    tag.push_back((uint8_t)((sz >> 7) & 0x7F));
    tag.push_back((uint8_t)(sz & 0x7F));
    tag.insert(tag.end(), frames.begin(), frames.end());

    metadataOffset_ = (uint64_t)std::ftell(f_);
    hasId3_ = true;
    std::fwrite(tag.data(), 1, tag.size(), f_);
}

// Rewrite the data region from frame-interleaved blocks to channel-planar.
// Done as a streaming pass through a second temp file so memory stays flat.
void DsfWriter::transposeData() {
    const long dataStart = 92;
    // blocksWritten_ counts every block of every channel, so convert to
    // per-channel before indexing
    const uint64_t perCh = blocksWritten_ / (uint64_t)channels_;
    if (perCh == 0 || channels_ < 2) return;

    // f_ is a write-only stream, so flush it and read the payload back through
    // a separate read-only handle
    if (std::fflush(f_) != 0) { err_ = "flush failed"; return; }
    std::fclose(f_);
    f_ = nullptr;

    const std::string alt = tmpPath_ + ".planar";
    FILE* in = f2d_fopen(tmpPath_, "rb");
    FILE* out = f2d_fopen(alt, "w+b");
    if (!in || !out) {
        err_ = "cannot open planar temp files";
        if (in) std::fclose(in);
        if (out) std::fclose(out);
        f_ = f2d_fopen(tmpPath_, "r+b");
        return;
    }

    uint8_t hdr[92];
    if (std::fread(hdr, 1, sizeof hdr, in) != sizeof hdr) { /* short file: keep going */ }
    std::fwrite(hdr, 1, sizeof hdr, out);

    std::vector<uint8_t> blk(4096);
    for (int c = 0; c < channels_; ++c) {
        for (uint64_t b = 0; b < perCh; ++b) {
            const uint64_t src = dataStart + (b * (uint64_t)channels_ + (uint64_t)c) * 4096;
            if (std::fseek(in, (long)src, SEEK_SET) != 0 ||
                std::fread(blk.data(), 1, 4096, in) != 4096)
                std::fill(blk.begin(), blk.end(), (uint8_t)0);
            std::fwrite(blk.data(), 1, 4096, out);
        }
    }
    std::fflush(out);
    std::fclose(in);
    std::fclose(out);

    f2d_remove(tmpPath_);
    tmpPath_ = alt;
    f_ = f2d_fopen(tmpPath_, "r+b");
    if (!f_) { err_ = "cannot reopen planar temp"; }
}

bool DsfWriter::finish() {
    if (!f_) { err_ = "no file"; return false; }

    const uint64_t kOffTotalSize   = 12;   // DSD chunk : total file size
    const uint64_t kOffMetaOffset  = 20;   // DSD chunk : metadata offset
    const uint64_t kOffSampleCnt   = 64;   // fmt  chunk : sample count
    const uint64_t kOffDataSize    = 84;   // data chunk : chunk size
    const uint64_t payloadBytes    = blocksWritten_ * 4096ull;

    if (planar_ && channels_ > 1) transposeData();

    std::fseek(f_, (long)kOffDataSize, SEEK_SET);
    wr64(f_, dataSizeHeader_ ? payloadBytes + 12 : payloadBytes);
    std::fseek(f_, (long)kOffSampleCnt, SEEK_SET);
    wr64(f_, frames_);
    std::fseek(f_, (long)kOffMetaOffset, SEEK_SET);
    wr64(f_, hasId3_ ? metadataOffset_ : 0ull);

    std::fseek(f_, 0, SEEK_END);
    uint64_t total = (uint64_t)std::ftell(f_);
    std::fseek(f_, (long)kOffTotalSize, SEEK_SET);
    wr64(f_, total);

    if (std::fflush(f_) != 0) { err_ = "flush failed"; std::fclose(f_); f_ = nullptr; return false; }
    std::fclose(f_);
    f_ = nullptr;
    finished_ = true;

    f2d_remove(finalPath_);
    if (f2d_rename(tmpPath_, finalPath_) != 0) {
        err_ = "rename to final path failed";
        return false;
    }
    return true;
}
