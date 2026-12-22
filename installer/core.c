// Installs or removes the Bully mod menu on the Vita itself. Nothing from the game is shipped with it: the
// scripts and the street grid are read from the player's own patch.obb, an uncompressed zip.
#include "core.h"
#include <psp2/io/dirent.h>
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <stdint.h>
#include <string.h>

static uint8_t buf[256 * 1024] __attribute__((aligned(64)));
#define ROOM 512                           // for the entries that are added
static uint8_t dir[64 * 1024];            // Scripts.dir: 32 bytes per entry
static uint8_t grid[1100 * 1024];         // GRIDS.DAT as text
static uint8_t cfg[64 * 1024], cfg2[64 * 1024];

// ---------------------------------------------------------------- files
static int exists(const char *p) { SceIoStat s; return sceIoGetstat(p, &s) >= 0; }
static int64_t size_of(const char *p) { SceIoStat s; return sceIoGetstat(p, &s) < 0 ? -1 : (int64_t)s.st_size; }
static int rd(SceUID f, void *d, int n) {
	int got = 0, r;
	while (got < n && (r = sceIoRead(f, (char *)d + got, n - got)) > 0) got += r;
	return got;
}
static int wr(SceUID f, const void *d, int n) {
	int put = 0, r;
	while (put < n && (r = sceIoWrite(f, (const char *)d + put, n - put)) > 0) put += r;
	return put == n;
}
static int load(const char *p, void *d, int max) {    // -1: cannot be read, or too large
	SceUID f = sceIoOpen(p, SCE_O_RDONLY, 0);
	if (f < 0) return -1;
	int n = rd(f, d, max);
	sceIoClose(f);
	return n == max ? -1 : n;
}
static int save(const char *p, const void *d, int n) {
	SceUID f = sceIoOpen(p, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0777);
	if (f < 0) return 0;
	int ok = wr(f, d, n);
	return sceIoClose(f) >= 0 && ok;
}
static int copy_range(SceUID in, SceUID out, int64_t n) {
	while (n > 0) {
		int k = n > (int64_t)sizeof(buf) ? (int)sizeof(buf) : (int)n;
		if (rd(in, buf, k) != k || !wr(out, buf, k)) return 0;
		n -= k;
	}
	return 1;
}
static int copy_file(const char *from, const char *to) {
	int64_t n = size_of(from);
	SceUID a = sceIoOpen(from, SCE_O_RDONLY, 0);
	if (a < 0 || n < 0) return 0;
	SceUID b = sceIoOpen(to, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0777);
	if (b < 0) { sceIoClose(a); return 0; }
	int ok = copy_range(a, b, n);
	sceIoClose(a);
	return sceIoClose(b) >= 0 && ok;
}
// the new file is complete before the old one goes away
static int replace(const char *tmp, const char *dst) {
	if (exists(dst) && sceIoRemove(dst) < 0) return 0;
	return sceIoRename(tmp, dst) >= 0;
}
static uint32_t le32(const uint8_t *p) { return p[0] | p[1] << 8 | p[2] << 16 | (uint32_t)p[3] << 24; }
static uint32_t le16(const uint8_t *p) { return p[0] | p[1] << 8; }
static void put32(uint8_t *p, uint32_t v) { p[0] = v; p[1] = v >> 8; p[2] = v >> 16; p[3] = v >> 24; }
static char low(char c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }
static int same(const char *a, const char *b, int n) { for (int i = 0; i < n; i++) if (low(a[i]) != low(b[i])) return 0; return 1; }

// ---------------------------------------------------------------- patch.obb
typedef struct { const char *name; int64_t at; uint32_t size; } Entry;
static Entry z[3] = {{"BullyOrig/Scripts/Scripts.img"}, {"BullyOrig/Scripts/Scripts.dir"}, {"BullyOrig/Config/GRIDS.DAT"}};

