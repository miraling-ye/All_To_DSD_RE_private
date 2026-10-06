import struct, sys
from unicorn import Uc, UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_CODE, UC_HOOK_MEM_UNMAPPED, UcError
from unicorn.arm64_const import *
SO = r"H:\ALL_TO_DSD\vendor_pull\lib64\libfiioaudio.so"
H,HS = 0x20000000, 0x400000
ST,STS = 0x30000000, 0x200000
IN,INS = 0x28000000, 0x400000
FN, FNEND = 0x19d90, 0x1a320
VALS = [1, -1, 32768, -32768, 1<<24, -(1<<24), (1<<31)-1, -(1<<31), 0x01020304, 0x05060708]
uc = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
d = open(SO,'rb').read()
e_phoff,=struct.unpack_from("<Q",d,0x20); e_phes,e_phn=struct.unpack_from("<HH",d,0x36)
for i in range(e_phn):
    o=e_phoff+i*e_phes; pt,=struct.unpack_from("<I",d,o)
    po,pv,_pa,pf,pm,_al=struct.unpack_from("<QQQQQQ",d,o+8)
    if pt!=1: continue
    b=pv&~0xFFF; sz=((pv+pm-b)+0xFFF)&~0xFFF
    try: uc.mem_map(b,sz)
    except Exception: pass
    if pf: uc.mem_write(pv,d[po:po+pf])
for a,s in ((H,HS),(ST,STS),(IN,INS)): uc.mem_map(a,s)
uc.mem_write(0x1f410, struct.pack("<Q",H))
buf=b''.join(struct.pack("<i",v) for v in VALS for _ in (0,))  # L only
# build interleaved L=v, R=0
buf=b''
for v in VALS: buf += struct.pack("<ii", v, 0)
uc.mem_write(IN, buf)
sp=ST+STS-0x400
uc.reg_write(UC_ARM64_REG_SP,sp); uc.reg_write(UC_ARM64_REG_X29,sp+0x170)
uc.reg_write(UC_ARM64_REG_LR,0x1f000)
uc.reg_write(UC_ARM64_REG_X0,IN); uc.reg_write(UC_ARM64_REG_X1,0)
uc.reg_write(UC_ARM64_REG_X2,len(buf)); uc.reg_write(UC_ARM64_REG_X3,32)
uc.reg_write(UC_ARM64_REG_X4,0); uc.reg_write(UC_ARM64_REG_X5,0)
uc.reg_write(UC_ARM64_REG_X6,0); uc.reg_write(UC_ARM64_REG_X7,0)
uc.reg_write(UC_ARM64_REG_PC,FN)
got=[]
def d0(u): return struct.unpack("<d", struct.pack("<Q", u.reg_read(UC_ARM64_REG_D0)))[0]
def h_tpidr(u,a,s,_):
    t=0x38000000
    try: u.mem_map(t,0x1000)
    except Exception: pass
    u.mem_write(t+0x28, struct.pack("<Q",0xC0DEC0DEC0DEC0DE))
    u.reg_write(UC_ARM64_REG_X10,0xC0DEC0DEC0DEC0DE); u.reg_write(14,t)
    u.reg_write(UC_ARM64_REG_PC,a+4)
def h_cp(u,a,s,_):
    x0=u.reg_read(UC_ARM64_REG_X0);x1=u.reg_read(UC_ARM64_REG_X1);x2=u.reg_read(UC_ARM64_REG_X2)
    try: src=bytes(u.mem_read(x1,min(x2,65536))); u.mem_write(x0,src[:x2])
    except Exception: pass
    u.reg_write(UC_ARM64_REG_PC,u.reg_read(UC_ARM64_REG_LR))
def h_L(u,a,s,_):
    if a==0x1a000: got.append(('L', u.reg_read(UC_ARM64_REG_X21), d0(u)))
def h_un(u,acc,addr,sz,val,_):
    u.emu_stop(); return False
# hook every PLT stub (bl targets) generically: 0x1d358,0x1d3c4,0x1d888 + 0x1e040
# 0x1d358/0x1d3c4/0x1d888 are REAL function bodies (bti c entry), not PLT stubs: do not hook
uc.hook_add(UC_HOOK_CODE,h_cp,begin=0x1e040,end=0x1e040)
uc.hook_add(UC_HOOK_CODE,h_cp,begin=0x1daf0,end=0x1daf0)
uc.hook_add(UC_HOOK_CODE,h_L,begin=0x1a000,end=0x1a000)
uc.hook_add(UC_HOOK_CODE,h_tpidr,begin=0x19dc0,end=0x19dc0)
uc.hook_add(UC_HOOK_MEM_UNMAPPED,h_un)
import collections
pcs = collections.Counter()
seq = []
def h_all(u,a,sz,_):
    pcs[a]+=1
    if a==0x1a000: got.append(('L', u.reg_read(UC_ARM64_REG_X21), d0(u)))
    seq.append(a)
    if sum(pcs.values())>2_000_000: u.emu_stop()
uc.hook_add(UC_HOOK_CODE,h_all,begin=0x19d90,end=0x1a400)
try: uc.emu_start(FN,FNEND,count=5_000_000)
except UcError as e: print("stopped:",e,"pc=0x%x"%uc.reg_read(UC_ARM64_REG_PC))
import capstone
_cs = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_ARM)
print("first 70 PCs in order:")
for a in seq[:70]:
    i = next(_cs.disasm(bytes(uc.mem_read(a,4)), a), None)
    print("   %#x  %-7s %s" % (a, i.mnemonic if i else '?', i.op_str if i else ''))
print("reached 0x19f8c:", 0x19f8c in seq, " reached 0x19fec:", 0x19fec in seq)
print("top PCs:")
for a,n in pcs.most_common(10): print("   %#x x%d"%(a,n))
print("captured %d L-samples (expected %d)" % (len(got), len(VALS)))
print("%14s %10s %24s %18s" % ("int32","L@x21","d0 (converted)","G=d0/int32"))
for k,(ch,addr,v) in enumerate(got[:len(VALS)]):
    off = addr - IN
    iv = struct.unpack_from("<i", buf, off)[0]
    g = (v/iv) if iv else float('nan')
    print("%14d %10d %24.17g %18.12g" % (iv, off, v, g))
