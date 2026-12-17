// Bully Modern overlay for the PS Vita port of Bully (BULLY0000, libBully.so loaded at 0x98000000).
// The game copies text from the script function TextPrintString(text, secs, 0) into five
// HUDGenericText slots, but the port never draws them. This plugin reads those slots each frame and
// draws the ones that start with "BM:" straight into the framebuffer. Lines are separated by '|'.
// A line starting with '#' is a title, '>' the selected row, '~' a dim hint.
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/display.h>
#include <psp2/io/fcntl.h>
#include <taihen.h>
#include <stdint.h>
#include <arm_neon.h>
#include "font8x8_basic.h"

#define BASE        0x98000000u
#define GOT_HUD     (BASE + 0xb4c70cu)  // holds &CHud::m_HUDComponentPtrArray
#define HUD_ARRAY   (BASE + 0xc55b08u)  // CHud::m_HUDComponentPtrArray
#define TIMER       (BASE + 0xc02164u)  // CTimer::m_snTimeInMilliseconds
#define GENERIC_IDX 9                   // array[9] = HUDGenericText
#define SLOT0       0x30u
#define SLOT_SIZE   0x108u
#define SLOT_EXPIRY 0x100u

#define MAX_TEXT  1400
#define MAX_LINES 24

static tai_hook_ref_t ref;
static SceUID hook = -1;
static int game_ok;          // the .so is mapped where we expect it
static uint32_t hud_seen;    // last HUDGenericText pointer that was checked
static int hud_ok;
static int hello = 0;        // frames left to show the "loaded" tag

// sceKernelFindMemBlockByAddr does not find the blocks the port maps with kubridge; GetMemBlockInfoByAddr does
static int mapped(uint32_t a) {
	if (sceKernelFindMemBlockByAddr((const void *)a, 4) >= 0) return 1;
	SceKernelMemBlockInfo info;
	info.size = sizeof(info);
	return sceKernelGetMemBlockInfoByAddr((void *)a, &info) >= 0;
}
static uint32_t rd(uint32_t a) { return *(volatile uint32_t *)a; }

// The game has room for 490 points of interest (places where people stand, sit or chat). Loading one part of town
// before another is gone can need more, and then it writes to address 0 and crashes (CStaticPOI::operator new gives 0
// and nobody checks). So the pool and the list that goes with it are exchanged for bigger ones, once, while both are empty.
#define DAT_POOL    (BASE + 0xd0eca4 + 0x3c)  // g_DATManager: pointer to the pool {data, flags, count, size, -, last}
#define POI_LIST    (BASE + 0xd0ec98)         // DATManager::s_StaticPOIList {count, uint16 *next, uint16 last}
#define POI_OLD     490
#define POI_NEW     1500
#define POI_SIZE    0xa4
#define POI_BLOCK   0x40000
static int poi_state;        // 0 = not yet, 1 = done, -1 = never
static int poi_empty(const uint32_t *p, const uint32_t *l) {
	const unsigned char *f = (const unsigned char *)p[1];
	const uint16_t *n = (const uint16_t *)l[1];
	if (p[2] != POI_OLD || p[3] != POI_SIZE || l[0] != POI_OLD || !p[0] || !f || !n) return 0;
	for (int i = 0; i < POI_OLD; i++) if (!(f[i] & 0x80) || n[i] != 0xFFFF) return 0;
	return 1;
}
static void poi_room(void) {
	static char *m;
	uint32_t *p = (uint32_t *)rd(DAT_POOL), *l = (uint32_t *)POI_LIST;
	if (poi_state || !p || !poi_empty(p, l)) return;
	if (!m) {
		void *b = 0;
		SceUID u = sceKernelAllocMemBlock("bm_poi", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, POI_BLOCK, 0);
		if (u < 0 || sceKernelGetMemBlockBase(u, &b) < 0 || !b) { poi_state = -1; return; }
		m = b;                                                     // the block is zeroed
	}
	uint16_t *next = (uint16_t *)(m + POI_NEW * POI_SIZE);
	unsigned char *flags = (unsigned char *)(next + POI_NEW);
	for (int i = 0; i < POI_NEW; i++) { next[i] = 0xFFFF; flags[i] = 0x80; }
	if (!poi_empty(p, l)) return;                                  // the game has just started to fill it
	l[1] = (uint32_t)next;
	p[0] = (uint32_t)m;
	p[1] = (uint32_t)flags;
	__sync_synchronize();
	l[0] = p[2] = POI_NEW;
	poi_state = 1;
}

