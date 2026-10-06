"""Real w3=32 golden-vector capture: firmware side.

Emits a provenance artifact set for the REAL device input path
(int32 stereo, 8 B/frame, w3=32) so that firmware / Python / C++ can be
compared byte for byte:

    input.int32          the exact int32 stereo fed in
    intermediate_A.bin   handle+0x1203A0  (1-bit channel A, packer input)
    intermediate_B.bin   handle+0x1303A0  (1-bit channel B)
    packed_fw.bin        handle+0xC0005A   (8:1 packed DSD, packer output)
    .meta                registers, counts, input generation parameters

Input generators are deliberately ASYMMETRIC (L != R, different sequences)
so that a swap, a polarity flip or a channel-major/channel-interleaved
mistake cannot pass.
"""
import hashlib
import json
import os
import struct
import sys

from unicorn import (Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE,
                     UC_HOOK_MEM_UNMAPPED, UcError)
from unicorn.arm64_const import *

SO = r"H:\ALL_TO_DSD\vendor_pull\lib64\libfiioaudio.so"
HANDLE, HANDLESZ = 0x20000000, 0x1000000
STACK, STACKSZ = 0x30000000, 0x200000
INPUT = HANDLE + 0x400000
FN = 0x19d90
FN_END = 0x1a9c0
OFF_A, OFF_B, OFF_OUT = 0x1203A0, 0x1303A0, 0xC0005A
N_OUT = 512                      # observed st1 {v6.s}[0] count


def lcg(state):
    return (1103515245 * state + 12345) & 0x7FFFFFFF


def gen_input(kind, nframes):
    """Asymmetric generators: L and R never equal."""
    L, R = [], []
    for k in range(nframes):
        if kind == "asym":
            L.append((k * 2654435761) & 0x7FFFFFFF)
            R.append((lcg(k + 7) ^ 0x5A5A5A5A) & 0x7FFFFFFF)
        elif kind == "impL":
            L.append(0x40000000 if k == 3 else 0)
            R.append(0x01010101 if k == 3 else 0)
        elif kind == "impR":
            L.append(0x02020202 if k == 3 else 0)
            R.append(-0x40000000 if k == 3 else 0)
        elif kind == "alt":
            a = 0x30000000 if (k % 2 == 0) else -0x30000000
            b = -0x10000000 if (k % 2 == 0) else 0x20000000
            L.append(a)
            R.append(b)
        elif kind == "full":
            L.append(0x7FFFFFFF if (k % 2 == 0) else -0x7FFFFFFF)
            R.append(0x40000000 if (k % 2 == 0) else -0x40000000)
        elif kind == "small":
            L.append(3 if (k % 2 == 0) else -5)
            R.append(-7 if (k % 2 == 0) else 11)
        else:
            raise ValueError(kind)
    buf = bytearray()
    for a, b in zip(L, R):
        buf += struct.pack("<ii", a, b)
    return bytes(buf), L, R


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
        size = ((pv + pm - b) + 0xFFF) & ~0xFFF
        try:
            uc.mem_map(b, size)
        except Exception:
            pass
        if pf:
            uc.mem_write(pv, d[po:po + pf])