static const char *open_obb(SceUID *out) {
	SceUID f = sceIoOpen(OBB, SCE_O_RDONLY, 0);
	if (f < 0) return "patch.obb not found in ux0:data/Bully/Android";
	const char *bad = "patch.obb is not in the form this installer knows";
	int64_t end = sceIoLseek(f, 0, SCE_SEEK_END);
	int tail = end > 65558 ? 65558 : (int)end, e = -1;
	sceIoLseek(f, end - tail, SCE_SEEK_SET);
	if (rd(f, buf, tail) != tail) goto fail;
	for (int i = tail - 22; i >= 0 && e < 0; i--) if (le32(buf + i) == 0x06054b50) e = i;
	if (e < 0) goto fail;
	int count = le16(buf + e + 10);
	int64_t pos = le32(buf + e + 16), dirend = pos + le32(buf + e + 12);
	int have = 0, o = 0;
	for (int i = 0; i < 3; i++) z[i].at = -1;
	for (int i = 0; i < count; i++) {
		if (o + 46 + 1024 > have && pos < dirend) {                    // keep at least one whole entry in memory
			memmove(buf, buf + o, have - o); have -= o; o = 0;
			int64_t k = dirend - pos;
			if (k > (int64_t)sizeof(buf) - have) k = sizeof(buf) - have;
			sceIoLseek(f, pos, SCE_SEEK_SET);
			if (rd(f, buf + have, (int)k) != (int)k) goto fail;
			have += (int)k; pos += k;
		}
		const uint8_t *c = buf + o;
		if (o + 46 > have || le32(c) != 0x02014b50) goto fail;
		int nl = le16(c + 28), step = 46 + nl + le16(c + 30) + le16(c + 32);
		if (o + step > have) goto fail;
		for (int k = 0; k < 3; k++)
			if (nl == (int)strlen(z[k].name) && same((const char *)c + 46, z[k].name, nl)) {
				if (le16(c + 10) != 0) goto fail;                          // compressed
				z[k].size = le32(c + 24); z[k].at = le32(c + 42);
			}
		o += step;
	}
	for (int k = 0; k < 3; k++) {
		uint8_t h[30];
		if (z[k].at < 0) goto fail;
		sceIoLseek(f, z[k].at, SCE_SEEK_SET);
		if (rd(f, h, 30) != 30 || le32(h) != 0x04034b50) goto fail;
		z[k].at += 30 + le16(h + 26) + le16(h + 28);
	}
	*out = f;
	return 0;
fail:
	sceIoClose(f);
	return bad;
}

// ---------------------------------------------------------------- steps
const char *step_check(void) {
	if (!exists(DATA)) return "Bully is not installed (no ux0:data/Bully)";
	SceUID f;
	const char *e = open_obb(&f);
	if (!e) sceIoClose(f);
	return e;
}

const char *step_backup(void) {                                  // the saves as they were before the first install
	if (exists(DATA "/bm_backup")) return 0;
	SceUID d = sceIoDopen(DATA);
	if (d < 0) return "cannot read ux0:data/Bully";
	if (sceIoMkdir(DATA "/bm_backup", 0777) < 0) { sceIoDclose(d); return "cannot create the backup folder"; }
	static SceIoDirent ent;
	const char *err = 0;
	memset(&ent, 0, sizeof(ent));
	while (!err && sceIoDread(d, &ent) > 0) {
		const char *n = ent.d_name;
		int len = (int)strlen(n);
		if (len < 60 && !SCE_S_ISDIR(ent.d_stat.st_mode) &&
		    (!strncmp(n, "BullyFile", 9) || !strncmp(n, "FileInfo", 8) || !strcmp(n, "settings.ini"))) {
			char a[128] = DATA "/", b[128] = DATA "/bm_backup/";
			strcat(a, n); strcat(b, n);
			if (!copy_file(a, b)) err = "could not back up the saves";
		}
		memset(&ent, 0, sizeof(ent));
	}
	sceIoDclose(d);
	return err;
}

static int find(const uint8_t *d, int n, const char *name) {
	for (int i = 0; i + 32 <= n; i += 32)
		if (same((const char *)d + i + 8, name, (int)strlen(name) + 1)) return i;
	return -1;
}
static void named(uint8_t *e, const char *n) { memset(e, 0, 24); memcpy(e, n, strlen(n)); }

// adds a file from the installer to the end of the image; gives its first sector and length
static int append(SceUID out, const char *path, uint32_t *sector, uint8_t *entry) {
	int n = load(path, buf, sizeof(buf));
	if (n <= 0) return 0;
	uint32_t s = (n + 2047) / 2048;
	memset(buf + n, 0, s * 2048 - n);
	if (!wr(out, buf, s * 2048)) return 0;
	put32(entry, *sector); put32(entry + 4, s);
	*sector += s;
	return 1;
}

