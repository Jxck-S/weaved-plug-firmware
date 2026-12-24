/* slotb: put a new firmware in slot B of the Weaved plug from the old 14.07 system, then ask the
 * bootloader to try it once. Slot A, u-boot and factory are never written.
 *
 *   slotb check                          read-only: every precondition, and what would be moved
 *   slotb install <bytes> <crc32> <img   firmware, streamed on stdin so it never has to fit in RAM
 *   slotb rehearse <bytes> <crc32> <junk same, but the data must NOT be bootable (tests the rollback)
 *
 * Order (safe to lose power at any point): checks -> filesystem read-only -> copy settings blocks out of
 * slot B -> stream into slot B -> checksum and validate what is in flash -> write + verify boot setting -> reboot.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <unistd.h>
#include <mtd/mtd-user.h>

#define BLK 0x10000u
#define FW_SIZE 0xf90000u
#define DATA 0x540000u          /* start of the old settings filesystem, relative to "firmware" */
#define SLOTB 0x770000u         /* 0x7c0000 in flash */
#define SLOTB_SIZE (FW_SIZE - SLOTB)
#define SLOTA_USED 0x53b724u    /* old kernel + rootfs */
#define ENV_SIZE 0x1000u
#ifdef TEST
#define STALL 8
#else
#define STALL 60
#endif
#ifdef TEST
#define RAM_SIZE (64u << 20)
#else
#define RAM_SIZE (32u << 20)
#endif
#ifndef CRC_UBOOT
#error "build with -DCRC_UBOOT -DCRC_SLOTA from the verified backup"
#endif
#ifdef TEST
#define test_sync() sync() /* virtual flash is cached, the real one is not */
static const char *nm(const char *v, const char *d) { char *e = getenv(v); return e ? e : d; }
static void stop_at(int n) { char *e = getenv("STOP_AT"); if (e && atoi(e) == n) { printf("TEST: power cut at point %d\n", n); fflush(stdout); sync(); reboot(RB_AUTOBOOT); } }
#else
#define nm(v, d) (d)
#define stop_at(n) ((void)0)
#define test_sync() ((void)0)
#endif

static uint8_t *fw, first[BLK], in[BLK], env_old[BLK], env_new[BLK], tmp[BLK];
static int frozen;  /* 1 while the settings filesystem is read-only */
static int touched; /* 1 once flash has been changed */

/* "/" is an overlay that keeps /overlay open for writing, so it goes read-only first and comes back last */
static int freeze(int on)
{
	const char *root = nm("ROOTMNT", "/"), *ov = nm("OVERLAY", "/overlay");
	if (on) return mount(NULL, root, NULL, MS_REMOUNT | MS_RDONLY, NULL) || mount(NULL, ov, NULL, MS_REMOUNT | MS_RDONLY, NULL);
	return mount(NULL, ov, NULL, MS_REMOUNT, NULL) || mount(NULL, root, NULL, MS_REMOUNT, NULL);
}
static void die(const char *m)
{
	printf("STOP: %s (%s)\n%s\n", m, errno ? strerror(errno) : "no system error",
	       touched ? "Slot A is untouched and the boot setting was not armed." : "Nothing was changed.");
	if (frozen && !touched) printf("settings filesystem writable again: %s\n", freeze(0) ? "NO, reboot the plug" : "yes");
	if (touched) printf("Rebooting into the old firmware.\n");
	fflush(stdout);
	if (touched) { sleep(2); test_sync(); reboot(RB_AUTOBOOT); }
	exit(touched ? 3 : 2);
}
static void say(const char *m) { printf("%s\n", m); fflush(stdout); }

