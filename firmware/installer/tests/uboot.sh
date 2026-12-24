#!/bin/bash
# uboot.sh uboot.py|uboot_image.py: run the plug's own bootloader code, taken from the backup, in QEMU under gdb
tail -c +65 /b/mtd0-u-boot.bin > /tmp/u.bin; head -c 4194304 /dev/zero > /tmp/bios
qemu-system-mipsel -M malta -cpu 24KEc -m 32 -nographic -monitor none -serial null -bios /tmp/bios -S -gdb tcp::1234 -device loader,file=/tmp/u.bin,addr=0x200000,force-raw=on >/tmp/q 2>&1 &
sleep 2; timeout 110 gdb-multiarch -nx -batch -x "/p/installer/tests/$1" 2>&1 | grep -E 'PASS|FAIL|BOOTL|rror|lost'