int installed(void) {
	int n = load(SDIR "/Scripts.dir", dir, sizeof(dir) - ROOM);
	return n > 0 && find(dir, n, "BModMenu.lur") >= 0;
}

const char *step_scripts(void) {
	const char *err = 0;
	SceUID in = -1, out = -1;
	sceIoMkdir(DATA "/BullyOrig", 0777);
	sceIoMkdir(SDIR, 0777);
	// another mod's loose scripts are kept, and built upon
	if (exists(SDIR "/Scripts.img") && exists(SDIR "/Scripts.dir") && !installed()) {
		if (sceIoRename(SDIR "/Scripts.img", SDIR "/Scripts.img.before_bm") < 0 ||
		    sceIoRename(SDIR "/Scripts.dir", SDIR "/Scripts.dir.before_bm") < 0) return "cannot keep the old scripts";
	}
	int n;
	int64_t size;
	if (exists(SDIR "/Scripts.img.before_bm") && exists(SDIR "/Scripts.dir.before_bm")) {
		n = load(SDIR "/Scripts.dir.before_bm", dir, sizeof(dir) - ROOM);
		size = size_of(SDIR "/Scripts.img.before_bm");
		in = sceIoOpen(SDIR "/Scripts.img.before_bm", SCE_O_RDONLY, 0);
	} else {
		if ((err = open_obb(&in))) return err;
		n = z[1].size > sizeof(dir) - ROOM ? -1 : (int)z[1].size;
		size = z[0].size;
		sceIoLseek(in, z[1].at, SCE_SEEK_SET);
		if (n > 0 && rd(in, dir, n) != n) n = -1;
		sceIoLseek(in, z[0].at, SCE_SEEK_SET);
	}
	int k = n > 0 && n % 32 == 0 ? find(dir, n, "SLvesEff.lur") : -1;
	if (in < 0 || k < 0 || size <= 0 || size % 2048) { err = "the game's scripts are not as expected"; goto done; }
	out = sceIoOpen(SDIR "/bm_img.tmp", SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0777);
	if (out < 0 || !copy_range(in, out, size)) { err = "cannot write the scripts (memory card full?)"; goto done; }
	uint32_t sector = (uint32_t)(size / 2048);
	// the game's main script imports SLvesEff once at startup: our boot script takes its name, runs the
	// original under a new one, and starts the menu
	memcpy(dir + n, dir + k, 8); named(dir + n + 8, "SLvesOrg.lur"); n += 32;
	static const char *const added[] = {"app0:BModMenu.lur", "app0:BModStr.lur", "app0:BModFgt.lur", "app0:BModUi.lur", "app0:BModMor.lur", "app0:BModCar.lur", "app0:BModPho.lur", "app0:BModCir.lur"};
	int ok = append(out, "app0:boot.lur", &sector, dir + k);
	for (int i = 0; i < (int)(sizeof(added) / sizeof(added[0])) && ok; i++) {
		ok = append(out, added[i], &sector, dir + n);
		named(dir + n + 8, added[i] + 5); n += 32;
	}
	if (!ok) { err = "cannot add the menu (memory card full?)"; goto done; }
	if (sceIoClose(out) < 0) { out = -1; err = "cannot finish the scripts"; goto done; }
	out = -1;
	if (!save(SDIR "/bm_dir.tmp", dir, n)) { err = "cannot write the script list"; goto done; }
	if (!replace(SDIR "/bm_img.tmp", SDIR "/Scripts.img") || !replace(SDIR "/bm_dir.tmp", SDIR "/Scripts.dir")) err = "cannot put the scripts in place";
done:
	if (in >= 0) sceIoClose(in);
	if (out >= 0) sceIoClose(out);
	if (err) { sceIoRemove(SDIR "/bm_img.tmp"); sceIoRemove(SDIR "/bm_dir.tmp"); }
	return err;
}

// ---------------------------------------------------------------- street map: the same network as tools/build_nav.py
#define MAXN 2600
#define MAXE 4200
typedef struct { double x, y, z; int road; } Node;
static Node nd[MAXN];
static uint16_t ed[MAXE][4];
static int par[MAXN], nn, ne;
static struct { int road, id, n, a, b; } lk[MAXE];
static int nl;

