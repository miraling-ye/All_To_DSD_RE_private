import sys
p = r'H:\ALL_TO_DSD\src\flacdec.cpp'
s = open(p, encoding='utf-8').read()

s = s.replace(
    '    std::vector<double> out;\n    std::vector<int64_t> chbuf;',
    '    std::vector<double> out;\n    std::string err;\n    std::vector<int64_t> chbuf;')

s = s.replace(
    'bool Decoder::readResidual(int64_t* dst, int blocksize, int predOrder) {\n    int method = (int)br.u(2);\n    if (method > 1) return false;',
    'bool Decoder::readResidual(int64_t* dst, int blocksize, int predOrder) {\n'
    '    int method = (int)br.u(2);\n'
    '    if (method > 1) { err = "residual coding method " + std::to_string(method); return false; }')

s = s.replace(
    '    int porder = (int)br.u(4);\n    int nparts = 1 << porder;\n    if (blocksize % nparts) return false;',
    '    int porder = (int)br.u(4);\n    int nparts = 1 << porder;\n'
    '    if (porder > 15) { err = "partition order out of range"; return false; }\n'
    '    if (blocksize % nparts) { err = "blocksize " + std::to_string(blocksize) + " not divisible by " + std::to_string(nparts) + " partitions"; return false; }')

s = s.replace(
    '        int cnt = blocksize / nparts;\n        if (p == 0) cnt -= predOrder;\n        if (cnt < 0) return false;',
    '        int cnt = blocksize / nparts;\n        if (p == 0) cnt -= predOrder;\n'
    '        if (cnt < 0) { err = "partition 0 shorter than the predictor order"; return false; }')

s = s.replace(
    '            if (param > 31) return false;',
    '            if (param > 31) { err = "rice parameter out of range"; return false; }')

s = s.replace(
    '        if (br.bad) return false;\n    }\n    return idx == blocksize - predOrder;',
    '        if (br.bad) { err = "out of data in residual"; return false; }\n    }\n'
    '    if (idx != blocksize - predOrder) { err = "residual length mismatch"; return false; }\n'
    '    return true;')

s = s.replace(
    'bool Decoder::decodeSubframe(int ch, int bps_, int blocksize) {\n    int zero = (int)br.u(1);\n    int type = (int)br.u(6);',
    'bool Decoder::decodeSubframe(int ch, int bps_, int blocksize) {\n'
    '    char tag[64];\n'
    '    std::snprintf(tag, sizeof tag, "subframe ch%d type-raw", ch);\n'
    '    int zero = (int)br.u(1);\n    int type = (int)br.u(6);')

s = s.replace(
    '    int effBits = bps_ - wasted;\n    if (effBits <= 0) effBits = 1;',
    '    int effBits = bps_ - wasted;\n'
    '    if (effBits <= 0) { err = std::string(tag) + ": wasted bits exceed sample size"; return false; }')

s = s.replace(
    '        int prec = (int)br.u(4) + 1;                  // 4 bits + 1 (0b1111 -> 16 is invalid)\n        if (prec == 16) return false;\n        int shift = (int)br.s(5);\n        if (shift < 0) return false;',
    '        int prec = (int)br.u(4) + 1;                  // 4 bits + 1 (0b1111 -> 16 is invalid)\n'
    '        if (prec == 16) { err = std::string(tag) + ": LPC precision 15 is reserved"; return false; }\n'
    '        int shift = (int)br.s(5);\n'
    '        if (shift < 0) { err = std::string(tag) + ": negative LPC order shift " + std::to_string(shift); return false; }')

s = s.replace(
    '    } else return false;\n\n    if (br.bad) return false;\n    if (wasted)',
    '    } else { err = std::string(tag) + ": unsupported subframe type " + std::to_string(type); return false; }\n\n'
    '    if (br.bad) { err = std::string(tag) + ": out of data"; return false; }\n    if (wasted)')

s = s.replace(
    '            chbuf.assign((size_t)bs, 0);\n            if (!decodeSubframe(i, subBps, bs)) { std::fprintf(stderr, "flac: bad subframe @%llu\\n", (unsigned long long)pos); return false; }',
    '            chbuf.assign((size_t)bs, 0);\n            err.clear();\n'
    '            if (!decodeSubframe(i, subBps, bs)) {\n'
    '                std::fprintf(stderr, "flac: %s (frame @%llu, blocksize %u, ch.assignment %d, %d bps, frame #%llu)\\n",\n'
    '                             err.c_str(), (unsigned long long)pos, blocksize, chAssign, bps,\n'
    '                             (unsigned long long)framesWritten);\n'
    '                return false;\n            }')

s = s.replace(
    '    uint64_t written = 0;',
    '    uint64_t written = 0;\n    uint64_t framesWritten = 0;')

s = s.replace(
    '        written += (uint64_t)bs;',
    '        written += (uint64_t)bs;\n        ++framesWritten;')

open(p, 'w', encoding='utf-8', newline='').write(s)
print('diagnostics added')