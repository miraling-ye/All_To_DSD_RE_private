import sys, os
from elftools.elf.elffile import ELFFile
from capstone import *

path = sys.argv[1]
want = sys.argv[2:]
with open(path, 'rb') as f:
    elf = ELFFile(f)
    symtab = elf.get_section_by_name('.dynsym')
    syms = {}
    undef = []
    for s in symtab.iter_symbols():
        if not s.name:
            continue
        if s['st_shndx'] == 'SHN_UNDEF':
            undef.append(s.name)
        else:
            syms.setdefault(s.name, s['st_value'])
    print('=== UNDEFINED IMPORTS ===')
    print(', '.join(sorted(set(undef))))
    print()
    textsec = None
    for name in ('.text', '.plt', '.plt.sec'):
        s = elf.get_section_by_name(name)
        if s:
            textsec = s
            break
    addr2off = {}
    for seg in elf.iter_segments():
        if seg['p_type'] == 'PT_LOAD':
            for i in range(seg['p_filesz']):
                pass
    def read_at(vaddr, size):
        for seg in elf.iter_segments():
            if seg['p_type'] == 'PT_LOAD' and seg['p_vaddr'] <= vaddr < seg['p_vaddr'] + seg['p_filesz']:
                off = seg['p_offset'] + (vaddr - seg['p_vaddr'])
                return seg.data()[vaddr - seg['p_vaddr']: vaddr - seg['p_vaddr'] + size]
        return b''

    md = Cs(CS_ARCH_ARM64, CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    for w in want:
        if w not in syms:
            print('!! symbol not found:', w)
            continue
        addr = syms[w]
        code = read_at(addr, 0x400)
        # function size: use next symbol addr
        nxts = [v for v in syms.values() if v > addr]
        size = (min(nxts) - addr) if nxts else 0x200
        size = min(size, 0x800)
        print('=== %s @ %s (size~%d) ===' % (w, hex(addr), size))
        for ins in md.disasm(code[:size], addr):
            print('  %08x  %-8s %s' % (ins.address, ins.mnemonic, ins.op_str))
        print()
