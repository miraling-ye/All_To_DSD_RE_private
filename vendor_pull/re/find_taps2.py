import struct
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

CUR = "vendor_pull/lib64/libfiioaudio.so"
OLD = "vendor_pull/re/versions/cand-1373436262.so"

TAPS = {
    "A0": 0x7f48, "A1": 0x7f50, "A2": 0x7f78, "A3": 0x8010, "A4": 0x7f58, "A5": 0x7ec0,
    "B0": 0x7e50, "B1": 0x7ff8, "B2": 0x8018, "B3": 0x7fb8, "B4": 0x7e58, "B5": 0x7e80,
    "delta_gain": 0x7ee8,
}


def rodata(path):
    d = open(path, "rb").read()
    e_shoff, = struct.unpack_from("<Q", d, 0x28)
    ess, ens, esi = struct.unpack_from("<HHH", d, 0x3a)
    sh = []
    for i in range(ens):
        o = e_shoff + i * ess
        nm, typ, fl, ad, of, sz = struct.unpack_from("<IIQQQQ", d, o)
        sh.append((nm, typ, ad, of, sz))
    stro = sh[esi]
    strt = d[stro[3]:stro[3] + stro[4]]
    for nm, typ, ad, of, sz in sh:
        s = strt[nm:strt.index(b"\0", nm)].decode()
        if s == ".rodata":
            return d, ad, of, sz
    raise SystemExit("no .rodata")


cd, ca, co, cz = rodata(CUR)
od, oa, oo, oz = rodata(OLD)
cblob = cd[co:co + cz]
oblob = od[oo:oo + oz]
print("current .rodata  addr=0x%06x size=%d" % (ca, cz))
print("1.0.8   .rodata  addr=0x%06x size=%d" % (oa, oz))
print()
print("%-11s %-9s %22s   %-22s %s" % ("tap", "cur addr", "value (exact from file)",
                                      "found in 1.0.8 at", "verdict"))
found = 0
for k in sorted(TAPS, key=lambda x: TAPS[x]):
    vaddr = TAPS[k]
    o = co + (vaddr - ca)
    raw = cblob[vaddr - ca: vaddr - ca + 8]
    val, = struct.unpack("<d", raw)
    hs = []
    i = oblob.find(raw)
    while i >= 0:
        hs.append(oa + i)
        i = oblob.find(raw, i + 1)
    if hs:
        found += 1
        print("%-11s 0x%05x  %22.15g   %-22s %s"
              % (k, vaddr, val, ",".join(hex(x) for x in hs),
                 "IDENTICAL" if (oa + (vaddr - ca)) in hs else "moved"))
    else:
        print("%-11s 0x%05x  %22.15g   %-22s %s"
              % (k, vaddr, val, "-", "CHANGED / absent"))

print()
print("%d/%d recovered 1.1.1 coefficient bit patterns are present verbatim in 1.0.8"
      % (found, len(TAPS)))

# where did the ones that moved land?  report the offset delta
print()
print("offset deltas (1.0.8 addr - 1.1.1 addr):")
for k in sorted(TAPS, key=lambda x: TAPS[x]):
    vaddr = TAPS[k]
    raw = cblob[vaddr - ca: vaddr - ca + 8]
    i = oblob.find(raw)
    if i >= 0:
        print("  %-11s %+d" % (k, (oa + i) - vaddr))