def capture(kind, nframes, mode, arg6, outdir):
    uc = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
    load_elf(uc)
    for a, s in ((HANDLE, HANDLESZ), (STACK, STACKSZ)):
        uc.mem_map(a, s)
    uc.mem_write(0x1f410, struct.pack("<Q", HANDLE))

    buf, L, R = gen_input(kind, nframes)
    uc.mem_write(INPUT, buf)
    w2 = len(buf)

    sp = STACK + STACKSZ - 0x400
    uc.reg_write(UC_ARM64_REG_SP, sp)
    uc.reg_write(UC_ARM64_REG_X29, sp + 0x170)
    uc.reg_write(UC_ARM64_REG_LR, 0x1f000)
    uc.reg_write(UC_ARM64_REG_X0, INPUT)
    uc.reg_write(UC_ARM64_REG_X1, HANDLE + OFF_OUT)
    uc.reg_write(UC_ARM64_REG_X2, w2)
    uc.reg_write(UC_ARM64_REG_X3, 32)
    uc.reg_write(UC_ARM64_REG_X4, 0)
    uc.reg_write(UC_ARM64_REG_X5, 0)
    uc.reg_write(UC_ARM64_REG_X6, mode)
    uc.reg_write(UC_ARM64_REG_X7, arg6)
    uc.reg_write(UC_ARM64_REG_PC, FN)

    st = {"pack": 0, "store": 0, "ret": None}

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

    def h_cp(u, a, s, _):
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

    def h_store(u, a, s, _):
        st["store"] += 1

    def h_ret(u, a, s, _):
        st["ret"] = u.reg_read(UC_ARM64_REG_W0)

    uc.hook_add(UC_HOOK_CODE, h_tpidr, begin=0x19dc0, end=0x19dc0)
    for a in (0x1e040, 0x1daf0, 0x1dba0, 0x1dbf0, 0x1dca0, 0x1dc10,
              0x1dc30, 0x1db60, 0x1db70, 0x1db90, 0x1e060, 0x1e020):
        uc.hook_add(UC_HOOK_CODE, h_cp, begin=a, end=a)
    uc.hook_add(UC_HOOK_CODE, h_pack, begin=0x1a6cc, end=0x1a6cc)
    uc.hook_add(UC_HOOK_CODE, h_store, begin=0x1a7dc, end=0x1a7dc)
    uc.hook_add(UC_HOOK_CODE, h_ret, begin=0x1f000, end=0x1f000)
    uc.hook_add(UC_HOOK_MEM_UNMAPPED, lambda *a: False)

    err = None
    try:
        uc.emu_start(FN, FN_END, count=80_000_000)
    except UcError as e:
        err = "%s pc=%#x" % (e, uc.reg_read(UC_ARM64_REG_PC))

    nout = st["store"] * 4
    # intermediate must be read in FULL: packed/2 bytes per channel
    n_int = (nout // 2 * 8) if nout else 4096   # packed/2 bytes per ch = 8 bits/byte -> one intermediate byte per bit
    A = bytes(uc.mem_read(HANDLE + OFF_A, n_int))
    B = bytes(uc.mem_read(HANDLE + OFF_B, n_int))
    P = bytes(uc.mem_read(HANDLE + OFF_OUT, nout or 512))

    os.makedirs(outdir, exist_ok=True)
    base = "%s_m%d_a%d" % (kind, mode, arg6)
    open(os.path.join(outdir, base + "_input.int32"), "wb").write(buf)
    open(os.path.join(outdir, base + "_intermediate_A.bin"), "wb").write(A)
    open(os.path.join(outdir, base + "_intermediate_B.bin"), "wb").write(B)
    open(os.path.join(outdir, base + "_packed_fw.bin"), "wb").write(P)

    def sha(b):
        return hashlib.sha256(b).hexdigest()

    def dens(b):
        """nonzero fraction -- correct for 1-bit-per-byte intermediates"""
        return round(sum(1 for x in b if x) / float(len(b)), 4)

    def bitdens(b):
        """popcount/8 -- correct for 8-bit-per-byte packed streams"""
        return round(sum(bin(x).count("1") for x in b) / (8.0 * len(b)), 4)

    meta = dict(kind=kind, mode=mode, arg6=arg6, w3=32, w2=w2, nframes=nframes,
                L_first8=L[:8], R_first8=R[:8],
                packer_hits=st["pack"], store_hits=st["store"], retval=st["ret"],
                err=err, n_out=nout,
                sha_input=sha(buf), sha_A=sha(A), sha_B=sha(B), sha_packed=sha(P),
                density_A=dens(A), density_B=dens(B),
                bitdens_packed=bitdens(P),
                density_PA=bitdens(P[0::2]), density_PB=bitdens(P[1::2]),
                packed_head=" ".join("%02x" % x for x in P[:32]))
    open(os.path.join(outdir, base + ".meta"), "w").write(json.dumps(meta, indent=1))
    return meta


KINDS = ["asym", "impL", "impR", "alt", "full", "small"]

if __name__ == "__main__":
    outdir = sys.argv[1] if len(sys.argv) > 1 else r"H:\ALL_TO_DSD\golden\real32"
    modes = [int(x) for x in (sys.argv[2].split(",") if len(sys.argv) > 2 else ["0", "2"])]
    nf = int(sys.argv[3]) if len(sys.argv) > 3 else 128
    print("%-22s %5s %5s %7s %7s %9s %9s %s" %
          ("case", "pack", "store", "ret", "nout", "densA", "densP", "sha_packed[:12]"))
    for kind in KINDS:
        for m in modes:
            mt = capture(kind, nf, m, 0, outdir)
            print("%-22s %5d %5d %7s %7d %9.4f %9.4f %s" %
                  (os.path.basename(mt["kind"]) + "_m%d" % m, mt["packer_hits"],
                   mt["store_hits"], mt["retval"], mt["n_out"],
                   mt["density_A"], mt["bitdens_packed"], mt["sha_packed"][:12]))
    print("\nartifacts ->", outdir)
