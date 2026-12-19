// The menu, the messages and the fight display. The script sends what is to be seen (see bridge() in main.c), this draws it.
// Everything is laid out for 960 x 544. The screen is slow to read, so letters are never mixed with what is behind them:
// text always stands on a box of one colour.
#include "font.h"

#define RGB(r, g, b) (0xFF000000u | (uint32_t)(b) << 16 | (uint32_t)(g) << 8 | (uint32_t)(r))
#define PANEL  RGB(14, 17, 25)
#define PANEL2 RGB(30, 34, 46)
#define LINE   RGB(58, 64, 80)
#define TEXT   RGB(228, 231, 238)
#define DIM    RGB(142, 150, 166)
#define DARK   RGB(16, 18, 24)
#define RED    RGB(240, 84, 76)
#define GREEN  RGB(96, 216, 120)
static uint32_t accent = RGB(255, 200, 60);

static uint32_t mix(uint32_t a, uint32_t b, int k) {               // k of 15 parts b
	uint32_t o = 0xFF000000u;
	for (int s = 0; s < 24; s += 8) o |= (uint32_t)(((int)(a >> s & 255) * (15 - k) + (int)(b >> s & 255) * k) / 15) << s;
	return o;
}
// positions are in 960ths; a smaller picture gets everything shrunk
static int plain;                                                  // 1: drawing into a picture of our own (phone.h), points as they are
static int sx(int v) { return plain ? v : v * fbw / 960; }
static int sy(int v) { return plain ? v : v * fbh / 544; }
static void dot(int x, int y, uint32_t c, int a) {                 // a of 256 parts c, mixed with what is there. Only in normal memory
	if (x < 0 || y < 0 || x >= fbw || y >= fbh) return;
	uint32_t *p = fb + y * pitch + x, o = *p;
	*p = 0xFF000000u | (((o & 0xFF00FFu) * (uint32_t)(256 - a) + (c & 0xFF00FFu) * (uint32_t)a) >> 8 & 0xFF00FFu)
		| (((o & 0xFF00u) * (uint32_t)(256 - a) + (c & 0xFF00u) * (uint32_t)a) >> 8 & 0xFF00u);
}
static void rect(int x, int y, int w, int h, uint32_t c) {
	int x0 = sx(x), y0 = sy(y), x1 = sx(x + w), y1 = sy(y + h);
	if (w > 0 && x1 == x0) x1++;
	if (h > 0 && y1 == y0) y1++;
	fill(x0, y0, x1 - x0, y1 - y0, c);
}
static const Glyph *glyph_of(const Font *f, char c) { int k = (unsigned char)c; return &f->g[k < 32 || k > 126 ? '?' - 32 : k - 32]; }
static int width(const Font *f, const char *s, int n) { int w = 0; for (int i = 0; i < n && s[i]; i++) w += glyph_of(f, s[i])->adv; return w; }
static int len(const char *s) { int n = 0; while (s[n]) n++; return n; }
// at most n letters, cut off at width max; gives the position after the last one. back = 0: straight on what is there (plain only)
static int put(const Font *f, int x, int y, const char *s, int n, int max, uint32_t c, uint32_t back) {
	uint32_t lut[16];
	for (int i = 0; i < 16; i++) lut[i] = mix(back, c, i);
	int end = x + max;
	for (int i = 0; i < n && s[i]; i++) {
		const Glyph *g = glyph_of(f, s[i]);
		if (x + g->adv > end) break;
		const uint8_t *px = f->px + g->at;
		if (plain && !back) {
			for (int r = 0, k = 0; r < g->h; r++) for (int q = 0; q < g->w; q++, k++) {
				int v = k & 1 ? px[k >> 1] >> 4 : px[k >> 1] & 15;
				if (v) dot(x + g->x + q, y + g->y + r, c, v * 17 + 1);
			}
		} else if (plain || (fbw == 960 && fbh == 544)) {
			for (int r = 0, k = 0; r < g->h; r++) {
				int yy = y + g->y + r;
				for (int q = 0; q < g->w; q++, k++) {
					int v = k & 1 ? px[k >> 1] >> 4 : px[k >> 1] & 15, xx = x + g->x + q;
					if (v && xx >= 0 && xx < fbw && yy >= 0 && yy < fbh) fb[yy * pitch + xx] = lut[v];
				}
			}
		} else {
			for (int yy = sy(y + g->y); yy < sy(y + g->y + g->h) && yy < fbh; yy++)
				for (int xx = sx(x + g->x); xx < sx(x + g->x + g->w) && xx < fbw; xx++) {
					int q = xx * 960 / fbw - x - g->x, r = yy * 544 / fbh - y - g->y;
					if (q < 0 || r < 0 || q >= g->w || r >= g->h || yy < 0 || xx < 0) continue;
					int k = r * g->w + q, v = k & 1 ? px[k >> 1] >> 4 : px[k >> 1] & 15;
					if (v) fb[yy * pitch + xx] = lut[v];
				}
		}
		x += g->adv;
	}
	return x;
}
static void say(const Font *f, int x, int y, const char *s, int max, uint32_t c, uint32_t back) { put(f, x, y, s, 999, max, c, back); }
static void right(const Font *f, int x, int y, const char *s, int max, uint32_t c, uint32_t back) {
	int w = width(f, s, 999);
	if (w > max) w = max;
	put(f, x - w, y, s, 999, max, c, back);
}
static void middle(const Font *f, int x, int y, const char *s, int max, uint32_t c, uint32_t back) {
	int w = width(f, s, 999);
	if (w > max) w = max;
	put(f, x - w / 2, y, s, 999, max, c, back);
}
static int fold(const Font *f, const char *s, int max) {           // how many letters go into the first line
	int n = 0, cut = 0, w = 0;
	while (s[n]) {
		w += glyph_of(f, s[n])->adv;
		if (w > max) break;
		n++;
		if (s[n] == ' ' || !s[n]) cut = n;
	}
	if (!s[n]) cut = n;
	return cut ? cut : n ? n : 1;
}
// breaks a text into lines at the spaces; gives the y after the last line
static int wrap(const Font *f, int x, int y, int lh, int bottom, const char *s, int max, uint32_t c, uint32_t back) {
	while (*s && y + lh <= bottom) {
		int cut = fold(f, s, max);
		put(f, x, y, s, cut, max + 40, c, back);
		y += lh;
		s += cut;
		while (*s == ' ') s++;
	}
	return y;
}