static uint32_t crc_add(uint32_t c, const uint8_t *p, uint32_t n) /* start with ~0, finish with ~ */
{
	static uint32_t t[256]; uint32_t x, i, k;
	if (!t[1]) for (i = 0; i < 256; i++) { for (x = i, k = 0; k < 8; k++) x = x & 1 ? x >> 1 ^ 0xedb88320u : x >> 1; t[i] = x; }
	while (n--) c = t[(c ^ *p++) & 255] ^ c >> 8;
	return c;
}
static uint32_t crc32(const uint8_t *p, uint32_t n) { return ~crc_add(~0u, p, n); }
static uint32_t be(const uint8_t *p) { return (uint32_t)p[0] << 24 | p[1] << 16 | p[2] << 8 | p[3]; }
static int blank(const uint8_t *p, uint32_t n) { while (n--) if (*p++ != 0xff) return 0; return 1; }

struct part { int idx; uint32_t size, erase; char dev[16]; };
static struct part find_part(const char *name, uint32_t want)
{
	struct part p = { -1, 0, 0, "" }; char l[256], q[128]; int n = 0, i; unsigned s, e;
	FILE *f = fopen("/proc/mtd", "r"); if (!f) die("cannot read /proc/mtd");
	snprintf(q, sizeof q, "\"%s\"", name);
	while (fgets(l, sizeof l, f)) if (sscanf(l, "mtd%d: %x %x", &i, &s, &e) == 3 && strstr(l, q)) { p.idx = i; p.size = s; p.erase = e; n++; }
	fclose(f); errno = 0;
	if (n != 1 || (want && p.size != want) || p.erase != BLK) { printf("partition %s: found %d, size %x\n", name, n, p.size); die("flash layout is not the expected one"); }
	snprintf(p.dev, sizeof p.dev, "/dev/mtd%d", p.idx);
	return p;
}
static int xread(int fd, uint32_t off, uint8_t *b, uint32_t n)
{
	while (n) { ssize_t r = pread(fd, b, n > BLK ? BLK : n, off); if (r <= 0) return -1; b += r; off += r; n -= r; }
	return 0;
}
/* erase + write + read back one block; skips work when it is already right */
static int put_block(int fd, uint32_t off, const uint8_t *b)
{
	struct erase_info_user e = { off, BLK }; int try;
	for (try = 0; try < 3; try++) {
		uint32_t d = 0;
		if (!xread(fd, off, tmp, BLK) && !memcmp(tmp, b, BLK)) return 0;
		ioctl(fd, MEMUNLOCK, &e);
		if (!blank(tmp, BLK) && ioctl(fd, MEMERASE, &e)) continue;
		while (!blank(b, BLK) && d < BLK) { ssize_t w = pwrite(fd, b + d, BLK - d, off + d); if (w <= 0) break; d += w; }
	}
	return !xread(fd, off, tmp, BLK) && !memcmp(tmp, b, BLK) ? 0 : -1;
}

/* --- boot settings --- */
static void env_set(uint8_t *e, const char *k, const char *v)
{
	uint8_t out[ENV_SIZE]; uint32_t o = 4, i = 4; size_t kl = strlen(k);
	memset(out, 0, sizeof out);
	while (i < ENV_SIZE && e[i]) {
		size_t l = strnlen((char *)e + i, ENV_SIZE - i);
		if (l <= kl || memcmp(e + i, k, kl) || e[i + kl] != '=') { memcpy(out + o, e + i, l); o += l + 1; }
		i += l + 1;
	}
	if (o + kl + strlen(v) + 3 > ENV_SIZE) die("boot settings are full");
	sprintf((char *)out + o, "%s=%s", k, v);
	uint32_t c = crc32(out + 4, ENV_SIZE - 4); memcpy(out, &c, 4); memcpy(e, out, ENV_SIZE);
}
static const char *env_get(const uint8_t *e, const char *k)
{
	uint32_t i = 4; size_t kl = strlen(k);
	while (i < ENV_SIZE && e[i]) { if (!memcmp(e + i, k, kl) && e[i + kl] == '=') return (char *)e + i + kl + 1; i += strnlen((char *)e + i, ENV_SIZE - i) + 1; }
	return "";
}
static uint32_t sys_flags(int idx)
{
	char p[64]; unsigned v = 0; FILE *f; snprintf(p, sizeof p, "/sys/class/mtd/mtd%d/flags", idx);
	if ((f = fopen(p, "r"))) { if (fscanf(f, "%x", &v) != 1) v = 0; fclose(f); }
	return v;
}
/* Find the kernel's own record of the boot-settings partition in RAM. Our read buffer can itself show up as a
 * copy, so scan repeatedly with fresh buffers and keep only addresses that match every time. Must end with one. */
