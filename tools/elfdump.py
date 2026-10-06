import sys, os
from elftools.elf.elffile import ELFFile

def dump(path):
    with open(path, 'rb') as f:
        elf = ELFFile(f)
        print('#####', os.path.basename(path), '#####')
        print('--- ALL dynsym FUNC/OBJECT ---')
        for secname in ('.dynsym',):
            sec = elf.get_section_by_name(secname)
            if not sec:
                continue
            for sym in sec.iter_symbols():
                if sym.name and sym['st_info']['type'] in ('STT_FUNC', 'STT_OBJECT'):
                    print('  %s %-8s %s' % (hex(sym['st_value']), sym['st_info']['type'], sym.name))
        print('--- ALL strings (len>=5) ---')
        for sec in elf.iter_sections():
            if sec['sh_type'] == 'SHT_STRTAB':
                for s in sec.data().split(b'\x00'):
                    if len(s) >= 5:
                        t = s.decode('utf-8', 'ignore')
                        if t.isprintable() or ' ' in t:
                            print('  [s]', t)

for p in sys.argv[1:]:
    dump(p)
    print()
