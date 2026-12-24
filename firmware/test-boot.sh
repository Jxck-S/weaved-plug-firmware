#!/bin/bash
# test-boot.sh <uImage> <expected vmlinux+dtb>: repeat U-Boot 1.1.3's checks and copy, run the loader on an emulated 24KEc with 32 MB
W=$(mktemp -d)
python3 - "$1" $W/ram.bin <<'P' || exit 1
import sys,struct,zlib
b=open(sys.argv[1],'rb').read(); h=struct.unpack('>7I4B',b[:32]); d=b[64:64+h[3]]
assert h[0]==0x27051956 and zlib.crc32(b[:4]+b'\0'*4+b[8:64])==h[1],'header crc'
assert zlib.crc32(d)==h[6],'data crc'; assert h[8:10]==(5,2) and h[10]==0 and h[4]==h[5]==0x80000000,'type/arch/address'
open(sys.argv[2],'wb').write(d); print('bootloader checks: OK, payload',len(d),'bytes')
P
head -c 4194304 /dev/zero > $W/bios.bin
qemu-system-mipsel -M malta -cpu 24KEc -m 32 -nographic -monitor none -serial null -bios $W/bios.bin -S -gdb tcp::1234 \
  -device loader,file=$W/ram.bin,addr=0x0,force-raw=on >$W/q.log 2>&1 & Q=$!
sleep 2; N=$(stat -c %s "$2")
cat > $W/g <<G
set architecture mips:isa32r2
set endian little
set pagination off
set confirm off
target remote :1234
set \$sp=0x81fff000
set \$pc=0x80000000
stepi
stepi
stepi
hbreak *0x80000000
continue
printf "STAGE kernel entry, pc=%x, first word=%x\n", \$pc, *(unsigned int*)0x80000000
dump binary memory $W/mem.bin 0x80000000 (0x80000000+$N)
kill
G
timeout 60 gdb-multiarch -batch -x $W/g 2>&1 | grep -E 'STAGE|rror|Cannot'; kill $Q 2>/dev/null; cat $W/q.log | head -5
cmp $W/mem.bin "$2" && echo "RESULT: kernel in RAM matches byte for byte" || echo "RESULT: FAILED"
