"""Confirm the NEON 8:1 packer is reached on the REAL w3=32 path, and capture
its output layout.

sec.81 acceptance item 1.  Everything up to the quantiser has been re-derived
from the real branch (int32 stereo, G_input = 1/2^31).  The packing layer was
previously validated only under the w3=24 synthetic branch, so it is demoted
to "structural candidate" until this script confirms it here.

Probes
    0x1a6cc  packer entry   (x9 = handle+0x120000, x11 = handle+0x1203A0 = A)
    0x1a7dc  st1 {v6.s}[0], [x13], #4   one packed word written
    0x1a028  after the input stage
Buffers dumped afterwards: A = handle+0x1203A0, B = handle+0x1303A0.
"""
import struct
import sys

from unicorn import (Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE,
                     UC_HOOK_MEM_UNMAPPED, UcError)
from unicorn.arm64_const import *

SO = r"H:\ALL_TO_DSD\vendor_pull\lib64\libfiioaudio.so"
H, HS = 0x20000000, 0x800000
ST, STS = 0x30000000, 0x200000
FN, FNEND = 0x19d90, 0x1a320

A_BUF = H + 0x1203A0
B_BUF = H + 0x1303A0
P_PACK = 0x1a6cc
P_STORE = 0x1a7dc
P_INEND = 0x1a028


def load_elf(uc):
    d = open(SO, "rb").read()
    e_phoff, = struct.unpack_from("<Q", d, 0x20)
    e_phentsize, e_phnum = struct.unpack_from("<HH", d, 0x36)
    for i in range(e_phnum):
        o = e_phoff + i * e_phentsize
        pt, = struct.unpack_from("<I", d, o)
        po, pv, _pa, pf, pm, _al = struct.unpack_from("<QQQQQQ", d, o + 8)
        if pt != 1:
            continue
        b = pv & ~0xFFF
        sz = ((pv + pm - b) + 0xFFF) & ~0xFFF
        try:
            uc.mem_map(b, sz)
        except Exception:
            pass
        if pf:
            uc.mem_write(pv, d[po:po + pf])