static void load_nav(void);
static void load_art(void);

static int check_game(void) {
	if (game_ok) return 1;
	if (!mapped(GOT_HUD) || !mapped(HUD_ARRAY)) return 0;
	if (rd(GOT_HUD) != HUD_ARRAY) return 0; // relocated GOT must point at the HUD array
	game_ok = 1;
	hello = 60 * 8;
	load_nav();
	load_art();
	return 1;
}

// ---------------------------------------------------------------- drawing
static uint32_t *fb;
static int fbw, fbh, pitch, sc;

static void fill(int x, int y, int w, int h, uint32_t c) {
	if (x < 0) { w += x; x = 0; }
	if (y < 0) { h += y; y = 0; }
	if (x + w > fbw) w = fbw - x;
	if (y + h > fbh) h = fbh - y;
	for (int j = 0; j < h; j++) {
		uint32_t *p = fb + (y + j) * pitch + x;
		for (int i = 0; i < w; i++) p[i] = c;
	}
}

static void glyph(int x, int y, unsigned char ch, uint32_t c) {
	if (ch >= 128) ch = '?';
	const char *g = font8x8_basic[ch];
	for (int r = 0; r < 8; r++) {
		unsigned char bits = (unsigned char)g[r];
		if (!bits) continue;
		for (int b = 0; b < 8; b++)
			if (bits & (1 << b)) fill(x + b * sc, y + r * sc, sc, sc, c);
	}
}

// colours are 0xAABBGGRR (A8B8G8R8)
#define WHITE  0xFFFFFFFFu
#define YELLOW 0xFF00DCFFu
#define CYAN   0xFFFFD060u
#define GRAY   0xFFA0A0A0u
#define BOX    0xFF201810u
#define EDGE   0xFF00DCFFu

#include "map.h"

static char text[MAX_TEXT];

static void draw_text(void) {
	const char *line[MAX_LINES];
	int len[MAX_LINES], n = 0, widest = 0;
	const char *s = text;
	while (*s && n < MAX_LINES) {
		const char *e = s;
		while (*e && *e != '|' && *e != '\n') e++;
		line[n] = s;
		len[n] = (int)(e - s);
		if (len[n] > widest) widest = len[n];
		n++;
		s = *e ? e + 1 : e;
	}
	if (!n) return;
	int cw = 8 * sc, lh = 10 * sc, pad = 6 * sc;
	int x0 = 20 * sc, y0 = 16 * sc;
	int bw = widest * cw + 2 * pad, bh = n * lh + 2 * pad - 2 * sc;
	if (x0 + bw > fbw) bw = fbw - x0;
	fill(x0 - sc, y0 - sc, bw + 2 * sc, bh + 2 * sc, EDGE);
	fill(x0, y0, bw, bh, BOX);
	for (int i = 0; i < n; i++) {
		const char *p = line[i];
		int l = len[i];
		uint32_t c = WHITE;
		if (l && p[0] == '#') { c = CYAN; p++; l--; }
		else if (l && p[0] == '>') { c = YELLOW; }
		else if (l && p[0] == '~') { c = GRAY; p++; l--; }
		int y = y0 + pad + i * lh;
		for (int k = 0; k < l; k++) {
			int x = x0 + pad + k * cw;
			if (x + cw > x0 + bw) break;
			glyph(x, y, (unsigned char)p[k], c);
		}
	}
}

