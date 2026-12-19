// The modern HUD: slim bars for health and power, stars for trouble, money, what to do next on the way to the waypoint, and the
// strong moves with what they need. Sent by the script (menu/hud.lua); string.format("BM?h", 0) tells it that this is here.
//   W health power trouble unit|money|clock|weapon|ammo   percent, 0 to 300, 0 to 5 stars, 1 = feet instead of metres; the rest as text, may be empty
//   J throw super power breaker marks [up]   1 = can be done now; marks = substitutions left; up = 1 while a social prompt of the game
//                                            is on the screen, where the buttons are (an older script leaves it out)
#define HUD_VERSION 2
static struct { volatile int alive; int hp, power, stars, feet; char money[20], clock[12], weapon[28], ammo[8]; } top;
static struct { volatile int alive; int on[4], marks, up; } skill;
static int modern(void) { return top.alive > 0; }

static void hud_command(char op, const char *s) {
	int v[5];
	for (int i = 0; i < (op == 'W' ? 4 : 5); i++) { v[i] = num(&s); if (!s) return; }
	if (op == 'W') {
		top.hp = v[0] < 0 ? 0 : v[0] > 100 ? 100 : v[0];
		top.power = v[1] < 0 ? 0 : v[1] > 300 ? 300 : v[1];
		top.stars = v[2] < 0 ? 0 : v[2] > 5 ? 5 : v[2];
		top.feet = v[3];
		char *to[4] = {top.money, top.clock, top.weapon, top.ammo};
		const int size[4] = {sizeof(top.money), sizeof(top.clock), sizeof(top.weapon), sizeof(top.ammo)};
		for (int f = 0; f < 4; f++) {                              // fields after '|', each up to the next one
			int k = 0;
			if (*s == '|') s++;
			while (*s && *s != '|') { if (k < size[f] - 1) to[f][k++] = *s; s++; }
			to[f][k] = 0;
		}
		top.alive = 40;
	} else {
		for (int i = 0; i < 4; i++) skill.on[i] = v[i];
		skill.marks = v[4] < 0 ? 0 : v[4] > 4 ? 4 : v[4];
		const char *more = s;
		int up = num(&more);
		skill.up = more && up == 1;
		skill.alive = 24;
	}
}

// ---------------------------------------------------------------- shapes, all in one colour
static int half_chord(int r, int d) { return r > iabs(d) ? isqrt((uint32_t)(r * r - d * d)) : 0; }
static void disc(int x, int y, int r, uint32_t c) { for (int j = -r + 1; j < r; j++) { int w = half_chord(r, j); rect(x - w, y + j, 2 * w, 1, c); } }
static void rounded(int x, int y, int w, int h, int r, uint32_t c) {
	for (int j = 0; j < r; j++) {
		int in = r - half_chord(r, r - j);
		rect(x + in, y + j, w - 2 * in, 1, c);
		rect(x + in, y + h - 1 - j, w - 2 * in, 1, c);
	}
	rect(x, y + r, w, h - 2 * r, c);
}
// pictures of 16 x 16 points, one bit each, the left one is the highest
static const uint16_t HEART[16] = {0, 0x3C3C, 0x7E7E, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0x7FFE, 0x7FFE, 0x3FFC, 0x1FF8, 0x0FF0, 0x07E0, 0x03C0, 0x0180, 0};
static const uint16_t BOLT[16] = {0x01F0, 0x01E0, 0x03E0, 0x03C0, 0x07C0, 0x0780, 0x0FFC, 0x0FF8, 0x1FF0, 0x01E0, 0x03C0, 0x0380, 0x0700, 0x0600, 0x0C00, 0x0800};
static const uint16_t STAR[16] = {0x0180, 0x0180, 0x03C0, 0x03C0, 0x07E0, 0xFFFF, 0x7FFE, 0x3FFC, 0x1FF8, 0x0FF0, 0x1FF8, 0x1FF8, 0x3E7C, 0x3C3C, 0x700E, 0x6006};
static const uint16_t AHEAD[16] = {0x0180, 0x03C0, 0x07E0, 0x0FF0, 0x1FF8, 0x3FFC, 0x03C0, 0x03C0, 0x03C0, 0x03C0, 0x03C0, 0x03C0, 0x03C0, 0x03C0, 0x03C0, 0x03C0};
static const uint16_t TURN[16] = {0x0040, 0x0060, 0x0070, 0x3FF8, 0x7FFC, 0x7FFE, 0x7FFC, 0x7FF8, 0x7870, 0x7860, 0x7840, 0x7800, 0x7800, 0x7800, 0x7800, 0x7800};   // to the right
static const uint16_t BACK[16] = {0x0FF0, 0x1FF8, 0x3FFC, 0x3C3C, 0x381C, 0x381C, 0x381C, 0x381C, 0x381C, 0x38FF, 0x387E, 0x387E, 0x383C, 0x383C, 0x3818, 0x3818};
static const uint16_t FLAG[16] = {0x3000, 0x3FF8, 0x3FFC, 0x3FFE, 0x3FFC, 0x3FF8, 0x3FF0, 0x3FF8, 0x3FFC, 0x3000, 0x3000, 0x3000, 0x3000, 0x3000, 0x3000, 0x3000};
static void icon(const uint16_t *m, int x, int y, int k, int mirror, uint32_t c) {   // k: size of a point
	for (int j = 0; j < 16; j++)
		for (int i = 0; i < 16; ) {
			int a = i;
			while (i < 16 && (m[j] >> (mirror ? i : 15 - i) & 1)) i++;
			if (i > a) rect(x + a * k, y + j * k, (i - a) * k, k, c); else i++;
		}
}

