// Bully Modern overlay for the PS Vita port of Bully (BULLY0000, libBully.so loaded at 0x98000000).
// The script sends what is to be seen with TextPrintString("BM@...", 0, 0). The copy of that text goes through a pointer
// that is changed here, so every command arrives at once; the pictures are drawn just before they go to the screen.
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/kernel/threadmgr.h>
#include <psp2/display.h>
#include <psp2/io/fcntl.h>
#include <taihen.h>
#include <stdint.h>
#include <arm_neon.h>

// the compiler calls this one for large copies, and there is no C library here
__attribute__((used, optimize("no-tree-loop-distribute-patterns"))) void *memcpy(void *d, const void *s, __SIZE_TYPE__ n) {
	for (__SIZE_TYPE__ i = 0; i < n; i++) ((char *)d)[i] = ((const char *)s)[i];
	return d;
}

#define BASE        0x98000000u
#define GOT_HUD     (BASE + 0xb4c70cu)  // holds &CHud::m_HUDComponentPtrArray
#define HUD_ARRAY   (BASE + 0xc55b08u)  // CHud::m_HUDComponentPtrArray
#define TIMER       (BASE + 0xc02164u)  // CTimer::m_snTimeInMilliseconds
#define GENERIC_IDX 9                   // array[9] = HUDGenericText
#define SLOT0       0x30u
#define SLOT_SIZE   0x108u
#define SLOT_EXPIRY 0x100u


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

#define TUNE_TABLE (BASE + 0xbb2030u + 0x14u)   // mod_HandlingManager: one row per kind of vehicle
#include "tune.h"
static char fix_want[1024]; // the handling list main.lua sent (op T)
static int fix_dirty;
static volatile struct { int alive, v, unit, hp; } speedo;

// ---------------------------------------------------------------- mission circles
// The rings on the ground for missions, shops, beds and so on fade with "mod(position - time, 0.2)" in their shader
// (eff_marker). In the game's language mod() is never negative. The newer versions of the port compile the shaders on
// the Vita with mod() replaced by fmod(), which is negative here, and so the rings are drawn with no opacity at all.
// Every mod(a, b) is written out as ((b)*fract((a)/(b))) before the port gets to see it.
#define GOT_SHADER (BASE + 0xb46954u)
typedef void (*shader_t)(unsigned, int, const char *const *, const int *);
static shader_t real_shader;
static char shader_text[0x6000];
static int rings;                                                 // shaders that were corrected
static int word(char c) { return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_'; }
static int fix_mod(const char *s, int n, char *d, int max) {       // new length, 0 = nothing to do (or not understood)
	int o = 0, found = 0;
	for (int i = 0; i < n; i++) {
		if (o > max - 400) return 0;
		if (!(i + 4 < n && s[i] == 'm' && s[i + 1] == 'o' && s[i + 2] == 'd' && s[i + 3] == '(' && !(i && word(s[i - 1])))) { d[o++] = s[i]; continue; }
		int a = i + 4, depth = 0, comma = 0, e = a;
		for (; e < n; e++) {
			if (s[e] == '(') depth++;
			else if (s[e] == ')') { if (!depth) break; depth--; }
			else if (s[e] == ',' && !depth) { if (comma) return 0; comma = e; }
		}
		if (e >= n || !comma || e - a > 150) return 0;
		for (int k = a; k < e - 4; k++) if (s[k] == 'm' && s[k + 1] == 'o' && s[k + 2] == 'd' && s[k + 3] == '(') return 0;
#define PUT(t) for (const char *q = t; *q; q++) d[o++] = *q
#define PART(x, y) for (int k = x; k < y; k++) d[o++] = s[k]
		PUT("(("); PART(comma + 1, e); PUT(")*fract(("); PART(a, comma); PUT(")/("); PART(comma + 1, e); PUT(")))");
		i = e;
		found = 1;
	}
	d[o] = 0;
	return found ? o : 0;
}
static void my_shader(unsigned id, int count, const char *const *text, const int *len) {
	if (count == 1 && text && text[0]) {
		int n = len ? len[0] : -1;
		if (n < 0) for (n = 0; text[0][n]; n++) ;
		int m = fix_mod(text[0], n, shader_text, sizeof(shader_text));
		if (m) {
			const char *t = shader_text;
			rings++;
			real_shader(id, 1, &t, &m);
			return;
		}
	}
	real_shader(id, count, text, len);
}
static int hook_shader(void) {
	uint32_t v = rd(GOT_SHADER);
	if (v == (uint32_t)my_shader) return 1;
	if (v < 0x80000000u || (v >= BASE && v < BASE + 0x1000000u)) return 0;   // not linked yet
	real_shader = (shader_t)v;
	*(volatile uint32_t *)GOT_SHADER = (uint32_t)my_shader;
	return 1;
}
// the shaders are made while the game starts, before the first picture: this waits for the game to be linked
static int hook_files(void);
static int hook_memory(void);
static int linked(void);
static int start_allowed(void);
static int shader_thread(SceSize args, void *argp) {
	int shader = 0, files = 0, memory = 0, allowed = -1;
	for (int i = 0; i < 60000 && !(shader && files && memory); i++) {  // gives up after about four minutes
		if (mapped(GOT_SHADER) && linked()) {
			if (!shader) shader = hook_shader();
			if (allowed < 0 && !(allowed = start_allowed())) files = memory = 1;
			if (!files) files = hook_files();
			if (!memory) memory = hook_memory();
		}
		if (!(shader && files && memory)) sceKernelDelayThread(files ? 4000 : 500);
	}
	return sceKernelExitDeleteThread(0);
}

#include "io.h"

static void load_nav(void);
static void load_art(void);
static void keep_load(void);
static int keep_thread(SceSize args, void *argp);

static int check_game(void) {
	if (game_ok) return 1;
	if (!mapped(GOT_HUD) || !mapped(HUD_ARRAY)) return 0;
	if (rd(GOT_HUD) != HUD_ARRAY) return 0; // relocated GOT must point at the HUD array
	game_ok = 1;
	hello = 60 * 8;
	load_nav();
	load_art();
	keep_load();
	SceUID k = sceKernelCreateThread("bm_keep", keep_thread, 0x10000100, 0x1000, 0, 0, 0);
	if (k >= 0) sceKernelStartThread(k, 0, 0);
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
		int i = 0;
		for (; i + 4 <= w; i += 4) vst1q_u32(p + i, vdupq_n_u32(c));
		for (; i < w; i++) p[i] = c;
	}
}