static uint32_t find_flag(int mem, const struct part *p, const char *name)
{
	uint32_t cand[16], a, i, k, fl = sys_flags(p->idx); int n = -1, m, j, round; char s[32];
	for (round = 0; round < 6 && (n != 1 || round < 2); round++) {
		uint32_t now[16]; uint8_t *b = malloc(BLK + 128); m = 0;
		if (!b) die("memory");
		for (a = 0; a < RAM_SIZE; a += BLK) {
			uint32_t len = a + BLK + 128 <= RAM_SIZE ? BLK + 128 : BLK;
			if (pread(mem, b, len, a) != (ssize_t)len) die("cannot read kernel memory");
			for (i = 0; i < BLK && i + 80 <= len; i += 8) {
				uint32_t *w = (uint32_t *)(b + i); int hit = 0;
				if ((w[0] & 0xff) != MTD_NORFLASH || w[1] != fl || w[2] != p->size || w[3] || w[4] != BLK || w[5] != 1) continue;
				for (k = 12; k < 18 && !hit; k++) hit = (w[k] >> 29) == 4 && (w[k] & 0x1fffffff) < RAM_SIZE - 32 && w[k + 1] == (uint32_t)p->idx &&
					pread(mem, s, sizeof s, w[k] & 0x1fffffff) == sizeof s && !strncmp(s, name, strlen(name) + 1);
				if (hit && m < 16) now[m++] = a + i + 4;
			}
			memset(b, 0, BLK + 128);
		}
		if (n < 0) { memcpy(cand, now, sizeof now); n = m; }
		else { int o = 0; for (j = 0; j < n; j++) for (i = 0; i < (uint32_t)m; i++) if (cand[j] == now[i]) { cand[o++] = cand[j]; break; } n = o; }
	}	/* buffers are kept on purpose so each round uses different pages */
	errno = 0;
	if (n != 1) { printf("matches: %d\n", n); die("could not identify the write-protect flag"); }
	return cand[0];
}
static int set_flag(int mem, uint32_t at, uint32_t from, uint32_t to, int idx)
{
	uint32_t v;
	if (pread(mem, &v, 4, at) != 4 || v != from) return -1;
	if (pwrite(mem, &to, 4, at) != 4) return -1;
	return sys_flags(idx) == to ? 0 : -1; /* the kernel itself must now report the new value */
}