// ---------------------------------------------------------------- calls from the script
// Every text goes through the library's strncpy pointer on the game's own thread before it reaches a slot.
// Texts that start with "BM@" are commands for this plugin: they are handled right there and use up no slot.
//   P x y sin cos range   position (tenths of a metre, x1000), metres shown to each side; keeps the map on screen
//   T text                status line            G x y | G    goal, or none
//   L x y ...             landmarks (L alone empties the list first)
//   D vehicle door pct    swing a car door to that opening (door 2 = front left, the driver's)
//   O vehicle             open or close the door (or bonnet, or boot) Jimmy is standing at
//   X vehicle             tell the driver to get out
// P has to come every frame: it also moves the doors that are swinging.
#define GOT_STRNCPY (BASE + 0xb46914u)
#define VT_AUTO     (BASE + 0xb33ea0u)   // CAutomobile's method table, as stored in the object
typedef char *(*strncpy_t)(char *, const char *, unsigned);
static strncpy_t real_strncpy;

static int num(const char **p) {
	const char *s = *p;
	int neg = 0, v = 0, any = 0;
	while (*s == ' ') s++;
	if (*s == '-') { neg = 1; s++; }
	while (*s >= '0' && *s <= '9' && v < 100000000) { v = v * 10 + *s++ - '0'; any = 1; }
	while (*s && *s != ' ') s++;
	*p = any ? s : 0;
	return neg ? -v : v;
}

static uint32_t automobile(int id) {
	if (id < 0) return 0;
	uint32_t v = ((uint32_t(*)(int))(BASE + 0x571471u))(id);   // CPools::GetVehicle; 0 for a stale handle
	return v && rd(v) == VT_AUTO ? v : 0;
}
typedef void (*opendoor_t)(uint32_t, int, int, float) __attribute__((pcs("aapcs")));
typedef float (*ratio_t)(uint32_t) __attribute__((pcs("aapcs")));
static float rf(uint32_t a) { return *(volatile float *)a; }

static const uint8_t comp[6] = {17, 18, 15, 11, 16, 12};   // the game's own door -> part table
enum { BONNET, BOOT, FRONT_LEFT, FRONT_RIGHT, REAR_LEFT, REAR_RIGHT };
static int has_door(uint32_t v, int d) { return rd(v + 0x674u + comp[d] * 4u) != 0; }
static int door_pct(uint32_t v, int d) { return (int)(((ratio_t)(BASE + 0x530cadu))(v + 0x59cu + d * 0x24u) * 100.0f + 0.5f); }

#define SWINGS 4
static struct { int veh, door, at, to; } swing[SWINGS];         // at == to: free

static void swing_door(int id, int d, int to) {
	uint32_t v = automobile(id);
	if (!v || d < 0 || d > 5 || !has_door(v, d)) return;
	int at = door_pct(v, d), k = -1;
	if (at < 0 || at > 100) at = to ? 0 : 100;
	for (int i = 0; i < SWINGS; i++) {
		if (swing[i].at != swing[i].to) { if (swing[i].veh == id && swing[i].door == d) { swing[i].to = to; return; } }
		else if (k < 0) k = i;
	}
	if (k < 0 || at == to) return;
	swing[k].veh = id; swing[k].door = d; swing[k].at = at; swing[k].to = to;
}
static void move_doors(void) {
	for (int i = 0; i < SWINGS; i++) {
		if (swing[i].at == swing[i].to) continue;
		uint32_t v = automobile(swing[i].veh);
		int d = swing[i].door;
		if (!v || !has_door(v, d)) { swing[i].at = swing[i].to; continue; }
		if (swing[i].at < swing[i].to) { swing[i].at += 8; if (swing[i].at > swing[i].to) swing[i].at = swing[i].to; }
		else { swing[i].at -= 8; if (swing[i].at < swing[i].to) swing[i].at = swing[i].to; }
		((opendoor_t)(BASE + 0x513025u))(v, comp[d], d, (float)swing[i].at / 100.0f);   // plays the sounds too
	}
}
static int door_here(uint32_t v) {
	uint32_t m = rd(v + 0x14u);                                 // the car's matrix: right, forward, up, position
	if (!m) return -1;
	float dx = (float)M.x / 10.0f - rf(m + 0x30u), dy = (float)M.y / 10.0f - rf(m + 0x34u);
	float side = dx * rf(m) + dy * rf(m + 4u), along = dx * rf(m + 0x10u) + dy * rf(m + 0x14u);
	if (side > -1.0f && side < 1.0f) {
		int d = along > 0 ? BONNET : BOOT;
		if ((along > 1.5f || along < -1.5f) && has_door(v, d)) return d;
	}
	int rear = along < -0.4f;
	if (side > 0) return rear && has_door(v, REAR_RIGHT) ? REAR_RIGHT : FRONT_RIGHT;
	return rear && has_door(v, REAR_LEFT) ? REAR_LEFT : FRONT_LEFT;
}

