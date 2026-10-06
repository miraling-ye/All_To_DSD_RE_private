"""Fast exact reference chain (Dekker FMA in pure float, no Fraction).

Verified against the Fraction-exact version before use: the 5-stage chain plus
quantiser must agree bit for bit, otherwise a "payload matches" result would
mean nothing.
"""
import re
import struct

_S = open(r"H:\ALL_TO_DSD\src\flac2dsf.cpp", encoding="utf-8").read()
_SPLIT = 134217729.0


def _tbl(name):
    m = re.search(re.escape(name) + r"\[[^\]]*\]\s*=\s*\{(.*?)\};", _S, re.S)
    if m:
        return [float(x) for x in re.findall(r"-?\d+\.?\d*(?:[eE][-+]?\d+)?", m.group(1))]
    m = re.search(re.escape(name) + r"\s*=\s*(-?\d+\.?\d*(?:[eE][-+]?\d+)?)", _S)
    if m:
        return [float(m.group(1))]
    raise KeyError(name)


CO = {k: _tbl("kBq" + k)[0] for k in ("9", "10", "11", "12", "13", "14", "15")}
NTF = {0: (_tbl("kJmA0"), _tbl("kJmB0")),
       1: (_tbl("kJmA1"), _tbl("kJmB1")),
       2: (_tbl("kJmA2"), _tbl("kJmB2"))}


def jfma(a, b, c):
    """correctly-rounded a*b+c, same construction as the C++ jfma"""
    p = a * b
    if p != p or p in (float("inf"), float("-inf")):
        return p + c
    ca = _SPLIT * a
    ah = ca - (ca - a)
    al = a - ah
    cb = _SPLIT * b
    bh = cb - (cb - b)
    bl = b - bh
    err = ((ah * bh - p) + ah * bl + al * bh) + al * bl
    s = p + c
    bv = s - p
    av = s - bv
    r = (p - av) + (c - bv)
    return s + (err + r)


def stage(A, st, c=CO):
    """A: zero-stuffed input list.  st = (d1, Dm2, Dm1, Am1)."""
    d1, Dm2, Dm1, Am1 = st
    out = []
    a9, a10, a11, a12, a13, a14, a15 = (c["9"], c["10"], c["11"], c["12"],
                                        c["13"], c["14"], c["15"])
    ap = Am1
    for a in A:
        d1k = jfma(d1, a15, ap * a14)
        d0 = jfma(d1k, a15, a * a14)
        d5 = d1k + d0
        u = jfma(Dm1, a10, Dm2 * a9)
        Dk = jfma(d5, a11, u)
        q = jfma(Dm1, a13, Dk * a12)
        out.append(jfma(Dm2, a12, q))
        d1, Dm2, Dm1, ap = d1k, Dm1, Dk, a
    return out, (d1, Dm2, Dm1, ap)


def zero_stuff(v):
    o = [0.0] * (2 * len(v))
    o[0::2] = v
    return o


def chain(pcm, mode=0, states=None):
    v = list(pcm)
    st = list(states) if states else [(0.0, 0.0, 0.0, 0.0)] * 5
    for k in range(5):
        v, st[k] = stage(zero_stuff(v), st[k])
    return v, st


def quant(tbl, mode, d8=16.0):
    """mode selects ONLY the tap set (A/B coefficients).

    d8 is the quantiser drive scale and is INDEPENDENT of mode on the real
    w3=32 path: d8 = 16 - arg6, and arg6 comes from g_audio_play_config+0x68
    which has no writer (RE doc sec.73/74/80), so arg6 == 0 and d8 == 16 for
    every mode.  The old `d8 = 16 - mode` was an artefact of the w3=24
    synthetic harness, where the harness fed arg6 = mode.  Do not reintroduce
    that coupling.
    """
    Ar, Br = NTF[mode]
    taps = len(Ar)
    d8 = float(d8)
    qs = [0.0] * 8
    bits = bytearray(len(tbl))
    ones = 0
    for i, t in enumerate(tbl):
        v = qs[0] * Ar[0]
        for j in range(1, taps - 1):
            v = jfma(qs[j], Ar[j], v)
        v = jfma(t, d8, v)
        v = jfma(qs[taps - 1], Ar[taps - 1], v)
        u = qs[0] * Br[0]
        for j in range(1, taps):
            u = jfma(qs[j], Br[j], u)
        if v >= 0.0:
            bits[i] = 49
            ones += 1
        else:
            bits[i] = 48
        q = 1.0 if v < 0.0 else -1.0
        qs = [((u + v) + q)] + qs[:taps - 1] + [0.0] * (8 - taps)
    return bytes(bits), ones


def pack_bits(bits):
    out = bytearray()
    n = len(bits)
    for q in range(0, n, 8):
        v = 0
        for k in range(8):
            if q + k < n and bits[q + k] == 49:
                v |= 1 << (7 - k)
        out.append(v)
    return bytes(out)


def quant_bytes(tbl, mode, d8=16.0):
    """Intermediate 1-bit-per-byte stream, values {0,1} (firmware layout)."""
    bits, _ = quant(tbl, mode, d8)
    return bytes(0 if b == 48 else 1 for b in bits)


def pack_msb(bits01):
    """8 consecutive 1-bit-per-byte samples -> one byte, MSB first."""
    out = bytearray()
    for q in range(0, len(bits01), 8):
        v = 0
        for k in range(8):
            if q + k < len(bits01) and bits01[q + k]:
                v |= 1 << (7 - k)
        out.append(v)
    return bytes(out)


def interleave_AB(A, B):
    """[A][B] byte interleave."""
    out = bytearray()
    for i in range(max(len(A), len(B))):
        if i < len(A):
            out.append(A[i])
        if i < len(B):
            out.append(B[i])
    return bytes(out)


def deinterleave_AB(packed, nbytes):
    """Inverse of interleave_AB; returns (A, B)."""
    A = bytearray()
    B = bytearray()
    for i in range(0, min(len(packed), 2 * nbytes), 2):
        A.append(packed[i])
        if i + 1 < len(packed):
            B.append(packed[i + 1])
    return bytes(A), bytes(B)


def int32_to_norm(raw_i32, scale=2.0 ** 31):
    """Real device input scale: int32 -> [-1,1) (RE doc sec.80 G_input=1/2^31)."""
    import struct as _s
    out = []
    for i in range(0, len(raw_i32) - 3, 4):
        (v,) = _s.unpack_from("<i", raw_i32, i)
        out.append(v / scale)
    return out


def split_stereo_int32(raw_i32):
    import struct as _s
    L, R = [], []
    for i in range(0, len(raw_i32) - 7, 8):
        (l,) = _s.unpack_from("<i", raw_i32, i)
        (r,) = _s.unpack_from("<i", raw_i32, i + 4)
        L.append(l / 2.0 ** 31)
        R.append(r / 2.0 ** 31)
    return L, R


def reference_real32(raw_i32, mode=0, d8=16.0):
    """Full REAL w3=32 chain.

    raw_i32: the exact firmware input bytes (int32 stereo interleaved)
    returns (A01, B01, packed) with A01/B01 one byte per 1-bit sample.
    """
    L, R = split_stereo_int32(raw_i32)
    tL, _ = chain(L, mode)
    tR, _ = chain(R, mode)
    A = quant_bytes(tL, mode, d8)
    B = quant_bytes(tR, mode, d8)
    return A, B, interleave_AB(pack_msb(A), pack_msb(B))