def main(w2=4096, w3=32, mode=0, arg6=0, dump=64):
    uc = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
    load_elf(uc)
    for a, s in ((H, HS), (ST, STS)):
        uc.mem_map(a, s)
    uc.mem_write(0x1f410, struct.pack("<Q", H))

    base = H + 0x400000                 # real caller layout
    nframes = w2 // 8
    buf = bytearray()
    for k in range(nframes):
        # asymmetric so a silent A==B pass is impossible
        L = ((k * 37) % 2000003) - 1000000
        R = -((k * 53) % 2000003) + 1000000
        buf += struct.pack("<ii", L, R)
    uc.mem_write(base, bytes(buf[:w2]))

    sp = ST + STS - 0x400
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X29, sp + 0x170)
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)
    uc.reg_write(UC_ARM64_REG_X0, base)
    uc.reg_write(UC_ARM64_REG_X1, H + 0xC0005A)
    uc.reg_write(UC_ARM64_REG_X2, w2)
    uc.reg_write(UC_ARM64_REG_X3, w3)
    uc.reg_write(UC_ARM64_REG_X4, 0)
    uc.reg_write(UC_ARM64_REG_X5, 0)
    uc.reg_write(UC_ARM64_REG_X6, mode)
    uc.reg_write(UC_ARM64_REG_X7, arg6)
    uc.reg_write(UC_ARM64_REG_PC, FN)

    st = {"pack": 0, "store": 0, "x13": [], "x11": [], "done": False, "last": 0}

    def h_tpidr(u, a, s, _):
        t = 0x38000000
        try:
            u.mem_map(t, 0x1000)
        except Exception:
            pass
        u.mem_write(t + 0x28, struct.pack("<Q", 0xC0DEC0DEC0DEC0DE))
        u.reg_write(UC_ARM64_REG_X10, 0xC0DEC0DEC0DEC0DE)
        u.reg_write(14, t)
        u.reg_write(UC_ARM64_REG_PC, a + 4)

    def h_ext(u, a, s, _):
        x0, x1, x2 = (u.reg_read(UC_ARM64_REG_X0), u.reg_read(UC_ARM64_REG_X1),
                      u.reg_read(UC_ARM64_REG_X2))
        if 0 < x2 <= (1 << 20):
            try:
                u.mem_write(x0, bytes(u.mem_read(x1, x2)))
            except Exception:
                pass
        u.reg_write(UC_ARM64_REG_PC, u.reg_read(UC_ARM64_REG_LR))

    def h_pack(u, a, s, _):
        st["pack"] += 1
        st["x11"].append(u.reg_read(UC_ARM64_REG_X11))
        if st["pack"] == 1:
            st["x8"] = u.reg_read(UC_ARM64_REG_X8)

    def h_store(u, a, s, _):
        st["store"] += 1
        if len(st["x13"]) < 8:
            st["x13"].append(u.reg_read(UC_ARM64_REG_X13))

    def h_inend(u, a, s, _):
        st["inend"] = st.get("inend", 0) + 1

    import collections
    pcs = collections.Counter(); seq=[]
    def h_all(u,a,sz,_):
        pcs[a]+=1; seq.append(a)
        if len(seq)>80_000_000: u.emu_stop()
    uc.hook_add(UC_HOOK_CODE, h_all, begin=0x19d90, end=0x1a980)

    def h_un(u, acc, addr, sz, val, _):
        print("  UNMAPPED type=%d addr=%#x sz=%d pc=%#x"
              % (acc, addr, sz, u.reg_read(UC_ARM64_REG_PC)))
        st["done"] = True
        u.emu_stop()
        return False

    uc.hook_add(UC_HOOK_CODE, h_pack, begin=P_PACK, end=P_PACK)
    uc.hook_add(UC_HOOK_CODE, h_store, begin=P_STORE, end=P_STORE)
    uc.hook_add(UC_HOOK_CODE, h_inend, begin=P_INEND, end=P_INEND)
    uc.hook_add(UC_HOOK_CODE, h_tpidr, begin=0x19dc0, end=0x19dc0)
    for a in (0x1e040, 0x1daf0, 0x1dba0, 0x1dbf0, 0x1dca0, 0x1dc10,
              0x1dc30, 0x1db60, 0x1db70, 0x1db90):
        uc.hook_add(UC_HOOK_CODE, h_ext, begin=a, end=a)
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, h_un)

    err = None
    try:
        uc.emu_start(FN, FNEND, count=60_000_000)
    except UcError as e:
        err = "%s at pc=%#x" % (e, uc.reg_read(UC_ARM64_REG_PC))

    print("w2=%d w3=%d mode=%d arg6=%d  frames=%d" % (w2, w3, mode, arg6, nframes))
    print("  err                : %s" % err)
    print("  input stage ends   : %s" % st.get("inend", 0))
    print("  packer 0x1a6cc hits: %d" % st["pack"])
    print("  store  0x1a7dc hits: %d" % st["store"])
    if st["pack"]:
        print("  first x11 (=A base) : %#x  (expect %#x -> %s)"
              % (st["x11"][0], A_BUF, "MATCH" if st["x11"][0] == A_BUF else "differs"))
    if st["x13"]:
        print("  x13 write targets  : %s"
              % " ".join("%#x" % v for v in st["x13"]))
    import capstone as _cp
    _cs = _cp.Cs(_cp.CS_ARCH_ARM64, _cp.CS_MODE_ARM)
    print("  first 24 PCs:", " -> ".join("%#x"%a for a in seq[:24]))
    print("  top PCs:")
    for a,n in pcs.most_common(8):
        i=next(_cs.disasm(bytes(uc.mem_read(a,4)),a),None)
        print("     %#x x%-6d %-7s %s" % (a,n,i.mnemonic if i else '?', i.op_str if i else ''))
    for nm, addr in (("A = h+0x1203A0", A_BUF), ("B = h+0x1303A0", B_BUF)):
        b = bytes(uc.mem_read(addr, dump))
        nz = sum(1 for x in b if x)
        ones = sum(bin(x).count("1") for x in b)
        print("  %s first %d bytes: %s" % (nm, dump, " ".join("%02x" % x for x in b[:32])))
        print("       nonzero=%d/%d  bit-density=%.4f  ones=%d"
              % (nz, dump, ones / (8.0 * dump), ones))
    return st


if __name__ == "__main__":
    a = sys.argv[1:]
    main(w2=int(a[0]) if a else 4096)