static void bridge(const char *s, int game_thread) {
	int a[5], n = 0;
	char op = s[0];
	const char *p = s + 1;
	if (op == 'T') {
		int k = 0;
		if (*p == ' ') p++;
		while (p[k] && k < (int)sizeof(M.line) - 1) { M.line[k] = p[k]; k++; }
		M.line[k] = 0;
		return;
	}
	if (op == 'L') {
		news = 1;
		if (!*p) { M.nl = 0; return; }
		while (M.nl < MAXL) {
			int x = num(&p); if (!p) break;
			int y = num(&p); if (!p) break;
			M.lx[M.nl] = x; M.ly[M.nl] = y; M.nl++;
		}
		return;
	}
	while (n < 5) { int v = num(&p); if (!p) break; a[n++] = v; }
	if (op == 'P' && n == 5 && a[4] >= 0 && a[4] < 2000) {
		if (M.x != a[0] || M.y != a[1] || M.s != a[2] || M.c != a[3] || M.range != a[4]) news = 1;
		M.x = a[0]; M.y = a[1]; M.s = a[2]; M.c = a[3]; M.range = a[4];
		M.alive = 45;
		route_update();
		if (game_thread) move_doors();
	} else if (op == 'G') {
		M.goal = n == 2; news = 1;
		if (n == 2) { M.gx = a[0]; M.gy = a[1]; }
	} else if (op == 'D' && n == 3 && game_thread) {
		swing_door(a[0], a[1], a[2] < 0 ? 0 : a[2] > 100 ? 100 : a[2]);
	} else if (op == 'O' && n == 1 && game_thread) {
		uint32_t v = automobile(a[0]);
		int d = v ? door_here(v) : -1;
		if (d >= 0) swing_door(a[0], d, door_pct(v, d) > 50 ? 0 : 100);
	} else if (op == 'X' && n == 1 && game_thread) {
		uint32_t v = automobile(a[0]);
		if (v) ((void (*)(uint32_t))(BASE + 0x4dad7du))(v);        // CCarAI::TellOccupantsToLeaveCar
	}
}

static char *my_strncpy(char *d, const char *s, unsigned n) {
	if (n == 255 && s && s[0] == 'B' && s[1] == 'M' && s[2] == '@') {
		bridge(s + 3, 1);
		d[0] = 0;                                                  // the slot stays free
		return d;
	}
	return real_strncpy(d, s, n);
}

static void hook_text(void) {
	uint32_t v = rd(GOT_STRNCPY);
	if (v == (uint32_t)my_strncpy) return;
	if (!v || (v >= BASE && v < BASE + 0x1000000u)) return;        // not linked yet
	real_strncpy = (strncpy_t)v;
	*(volatile uint32_t *)GOT_STRNCPY = (uint32_t)my_strncpy;
}

static void load_nav(void) {
	SceUID f = sceIoOpen(NAV_FILE, SCE_O_RDONLY, 0);
	if (f < 0) return;
	int got = 0, r;
	while (got < (int)sizeof(nav) && (r = sceIoRead(f, (char *)&nav + got, sizeof(nav) - got)) > 0) got += r;
	sceIoClose(f);
	nav_check(got);
}