// ---------------------------------------------------------------- the next turn
enum { GO_AHEAD, GO_LEFT, GO_RIGHT, GO_BACK, GO_THERE };
static struct { int what, far; } turn;
#define STEP  40                                                   // a point on the way every 4 metres...
#define AHEAD_N 64                                                 // ...for the next 250
static int bends(int ax, int ay, int bx, int by, int pct) {        // is the angle between them more than the one with this cosine?
	int la = isqrt((uint32_t)(ax * ax + ay * ay)), lb = isqrt((uint32_t)(bx * bx + by * by));
	return la && lb && (ax * bx + ay * by) / 10 * 10 < la * lb / 100 * pct;
}
static void next_turn(void) {
	static int px[AHEAD_N], py[AHEAD_N];
	int n = 0, x = M.x, y = M.y, left = 0, all = nroute, i = passed + 1;
	turn.what = GO_AHEAD; turn.far = dist(M.x, M.y, M.gx, M.gy);
	if (turn.far < 150) { turn.what = GO_THERE; return; }
	if (!all) return;
	if (i >= all) i = all - 1;
	px[n] = x; py[n++] = y;
	for (; i <= all && n < AHEAD_N; i++) {                         // the last piece leads from the road to the goal itself
		int tx = i < all ? nav.n[route[i]].x : M.gx, ty = i < all ? nav.n[route[i]].y : M.gy, d = dist(x, y, tx, ty);
		while (d > 0 && left + d >= STEP && n < AHEAD_N) {
			int go = STEP - left;
			x += (tx - x) * go / d; y += (ty - y) * go / d;
			px[n] = x; py[n++] = y;
			left = 0;
			d = dist(x, y, tx, ty);
		}
		left += d; x = tx; y = ty;
	}
	if (n >= 4 && bends(M.s * -1, M.c, px[3] - px[0], py[3] - py[0], -50)) { turn.what = GO_BACK; turn.far = 0; return; }
	if (n >= 4 && bends(M.s * -1, M.c, px[3] - px[0], py[3] - py[0], 50)) {     // the way starts to one side of him
		turn.what = -M.s * (py[3] - py[0]) - M.c * (px[3] - px[0]) > 0 ? GO_LEFT : GO_RIGHT; turn.far = 0; return;
	}
	for (int k = 2; k + 2 < n; k++) {
		int ax = px[k] - px[k - 2], ay = py[k] - py[k - 2], bx = px[k + 2] - px[k], by = py[k + 2] - py[k];
		if (!bends(ax, ay, bx, by, 72)) continue;                  // 44 degrees
		if (k + 3 < n && bends(px[k + 1] - px[k - 1], py[k + 1] - py[k - 1], px[k + 3] - px[k + 1], py[k + 3] - py[k + 1], 50)) continue;   // the middle of it comes next
		turn.what = ax * by - ay * bx > 0 ? GO_LEFT : GO_RIGHT;
		turn.far = k * STEP;
		return;
	}
}
static void draw_turn(int y) {                                     // y: its lower edge
	static const char *const WORD[5] = {"Straight on", "Turn left", "Turn right", "Turn around", "You are there"};
	const uint32_t teal = RGB(38, 166, 154);
	char t[24];
	int far = top.feet ? turn.far * 328 / 1000 : turn.far / 10, k;
	far = far > 100 ? far / 10 * 10 : far > 20 ? far / 5 * 5 : far;
	digits(t, far); k = len(t);
	if (!far) k = 0;
	for (const char *q = !far ? "now" : top.feet ? " ft" : " m"; *q; q++) t[k++] = *q;
	t[k] = 0;
	rounded(32, y - 48, 168, 48, 8, PANEL);
	rounded(36, y - 44, 40, 40, 6, teal);
	icon(turn.what == GO_AHEAD ? AHEAD : turn.what == GO_BACK ? BACK : turn.what == GO_THERE ? FLAG : TURN, 40, y - 40, 2, turn.what == GO_LEFT, WHITE);
	int one = turn.what == GO_BACK || turn.what == GO_THERE;
	say(&F_SMALL, 84, one ? y - 32 : y - 42, WORD[turn.what], 112, TEXT, PANEL);
	if (!one) say(&F_SMALL, 84, y - 22, t, 112, DIM, PANEL);
}

