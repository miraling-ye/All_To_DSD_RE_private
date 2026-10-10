#pragma once
#include <cstdint>
#include <cstdio>
#include <map>
#include <string>

// Minimal DSF (DSD Stream File) writer.  Layout:
//   "DSD " header chunk (28 B) | "fmt " chunk (52 B) | "data" chunk |
//   optional ID3v2.4 tag at the end.
class DsfWriter {
public:
    DsfWriter(const char* path, int channels, uint32_t dsdRate);
    ~DsfWriter();

    bool ok() const { return f_ != nullptr; }
    const std::string& error() const { return err_; }

    void writeBlock(const uint8_t* block4096);
    void setFrameCount(uint64_t frames);
    uint64_t blocksWritten() const { return blocksWritten_; }
    uint32_t blockSize() const { return 4096; }
    int channelCount() const { return channels_; }
    void writeId3(const std::map<std::string, std::string>& tags);
    bool finish();

    // Two fields in the DSF spec are implemented inconsistently across players:
    //   dataSizeHeader : does the data chunk size include its own 12-byte
    //                    ID+size header (Sony/MPD/ffmpeg) or only the payload?
    //   planar         : are the per-channel 4096-byte blocks interleaved per
    //                    frame (MPD/ffmpeg) or stored channel by channel?
    void setCompat(bool dataSizeHeader, bool planar) {
        dataSizeHeader_ = dataSizeHeader;
        planar_ = planar;
    }

private:
    void transposeData();
    FILE* f_ = nullptr;
    std::string err_;
    int channels_;
    uint32_t rate_;
    uint64_t blocksWritten_ = 0;
    uint64_t frames_ = 0;
    uint64_t dataStart_ = 0;
    uint64_t metadataOffset_ = 0;
    bool hasId3_ = false;
    std::string tmpPath_;
    std::string finalPath_;
    bool finished_ = false;
    bool dataSizeHeader_ = true;
    bool planar_ = false;
};