static void load_art(void) {
	void *m = 0;
	SceUID b = sceKernelAllocMemBlock("bm_map", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, ART_BLOCK + BOX_BLOCK, 0);
	if (b < 0 || sceKernelGetMemBlockBase(b, &m) < 0 || !m) return;
	box = (uint32_t *)((char *)m + ART_BLOCK);
	SceUID f = sceIoOpen(ART_FILE, SCE_O_RDONLY, 0);
	if (f < 0) return;
	{
		int got = 0, r;
		while (got < ART_BLOCK && (r = sceIoRead(f, (char *)m + got, ART_BLOCK - got)) > 0) got += r;
		if (art_check((const Art *)m, got)) art = (const Art *)m;
	}
	sceIoClose(f);
}

// copies every live "BM:" slot into text[], joined with '|'
static int collect(void) {
	uint32_t hud = rd(HUD_ARRAY + 4 * GENERIC_IDX);
	if (!hud) return 0;
	if (hud != hud_seen) { hud_seen = hud; hud_ok = mapped(hud) && mapped(hud + SLOT0 + 5 * SLOT_SIZE); }
	if (!hud_ok) return 0;
	uint32_t now = rd(TIMER);
	int t = 0;
	for (int i = 0; i < 5; i++) {
		volatile char *slot = (volatile char *)(hud + SLOT0 + i * SLOT_SIZE);
		if (slot[0] == 'B' && slot[1] == 'M' && slot[2] == '@') {  // only when the hook is not in place (yet)
			char cmd[256];
			int k = 0;
			while (k < 250 && slot[k + 3]) { cmd[k] = slot[k + 3]; k++; }
			cmd[k] = 0;
			slot[0] = 0;
			bridge(cmd, 0);
			continue;
		}
		if (slot[0] != 'B' || slot[1] != 'M' || slot[2] != ':') continue;
		if (rd((uint32_t)slot + SLOT_EXPIRY) < now) continue;
		if (t && t < MAX_TEXT - 1) text[t++] = '|';
		for (int k = 3; k < 255 && slot[k] && t < MAX_TEXT - 1; k++) text[t++] = slot[k];
	}
	text[t] = 0;
	return t;
}

static int display_hook(const SceDisplayFrameBuf *p, int sync) {
	if (p && p->base && p->pixelformat == SCE_DISPLAY_PIXELFORMAT_A8B8G8R8 && check_game()) {
		fb = (uint32_t *)p->base;
		fbw = p->width;
		fbh = p->height;
		pitch = p->pitch;
		sc = fbw >= 960 ? 2 : 1;
		hook_text();
		poi_room();
		int menu = collect();
		if (M.alive > 0) { M.alive--; draw_map(); }
		if (menu) draw_text();
		else if (hello > 0) {
			const char *m = poi_state > 0 ? "#Bully Modern overlay loaded +" : "#Bully Modern overlay loaded";
			int i = 0;
			while (m[i] && i < MAX_TEXT - 1) { text[i] = m[i]; i++; }
			text[i] = 0;
			draw_text();
		}
		if (hello > 0) hello--;
	}
	return TAI_CONTINUE(int, ref, p, sync);
}

void _start() __attribute__((weak, alias("module_start")));
int module_start(SceSize args, void *argp) {
	hook = taiHookFunctionImport(&ref, TAI_MAIN_MODULE, TAI_ANY_LIBRARY, 0x7A410B64, display_hook);
	if (hook < 0) hook = taiHookFunctionExport(&ref, "SceDisplay", TAI_ANY_LIBRARY, 0x7A410B64, display_hook);
	return SCE_KERNEL_START_SUCCESS;
}

int module_stop(SceSize args, void *argp) {
	if (hook >= 0) taiHookRelease(hook, ref);
	return SCE_KERNEL_STOP_SUCCESS;
}
