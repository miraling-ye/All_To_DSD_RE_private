#pragma once
#include <cstdint>
#include <cstdio>
#include <string>
#include <vector>
#include <map>

struct PcmData {
    std::vector<double> data;              // interleaved, normalised to +-1
    int  channels = 0;
    int  rate = 0;
    int  bits = 16;                        // source bit depth (8/16/24/32)
    std::map<std::string, std::string> tags;   // upper-case keys: TITLE, ARTIST, ALBUM, ...
};

// Decodes a FLAC file into `out`. Returns false on error (err filled).
bool flac_decode_file(const char* path, PcmData& out);