// ------------------------------------------------------------ what the script sent
#define ROWS  12
#define SIDES 12
#define TABS  10
typedef struct { char kind; char label[72], value[40], sub[64]; int who, badge; } Row;
// kind: - plain  > leads on  1 on  0 off  < can be changed  i only text  m a conversation (phone). sub, who, badge: for the phone
#define BUBBLES 8
typedef struct {
	int tab, cur, first, all, n, ns, deep;                          // cur: row on the screen that is selected, from 0
	char title[48], desc[240], clock[16], money[20];
	Row row[ROWS];
	int hand, wall, who, nb;                                        // a page of the phone: see phone.h. 0 = the menu
	struct { int me; char text[124]; } bubble[BUBBLES];
	struct { char label[48], value[40]; int part; } side[SIDES];    // part: 0 to 100 = a bar, -1 = none
} Page;
static Page page[2];
static volatile int live;                                           // the one that is shown; the script fills the other one
static volatile int menu_alive;                                     // pictures left to show the menu
static volatile int fresh;                                          // the phone has to be drawn again
static char tabs[TABS][14];
static int ntabs;

static const char *copy(char *d, int max, const char *s) {          // up to the next '|'; gives what follows
	int k = 0;
	while (*s && *s != '|') { if (k < max - 1) d[k++] = *s; s++; }
	d[k] = 0;
	return *s ? s + 1 : s;
}
static int num(const char **p);
static void page_command(const char *s) {
	Page *g = &page[!live];
	char op = *s++;
	if (op == 'B') {                                                // B tab cursor first all deep|title|clock|money
		g->tab = num(&s); if (!s) return;
		g->cur = num(&s); if (!s) return;
		g->first = num(&s); if (!s) return;
		g->all = num(&s); if (!s) return;
		g->deep = num(&s); if (!s) return;
		g->n = g->ns = g->nb = g->hand = g->who = 0;
		g->desc[0] = 0;
		if (*s == '|') s++;
		s = copy(g->title, sizeof(g->title), s);
		s = copy(g->clock, sizeof(g->clock), s);
		copy(g->money, sizeof(g->money), s);
	} else if (op == 'R' && g->n < ROWS) {                          // R<kind>label|value
		Row *r = &g->row[g->n];
		if (!*s) return;
		r->kind = *s++;
		s = copy(r->label, sizeof(r->label), s);
		copy(r->value, sizeof(r->value), s);
		r->sub[0] = 0; r->who = r->badge = 0;
		g->n++;
	} else if (op == 'H') {                                         // H kind wallpaper who: this page is on the phone (who: 0 = nobody, or 1 + the number)
		int k = num(&s); if (!s) return;
		int w = num(&s); if (!s) return;
		int o = num(&s); if (!s) return;
		g->hand = k < 0 || k > 5 ? 0 : k; g->wall = w; g->who = o < 0 ? 0 : o;
	} else if (op == 'F' && g->n > 0) {                             // F who badge|text: more about the row just sent
		Row *r = &g->row[g->n - 1];
		r->who = num(&s); if (!s) { r->who = 0; return; }
		r->badge = num(&s); if (!s) { r->badge = 0; return; }
		if (*s == '|') s++;
		copy(r->sub, sizeof(r->sub), s);
	} else if (op == 'L' && g->nb < BUBBLES) {                      // L me|text: a message, the newest first (on the home screen: who|name, then 0|text)
		int me = num(&s); if (!s) return;
		if (*s == '|') s++;
		g->bubble[g->nb].me = me;
		copy(g->bubble[g->nb++].text, sizeof(g->bubble[0].text), s);
	} else if (op == 'D') copy(g->desc, sizeof(g->desc), s);        // D text: what the selected row does
	else if (op == 'S' && g->ns < SIDES) {                          // S part|label|value
		g->side[g->ns].part = num(&s); if (!s) return;
		if (*s == '|') s++;
		s = copy(g->side[g->ns].label, sizeof(g->side[0].label), s);
		copy(g->side[g->ns].value, sizeof(g->side[0].value), s);
		g->ns++;
	} else if (op == 'E') { live = !live; menu_alive = 60; fresh = 1; }        // E: done, show it
	else if (op == 'K') { if (menu_alive) menu_alive = 60; }        // K: still open
	else if (op == 'X') menu_alive = 0;                             // X: closed
	else if (op == 'T') {                                           // T name|name|...
		for (ntabs = 0; *s && ntabs < TABS; ntabs++) s = copy(tabs[ntabs], sizeof(tabs[0]), s);
	} else if (op == 'C') {                                         // C red green blue
		int r = num(&s); if (!s) return;
		int a = num(&s); if (!s) return;
		int b = num(&s); if (!s) return;
		accent = RGB(r & 255, a & 255, b & 255);
	}
}

