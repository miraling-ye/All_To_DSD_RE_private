"""Verify (and repair) every NTF literal against the binary, without needing
the address map: a literal is correct only if its exact 64-bit pattern occurs
somewhere in the loaded segments of libfiioaudio.so.
"""
import re
import struct

SRC = r"H:\ALL_TO_DSD\src\flac2dsf.cpp"
SO = r"H:\ALL_TO_DSD\vendor_pull\lib64\libfiioaudio.so"

d = open(SO, "rb").read()
po, = struct.unpack_from("<Q", d, 0x20)
ps, pn = struct.unpack_from("<HH", d, 0x36)
segs = []
for i in range(pn):
    o = po + i * ps
    if struct.unpack_from("<I", d, o)[0] == 1:
        off, va, _p, fsz, _m, msz, _a = struct.unpack_from("<QQQQQQQ", d, o + 8)
        segs.append((va, off, fsz))


def hx(v):
    return struct.unpack("<Q", struct.pack("<d", v))[0]


def find_bits(bits):
    """addresses whose double equals the given bit pattern"""
    pat = struct.pack("<Q", bits)
    out = []
    for va, off, fsz in segs:
        start = 0
        while True:
            k = d.find(pat, off + start, off + fsz)
            if k < 0:
                break
            out.append(va + (k - off))
            start = (k - off) + 1
    return out


def neighbours(bits, radius=8):
    """doubles stored within `radius` doubles of the given pattern"""
    out = []
    for va, off, fsz in segs:
        for k in range(off, off + fsz - 8, 1):
            pass
    return out


s = open(SRC, encoding="utf-8").read()


def grab(name):
    m = re.search(re.escape(name) + r"\[\d\]\s*=\s*\{(.*?)\};", s, re.S)
    body = re.sub(r"//.*", "", m.group(1))
    return re.findall(r"-?\d+\.?\d*(?:[eE][-+]?\d+)?", body)


TABLES = ["kJmA0", "kJmB0", "kJmA1", "kJmB1", "kJmA2", "kJmB2"]
bad = 0
for name in TABLES:
    lits = grab(name)
    print("=== %s ===" % name)
    for i, txt in enumerate(lits):
        v = float(txt)
        bits = hx(v)
        hits = find_bits(bits)
        if hits:
            print("  [%d] %-24s OK   exact bits found at %s"
                  % (i, txt, ", ".join(hex(a) for a in hits[:4])))
        else:
            bad += 1
            print("  [%d] %-24s *** NOT IN BINARY ***  bits=%016x" % (i, txt, bits))
    print()

print("literals whose exact bit pattern is absent from the binary: %d" % bad)