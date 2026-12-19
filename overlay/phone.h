// Jimmy's phone as a real one: it slides up at the right and the world goes on behind it. The script sends the same page commands as for
// the menu, and "MH" makes a phone screen of them (see page_command in ui.h). Calls come with
//   A phase wallpaper who age|name|line    phase: 0 = over, 1 = rings, 2 = Jimmy calls, 3 = talking, 4 = a question
// It is drawn in normal memory, only when something on it changed, and the finished picture is copied to the screen.
#include "icons.h"
#define PW 250
#define PH 500
#define PX 692                                                     // its place on a screen of 960 x 544
#define PY 30
#define PHONE_BLOCK 0x7B000                                        // PW * PH * 4
#define STEPS 10                                                   // pictures it takes to come up
enum { WALL_SUNSET, WALL_NIGHT, WALL_DAY, WALL_COLOUR };
enum { HAND_NONE, HAND_HOME, HAND_LIST, HAND_CHAT, HAND_INBOX, HAND_PERSON };
static uint32_t *glass;                                            // 0: no memory, the pages are drawn as the menu
static struct { volatile int alive; int phase, wall, who, age; char name[32], line[120]; } ring;
static int hand_up;                                                // 0 = in the pocket ... STEPS = all the way up

static void call_command(const char *s) {
	int v[4];
	for (int i = 0; i < 4; i++) { v[i] = num(&s); if (!s) { if (i && !v[0]) break; return; } }
	if (!v[0]) { ring.alive = 0; fresh = 1; return; }
	ring.phase = v[0]; ring.wall = v[1]; ring.who = v[2]; ring.age = v[3];
	if (*s == '|') s++;
	s = copy(ring.name, sizeof(ring.name), s);
	copy(ring.line, sizeof(ring.line), s);
	ring.alive = 24;
	fresh = 1;
}