static const char *number(const char *p, double *v) {
	double r = 0, f = 1;
	int neg = 0;
	while (*p == ' ') p++;
	if (*p == '-') { neg = 1; p++; }
	while (*p >= '0' && *p <= '9') r = r * 10 + (*p++ - '0');
	if (*p == '.') for (p++; *p >= '0' && *p <= '9'; p++) { f *= 10; r = r * 10 + (*p - '0'); }
	*v = (neg ? -r : r) / f;
	while (*p && *p != ',') p++;
	return *p ? p + 1 : p;
}
static int root(int a) { while (par[a] != a) a = par[a]; return a; }
static int edge(int a, int b, int kind) {
	if (ne >= MAXE) return 0;
	ed[ne][0] = a; ed[ne][1] = b; ed[ne][2] = kind; ed[ne][3] = 0; ne++;
	return 1;
}
static double d2(int a, int b) { double x = nd[a].x - nd[b].x, y = nd[a].y - nd[b].y; return x * x + y * y; }
static int tenth(double v) {                                     // rounds halves to even, like the PC tool
	double t = v * 10;
	int i = (int)t;
	double r = t - i;
	if (r > 0.5 || (r == 0.5 && (i & 1))) i++;
	if (r < -0.5 || (r == -0.5 && (i & 1))) i--;
	return i;
}

const char *step_map(void) {
	const char *bad = "the street grid is not as expected";
	SceUID f;
	const char *err = open_obb(&f);
	if (err) return err;
	int len = z[2].size < sizeof(grid) - 1 ? (int)z[2].size : 0;
	sceIoLseek(f, z[2].at, SCE_SEEK_SET);
	int ok = len > 0 && rd(f, grid, len) == len;
	sceIoClose(f);
	if (!ok) return bad;
	grid[len] = 0;
	int road = 0, cur = -1;
	nn = ne = nl = 0;
	for (char *p = (char *)grid; *p;) {
		while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n') p++;
		char *l = p, *e;
		while (*p && *p != '\n') p++;
		e = p;
		if (*p) p++;
		while (e > l && (e[-1] == '\r' || e[-1] == ' ' || e[-1] == '\t')) e--;
		*e = 0;
		if (!strcmp(l, "PEDGRID")) { road = 0; cur = -1; }
		else if (!strcmp(l, "CARGRID")) { road = 1; cur = -1; }
		else if (!strcmp(l, "LINK")) cur = -1;                        // link blocks repeat data the nodes already have
		else if (!strncmp(l, "Position ", 9)) {
			if (nn >= MAXN) return bad;
			const char *q = number(l + 9, &nd[nn].x);
			q = number(q, &nd[nn].y); number(q, &nd[nn].z);
			nd[nn].road = road; cur = nn++;
		} else if (cur >= 0 && !strncmp(l, "LINKID ", 7)) {
			double v;
			number(l + 7, &v);
			int i = 0;
			while (i < nl && !(lk[i].road == road && lk[i].id == (int)v)) i++;
			if (i == nl) { if (nl >= MAXE) return bad; lk[nl].road = road; lk[nl].id = (int)v; lk[nl].n = 0; nl++; }
			if (lk[i].n == 0) lk[i].a = cur; else if (lk[i].n == 1) lk[i].b = cur;
			lk[i].n++;
		}
	}
	if (nn < 100) return bad;
	for (int i = 0; i < nl; i++) if (lk[i].n == 2 && !edge(lk[i].a, lk[i].b, 1)) return bad;
	for (int i = 0; i < nn; i++) {                                  // join footpaths to the nearest road
		if (nd[i].road) continue;
		int best = -1;
		double bd = 22.0 * 22.0;
		for (int j = 0; j < nn; j++) {
			double h = nd[i].z - nd[j].z;
			if (nd[j].road && h < 4 && h > -4 && d2(i, j) < bd) { bd = d2(i, j); best = j; }
		}
		if (best >= 0 && !edge(i, best, 2)) return bad;
	}
	for (int i = 0; i < nn; i++) par[i] = i;
	for (int i = 0; i < ne; i++) par[root(ed[i][0])] = root(ed[i][1]);
	int start = 0;
	while (start < nn && !(nd[start].x > -135 && nd[start].road)) start++;
	if (start == nn) return bad;
	for (;;) {                                                      // outdoor footpath islands: join the closest pair
		static uint8_t in[MAXN];
		int r = root(start), a = -1, b = -1;
		double bd = 60.0 * 60.0;
		for (int i = 0; i < nn; i++) in[i] = nd[i].x > -135 ? (root(i) == r ? 1 : 2) : 0;
		for (int i = 0; i < nn; i++) if (in[i] == 2) for (int j = 0; j < nn; j++) if (in[j] == 1 && d2(i, j) < bd) { bd = d2(i, j); a = i; b = j; }
		if (a < 0) break;
		if (!edge(a, b, 2)) return bad;
		par[root(a)] = root(b);
	}
	uint8_t *o = buf;
	memcpy(o, "BMN1", 4); put32(o + 4, nn); put32(o + 8, ne); o += 12;
	for (int i = 0; i < nn; i++) {
		int v[4] = {tenth(nd[i].x), tenth(nd[i].y), tenth(nd[i].z), nd[i].road};
		for (int k = 0; k < 4; k++) { *o++ = v[k]; *o++ = v[k] >> 8; }
	}
	memcpy(o, ed, ne * 8); o += ne * 8;
	return save(DATA "/bmnav.bin", buf, (int)(o - buf)) ? 0 : "cannot write the street map";
}

