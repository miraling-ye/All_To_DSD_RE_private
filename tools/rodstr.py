import sys, re
from elftools.elf.elffile import ELFFile

path = sys.argv[1]
f = open(path, 'rb')
elf = ELFFile(f)
for sec in elf.iter_sections():
    if sec.name in ('.rodata', '.data.rel.ro', '.data'):
        d = sec.data()
        print('### section', sec.name, hex(sec['sh_addr']), 'size', len(d))
        cur = b''
        start = 0
        for i, ch in enumerate(d):
            if 32 <= ch < 127:
                if not cur:
                    start = i
                cur += bytes([ch])
            else:
                if len(cur) >= 4:
                    print('  %08x  %s' % (sec['sh_addr'] + start, cur.decode('ascii', 'ignore')))
                cur = b''