// ---------------------------------------------------------------- shapes with smooth edges; only used in normal memory
static void soft(int x, int y, int w, int h, int r, uint32_t c, int a) {   // a box with round corners; a of 256 = how solid
	if (r > w / 2) r = w / 2;
	if (r > h / 2) r = h / 2;
	for (int j = 0; j < h; j++) {
		int dy = j < r ? 2 * (r - j) - 1 : j >= h - r ? 2 * (j - h + r) + 1 : 0;
		if (!dy && a >= 256) { fill(x, y + j, w, 1, c); continue; }
		for (int i = 0; i < w; i++) {
			int dx = i < r ? 2 * (r - i) - 1 : i >= w - r ? 2 * (i - w + r) + 1 : 0, k = 16;
			if (dx && dy) { k = 16 * r - isqrt((uint32_t)(dx * dx + dy * dy) * 64) + 8; if (k <= 0) continue; if (k > 16) k = 16; }
			dot(x + i, y + j, c, a * k / 16);
		}
	}
}
static void ball(int x, int y, int r, uint32_t c, int a) { soft(x - r, y - r, 2 * r, 2 * r, r, c, a); }
static void picture(int n, int x, int y, int half, uint32_t c) {     // x, y: the middle; half = 1: 16 points instead of 32
	const uint8_t *p = ICONS[n];
	const int size = half ? ICON_SIZE / 2 : ICON_SIZE;
#define GREY(i, j) (p[((j) * ICON_SIZE + (i)) >> 1] >> (((i) & 1) * 4) & 15)
	for (int j = 0; j < size; j++) for (int i = 0; i < size; i++) {
		int v = half ? (GREY(2 * i, 2 * j) + GREY(2 * i + 1, 2 * j) + GREY(2 * i, 2 * j + 1) + GREY(2 * i + 1, 2 * j + 1)) / 4 : GREY(i, j);
		if (v) dot(x - size / 2 + i, y - size / 2 + j, c, v * 17 + 1);
	}
}
#define OVER 0                                                     // letters straight on the picture behind them
static void face(int who, const char *name, int x, int y, int r) {   // a contact's picture: the first letter on a colour
	static const uint32_t C[8] = {RGB(232, 93, 117), RGB(88, 148, 246), RGB(72, 187, 130), RGB(240, 160, 70), RGB(158, 112, 230), RGB(60, 184, 200), RGB(214, 96, 190), RGB(140, 152, 172)};
	const Font *f = r > 30 ? &F_BIG : r > 13 ? &F_BODY : &F_SMALL;
	char t[2] = {name[0], 0};
	ball(x, y, r, C[who & 7], 256);
	middle(f, x, y - f->height / 2, t, 60, WHITE, OVER);
}
static int mid(int a, int b, int k, int n) { return a + (b - a) * k / n; }
static void wallpaper(int which) {
	static const struct { uint32_t c[4]; uint32_t sun, hill, front; short at[4], x, y, r; } W[3] = {
		{{RGB(58, 28, 98), RGB(188, 58, 130), RGB(250, 132, 96), RGB(255, 200, 120)}, RGB(255, 226, 150), RGB(122, 44, 104), RGB(52, 20, 62), {0, 170, 302, 380}, 124, 330, 38},
		{{RGB(8, 12, 34), RGB(14, 22, 54), RGB(22, 36, 82), RGB(60, 84, 140)}, RGB(236, 238, 250), RGB(20, 30, 64), RGB(8, 12, 28), {0, 120, 244, 390}, 186, 112, 18},
		{{RGB(40, 110, 190), RGB(70, 140, 208), RGB(96, 170, 226), RGB(206, 232, 240)}, RGB(255, 244, 196), RGB(74, 134, 92), RGB(40, 78, 62), {0, 120, 244, 390}, 58, 118, 22}};
	static const int8_t HILL[26] = {3, 6, 9, 10, 10, 8, 5, 2, -1, -4, -6, -7, -6, -4, -1, 2, 5, 7, 8, 8, 6, 3, 0, -3, -5, -6};
	if (which < 0 || which > 2) { fill(0, 0, PW, PH, mix(RGB(10, 12, 18), accent, 6)); return; }
	for (int y = 0, k = 0; y < PH; y++) {
		while (k < 2 && y >= W[which].at[k + 1]) k++;
		int from = W[which].at[k], to = W[which].at[k + 1], n = y >= to ? to - from : y - from;
		uint32_t a = W[which].c[k], b = W[which].c[k + 1], c = 0xFF000000u;
		for (int s = 0; s < 24; s += 8) c |= (uint32_t)mid((int)(a >> s & 255), (int)(b >> s & 255), n, to - from) << s;
		fill(0, y, PW, 1, c);
	}
	if (which == WALL_NIGHT) { uint32_t r = 4711; for (int i = 0; i < 70; i++) { r = r * 1103515245u + 12345u; dot((int)(r >> 16) % PW, (int)(r >> 8 & 0xFFFF) % 300, WHITE, 60 + (int)(r >> 24) / 2); } }
	for (int i = 5; i > 0; i--) ball(W[which].x, W[which].y, W[which].r + i * 5, W[which].sun, 14);
	ball(W[which].x, W[which].y, W[which].r, W[which].sun, 256);
	for (int x = 0; x < PW; x++) { int t = 372 + mid(HILL[x / 10], HILL[x / 10 + 1 > 25 ? 25 : x / 10 + 1], x % 10, 10); fill(x, t, 1, PH - t, W[which].hill); }
	const uint32_t c = W[which].front;                             // the school, with its clock tower
	fill(20, 432, 210, 70, c);
	static const short ROOF[4] = {16, 72, 141, 196};
	for (int i = 0; i < 4; i++) for (int j = 0; j < 24; j++) fill(ROOF[i] + 19 - j * 19 / 24, 408 + j, 2 * (j * 19 / 24) + 1, 1, c);
	fill(112, 372, 26, 70, c);
	for (int j = 0; j < 34; j++) fill(125 - j * 16 / 34, 338 + j, 2 * (j * 16 / 34) + 1, 1, c);
	fill(124, 326, 2, 14, c);
	ball(125, 384, 7, W[which].sun, 256);
	fill(125, 379, 1, 6, c); fill(125, 384, 4, 1, c);
}