// colours are 0xAABBGGRR (A8B8G8R8)
#define WHITE  0xFFFFFFFFu

static void rounded(int x, int y, int w, int h, int r, uint32_t c);   // in hud.h, which needs map.h first
static int modern(void);
#include "ui.h"
#include "map.h"
#include "hud.h"
#include "phone.h"

static void draw_speedo(void) {                                   // bottom right: speed, unit, state of the vehicle
	char v[8];
	digits(v, speedo.v);
	uint32_t c = speedo.hp < 35 ? RED : speedo.hp < 70 ? RGB(240, 192, 64) : GREEN;
	rect(786, 468, 150, 56, PANEL);
	rect(786, 468, 4, 56, accent);
	right(&F_BIG, 884, 478, v, 90, TEXT, PANEL);
	say(&F_SMALL, 892, 494, speedo.unit == 1 ? "mph" : "km/h", 44, DIM, PANEL);
	rect(798, 515, 128, 4, PANEL2);
	rect(798, 515, 128 * speedo.hp / 100, 4, c);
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
//   M...                  the menu, N messages, C hits in a row, I what the buttons do, Y large text, F health bars, Z lock-on: see ui.h
//   W..., J..., V...      the modern HUD and the weapon wheel: see hud.h
//   A...                  a call on the phone: see phone.h
//   K place number        keep a number for good (string.format("BM?k", place) gives it back)
//   S speed unit state    speedometer (unit 0 = km/h, 1 = mph; state of the vehicle in percent), stays for 40 frames
//   Q aim                 pictures a second the game's own limiter aims at (0 = as the game has it), see io.h
//   H row a b c d e       tune a kind of vehicle: top speed, engine, grip, brakes, steering in percent (see tune.h)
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
	while (*s && *s != ' ' && *s != '|') s++;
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
	int a[6], n = 0;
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
	if (op == 'M') { page_command(p); return; }
	if (op == 'N') { if (*p == ' ') p++; add_card(p); return; }
	if (op == 'C' || op == 'I' || op == 'Y' || op == 'F' || op == 'Z') { fight_command(op, p); return; }
	if (op == 'W' || op == 'J') { hud_command(op, p); return; }
	if (op == 'V') { wheel_command(p); return; }
	if (op == 'A') { call_command(p); return; }
	if (op == 'T') { // the handling list of street.lua (STREET.fixes); set once the table is there
		int i = 0;
		if (*p == ' ') p++;
		while (p[i] && i < (int)sizeof fix_want - 1) { fix_want[i] = p[i]; i++; }
		fix_want[i] = 0;
		fix_dirty = 1;
		return;
	}
	while (n < 6) { int v = num(&p); if (!p) break; a[n++] = v; }
	if (op == 'K' && n == 2) { keep_set(a[0], a[1]); return; }
	if (op == 'Q' && n == 1) { fps_aim = a[0] < 30 || a[0] > 60 ? 0 : a[0]; fps_set(); return; }
	if (op == 'P' && n == 5 && a[4] >= 0 && a[4] < 2000) {
		if (M.x != a[0] || M.y != a[1] || M.s != a[2] || M.c != a[3] || M.range != a[4]) news = 1;
		M.x = a[0]; M.y = a[1]; M.s = a[2]; M.c = a[3]; M.range = a[4];
		M.alive = 45;
		route_update();
		if (game_thread) move_doors();
	} else if (op == 'S' && n == 3) {
		speedo.v = a[0] < 0 ? 0 : a[0] > 999 ? 999 : a[0]; speedo.unit = a[1];
		speedo.hp = a[2] < 0 ? 0 : a[2] > 100 ? 100 : a[2]; speedo.alive = 40;
	} else if (op == 'H' && n == 6) {
		tune_set(a[0], a[1], a[2], a[3], a[4], a[5]);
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

// The way back: the game's string.format(text, number) goes through the library's sprintf pointer, so a text that starts with
// "BM?" can be answered here. Everything else goes on untouched, with all its arguments.
#define GOT_SPRINTF (BASE + 0xb468f0u)
uint32_t real_sprintf;
__attribute__((used)) int my_query(char *d, const char *f, uint32_t lo, uint32_t hi) {
	union { uint32_t w[2]; double d; } u = {{lo, hi}};
	int i = u.d >= 0 && u.d < 1000000 ? (int)u.d : -1, n = 0;
	if (f[3] == 'k' && keep_ready && i >= 0 && i < KEEP && keep.v[i] != UNSET) {
		int v = keep.v[i];
		if (v < 0) { d[n++] = '-'; v = -v; }
		digits(d + n, v);
		return n + len(d + n);
	}
	d[0] = f[3] == 'h' ? '0' + HUD_VERSION : f[3] == 'p' && glass ? '1' : '-'; d[1] = 0;   // BM?h: is the modern HUD here? BM?p: the phone?
	return 1;
}
__attribute__((naked)) static void my_sprintf(void) {
	__asm__ volatile(
		"ldrb r12, [r1]\n cmp r12, #66\n bne 1f\n ldrb r12, [r1, #1]\n cmp r12, #77\n bne 1f\n ldrb r12, [r1, #2]\n cmp r12, #63\n bne 1f\n"
		"b my_query\n"
		"1: movw r12, #:lower16:real_sprintf\n movt r12, #:upper16:real_sprintf\n ldr r12, [r12]\n bx r12\n");
}

// Before the port has linked the library a slot holds a place inside it, with or without BASE added. Neither is a function yet.
static uint32_t outside(uint32_t got) {
	uint32_t v = rd(got);
	return v < 0x80000000u || (v >= BASE && v < BASE + 0x1000000u) ? 0 : v;
}
static void hook_text(void) {
	uint32_t v = outside(GOT_STRNCPY);
	if (v && v != (uint32_t)my_strncpy) {
		real_strncpy = (strncpy_t)v;
		*(volatile uint32_t *)GOT_STRNCPY = (uint32_t)my_strncpy;
	}
	v = outside(GOT_SPRINTF);
	if (v && v != (uint32_t)my_sprintf) {
		real_sprintf = v;
		*(volatile uint32_t *)GOT_SPRINTF = (uint32_t)my_sprintf;
	}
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
	glass = more_memory("bm_phone", PHONE_BLOCK);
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

// commands that went into the game's text slots because the pointer above was not changed yet
static void collect(void) {
	uint32_t hud = rd(HUD_ARRAY + 4 * GENERIC_IDX);
	if (!hud) return;
	if (hud != hud_seen) { hud_seen = hud; hud_ok = mapped(hud) && mapped(hud + SLOT0 + 5 * SLOT_SIZE); }
	if (!hud_ok) return;
	for (int i = 0; i < 5; i++) {
		volatile char *slot = (volatile char *)(hud + SLOT0 + i * SLOT_SIZE);
		if (slot[0] != 'B' || slot[1] != 'M' || slot[2] != '@') continue;
		char cmd[256];
		int k = 0;
		while (k < 250 && slot[k + 3]) { cmd[k] = slot[k + 3]; k++; }
		cmd[k] = 0;
		slot[0] = 0;
		bridge(cmd, 0);
	}
}

// the game's sedans weigh 400 kg and its police SUV hardly more: everything throws them about. Cars copy their weight
// when they are made, so it is put right as soon as the table is filled in (seen twice, half a second apart)
static void weights(void) {
	static int wait = 30, seen, done;
	if (done && fix_dirty) { fix_dirty = 0; tune_fixes(fix_want); }
	if (done || --wait > 0) return;
	wait = 30;
	if (!mapped(TUNE_TABLE) || !tune_row(61) || !tune_row(65)) { seen = 0; return; }
	if (!seen++) return;
	tune_weight(61, 300);
	tune_weight(65, 400);
	done = 1;
}

static int display_hook(const SceDisplayFrameBuf *p, int sync) {
	if (p && p->base && p->pixelformat == SCE_DISPLAY_PIXELFORMAT_A8B8G8R8 && check_game()) {
		frame_time();
		const uint32_t began = clock_us();
		fb = (uint32_t *)p->base;
		fbw = p->width;
		fbh = p->height;
		pitch = p->pitch;
		sc = fbw >= 960 ? 2 : 1;
		hook_text();
		poi_room();
		weights();
		collect();
		int menu = menu_alive > 0 && !(glass && page[live].hand);     // the pages of the phone are not the menu
		if (menu_alive > 0) menu_alive--;
		if (M.alive > 0) { M.alive--; if (!menu) { draw_map(); if (top.alive > 0 && M.goal && M.range > 0 && nav_ok) { next_turn(); draw_turn(fbh >= 544 ? 320 : 314); } } }
		if (speedo.alive > 0) { speedo.alive--; if (!menu && !hand_shown()) draw_speedo(); }
		if (top.alive > 0) { top.alive--; if (!menu && bars.alive <= 0) draw_top(hello <= 0); }
		if (wheel.alive > 0) { wheel.alive--; if (!menu) draw_wheel(); }
		if (skill.alive > 0) { skill.alive--; if (!menu && wheel.alive <= 0 && !hand_shown()) draw_skills(); }
		if (menu) draw_menu(); else draw_fight();
		if (glass) draw_hand();
		if (menu || wheel.alive <= 0) draw_cards(menu);                 // messages wait while the wheel is open
		if (hello > 0) {
			hello--;
			const char *m = poi_state > 0 ? rings ? "Bully Modern loaded ++" : "Bully Modern loaded +" : "Bully Modern loaded";
			rect(24, 14, width(&F_SMALL, m, 99) + 28, 30, PANEL);
			rect(24, 14, 4, 30, accent);
			say(&F_SMALL, 40, 22, m, 300, TEXT, PANEL);
		}
		draw_us += clock_us() - began;
	}
	return TAI_CONTINUE(int, ref, p, sync);
}

void _start() __attribute__((weak, alias("module_start")));
int module_start(SceSize args, void *argp) {
	hook = taiHookFunctionImport(&ref, TAI_MAIN_MODULE, TAI_ANY_LIBRARY, 0x7A410B64, display_hook);
	SceUID t = sceKernelCreateThread("bm_link", shader_thread, 0x10000100, 0x1000, 0, 0, 0);
	if (t >= 0) sceKernelStartThread(t, 0, 0);
	if (hook < 0) hook = taiHookFunctionExport(&ref, "SceDisplay", TAI_ANY_LIBRARY, 0x7A410B64, display_hook);
	return SCE_KERNEL_START_SUCCESS;
}

int module_stop(SceSize args, void *argp) {
	if (hook >= 0) taiHookRelease(hook, ref);
	return SCE_KERNEL_STOP_SUCCESS;
}
