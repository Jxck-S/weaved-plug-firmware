"""Runs the plug's own bootloader code (from the backup) in gdb/QEMU. Only the environment, console and reset calls are stubbed."""
import gdb,struct
X=lambda c:gdb.execute(c,to_string=True); reg=lambda r:int(gdb.parse_and_eval('$'+r))&0xffffffff
for c in ('set architecture mips:isa32r2','set endian little','set pagination off','set confirm off','target remote :1234'): X(c)
def s(a):
    try: return gdb.selected_inferior().read_memory(a,96).tobytes().split(b'\0')[0].decode('latin1')
    except gdb.error: return '?'
F={'getenv':0x8020c7e0,'setenv':0x8020c718,'saveenv':0x8020f4d0,'printf':0x8020d09c,'reset':0x80214f40}
bp={}
for n,a in F.items(): X('hbreak *%#x'%a) if len(bp)<1 else X('break *%#x'%a); bp[a]=n
def run(env,entry):
    """returns (result, saves): 'A 0xbc050000' / 'B 0xbc7c0000' when it starts booting an image, or 'reset'"""
    M=gdb.selected_inferior(); W=0x80f00000; M.write_memory(W,struct.pack('<4I',W+64,W+64,W+64,0)+bytes(48)+b'BC050000\0'+bytes(200))
    for r,v in dict(sp=0x80e00000,gp=0x8021a740,t9=entry,a0=0x80f00100,a1=0,a2=2,a3=W,ra=0x80f10000,pc=entry).items(): X('set $%s=%#x'%(r,v))
    sv=0; slot='?'
    for _ in range(200):
        X('continue'); n=bp.get(reg('pc')); a0,a1=reg('a0'),reg('a1'); ret=0
        if n is None: return 'lost at %#x'%reg('pc'),sv
        if n=='printf':
            m=s(a0)
            if 'Trying to boot from' in m and 'fail' not in m: slot=m.split('from ')[1][0]
            if 'Booting image' in m: return {0xbc050000:'A',0xbc7c0000:'B'}.get(a1,hex(a1)),sv
        elif n=='getenv':
            k=s(a0)
            if k in env: ret=0x80f20000+(sum(map(ord,k))%64)*256; M.write_memory(ret,env[k].encode()+b'\0')
        elif n=='setenv': env[s(a0)]=s(a1)
        elif n=='saveenv': sv+=1
        elif n=='reset': return 'reset',sv
        X('set $v0=%#x'%ret); X('set $pc=$ra')
    return 'loop',sv
bad=0; A='A'; B='B'; CH,FH=0x80209eb4,0x80209650
def t(name,env,steps):
    """steps: list of (entry, expected). Settings persist only if the bootloader saved them."""
    global bad; saved=dict(env); got=[]
    for en,_ in steps:
        e=dict(saved); r,sv=run(e,en); got.append(r); saved=e if sv else saved
    ok=got==[w for _,w in steps]; bad+=not ok; print('PASS' if ok else 'FAIL','bootloader:',name,'->',got,'| ends with bootstate',saved.get('bootstate'))
Z={'bootstate':'0','check_boot':'0'}; T3={'bootstate':'3','check_boot':'0'}; T2={'bootstate':'2','check_boot':'0'}
t('today: slot A every time',Z,[(CH,A)]*2)
t('settings lost: slot A',{},[(CH,A)]*2)
t('trial, never confirmed (hang, crash, no Wi-Fi): B once, then reset, then A for good',T3,[(CH,B),(CH,A),(CH,A)])
t('trial, unbootable image: B, failure handler resets, then A for good',T3,[(CH,B),(FH,'reset'),(CH,A),(CH,A)])
t('confirmed: B every time',T2,[(CH,B)]*3)
t('KNOWN LIMIT confirmed then corrupted: retries B, no fallback',T2,[(CH,B),(FH,'reset'),(CH,B)])
print('BOOTLOADER','ALL PASS' if not bad else 'FAILED'); X('kill')
