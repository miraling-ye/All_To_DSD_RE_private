import struct
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

CUR = "vendor_pull/lib64/libfiioaudio.so"
OLD = "vendor_pull/re/versions/cand-1373436262.so"

# coefficient -> .rodata vaddr, from get_pcm2dsd_data (identical mapping in both)
TAPS = {
    "A0": 0x7f48, "A1": 0x7f50, "A2": 0x7f78, "A3": 0x8010, "A4": 0x7f58, "A5": 0x7ec0,
    "B0": 0x7e50, "B1": 0x7ff8, "B2": 0x8018, "B3": 0x7fb8, "B4": 0x7e58, "B5": 0x7e80,
    "delta_gain": 0x7ee8,
}


class Elf:
    def __init__(s, path):
        s.d = open(path, "rb").read()
        s.path = path
        e_shoff, = struct.unpack_from("<Q", s.d, 0x28)
        e_shentsize, e_shnum, e_shstrndx = struct.unpack_from("<HHH", s.d, 0x3a)
        s.sh = []
        for i in range(e_shnum):
            o = e_shoff + i * e_shentsize
            nm, typ, fl, ad, of, sz, lk, inf, al, es = struct.unpack_from("<IIQQQQIIQQ", s.d, o)
            s.sh.append(dict(nameoff=nm, type=typ, addr=ad, off=of, size=sz, entsize=es))
        stro = s.sh[e_shstrndx]
        s.strtab = s.d[stro["off"]:stro["off"] + stro["size"]]

    def sec(s, name):
        for h in s.sh:
            n = s.strtab[h["nameoff"]:s.strtab.index(b"\0", h["nameoff"])].decode()
            if n == name:
                return h
        return None

    def name(s, h):
        return s.strtab[h["nameoff"]:s.strtab.index(b"\0", h["nameoff"])].decode()

    def dbl(s, vaddr):
        for h in s.sh:
            if h["type"] == 8 and h["addr"] <= vaddr < h["addr"] + h["size"]:     # SHT_NOBITS excluded
                o = h["off"] + (vaddr - h["addr"])
                return struct.unpack_from("<d", s.d, o)[0]
        for h in s.sh:
            if h["addr"] <= vaddr < h["addr"] + h["size"]:
                o = h["off"] + (vaddr - h["addr"])
                return struct.unpack_from("<d", s.d, o)[0]
        return float("nan")

    def dynstr(s):
        h = s.sec(".dynstr")
        return s.d[h["off"]:h["off"] + h["size"]] if h else b""

    def has(s, n):
        return n.encode() in s.dynstr()


cur, old = Elf(CUR), Elf(OLD)
print("file sizes:  current %d   1.0.8-candidate %d" % (len(cur.d), len(old.d)))
print()
print("%-12s %-10s %22s %22s  %s" % ("tap", "vaddr", "1.1.1 (current)", "1.0.8 candidate", "same"))
for k in sorted(TAPS, key=lambda x: TAPS[x]):
    a, b = TAPS[k], TAPS[k]
    va, vb = cur.dbl(a), old.dbl(b)
    same = "yes" if (va == vb or (va != va and vb != vb)) else "NO"
    print("%-12s 0x%05x %22.12f %22.12f  %s" % (k, a, va, vb, same))

print()
for nm, e in (("current", cur), ("1.0.8", old)):
    t = e.sec(".text")
    r = e.sec(".rodata")
    g = e.sec(".gnu_debugdata")
    print("%-8s .text addr=0x%06x size=%-8d  .rodata addr=0x%06x size=%-7d  .gnu_debugdata=%s"
          % (nm, t["addr"], t["size"], r["addr"], r["size"], g["size"] if g else None))
    print("         symbols: get_pcm2dsd_data=%s init_pcm2dsd=%s get_pcm2dsd_shaper_coeffs=%s"
          % (e.has("get_pcm2dsd_data"), e.has("init_pcm2dsd"), e.has("get_pcm2dsd_shaper_coeffs")))

print()
ca = [cur.dbl(TAPS["A%d" % i]) for i in range(6)]
cb = [old.dbl(TAPS["A%d" % i]) for i in range(6)]
ba = [cur.dbl(TAPS["B%d" % i]) for i in range(6)]
bb = [old.dbl(TAPS["B%d" % i]) for i in range(6)]
print("sum A: current %+.9f   1.0.8 %+.9f" % (sum(ca), sum(cb)))
print("sum B: current %.9f   1.0.8 %.9f" % (sum(ba), sum(bb)))
print("A+B  : current %s" % ["%.4f" % v for v in [ca[i] + ba[i] for i in range(6)]])
print("A+B  : 1.0.8   %s" % ["%.4f" % v for v in [cb[i] + bb[i] for i in range(6)]])