// ---------------------------------------------------------------- bars, stars, money
static void slim(int y, const uint16_t *m, int part, int all, int cut, uint32_t c) {
	rounded(24, y, 226, 20, 8, PANEL);
	icon(m, 30, y + 2, 1, 0, c);
	rect(52, y + 7, 190, 6, PANEL2);
	rect(52, y + 7, 190 * part / all, 6, c);
	for (int i = 1; i < cut; i++) rect(52 + 190 * i / cut - 1, y + 7, 2, 6, PANEL);
}
static void draw_top(int corner) {                                 // corner: the place in the top left is free
	if (corner) {
		int low = top.hp < 30;
		slim(14, HEART, top.hp, 100, 1, low ? RED : RGB(244, 114, 152));
		slim(37, BOLT, top.power, 300, 3, top.power >= 300 ? accent : RGB(84, 160, 246));
	}
	int y = 14;                                                    // the right column, from the top
	if (hand_shown()) return;                                      // the phone is there
	if (top.clock[0]) {
		int w = width(&F_BODY, top.clock, 99) + 24;
		rounded(936 - w, y, w, 26, 8, PANEL);
		right(&F_BODY, 924, y + 5, top.clock, 200, TEXT, PANEL);
		y += 32;
	}
	if (top.stars) {
		rounded(936 - 112, y, 112, 24, 8, PANEL);
		for (int i = 0; i < 5; i++) icon(STAR, 936 - 24 - i * 21, y + 4, 1, 0, i < top.stars ? WHITE : LINE);
		y += 30;
	}
	if (top.money[0]) {
		int w = width(&F_BODY, top.money, 99) + 24;
		rounded(936 - w, y, w, 26, 8, PANEL);
		right(&F_BODY, 924, y + 5, top.money, 200, RGB(120, 214, 140), PANEL);
		y += 32;
	}
	if (top.weapon[0]) {                                           // a round badge with the ammo, and the name beside it
		int w = width(&F_SMALL, top.weapon, 99) + 58;
		rounded(936 - w, y, w, 34, 17, PANEL);
		disc(936 - 17, y + 17, 14, accent);
		disc(936 - 17, y + 17, 12, PANEL);
		if (top.ammo[0]) middle(&F_SMALL, 936 - 17, y + 9, top.ammo, 26, TEXT, PANEL);
		else disc(936 - 17, y + 17, 4, accent);
		right(&F_SMALL, 936 - 40, y + 9, top.weapon, 200, TEXT, PANEL);
	}
}
// the four buttons as they lie on the Vita, each with what it does together with R
static void draw_skills(void) {
	static const char *const NAME[4] = {"Throw", "Super", "Power", "Break"};
	static const short AT[4][2] = {{782, 462}, {840, 420}, {898, 462}, {840, 504}};
	const uint32_t tint[4] = {RGB(236, 130, 190), RGB(96, 214, 170), RGB(240, 100, 96), RGB(120, 160, 250)};
	const int lift = skill.up ? 190 : 0;                           // above the game's social prompts, below the weapon
	for (int i = 0; i < 4; i++) {
		int x = AT[i][0], y = AT[i][1] - lift, on = skill.on[i] != 0;
		uint32_t c = on ? tint[i] : LINE;
		disc(x, y, 32, c);
		disc(x, y, 29, PANEL);
		if (i == 0) { rect(x - 6, y - 18, 12, 12, c); rect(x - 4, y - 16, 8, 8, PANEL); }
		else if (i == 1) for (int j = 0; j < 12; j++) { rect(x - j / 2 - 1, y - 18 + j, j + 2, 1, c); if (j > 4 && j < 10) rect(x - (j - 4) / 2, y - 18 + j, j - 4, 1, PANEL); }
		else if (i == 2) { disc(x, y - 12, 7, c); disc(x, y - 12, 5, PANEL); }
		else for (int j = 0; j < 12; j++) { rect(x - 6 + j, y - 18 + j, 2, 1, c); rect(x + 5 - j, y - 18 + j, 2, 1, c); }
		middle(&F_SMALL, x, y + 1, NAME[i], 54, on ? TEXT : DIM, PANEL);
	}
	for (int i = 0; i < 4; i++) disc(804 + i * 24, 374 - lift, 6, i < skill.marks ? accent : LINE);       // substitutions
}