static int same(const char *a, const char *b) { while (*a && *a == *b) { a++; b++; } return *a == *b; }

#define LX 24
#define LW 500
#define RX 534
#define RW 402
#define TOP 98
#define RH  31
static void draw_switch(int x, int y, int on) {                     // x: right edge
	rect(x - 44, y, 44, 20, on ? accent : LINE);
	rect(on ? x - 19 : x - 42, y + 2, 17, 16, on ? DARK : RGB(176, 182, 194));
}
static void draw_menu(void) {
	const Page *g = &page[live];
	static int bar = -1;
	// the top: name, money and time, tabs
	rect(LX, 12, 912, 42, PANEL);
	int x = put(&F_BIG, LX + 14, 19, "BULLY", 9, 300, TEXT, PANEL);
	put(&F_BIG, x + 8, 19, "MODERN", 9, 300, accent, PANEL);
	right(&F_BODY, LX + 898, 25, g->clock, 200, TEXT, PANEL);
	right(&F_BODY, LX + 780, 25, g->money, 200, accent, PANEL);
	rect(LX, 56, 912, 34, PANEL2);
	if (ntabs) {
		int w = 912 / ntabs;
		for (int i = 0; i < ntabs; i++) {
			int on = i == g->tab;
			if (on) rect(LX + i * w, 56, w, 34, accent);
			middle(&F_SMALL, LX + i * w + w / 2, 66, tabs[i], w - 4, on ? DARK : RGB(192, 198, 210), on ? accent : PANEL2);
		}
	}
	// the list
	rect(LX, TOP, LW, 34 + ROWS * RH + 6, PANEL);
	put(&F_SMALL, LX + 14, TOP + 11, g->title, 60, 380, accent, PANEL);
	if (g->all > g->n) {
		char t[16]; int k = 0;
		int v[2] = {g->first + g->cur, g->all};
		for (int i = 0; i < 2; i++) {
			if (v[i] > 99) t[k++] = (char)('0' + v[i] / 100 % 10);
			if (v[i] > 9) t[k++] = (char)('0' + v[i] / 10 % 10);
			t[k++] = (char)('0' + v[i] % 10);
			if (!i) { t[k++] = ' '; t[k++] = '/'; t[k++] = ' '; }
		}
		t[k] = 0;
		right(&F_SMALL, LX + LW - 14, TOP + 11, t, 100, DIM, PANEL);
		int all = ROWS * RH, h = all * g->n / g->all;               // how far down
		rect(LX + LW - 4, TOP + 34, 3, all, PANEL2);
		rect(LX + LW - 4, TOP + 34 + all * (g->first - 1) / g->all, 3, h, accent);
	}
	int goal = TOP + 34 + g->cur * RH;
	if (bar < 0 || bar > goal + 200 || bar < goal - 200) bar = goal;
	bar += (goal - bar) * 2 / 3;
	if (bar - goal < 2 && goal - bar < 2) bar = goal;
	uint32_t lit = mix(PANEL, accent, 4);
	for (int i = 0; i < g->n; i++) {
		const Row *r = &g->row[i];
		int y = TOP + 34 + i * RH, on = i == g->cur, rx = LX + LW - 16;
		uint32_t back = on ? lit : PANEL;
		if (on) { rect(LX, bar, LW - 6, RH - 2, lit); rect(LX, bar, 4, RH - 2, accent); }
		int vw = r->value[0] && r->kind != '1' && r->kind != '0' ? width(&F_SMALL, r->value, 99) + 14 : 60;
		if (vw > 230) vw = 230;
		put(&F_BODY, LX + 16, y + 7, r->label, 99, LW - 36 - vw, r->kind == 'i' ? DIM : on ? RGB(255, 255, 255) : TEXT, back);
		if (r->kind == '1' || r->kind == '0') draw_switch(rx, y + 5, r->kind == '1');
		else if (r->kind == '<') {
			if (on) { say(&F_SMALL, rx - 9, y + 8, ">", 20, accent, back); rx -= 16; }
			right(&F_SMALL, rx, y + 8, r->value, 216, accent, back);
			if (on) { int w = width(&F_SMALL, r->value, 99); if (w > 216) w = 216; say(&F_SMALL, rx - w - 16, y + 8, "<", 20, accent, back); }
		} else if (r->value[0]) right(&F_SMALL, rx, y + 8, r->value, 230, same(r->value, "ON") ? accent : RGB(190, 196, 208), back);
		else if (r->kind == '>') say(&F_BODY, rx - 9, y + 6, ">", 20, on ? accent : DIM, back);
	}
	// what it does
	const Row *r = g->cur >= 0 && g->cur < g->n ? &g->row[g->cur] : 0;
	if (r && (g->desc[0] || g->ns)) {
		int h = 34 + ROWS * RH + 6, y = TOP + 48;
		if (!g->ns) h = 176;
		rect(RX, TOP, RW, h, PANEL);
		rect(RX, TOP, RW, 3, accent);
		put(&F_BODY, RX + 16, TOP + 16, r->label, 99, RW - 32, RGB(255, 255, 255), PANEL);
		y = wrap(&F_SMALL, RX + 16, y, 24, TOP + h - 6, g->desc, RW - 32, RGB(205, 210, 220), PANEL) + 10;
		for (int i = 0; i < g->ns && y < TOP + h - 24; i++) {
			int w = width(&F_SMALL, g->side[i].value, 99);
			if (w > 190) w = 190;
			put(&F_SMALL, RX + 16, y, g->side[i].label, 99, RW - 44 - w, DIM, PANEL);
			right(&F_SMALL, RX + RW - 16, y, g->side[i].value, 190, TEXT, PANEL);
			y += 22;
			if (g->side[i].part >= 0) {
				int p = g->side[i].part > 100 ? 100 : g->side[i].part;
				rect(RX + 16, y - 2, RW - 32, 5, PANEL2);
				rect(RX + 16, y - 2, (RW - 32) * p / 100, 5, accent);
				y += 10;
			}
		}
	}
	rect(LX, 514, 912, 24, PANEL);
	middle(&F_SMALL, 480, 519, g->deep ? "X  select        O  back        Left / Right  change        L / R  tab" : "X  select        O  close        Left / Right  change        L / R  tab",
		900, DIM, PANEL);
}