// ---------------------------------------------------------------- map picture: the game's own town map, shrunk
// main.obb holds the town as 20 x 20 tiles of 80 units (radar0.tex is the north-west corner), DXT1, 256 x 256 with
// smaller copies behind it. The 128 x 128 copy becomes 64 x 64 points of 16 colours. Same file as tools/build_map.py.
enum { C0 = 8, C1 = 20, R0 = 2, R1 = 20, MW = (C1 - C0) * 64, MH = (R1 - R0) * 64 };
static const uint8_t pal[16][3] = {{16, 105, 16}, {16, 105, 164}, {139, 153, 172}, {24, 28, 24}, {238, 234, 238}, {205, 202, 205},
	{115, 80, 41}, {123, 133, 148}, {74, 174, 74}, {197, 186, 164}, {70, 78, 80}, {62, 92, 44}, {16, 66, 96}, {160, 163, 160},
	{40, 138, 44}, {92, 112, 96}};
static uint32_t tile_at[400], tile_size[400];

static int find_tiles(SceUID f) {                               // how many there are, or -1
	int64_t end = sceIoLseek(f, 0, SCE_SEEK_END);
	int tail = end > 65558 ? 65558 : (int)end, e = -1, found = 0, have = 0, o = 0;
	sceIoLseek(f, end - tail, SCE_SEEK_SET);
	if (rd(f, buf, tail) != tail) return -1;
	for (int i = tail - 22; i >= 0 && e < 0; i--) if (le32(buf + i) == 0x06054b50) e = i;
	if (e < 0) return -1;
	int count = le16(buf + e + 10);
	int64_t pos = le32(buf + e + 16), dirend = pos + le32(buf + e + 12);
	memset(tile_size, 0, sizeof(tile_size));
	for (int i = 0; i < count; i++) {
		if (o + 46 + 1024 > have && pos < dirend) {
			memmove(buf, buf + o, have - o); have -= o; o = 0;
			int64_t k = dirend - pos;
			if (k > (int64_t)sizeof(buf) - have) k = sizeof(buf) - have;
			sceIoLseek(f, pos, SCE_SEEK_SET);
			if (rd(f, buf + have, (int)k) != (int)k) return -1;
			have += (int)k; pos += k;
		}
		const uint8_t *c = buf + o;
		if (o + 46 > have || le32(c) != 0x02014b50) return -1;
		int nl = le16(c + 28), step = 46 + nl + le16(c + 30) + le16(c + 32);
		if (o + step > have) return -1;
		const char *n = (const char *)c + 46;
		if (nl >= 16 && nl <= 18 && same(n, "Bully/radar", 11) && same(n + nl - 4, ".tex", 4) && le16(c + 10) == 0) {
			int t = 0;
			for (int k = 11; k < nl - 4; k++) t = n[k] >= '0' && n[k] <= '9' ? t * 10 + n[k] - '0' : 1000;
			if (t < 400) { tile_at[t] = le32(c + 42); tile_size[t] = le32(c + 24); found++; }
		}
		o += step;
	}
	return found;
}
static int nearest(int r, int g, int b) {
	int best = 0, bd = 1 << 30;
	for (int i = 0; i < 16; i++) {
		int x = r - pal[i][0], y = g - pal[i][1], z = b - pal[i][2], d = x * x + y * y + z * z;
		if (d < bd) { bd = d; best = i; }
	}
	return best;
}
static void add_tile(const uint8_t *d, uint8_t *px, int cx, int cy) {   // d: 128 x 128 points
	for (int by = 0; by < 32; by++) for (int bx = 0; bx < 32; bx++, d += 8) {
		int c[4][3], a = le16(d), b = le16(d + 2);
		for (int i = 0; i < 2; i++) {
			int v = i ? b : a;
			c[i][0] = (v >> 11) * 255 / 31; c[i][1] = (v >> 5 & 63) * 255 / 63; c[i][2] = (v & 31) * 255 / 31;
		}
		for (int k = 0; k < 3; k++) {
			c[2][k] = a > b ? (2 * c[0][k] + c[1][k]) / 3 : (c[0][k] + c[1][k]) / 2;
			c[3][k] = a > b ? (c[0][k] + 2 * c[1][k]) / 3 : 0;
		}
		uint32_t bits = le32(d + 4);
		for (int y = 0; y < 2; y++) for (int x = 0; x < 2; x++) {
			int s[3] = {0, 0, 0};
			for (int q = 0; q < 4; q++) for (int k = 0; k < 3; k++) s[k] += c[bits >> 2 * ((2 * y + (q >> 1)) * 4 + 2 * x + (q & 1)) & 3][k];
			int v = nearest(s[0] / 4, s[1] / 4, s[2] / 4), at = (cy * 64 + by * 2 + y) * MW + cx * 64 + bx * 2 + x;
			px[at / 2] = at & 1 ? (px[at / 2] & 15) | v << 4 : (px[at / 2] & 0xf0) | v;
		}
	}
}

