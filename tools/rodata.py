import sys, struct
from elftools.elf.elffile import ELFFile

path = sys.argv[1]
lo = int(sys.argv[2], 0); hi = int(sys.argv[3], 0)
f = open(path, 'rb')
elf = ELFFile(f)
segs = [s for s in elf.iter_segments() if s['p_type'] == 'PT_LOAD']

def read_at(v, n):
    for s in segs:
        if s['p_vaddr'] <= v < s['p_vaddr'] + s['p_filesz']:
            d = s.data(); o = v - s['p_vaddr']
            return d[o:o+n]
    return b''

data = read_at(lo, hi-lo)
for i in range(0, len(data)-7, 8):
    v = struct.unpack_from('<d', data, i)[0]
    f32 = struct.unpack_from('<f', data, i)[0]
    iv = struct.unpack_from('<q', data, i)[0]
    print('%08x  %-24.17g  (f32 %-14.6g)  i64 %d' % (lo+i, v, f32, iv))