// ------------------------------------------------------------ the fight: hits in a row, and the buttons of the moment
static struct { volatile int alive; int n, dmg, left; char word[32]; } hits;
static struct { volatile int alive; char head[48], line[160]; } hint;
static struct { volatile int alive; char head[40], line[64]; } shout;
static struct { volatile int alive; int n, part[5]; char name[5][20]; } bars;        // health bars: Jimmy first
static struct { volatile int alive; int m, hp, n; char name[24]; } lock;             // whom he is locked on to

// ------------------------------------------------------------ messages: one at a time on foot, the last ones in the menu
#define CARDS 4
static struct { char head[64], body[120]; int kind; uint32_t t, ends; } card[CARDS];   // kind: 0 note, 1 good news, 2 bad, 3 phone
static void add_card(const char *s) {                               // N kind|head|body
	char head[64], body[120];
	int kind = num(&s);
	if (!s) return;
	if (*s == '|') s++;
	s = copy(head, sizeof(head), s);
	copy(body, sizeof(body), s);
	uint32_t now = rd(TIMER);
	int at = -1;
	for (int i = 0; i < CARDS; i++) {
		if (card[i].ends && (card[i].ends < now || card[i].t > now)) card[i].ends = 0;
		if (card[i].ends && (same(card[i].head, head) || (!body[0] && !card[i].body[0]))) at = i;   // short notes replace each other
	}
	for (int i = 0; i < CARDS && at < 0; i++) if (!card[i].ends) at = i;
	if (at < 0) { for (int i = 1; i < CARDS; i++) card[i - 1] = card[i]; at = CARDS - 1; }
	for (int i = 0; i < 64; i++) card[at].head[i] = head[i];
	for (int i = 0; i < 120; i++) card[at].body[i] = body[i];
	card[at].kind = kind;
	card[at].t = now;
	card[at].ends = now + (body[0] ? 5000 : 2800);
}
static int hand_shown(void);
static void draw_cards(int menu) {
	uint32_t now = rd(TIMER);
	int y = menu ? 290 : bars.alive > 0 ? 24 + 34 * (bars.n > 1 ? bars.n - 1 : 1) : modern() ? 150 : 76, w = 340, x = menu ? RX + RW - w : 936 - w;
	if (!menu && hand_shown()) { x = 680 - w; y = 24; }
	for (int i = 0; i < CARDS; i++) {
		if (!card[i].ends || card[i].ends < now || card[i].t > now) continue;
		uint32_t c = card[i].kind == 2 ? RED : card[i].kind == 3 ? RGB(90, 200, 250) : accent;
		int tw = width(&F_BODY, card[i].head, 99) + 30, rows = 0;
		int bw = card[i].body[0] ? w : tw < 120 ? 120 : tw > w ? w : tw, bx = x + w - bw;
		if (card[i].body[0]) { int l = width(&F_SMALL, card[i].body, 999); rows = 1 + l / (w - 60); }
		int heads = tw > w ? 2 : 1, h = 12 + heads * 24 + rows * 22;
		if (menu) rect(bx - 2, y - 2, bw + 4, h + 4, LINE);
		rect(bx, y, bw, h, PANEL);
		rect(bx, y, 4, h, c);
		int ty = wrap(&F_BODY, bx + 16, y + 10, 24, y + h, card[i].head, w - 26, card[i].body[0] ? c : TEXT, PANEL);
		if (rows) wrap(&F_SMALL, bx + 16, ty, 22, y + h + 8, card[i].body, w - 30, RGB(216, 220, 230), PANEL);
		y += h + 6;
	}
}

