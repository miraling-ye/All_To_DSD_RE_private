"""Locate the exported function that contains 0x1305c, without relying on
.dynsym parsing: decode the `b #imm` of every PLT stub and take the largest
target <= 0x1305c.  Then map that stub back to a relocation index -> name.
"""
import re
import struct
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
SO = r"H:\ALL_TO_DSD\vendor_pull\lib64\libfiioaudio.so"
TARGET = 0x1305c
d = open(SO, "rb").read()

e_phoff, = struct.unpack_from("<Q", d, 0x20)
ps, pn = struct.unpack_from("<HH", d, 0x36)
segs = []
for i in range(pn):
    o = e_phoff + i * ps
    if struct.unpack_from("<I", d, o)[0] == 1:
        off, va, _p, fsz, _m, _a = struct.unpack_from("<QQQQQQ", d, o + 8)
        segs.append((va, off, fsz))


def r2o(va):
    for base, off, f in segs:
        if base <= va < base + f:
            return off + va - base
    return None


def wval(o):
    return struct.unpack_from("<I", d, o)[0]


# ---- PLT stubs: scan .text for `b #imm` that land inside the image
textva = None
for base, off, f in segs:
    if base == 0:
        textva, textoff, textsz = base, off, f
lo, hi = 0x1d000, 0x1f000
stubs = []
va = lo
while va < hi:
    o = r2o(va)
    if o is None:
        break
    w = wval(o)
    # B imm26 : top 6 bits 0b000101
    if (w >> 26) == 0x05:
        imm = (w & 0x03FFFFFF) << 2
        if imm & 0x2000000:
            imm -= 0x4000000
        stubs.append((va, va + imm))
        va += 16
    else:
        va += 4

print("PLT-ish `b` stubs decoded: %d" % len(stubs))
entries = sorted({t for _, t in stubs if 0 < t < 0x20000})
below = [t for t in entries if t <= TARGET]
print("distinct branch targets below 0x%x: %d" % (TARGET, len(below)))
if below:
    entry = max(below)
    print()
    print("=> the function containing 0x%x most likely starts at 0x%x (delta 0x%x)"
          % (TARGET, entry, TARGET - entry))
    for s, t in stubs:
        if t == entry:
            print("   reached from PLT stub 0x%05x" % s)

# ---- map stub -> relocation index -> name (rela.plt is in the same order)
print()
print("=== .rela.plt order (index, offset, symbol) ===")
# find PT_DYNAMIC -> DT_JMPREL(23) / DT_PLTRELSZ(2) / DT_PLTREL(20) / DT_SYMTAB(6) / DT_STRTAB(5)
dyn = None
for i in range(pn):
    o = e_phoff + i * ps
    if struct.unpack_from("<I", d, o)[0] == 2:
        dyn = struct.unpack_from("<QQQQQQ", d, o + 8)[1]
o = r2o(dyn)
di = {}
p = o
while p < len(d) - 16:
    tag, val = struct.unpack_from("<qQ", d, p)
    if tag == 0:
        break
    di[tag] = val
    p += 16
jmprel, pltrelsz, pltrel = di.get(23), di.get(2), di.get(20)
symtab, strtab, strsz, syment = di.get(6), di.get(5), di.get(10), di.get(11) or 24
print("DT_JMPREL=0x%x size=%s  DT_SYMTAB=0x%x DT_STRTAB=0x%x"
      % (jmprel or 0, hex(pltrelsz or 0), symtab or 0, strtab or 0))


def symname(idx):
    so, sto = r2o(symtab), r2o(strtab)
    p = so + idx * syment
    nameoff = struct.unpack_from("<I", d, p)[0]
    if nameoff >= (strsz or 0x247c):
        return "?"
    e = d.find(b"\0", sto + nameoff)
    return d[sto + nameoff:e].decode("ascii", "replace")


if jmprel and pltrelsz:
    jo = r2o(jmprel)
    n = pltrelsz // 24
    print()
    print("%-5s %-10s %s" % ("idx", "r_offset", "symbol"))
    for k in range(n):
        roff, rinfo, radd = struct.unpack_from("<QQq", d, jo + k * 24)
        idx = rinfo >> 32
        print("%-5d 0x%08x  %s" % (k, roff, symname(idx)))