/* CRC of a flash range, 64 KB at a time */
static uint32_t crc_flash(int fd, uint32_t off, uint32_t n)
{
	uint32_t c = ~0u, k;
	for (; n; off += k, n -= k) { k = n < BLK ? n : BLK; if (xread(fd, off, tmp, k)) die("cannot read flash"); c = crc_add(c, tmp, k); }
	return ~c;
}
/* fill b from stdin; a dropped or stalled connection must never hang the plug */
static void take(uint8_t *b, uint32_t n)
{
	while (n) {
		struct pollfd f = { 0, POLLIN, 0 }; ssize_t k;
		if (poll(&f, 1, STALL * 1000) <= 0) die("the upload stalled");
		if ((k = read(0, b, n)) <= 0) die("the upload was cut short");
		b += k; n -= k;
	}
}
static int header_ok(const uint8_t *h, uint32_t len)
{
	uint8_t z[64]; memcpy(z, h, 64); memset(z + 4, 0, 4);
	return be(h) == 0x27051956 && crc32(z, 64) == be(h + 4) && be(h + 12) < 0x300000 && be(h + 12) + 64 < len && be(h + 16) == 0x80000000 &&
	       be(h + 20) == 0x80000000 && h[29] == 5 && h[30] == 2 && h[31] == 0;
}
/* judge only what is really in flash */
static void check_flash_image(int fd, uint32_t len, uint32_t crc, int rehearse)
{
	uint32_t n, tail = len > BLK ? BLK : len;
	errno = 0; if (crc_flash(fd, SLOTB, len) != crc) die("checksum of slot B is wrong");
	if (rehearse) return;
	if (xread(fd, SLOTB, tmp, 64) || !header_ok(tmp, len)) die("bad kernel header");
	n = be(tmp + 12); uint32_t want = be(tmp + 24);
	if (crc_flash(fd, SLOTB + 64, n) != want) die("bad kernel checksum");
	if (xread(fd, SLOTB + 64 + n, tmp, 4) || memcmp(tmp, "hsqs", 4)) die("no system after the kernel");
	if (xread(fd, SLOTB + len - tail, tmp, tail) || !memmem(tmp, tail, "weaved,smartplug", 16)) die("image is not for this plug");
}
static int overlay_is_ro(void)
{
	char l[512], d[128], m[128], t[32], o[256]; int seen = 0, ro = 1; FILE *f = fopen("/proc/mounts", "r");
	if (!f) return 0;
	while (fgets(l, sizeof l, f)) if (sscanf(l, "%127s %127s %31s %255s", d, m, t, o) == 4 && !strcmp(t, "jffs2")) { seen++; if (strncmp(o, "ro", 2) || (o[2] && o[2] != ',')) ro = 0; }
	fclose(f); return seen == 1 && ro;
}