static void digits(char *t, int v) {
	char b[12]; int k = 0, n = 0;
	if (v < 0) v = 0;
	do { b[k++] = (char)('0' + v % 10); v /= 10; } while (v && k < 11);
	while (k) t[n++] = b[--k];
	t[n] = 0;
}
static void draw_fight(void) {
	if (hits.alive > 0) {
		hits.alive--;
		char t[16]; digits(t, hits.n);
		rect(24, 176, 176, 92, PANEL);
		rect(24, 176, 4, 92, accent);
		int x = put(&F_BIG, 40, 188, t, 4, 90, accent, PANEL);
		say(&F_BODY, x + 8, 188, "HITS", 80, TEXT, PANEL);
		digits(t, hits.dmg);
		int e = put(&F_SMALL, x + 8, 208, t, 5, 60, DIM, PANEL);
		say(&F_SMALL, e + 4, 208, "dmg", 50, DIM, PANEL);
		put(&F_BODY, 40, 235, hits.word, 30, 154, accent, PANEL);
		rect(40, 258, 148, 3, PANEL2);
		rect(40, 258, 148 * (hits.left < 0 ? 0 : hits.left > 100 ? 100 : hits.left) / 100, 3, accent);
	}
	if (hint.alive > 0) {
		hint.alive--;
		int w = width(&F_SMALL, hint.line, 999) + 32;
		if (w < 260) w = 260;
		if (w > 912) w = 912;
		int x = 480 - w / 2;
		rect(x, 482, w, 50, PANEL);
		rect(x, 482, w, 2, accent);
		middle(&F_SMALL, 480, 490, hint.head, w - 20, accent, PANEL);
		middle(&F_SMALL, 480, 511, hint.line, w - 20, TEXT, PANEL);
	}
	if (shout.alive > 0) {
		shout.alive--;
		int w = width(&F_BIG, shout.head, 99), v = width(&F_BODY, shout.line, 99);
		if (v > w) w = v;
		w += 48;
		rect(480 - w / 2, 150, w, shout.line[0] ? 82 : 54, PANEL);
		rect(480 - w / 2, 150, w, 3, accent);
		middle(&F_BIG, 480, 164, shout.head, w, TEXT, PANEL);
		if (shout.line[0]) middle(&F_BODY, 480, 204, shout.line, w, accent, PANEL);
	}
	if (lock.alive > 0) {
		lock.alive--;
		char t[32]; int k;
		digits(t, lock.m); k = len(t); t[k++] = ' '; t[k++] = 'm';
		if (lock.n > 1) { t[k++] = ' '; t[k++] = '/'; t[k++] = ' '; digits(t + k, lock.n); k += len(t + k); for (const char *q = " foes"; *q; q++) t[k++] = *q; }
		t[k] = 0;
		rect(406, 14, 148, 50, PANEL);
		rect(406, 14, 148, 2, accent);
		middle(&F_SMALL, 480, 20, lock.name[0] ? lock.name : "LOCKED ON", 140, accent, PANEL);
		rect(414, 39, 132, 4, PANEL2);
		rect(414, 39, 132 * lock.hp / 100, 4, lock.hp < 30 ? RED : accent);
		middle(&F_SMALL, 480, 45, t, 140, TEXT, PANEL);
	}
	if (bars.alive > 0) {
		bars.alive--;
		for (int i = 0; i < bars.n; i++) {
			int x = i ? 560 : 100, y = i ? 14 + (i - 1) * 34 : 14, p = bars.part[i] < 0 ? 0 : bars.part[i] > 100 ? 100 : bars.part[i], l = 300 * p / 100;
			uint32_t c = p < 30 ? RED : p < 60 ? RGB(240, 190, 90) : GREEN;
			rect(x - 3, y, 306, 30, PANEL);
			rect(x, y + 20, 300, 7, PANEL2);
			rect(i ? x : x + 300 - l, y + 20, l, 7, c);
			if (i) put(&F_SMALL, x + 4, y + 3, bars.name[i], 20, 290, TEXT, PANEL); else right(&F_SMALL, x + 296, y + 3, bars.name[i], 290, TEXT, PANEL);
		}
	}
}
static void fight_command(char op, const char *s) {
	if (op == 'C') {                                                // C hits damage left|word
		int n = num(&s); if (!s) return;
		int d = num(&s); if (!s) return;
		int l = num(&s); if (!s) return;
		hits.n = n; hits.dmg = d; hits.left = l;
		if (*s == '|') s++;
		copy(hits.word, sizeof(hits.word), s);
		hits.alive = 20;
	} else if (op == 'I') {                                         // I head|line: what the buttons do now
		if (*s == ' ') s++;
		s = copy(hint.head, sizeof(hint.head), s);
		copy(hint.line, sizeof(hint.line), s);
		hint.alive = 24;
	} else if (op == 'Y') {                                         // Y head|line: large, in the middle
		if (*s == ' ') s++;
		s = copy(shout.head, sizeof(shout.head), s);
		copy(shout.line, sizeof(shout.line), s);
		shout.alive = 24;
	} else if (op == 'Z') {                                         // Z metres health% opponents|name: locked on to somebody
		int m = num(&s); if (!s) return;
		int h = num(&s); if (!s) return;
		int n = num(&s); if (!s) return;
		lock.m = m; lock.hp = h < 0 ? 0 : h > 100 ? 100 : h; lock.n = n;
		if (*s == '|') s++;
		copy(lock.name, sizeof(lock.name), s);
		lock.alive = 24;
	} else if (op == 'F') {                                         // F percent|name|percent|name...
		int n = 0;
		while (*s && n < 5) {
			int p = num(&s); if (!s) break;
			bars.part[n] = p;
			if (*s == '|') s++;
			s = copy(bars.name[n++], 20, s);
		}
		bars.n = n;
		bars.alive = 24;
	}
}

