python3 - <<'P'
b=open('/b/mtd0-u-boot.bin','rb').read(); r=bytearray(b[0x40:]) ; open('/tmp/u.bin','wb').write(r)
P
head -c 4194304 /dev/zero > /tmp/bios; qemu-system-mipsel -M malta -cpu 24KEc -m 32 -nographic -monitor none -serial null -bios /tmp/bios -S -gdb tcp::1234 -device loader,file=/tmp/u.bin,addr=0x200000,force-raw=on >/tmp/q 2>&1 &
sleep 2; timeout 110 gdb-multiarch -nx -batch -x /p/installer/tests/uboot_image.py 2>&1 | grep -E "PASS|FAIL|rror|lost"