// ---------------------------------------------------------------- the weapon wheel
//   V chosen|name|ammo|... eight times|e.g. "Circle: 2 of 3"|eight group names   slots go round from the top; a name may be empty
static struct { volatile int alive; int at; char name[8][24], ammo[8][8], more[16], group[8][14]; } wheel;
static void wheel_command(const char *s) {
	int v = num(&s);
	if (!s) return;
	wheel.at = v;
	if (*s == '|') s++;                                            // copy() takes one field and the '|' after it
	for (int i = 0; i < 8; i++) { s = copy(wheel.name[i], sizeof(wheel.name[i]), s); s = copy(wheel.ammo[i], sizeof(wheel.ammo[i]), s); }
	s = copy(wheel.more, sizeof(wheel.more), s);
	for (int i = 0; i < 8; i++) s = copy(wheel.group[i], sizeof(wheel.group[i]), s);
	wheel.alive = 12;
}
static void draw_wheel(void) {
	static const short AT[8][2] = {{0, -168}, {119, -119}, {168, 0}, {119, 119}, {0, 168}, {-119, 119}, {-168, 0}, {-119, -119}};
	const int cx = 480, cy = 272;
	disc(cx, cy, 84, PANEL);
	for (int i = 0; i < 8; i++) {
		int x = cx + AT[i][0], y = cy + AT[i][1], on = i == wheel.at, have = wheel.name[i][0] != 0;
		disc(x, y, 58, on ? accent : LINE);
		disc(x, y, on ? 54 : 56, PANEL);
		middle(&F_SMALL, x, y - (have ? 22 : 9), wheel.group[i], 104, on ? accent : DIM, PANEL);
		if (have) {
			middle(&F_SMALL, x, y - 3, wheel.name[i], 108, TEXT, PANEL);
			if (wheel.ammo[i][0]) middle(&F_SMALL, x, y + 16, wheel.ammo[i], 80, DIM, PANEL);
		}
	}
	if (wheel.at >= 0 && wheel.at < 8 && wheel.name[wheel.at][0]) {
		middle(&F_BODY, cx, cy - 26, wheel.name[wheel.at], 136, TEXT, PANEL);
		if (wheel.ammo[wheel.at][0]) middle(&F_BODY, cx, cy, wheel.ammo[wheel.at], 120, accent, PANEL);
		if (wheel.more[0]) middle(&F_SMALL, cx, cy + 26, wheel.more, 136, DIM, PANEL);
	} else middle(&F_SMALL, cx, cy - 9, "Right stick", 136, DIM, PANEL);
}