// ------------------------------------------------------------ numbers the script wants to keep, also when the game is closed
// "BM@K place number" keeps one, string.format("BM?k", place) gives it back ("-" = never set): see my_sprintf in main.c
#define KEEP 1024
#define KEEP_FILE "ux0:data/Bully/bmsave.bin"
#define KEEP_NEW  "ux0:data/Bully/bmsave.tmp"
#define KEEP_MAGIC 0x314B4D42
static struct { uint32_t magic, sum; int32_t v[KEEP]; } keep, keep_out;
static volatile int keep_dirty;
static int keep_ready;
#define UNSET ((int32_t)0x80000000)
static uint32_t keep_sum(const int32_t *v) { uint32_t s = 2166136261u; for (int i = 0; i < KEEP; i++) s = (s ^ (uint32_t)v[i]) * 16777619u; return s; }
static void keep_load(void) {
	int got = 0, r;
	SceUID f = sceIoOpen(KEEP_FILE, SCE_O_RDONLY, 0);
	if (f >= 0) {
		while (got < (int)sizeof(keep) && (r = sceIoRead(f, (char *)&keep + got, sizeof(keep) - got)) > 0) got += r;
		sceIoClose(f);
	}
	if (got != sizeof(keep) || keep.magic != KEEP_MAGIC || keep.sum != keep_sum(keep.v)) for (int i = 0; i < KEEP; i++) keep.v[i] = UNSET;
	keep.magic = KEEP_MAGIC;
	keep_ready = 1;
}
static void keep_set(int i, int v) {
	if (keep_ready && i >= 0 && i < KEEP && keep.v[i] != v) { keep.v[i] = v; keep_dirty = 1; }
}
static int keep_thread(SceSize args, void *argp) {                  // writes at most every three seconds, never on the game's thread
	perf_write(1);
	for (int round = 1;; round++) {
		sceKernelDelayThread(3000 * 1000);
		if (round == 5) start_worked();
		if (round % 10 == 0) perf_write(0);
		if (!keep_dirty) continue;
		keep_dirty = 0;
		for (int i = 0; i < KEEP; i++) keep_out.v[i] = keep.v[i];
		keep_out.magic = KEEP_MAGIC;
		keep_out.sum = keep_sum(keep_out.v);
		SceUID f = sceIoOpen(KEEP_NEW, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
		if (f < 0) continue;
		int ok = sceIoWrite(f, &keep_out, sizeof(keep_out)) == (int)sizeof(keep_out);
		if (sceIoClose(f) < 0) ok = 0;
		if (ok) { sceIoRemove(KEEP_FILE); sceIoRename(KEEP_NEW, KEEP_FILE); } else keep_dirty = 1;
	}
	return 0;
}
