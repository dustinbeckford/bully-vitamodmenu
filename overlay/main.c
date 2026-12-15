// Bully Modern overlay for the PS Vita port of Bully (BULLY0000, libBully.so loaded at 0x98000000).
// The game copies text from the script function TextPrintString(text, secs, 0) into five
// HUDGenericText slots, but the port never draws them. This plugin reads those slots each frame and
// draws the ones that start with "BM:" straight into the framebuffer. Lines are separated by '|'.
// A line starting with '#' is a title, '>' the selected row, '~' a dim hint.
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/display.h>
#include <taihen.h>
#include <stdint.h>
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

static int check_game(void) {
	if (game_ok) return 1;
	if (!mapped(GOT_HUD) || !mapped(HUD_ARRAY)) return 0;
	if (rd(GOT_HUD) != HUD_ARRAY) return 0; // relocated GOT must point at the HUD array
	game_ok = 1;
	hello = 60 * 8;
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

// copies every live "BM:" slot into text[], joined with '|'
static int collect(void) {
	uint32_t hud = rd(HUD_ARRAY + 4 * GENERIC_IDX);
	if (!hud) return 0;
	if (hud != hud_seen) { hud_seen = hud; hud_ok = mapped(hud) && mapped(hud + SLOT0 + 5 * SLOT_SIZE); }
	if (!hud_ok) return 0;
	uint32_t now = rd(TIMER);
	int t = 0;
	for (int i = 0; i < 5; i++) {
		const volatile char *slot = (const volatile char *)(hud + SLOT0 + i * SLOT_SIZE);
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
		if (collect()) draw_text();
		else if (hello > 0) {
			const char *m = "#Bully Modern overlay loaded";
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