// ---------------------------------------------------------------- what is on the screen
#define IN 16                                                      // margin of the contents
#define INW (PW - 2 * IN)
static void top_line(const char *time, int shade) {
	if (shade) soft(0, 0, PW, PH, 0, RGB(8, 10, 16), shade);
	soft(PW / 2 - 34, 14, 68, 15, 8, RGB(0, 0, 0), 256);
	say(&F_SMALL, 26, 15, time, 56, WHITE, OVER);
	for (int i = 0; i < 4; i++) fill(PW - 62 + i * 5, 26 - i * 3, 3, 2 + i * 3, WHITE);
	soft(PW - 39, 16, 18, 11, 3, WHITE, 110);
	soft(PW - 38, 17, 13, 9, 2, WHITE, 256);
}
static void foot(const char *s) {
	if (s) middle(&F_SMALL, PW / 2, 460, s, INW, RGB(190, 195, 207), OVER);
	soft(PW / 2 - 40, PH - 16, 80, 4, 2, WHITE, 200);
}
static void cut_off(const Font *f, int x, int y, const char *s, int max, uint32_t c) {   // "..." when it does not fit
	if (width(f, s, 999) <= max) { say(f, x, y, s, max, c, OVER); return; }
	int e = put(f, x, y, s, 999, max - width(f, "...", 3), c, OVER);
	say(f, e, y, "...", 40, c, OVER);
}
static void home_screen(const Page *g) {
	static const uint32_t C[9] = {RGB(52, 199, 89), RGB(142, 148, 166), RGB(60, 140, 250), RGB(246, 156, 50), RGB(232, 72, 84), RGB(150, 92, 232), RGB(84, 90, 106), RGB(236, 178, 40), RGB(112, 120, 136)};
	char t[72];
	int k = 0;
	middle(&F_BIG, PW / 2, 46, g->clock, INW, WHITE, OVER);
	for (const char *q = g->title; *q && k < 46; q++) t[k++] = *q;
	for (const char *q = "    "; *q; q++) t[k++] = *q;
	for (const char *q = g->money; *q && k < 70; q++) t[k++] = *q;
	t[k] = 0;
	middle(&F_SMALL, PW / 2, 84, t, INW, RGB(240, 240, 245), OVER);
	if (g->nb >= 2) {                                              // the newest message: who and name, then the text
		soft(IN, 108, INW, 54, 14, RGB(20, 22, 30), 205);
		face(g->bubble[0].me, g->bubble[0].text, IN + 26, 135, 17);
		cut_off(&F_SMALL, IN + 52, 117, g->bubble[0].text, INW - 64, WHITE);
		cut_off(&F_SMALL, IN + 52, 139, g->bubble[1].text, INW - 64, RGB(205, 210, 220));
	}
	for (int i = 0; i < g->n && i < 9; i++) {
		int x = PW / 2 + (i % 3 - 1) * 76, y = 204 + i / 3 * 90, on = i == g->cur;
		if (on) soft(x - 37, y - 34, 74, 88, 16, WHITE, 80);
		soft(x - 27, y - 27, 54, 54, 14, on ? mix(C[i], WHITE, 2) : C[i], 256);
		picture(i, x, y, 0, WHITE);
		int w = width(&F_SMALL, g->row[i].label, 99);                   // on a plate of its own: the sun in the picture is as light as the letters
		if (w > 68) w = 68;
		soft(x - w / 2 - 3, y + 30, w + 6, 20, 7, RGB(16, 18, 26), 150);
		middle(&F_SMALL, x, y + 33, g->row[i].label, 74, WHITE, OVER);
		if (g->row[i].badge > 0) {
			char b[12]; digits(b, g->row[i].badge > 99 ? 99 : g->row[i].badge);
			ball(x + 25, y - 24, 11, RGB(240, 62, 62), 256);
			middle(&F_SMALL, x + 25, y - 30, b, 20, WHITE, OVER);
		}
	}
	foot("X  open      O  put away");
}
static void one_row(const Page *g, const Row *r, int y, int h, int on, int tall) {
	int x = IN + 10, end = PW - IN - 8, ty = y + (h - F_SMALL.height) / 2;
	if (on) { soft(IN - 4, y + 1, INW + 8, h - 2, 10, accent, 72); soft(IN - 4, y + 8, 3, h - 16, 1, accent, 256); }
	uint32_t c = r->kind == 'i' ? DIM : on ? WHITE : TEXT;
	if (tall) {                                                    // a conversation: the name, and how the last message starts
		if (r->kind == 'm') { face(r->who, r->label, x + 13, y + h / 2, 17); x += 40; }
		cut_off(&F_SMALL, x, r->sub[0] ? y + 10 : ty, r->label, end - x - 14, c);
		if (r->sub[0]) cut_off(&F_SMALL, x, y + 32, r->sub, end - x - 14, RGB(160, 168, 182));
		if (r->badge) ball(end - 3, y + h / 2, 5, RGB(70, 150, 250), 256);
		return;
	}
	if (r->kind == '1' || r->kind == '0') {
		int yes = r->kind == '1';
		cut_off(&F_SMALL, x, ty, r->label, end - 46 - x, c);
		soft(end - 36, y + h / 2 - 10, 36, 20, 10, yes ? RGB(64, 196, 104) : RGB(92, 98, 112), 256);
		ball(yes ? end - 10 : end - 26, y + h / 2, 8, WHITE, 256);
		return;
	}
	int vw = r->value[0] ? width(&F_SMALL, r->value, 99) : 0, most = (end - x) / 2;
	if (vw > most) vw = most;
	int room = end - x - (vw ? vw + 10 : 14);
	if (r->kind == '<' && on) { say(&F_SMALL, end - 8, ty, ">", 12, accent, OVER); end -= 13; say(&F_SMALL, end - vw - 12, ty, "<", 12, accent, OVER); room -= 26; }
	cut_off(&F_SMALL, x, ty, r->label, room, c);
	if (vw) cut_off(&F_SMALL, end - vw, ty, r->value, vw, r->kind == '<' || same(r->value, "ON") ? accent : RGB(170, 177, 190));
	else if (r->kind == '>') say(&F_SMALL, end - 8, ty, ">", 12, DIM, OVER);
}
static void bubbles(const Page *g, int from, int to) {             // the newest at the bottom, as many as fit
	for (int i = 0; i < g->nb; i++) {
		const char *s = g->bubble[i].text, *q = s;
		int n = 0, wide = 0;
		while (*q) { int k = fold(&F_SMALL, q, INW - 50), w = width(&F_SMALL, q, k); if (w > wide) wide = w; n++; q += k; while (*q == ' ') q++; }
		int h = n * 21 + 15, w = wide + 24, x = g->bubble[i].me ? PW - IN - w : IN;
		to -= h + 6;
		if (to < from) return;
		soft(x, to, w, h, 13, g->bubble[i].me ? RGB(40, 120, 240) : RGB(50, 54, 68), 256);
		wrap(&F_SMALL, x + 12, to + 11, 21, to + h + 12, s, INW - 50, WHITE, OVER);
	}
}
static void details(const Page *g, int y) {                        // what the entry does, below the list
	const int low = 452;
	if ((!g->desc[0] && !g->ns) || low - y < 34) return;
	soft(IN - 4, y, INW + 8, low - y, 12, RGB(34, 37, 48), 256);
	y = wrap(&F_SMALL, IN + 8, y + 11, 21, low, g->desc, INW - 16, RGB(206, 211, 222), OVER) + (g->desc[0] ? 4 : 0);
	for (int i = 0; i < g->ns && y < low - (g->side[i].part >= 0 ? 28 : 18); i++) {
		int w = width(&F_SMALL, g->side[i].value, 99);
		if (w > INW / 2) w = INW / 2;
		cut_off(&F_SMALL, IN + 8, y, g->side[i].label, INW - 26 - w, RGB(150, 158, 172));
		right(&F_SMALL, PW - IN - 8, y, g->side[i].value, INW / 2, TEXT, OVER);
		y += 21;
		if (g->side[i].part >= 0) {
			int p = g->side[i].part > 100 ? 100 : g->side[i].part;
			soft(IN + 8, y - 2, INW - 16, 5, 2, RGB(60, 65, 80), 256);
			if (p > 3) soft(IN + 8, y - 2, (INW - 16) * p / 100, 5, 2, accent, 256);
			y += 10;
		}
	}
}
static void app_screen(const Page *g) {
	int y = 76, h = 34, n = g->n;
	picture(10, 24, 50, 1, accent);
	if (g->hand == HAND_CHAT && g->who) {
		int w = width(&F_BODY, g->title, 99);
		if (w > INW - 70) w = INW - 70;
		face(g->who - 1, g->title, PW / 2 - w / 2 - 8, 51, 12);
		say(&F_BODY, PW / 2 - w / 2 + 12, 43, g->title, INW - 60, WHITE, OVER);
	} else middle(&F_BODY, PW / 2, 43, g->title, INW - 40, WHITE, OVER);
	soft(IN, 68, INW, 1, 0, WHITE, 34);
	if (g->hand == HAND_CHAT) { y = 452 - n * h; bubbles(g, 74, y - 2); }
	else if (g->hand == HAND_PERSON) { face(g->who - 1, g->title, PW / 2, y + 36, 32); y += 76; }
	else if (g->hand == HAND_INBOX) h = 60;
	for (int i = 0; i < n; i++) one_row(g, &g->row[i], y + i * h, h, i == g->cur, g->hand == HAND_INBOX);
	if (g->all > n && n > 0) {
		int all = n * h, bit = all * n / g->all;
		soft(PW - 11, y + all * (g->first - 1) / g->all, 3, bit < 8 ? 8 : bit, 1, WHITE, 120);
	}
	if (g->hand != HAND_CHAT && g->hand != HAND_INBOX) details(g, y + n * h + 8);
	foot(g->deep ? "X  select      O  back" : "X  select      O  put away");
}
static void call_button(int x, uint32_t c, const char *key, const char *what) {
	ball(x, 380, 28, c, 256);
	picture(9, x, 378, 0, WHITE);
	middle(&F_SMALL, x, 418, what, 100, WHITE, OVER);
	middle(&F_SMALL, x, 440, key, 100, RGB(190, 196, 210), OVER);
}
static void call_screen(int beat) {
	const uint32_t red = RGB(236, 66, 66), green = RGB(56, 190, 96);
	static const char *const SAY[5] = {"", "is calling you", "Calling...", "On the phone", "On the phone"};
	int p = ring.phase < 1 || ring.phase > 4 ? 3 : ring.phase;
	if (p == 1) ball(PW / 2, 154, 46 + beat * 2, WHITE, 70 - beat * 4);
	face(ring.who, ring.name, PW / 2, 154, 46);
	const Font *f = width(&F_BIG, ring.name, 99) > INW ? &F_BODY : &F_BIG;
	middle(f, PW / 2, 220, ring.name, INW, WHITE, OVER);
	middle(&F_SMALL, PW / 2, 262, SAY[p], INW, RGB(214, 218, 228), OVER);
	if (p == 1) { call_button(70, red, "D-pad Down", "Ignore"); call_button(180, green, "D-pad Up", "Answer"); }
	else if (p == 4) { call_button(70, red, "D-pad Down", "No"); call_button(180, green, "D-pad Up", "Yes"); }
	else if (p == 2) call_button(PW / 2, red, "D-pad Down", "Hang up");
	else middle(&F_SMALL, PW / 2, 440, "D-pad Up: go on", INW, RGB(190, 196, 210), OVER);
	foot(0);
}