// without the picture the map shows the streets only, so nothing here stops the installation
const char *step_picture(void) {
	const char *none = "~streets only (no town map found in main.obb)";
	SceUID f = sceIoOpen(DATA "/Android/main.obb", SCE_O_RDONLY, 0);
	if (f < 0) return none;
	int used = 0, found = find_tiles(f);
	uint8_t *o = grid, *px = grid + 88;
	memset(grid, 0, 88 + MW * MH / 2);
	for (int t = 0; found > 100 && t < 400; t++) {
		int cx = t % 20 - C0, cy = t / 20 - R0;
		if (!tile_size[t] || tile_size[t] > sizeof(buf) || cx < 0 || cx >= C1 - C0 || cy < 0 || cy >= R1 - R0) continue;
		uint8_t h[30];
		sceIoLseek(f, tile_at[t], SCE_SEEK_SET);
		if (rd(f, h, 30) != 30 || le32(h) != 0x04034b50) continue;
		sceIoLseek(f, (int64_t)tile_at[t] + 30 + le16(h + 26) + le16(h + 28), SCE_SEEK_SET);
		int n = tile_size[t];
		if (rd(f, buf, n) != n) continue;
		uint32_t at = le32(buf + 20);                                 // where the picture starts: format, width, height, copies, bytes
		if (at > (uint32_t)n - 20 || le32(buf + at) != 5 || le32(buf + at + 4) != 256 || le32(buf + at + 8) != 256 ||
		    at + 20 + 40960 > (uint32_t)n) continue;
		add_tile(buf + at + 20 + 32768, px, cx, cy);
		used++;
	}
	sceIoClose(f);
	if (used < 100) return none;
	memcpy(o, "BMM1", 4);
	put32(o + 4, MW); put32(o + 8, MH); put32(o + 12, -800 + C0 * 80); put32(o + 16, 800 - R0 * 80); put32(o + 20, 80);
	for (int i = 0; i < 16; i++) { memcpy(o + 24 + i * 4, pal[i], 3); o[27 + i * 4] = 255; }
	return save(DATA "/bmmap.bin", o, 88 + MW * MH / 2) ? 0 : "~streets only (cannot write the picture)";
}

const char *step_plugin(void) {
	sceIoMkdir("ur0:tai", 0777);
	if (!copy_file("app0:bmoverlay.suprx", "ur0:tai/bmoverlay.tmp") || !replace("ur0:tai/bmoverlay.tmp", PLUGIN)) return "cannot copy the plugin to ur0:tai";
	return 0;
}

