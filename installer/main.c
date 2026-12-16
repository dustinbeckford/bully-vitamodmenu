// Bully Mod Menu installer: one screen, Cross installs or updates, Triangle removes.
#include "core.h"
#include <psp2/ctrl.h>
#include <psp2/kernel/processmgr.h>
#include <psp2/kernel/threadmgr.h>
#include <psp2/power.h>
#include <psp2/display.h>
#include <psp2/kernel/sysmem.h>
#include <stdint.h>
#include "../overlay/font8x8_basic.h"

// ---------------------------------------------------------------- a plain text screen (no C library needed)
#define W 960
#define H 544
enum { WHITE = 0xFFFFFFFF, GREEN = 0xFF60E080, RED = 0xFF6070FF, DIM = 0xFFA0A0A0, BACK = 0xFF2A2018 };
static uint32_t *fb;
static int cx, cy;
static void screen_init(void) {
	SceUID m = sceKernelAllocMemBlock("screen", SCE_KERNEL_MEMBLOCK_TYPE_USER_CDRAM_RW, 2 * 1024 * 1024, 0);
	sceKernelGetMemBlockBase(m, (void **)&fb);
	SceDisplayFrameBuf f = {sizeof(f), fb, W, SCE_DISPLAY_PIXELFORMAT_A8B8G8R8, W, H};
	sceDisplaySetFrameBuf(&f, SCE_DISPLAY_SETBUF_NEXTFRAME);
}
static void clear(void) {
	for (int i = 0; i < W * H; i++) fb[i] = BACK;
	cx = 0; cy = 24;
}
static void print(uint32_t colour, const char *s) {
	for (; *s; s++) {
		if (*s == '\n' || cx > W - 24) { cx = 0; cy += 22; if (*s == '\n') continue; }
		const char *g = font8x8_basic[*s & 127];
		for (int y = 0; y < 16 && cy + y < H; y++) for (int x = 0; x < 16; x++)
			if (g[y / 2] >> (x / 2) & 1) fb[(cy + y) * W + cx + x] = colour;
		cx += 16;
	}
}

static int key(void) {                      // waits for a fresh press
	SceCtrlData c;
	do { sceCtrlPeekBufferPositive(0, &c, 1); sceKernelDelayThread(16000); } while (c.buttons);
	do { sceCtrlPeekBufferPositive(0, &c, 1); sceKernelDelayThread(16000); } while (!c.buttons);
	return c.buttons;
}
typedef struct { const char *what; const char *(*run)(void); } Step;
static int steps(const Step *s, int n) {
	for (int i = 0; i < n; i++) {
		print(WHITE, "  "); print(WHITE, s[i].what); print(WHITE, "... ");
		const char *e = s[i].run();
		if (e && *e == '~') { print(DIM, e + 1); print(DIM, "\n"); continue; }
		if (e) { print(RED, "failed\n\n  "); print(RED, e); print(RED, "\n"); return 0; }
		print(GREEN, "ok\n");
	}
	return 1;
}

static void run(void) {
	static const Step install[] = {
		{"Looking for Bully", step_check}, {"Backing up your saves (first time only)", step_backup},
		{"Adding the menu to the game's scripts", step_scripts}, {"Building the street map", step_map},
		{"Building the map picture", step_picture},
		{"Copying the plugin", step_plugin}, {"Switching the plugin on", step_config},
	};
	static const Step uninstall[] = {{"Restoring the game's scripts", undo_scripts}, {"Removing the plugin", undo_config}};
	screen_init();
	for (;;) {
		int there = installed();
		clear();
		print(GREEN, "  BULLY MOD MENU\n\n");
		print(WHITE, there ? "  The mod menu is installed.\n\n  Cross     Update / repair\n  Triangle  Remove\n"
		                   : "  The mod menu is not installed.\n\n  Cross     Install\n");
		print(WHITE, "  Circle    Exit\n\n");
		print(DIM, "  Close Bully before you continue.\n\n");
		int k = key(), ok;
		if (k & SCE_CTRL_CIRCLE) break;
		if (k & SCE_CTRL_CROSS) ok = steps(install, 7);
		else if (there && (k & SCE_CTRL_TRIANGLE)) ok = steps(uninstall, 2);
		else continue;
		if (ok) {
			int removed = !(k & SCE_CTRL_CROSS);
			print(GREEN, "\n  Done.\n");
			print(WHITE, "\n  Cross     Restart the Vita (needed the first time)\n  Circle    Back\n");
			if (!removed) print(WHITE, "\n  Then start Bully and hold D-pad Down for the menu.\n");
			do k = key(); while (!(k & (SCE_CTRL_CROSS | SCE_CTRL_CIRCLE)));
			if (k & SCE_CTRL_CROSS) { scePowerRequestColdReset(); sceKernelDelayThread(5000000); }
		} else {
			print(WHITE, "\n  Circle    Back\n");
			while (!(key() & SCE_CTRL_CIRCLE)) {}
		}
	}
}

void _start(void) __attribute__((weak, alias("module_start")));
int module_start(SceSize args, void *argp) {
	run();
	sceKernelExitProcess(0);
	return 0;
}
