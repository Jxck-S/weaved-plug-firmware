"""Runs the plug's own bootloader code (from the backup) in gdb/QEMU. Only the environment, console and reset calls are stubbed."""
import gdb,struct
X=lambda c:gdb.execute(c,to_string=True); reg=lambda r:int(gdb.parse_and_eval('$'+r))&0xffffffff
for c in ('set architecture mips:isa32r2','set endian little','set pagination off','set confirm off','target remote :1234'): X(c)
def s(a):
    try: return gdb.selected_inferior().read_memory(a,96).tobytes().split(b'\0')[0].decode('latin1')
    except gdb.error: return '?'
F={'getenv':0x8020c7e0,'setenv':0x8020c718,'saveenv':0x8020f4d0,'printf':0x8020d09c,'reset':0x80214f40,'flashread':0x80207600,'KERNEL':0x80000000}
bp={}
for n,a in F.items(): X('hbreak *%#x'%a) if len(bp)<1 else X('break *%#x'%a); bp[a]=n
import os
IMG=open('/w/out/plug/bin/'+[f for f in os.listdir('/w/out/plug/bin') if f.endswith('sysupgrade.bin')][0],'rb').read()
FW=open('/b/mtd3-firmware.bin','rb').read()
def go(name,slotb,want):
    flash=bytearray(b'\xff'*0x1000000); flash[0x50000:0x50000+len(FW)]=FW; flash[0x7c0000:]=b'\xff'*0x840000; flash[0x7c0000:0x7c0000+len(slotb)]=slotb
    env={'bootstate':'3','check_boot':'0'}; saved=dict(env); trace=[]; M=gdb.selected_inferior(); W=0x80f00000
    for boot in range(3):
        env=dict(saved); entry=0x80209eb4; M.write_memory(W,struct.pack('<4I',W+64,W+64,W+64,0)+bytes(48)+b'BC050000\0'+bytes(200))
        for r,v in dict(sp=0x81e00000,gp=0x8021a740,t9=entry,a0=0x80f00100,a1=0,a2=2,a3=W,ra=0x80f10000,pc=entry).items(): X('set $%s=%#x'%(r,v))
        at='?'; res='?'
        for _ in range(3000):
            X('continue'); n=bp.get(reg('pc')); a0,a1,a2=reg('a0'),reg('a1'),reg('a2'); ret=0
            if n is None: res='lost at %#x'%reg('pc'); break
            if n=='KERNEL':
                hd=M.read_memory(0x80000000,64).tobytes(); res='kernel started'
                if at=='B':
                    n0=struct.unpack('>I',IMG[12:16])[0]; res+=' (memory matches image: %s)'%(M.read_memory(0x80000000,n0).tobytes()==IMG[64:64+n0])
                break
            if n=='printf':
                m=s(a0)
                if 'Booting image' in m: at={0xbc050000:'A',0xbc7c0000:'B'}.get(a1,hex(a1))
                elif 'Transferring control' in m:
                    n0=struct.unpack('>I',IMG[12:16])[0]; ok=a1==0x80000000 and M.read_memory(0x80000000,n0).tobytes()==IMG[64:64+n0]
                    res='hands over to the kernel at %#x (memory matches image: %s)'%(a1,ok); break
                elif any(k in m for k in('Bad','fail','ERROR')): trace.append(m.strip())
            elif n=='flashread':
                M.write_memory(a0,bytes(flash[a1:a1+a2])); ret=a2
            elif n=='getenv':
                k=s(a0)
                if k in env: ret=0x80f20000+(sum(map(ord,k))%64)*256; M.write_memory(ret,env[k].encode()+b'\0')
            elif n=='setenv': env[s(a0)]=s(a1)
            elif n=='saveenv': saved=dict(env)
            elif n=='reset': res='reset'; break
            X('set $v0=%#x'%ret); X('set $pc=$ra')
        trace.append('%s: %s'%(at,res))
        if at=='A' : break
        if 'hands over' in res: break
    print('PASS' if want in ' | '.join(trace) and (at=='B' or saved.get('bootstate')=='0') else 'FAIL',name,'->',' | '.join(trace),'| bootstate',saved.get('bootstate'))
junk=b'NOT FIRMWARE: rollback rehearsal. '*6000
which=os.environ['CASE']
if which=='junk': go('rehearsal junk',junk,'reset | ')
if which=='empty': go('empty slot B',b'','reset | ')
if which=='damaged': go('damaged kernel',IMG[:900000]+b'\0\0\0\0'+IMG[900004:],'reset | ')
if which=='real': go('real image 0.1.2',IMG,'memory matches image: True')
X('kill')