int main(int argc, char **argv)
{
	int inst = argc == 4 && !strcmp(argv[1], "install"), reh = argc == 4 && !strcmp(argv[1], "rehearse"), chk = argc == 2 && !strcmp(argv[1], "check");
	if (!inst && !reh && !chk) { printf("usage: slotb check | install <bytes> <crc32> | rehearse <bytes> <crc32>\n"); return 1; }
	uint32_t len = chk ? 0 : strtoul(argv[2], NULL, 10), crc = chk ? 0 : strtoul(argv[3], NULL, 16);
	const char *envname = nm("N_ENV", "u-boot-env");
	struct part pu = find_part(nm("N_UB", "u-boot"), 0x30000), pf = find_part(nm("N_FW", "firmware"), FW_SIZE), pe = find_part(envname, 0);
	int fd, mem, i, nmove = 0, nfree = 0; uint32_t src[256], dst[256], b;

	fw = malloc(0x30000); if (!fw) die("memory");
	if ((fd = open(pu.dev, O_RDONLY)) < 0 || xread(fd, 0, fw, 0x30000)) die("cannot read bootloader");
	close(fd); errno = 0;
	if (crc32(fw, 0x30000) != CRC_UBOOT) die("bootloader is not the one we studied");
	say("bootloader: matches the backup");
	free(fw); fw = NULL;
	if (!chk) {
		if (len < BLK || len > SLOTB_SIZE - 16 * BLK) die("wrong size");
		take(first, BLK); /* look at the start before changing anything */
		if (reh ? be(first) == 0x27051956 : !header_ok(first, len)) die(reh ? "rehearsal data looks bootable" : "not a valid image");
	}

	if ((fd = open(pf.dev, chk ? O_RDONLY : O_RDWR | O_SYNC)) < 0) die("cannot open firmware partition");
	if (crc_flash(fd, 0, SLOTA_USED) != CRC_SLOTA) die("slot A differs from the backup, so it is not a safe fallback");
	say("slot A (fallback): matches the backup");

	int fe = open(pe.dev, O_RDONLY);
	if (fe < 0 || xread(fe, 0, env_old, BLK)) die("cannot read boot settings");
	close(fe); errno = 0;
	uint32_t c; memcpy(&c, env_old, 4);
	if (c != crc32(env_old + 4, ENV_SIZE - 4)) die("boot settings checksum is bad");
	if (strcmp(env_get(env_old, "bootstate"), "0")) die("bootstate is not 0 (slot A)");
	memcpy(env_new, env_old, BLK); env_set(env_new, "bootstate", "3"); env_set(env_new, "check_boot", "0");
	say("boot settings: valid, currently slot A");
	if ((mem = open("/dev/mem", chk ? O_RDONLY : O_RDWR)) < 0) die("cannot open /dev/mem");
	uint32_t rof = sys_flags(pe.idx), at;
	if (rof & MTD_WRITEABLE) die("boot settings are already writable, not the system we expect");
	at = find_flag(mem, &pe, envname);
	printf("write-protect flag: found, exactly one match\n");

	if (!chk) {
		signal(SIGHUP, SIG_IGN); signal(SIGPIPE, SIG_IGN); signal(SIGINT, SIG_IGN); signal(SIGTERM, SIG_IGN);
		if (mlockall(MCL_CURRENT | MCL_FUTURE)) die("cannot lock memory");
		/* freeze the settings filesystem: from here nothing else may write flash */
		sync(); frozen = 1; if (freeze(1)) die("something still has a settings file open for writing");
		for (i = 0; i < 100 && !overlay_is_ro(); i++) usleep(100000);
		errno = 0; if (!overlay_is_ro()) die("filesystem did not become read-only; reboot the plug");
		sleep(2); say("settings filesystem: frozen");
#ifdef TEST
		{ int d = open("/proc/sys/vm/drop_caches", O_WRONLY); if (write(d, "3", 1)) {} close(d); }
#endif
	}
	for (b = DATA; b < FW_SIZE; b += BLK) {
		if (xread(fd, b, tmp, BLK)) die("cannot read settings");
		int empty = blank(tmp, BLK) || (tmp[0] == 0x85 && tmp[1] == 0x19 && blank(tmp + 12, BLK - 12));
		if (b < SLOTB && empty && b > DATA) dst[nfree++] = b;
		if (b >= SLOTB && !empty) src[nmove++] = b;
	}
	printf("settings blocks to move out of slot B: %d, free blocks available: %d\n", nmove, nfree); errno = 0;
	if (nmove + 2 > nfree) die("not enough room to move the settings");
	if (chk) { say("CHECK OK: ready to install. Nothing was changed."); return 0; }

	stop_at(1);
	for (i = 0; i < nmove; i++) {
		uint8_t *k = malloc(BLK); if (!k) die("memory");
		if (xread(fd, src[i], k, BLK)) die("cannot read a settings block");
		touched = 1; if (put_block(fd, dst[i], k)) die("could not copy a settings block");
		free(k); stop_at(2);
	}
	say("settings: moved and verified"); stop_at(3); touched = 1;
	for (b = 0; b < SLOTB_SIZE; b += BLK) {
		uint32_t n = b >= len ? 0 : len - b < BLK ? len - b : BLK;
		memset(in, 0xff, BLK); if (!b) memcpy(in, first, BLK); else if (n) take(in, n);
		errno = 0; if (put_block(fd, SLOTB + b, in)) die("could not write slot B");
		if (b == 20 * BLK) stop_at(4);
		if (n && b % (16 * BLK) == 0) { printf("  %u of %u KB\n", b >> 10, len >> 10); fflush(stdout); }
	}
	check_flash_image(fd, len, crc, reh);
	close(fd); say("slot B: written and verified"); stop_at(5);

	if (set_flag(mem, at, rof, rof | MTD_WRITEABLE, pe.idx)) die("could not lift write protection");
	if ((fe = open(pe.dev, O_RDWR | O_SYNC)) < 0) die("boot settings still locked");
#ifdef TEST
	if (getenv("STOP_AT") && atoi(getenv("STOP_AT")) == 6) { struct erase_info_user e = { 0, BLK }; ioctl(fe, MEMERASE, &e); stop_at(6); }
#endif
	if (put_block(fe, 0, env_new)) { put_block(fe, 0, env_old); die("could not save the boot setting"); }
	close(fe); set_flag(mem, at, rof | MTD_WRITEABLE, rof, pe.idx);
	say("boot setting: try slot B once. Rebooting."); sleep(1);
#ifdef TEST
	sync();
#endif
	reboot(RB_AUTOBOOT);
	return 0;
}