// ---------------------------------------------------------------- taiHEN's config.txt
static const char *config_path(void) { return exists("ux0:tai/config.txt") ? "ux0:tai/config.txt" : "ur0:tai/config.txt"; }

// copies cfg to cfg2 without our section; returns the new length
static int without_section(int n) {
	int o = 0, skip = 0;
	for (int i = 0; i < n;) {
		int e = i;
		while (e < n && cfg[e] != '\n') e++;
		int a = i, b = e;
		while (a < b && (cfg[a] == ' ' || cfg[a] == '\t')) a++;
		while (b > a && (cfg[b - 1] == '\r' || cfg[b - 1] == ' ' || cfg[b - 1] == '\t')) b--;
		int ours = b - a == (int)strlen(PLUGIN) && same((char *)cfg + a, PLUGIN, b - a);
		if (a < b && cfg[a] == '*') skip = 0;
		// only a "*BULLY0000" heading directly followed by our line is ours; other plugins for Bully stay
		if (b - a == 10 && same((char *)cfg + a, "*BULLY0000", 10)) {
			int p = e + 1;
			int q = p;
			while (q < n && cfg[q] != '\n' && cfg[q] != '\r') q++;
			int after = q;
			while (after < n && (cfg[after] == '\r' || cfg[after] == '\n' || cfg[after] == ' ')) after++;
			if (q - p == (int)strlen(PLUGIN) && same((char *)cfg + p, PLUGIN, q - p) && (after >= n || cfg[after] == '*' || cfg[after] == '#')) skip = 1;
		}
		if (e < n) e++;
		if (!ours && !skip) { memcpy(cfg2 + o, cfg + i, e - i); o += e - i; }
		if (ours) skip = 0;
		i = e;
	}
	return o;
}
static int store_config(const char *p, int n) {                 // never leaves a half-written config behind
	char t[64];
	strcpy(t, p); strcat(t, ".bmtmp");
	if (!save(t, cfg2, n)) return 0;
	static uint8_t back[sizeof(cfg2)];
	if (load(t, back, sizeof(back)) != n || memcmp(back, cfg2, n)) { sceIoRemove(t); return 0; }
	return replace(t, p);
}
const char *step_config(void) {
	const char *p = config_path();
	int n = load(p, cfg, sizeof(cfg) - 256);
	if (n < 0) return "taiHEN's config.txt not found";
	for (int i = 0; i + (int)strlen(PLUGIN) <= n; i++)
		if (same((char *)cfg + i, PLUGIN, (int)strlen(PLUGIN)) && (i == 0 || cfg[i - 1] == '\n')) return 0; // already there
	char b[64];
	strcpy(b, p); strcat(b, ".before_bmoverlay");
	if (!exists(b) && !save(b, cfg, n)) return "cannot back up config.txt";
	while (n > 0 && (cfg[n - 1] == '\n' || cfg[n - 1] == '\r' || cfg[n - 1] == ' ')) n--;
	memcpy(cfg2, cfg, n);
	const char *add = "\n\n*BULLY0000\n" PLUGIN "\n";
	memcpy(cfg2 + n, add, strlen(add));
	return store_config(p, n + (int)strlen(add)) ? 0 : "cannot write config.txt";
}

const char *undo_scripts(void) {
	if (installed()) {
		if (sceIoRemove(SDIR "/Scripts.img") < 0 || sceIoRemove(SDIR "/Scripts.dir") < 0) return "cannot remove the scripts";
		if (exists(SDIR "/Scripts.img.before_bm")) sceIoRename(SDIR "/Scripts.img.before_bm", SDIR "/Scripts.img");
		if (exists(SDIR "/Scripts.dir.before_bm")) sceIoRename(SDIR "/Scripts.dir.before_bm", SDIR "/Scripts.dir");
	}
	sceIoRemove(DATA "/bmnav.bin");
	sceIoRemove(DATA "/bmmap.bin");
	return 0;
}
const char *undo_config(void) {
	const char *p = config_path();
	int n = load(p, cfg, sizeof(cfg) - 256);
	if (n < 0) return "taiHEN's config.txt not found";
	int m = without_section(n);
	if (m != n && !store_config(p, m)) return "cannot write config.txt";
	sceIoRemove(PLUGIN);
	return 0;
}