static int hand_wanted(void) { return glass && (ring.alive > 0 || (menu_alive > 0 && page[live].hand)); }
static int hand_shown(void) { return glass && (hand_up > 0 || hand_wanted()); }
static void compose(int beat) {                                    // draws the whole phone into its own memory
	uint32_t *f = fb; int a = fbw, b = fbh, c = pitch;
	fb = glass; fbw = pitch = PW; fbh = PH; plain = 1;
	const Page *g = &page[live];
	int calls = ring.alive > 0;
	if (calls || g->hand == HAND_HOME) wallpaper(calls ? ring.wall : g->wall); else fill(0, 0, PW, PH, RGB(17, 19, 26));
	top_line(calls ? "" : g->clock, calls ? 120 : 0);
	if (calls) call_screen(beat); else if (g->hand == HAND_HOME) home_screen(g); else app_screen(g);
	for (int j = 0; j < PH; j++) {                                   // the frame around the glass
		int e = j < 34 ? 34 - j : j >= PH - 34 ? j - PH + 35 : 0, in = e ? 34 - isqrt((uint32_t)(34 * 34 - e * e)) : 0;   // where the body starts
		int g0 = j < 6 || j >= PH - 6 ? PW / 2 : 0;
		if (!g0) { int d = j < 34 ? 34 - j : j >= PH - 34 ? j - PH + 35 : 0; g0 = 6 + (d ? 28 - isqrt((uint32_t)(28 * 28 - (d > 28 ? 28 : d) * (d > 28 ? 28 : d))) : 0); }
		for (int i = in; i < g0; i++) glass[j * PW + i] = glass[j * PW + PW - 1 - i] = i < in + 2 || j < 2 || j >= PH - 2 ? RGB(108, 114, 126) : RGB(8, 9, 12);
	}
	fb = f; fbw = a; fbh = b; pitch = c; plain = 0;
}
static void draw_hand(void) {
	static int tick, at = -1;
	int want = hand_wanted();
	if (want) { if (hand_up < STEPS) hand_up++; } else if (hand_up > 0) hand_up--;
	if (ring.alive > 0) ring.alive--;
	if (!hand_up) { at = -1; return; }
	int beat = ring.alive > 0 && ring.phase == 1 ? ++tick / 4 % 12 : -1;
	if (want && (fresh || beat != at)) { fresh = 0; at = beat; compose(beat < 0 ? 0 : beat); }
	int k = STEPS - hand_up, top_y = PY + k * k * (544 - PY) / (STEPS * STEPS);
	int full = fbw == 960 && fbh == 544;
	for (int y = sy(top_y); y < fbh; y++) {
		int j = full ? y - top_y : y * 544 / fbh - top_y;
		if (j < 0) continue;
		if (j >= PH) break;
		int e = j < 34 ? 34 - j : j >= PH - 34 ? j - PH + 35 : 0, in = e ? 34 - isqrt((uint32_t)(34 * 34 - e * e)) : 0;
		const uint32_t *s = glass + j * PW;
		uint32_t *d = fb + y * pitch;
		if (full) {
			int i = in, end = PW - in;
			d += PX;
			for (; i + 4 <= end; i += 4) vst1q_u32(d + i, vld1q_u32(s + i));
			for (; i < end; i++) d[i] = s[i];
		} else for (int x = sx(PX + in); x < sx(PX + PW - in) && x < fbw; x++) { int i = x * 960 / fbw - PX; if (i >= in && i < PW - in) d[x] = s[i]; }
	}
	if (ring.alive > 0 && ring.phase >= 3 && ring.line[0]) {         // what is said, at the bottom as in a cutscene
		int w = width(&F_BODY, ring.line, 999) + 36, two = w > 466;
		if (w < 180) w = 180;
		if (two) w = 466;
		int y = two ? 452 : 474;
		rounded(446 - w / 2, y, w, 530 - y, 10, PANEL);
		middle(&F_SMALL, 446, y + 9, ring.name, w - 20, accent, PANEL);
		if (two) wrap(&F_BODY, 446 - w / 2 + 18, y + 30, 24, y + 80, ring.line, w - 36, TEXT, PANEL);
		else middle(&F_BODY, 446, y + 30, ring.line, w - 20, TEXT, PANEL);
	}
}
