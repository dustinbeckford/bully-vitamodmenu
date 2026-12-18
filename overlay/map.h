// Street map, route finding, status line and car doors.
// The script talks to the plugin with TextPrintString("BM@<letter> numbers", ...): see bridge() in main.c.
static int iabs(int v) { return v < 0 ? -v : v; }

#define NAV_FILE  "ux0:data/Bully/bmnav.bin"   // made from the game's own GRIDS.DAT by build_nav.py
#define MAXN 2600
#define MAXE 4200
#define MAXL 64

typedef struct { int16_t x, y, z, road; } Node;          // tenths of a metre
typedef struct { uint16_t a, b, kind, len; } Edge;       // kind 1 = path/road, 2 = join; len in tenths
static struct { uint32_t magic, nn, ne; Node n[MAXN]; Edge e[MAXE]; } nav;
static int nav_ok;

#define ART_FILE  "ux0:data/Bully/bmmap.bin"   // the game's own town map, made by build_map.py or the installer
#define ART_BLOCK 0x70000                      // 448 KB: too much for the plugin itself, so it is asked for at run time
#define BOX_BLOCK 0x20000                      // after it: the finished map box (see draw_map)
typedef struct { uint32_t magic; int32_t w, h, x0, y0, unit; uint32_t pal[16]; uint8_t px[]; } Art;   // two pixels a byte
static const Art *art;                         // 0: no picture, the streets are drawn as lines instead
static uint32_t *box;                          // 0: no memory for it, the map is drawn straight onto the screen
static volatile int news = 1;                  // something on the map changed since it was drawn

static int art_check(const Art *a, int bytes) {
	const int head = 88;
	return bytes > head && a->magic == 0x314D4D42 && a->w >= 64 && a->w <= 2048 && !(a->w & 1) && a->h >= 64 && a->h <= 2048
		&& a->unit > 0 && a->unit <= 1600 && iabs(a->x0) <= 10000 && iabs(a->y0) <= 10000 && bytes == head + a->w * a->h / 2;
}

static struct {
	volatile int alive;        // frames left to show the map
	int x, y, s, c, range;     // player (tenths), sin/cos of heading (x1000), metres from centre to edge
	int goal, gx, gy;
	int nl, lx[MAXL], ly[MAXL];
	char line[96];
} M;

static int isqrt(uint32_t v) {
	uint32_t r = 0, b = 1u << 30;
	while (b > v) b >>= 2;
	while (b) {
		if (v >= r + b) { v -= r + b; r = (r >> 1) + b; } else r >>= 1;
		b >>= 2;
	}
	return (int)r;
}
static int dist(int ax, int ay, int bx, int by) { int dx = ax - bx, dy = ay - by; return isqrt((uint32_t)(dx * dx + dy * dy)); }

// the file is checked completely: a damaged one must not make us read outside the tables
static void nav_check(int bytes) {
	const int head = 12;
	nav_ok = 0;
	if (bytes < head || nav.magic != 0x314E4D42 || nav.nn < 2 || nav.nn > MAXN || nav.ne < 1 || nav.ne > MAXE) return;
	if (bytes != (int)(head + nav.nn * sizeof(Node) + nav.ne * sizeof(Edge))) return;
	// edges follow the nodes directly in the file: move them to their own array (backwards, the areas may overlap)
	const uint8_t *src = (const uint8_t *)nav.n + nav.nn * sizeof(Node);
	uint8_t *dst = (uint8_t *)nav.e;
	for (int i = (int)(nav.ne * sizeof(Edge)) - 1; i >= 0; i--) dst[i] = src[i];
	for (uint32_t i = 0; i < nav.ne; i++) {
		Edge *e = &nav.e[i];
		if (e->a >= nav.nn || e->b >= nav.nn) return;
		e->len = (uint16_t)dist(nav.n[e->a].x, nav.n[e->a].y, nav.n[e->b].x, nav.n[e->b].y);
	}
	nav_ok = 1;
}

// ---------------------------------------------------------------- route
#define MAXR 400
static int16_t adj_first[MAXN], adj_next[MAXE * 2];      // edge*2 (from a) or edge*2+1 (from b)
static int32_t cost[MAXN];
static int16_t prev[MAXN];
static uint8_t done[MAXN];
static int adj_ready;
static int16_t route[MAXR];
static volatile int nroute, passed;                      // nodes in the route, and how many lie behind Jimmy
static int16_t heap[MAXN], place[MAXN];                  // open nodes, cheapest first; where each node is in there
static int nheap;
static int rgx, rgy, rage;

static int nearest(int x, int y) {
	int best = -1, bd = 0x7fffffff;
	for (uint32_t i = 0; i < nav.nn; i++) {
		if (nav.n[i].x < -1350) continue;                // interiors live west of the town
		int d = dist(x, y, nav.n[i].x, nav.n[i].y);
		if (d < bd) { bd = d; best = (int)i; }
	}
	return best;
}

static void heap_set(int i, int node) { heap[i] = (int16_t)node; place[node] = (int16_t)i; }
static void heap_up(int node) {                          // new in the heap (place -1), or cheaper than before
	int i = place[node] < 0 ? nheap++ : place[node];
	while (i && cost[heap[(i - 1) / 2]] > cost[node]) { heap_set(i, heap[(i - 1) / 2]); i = (i - 1) / 2; }
	heap_set(i, node);
}
static int heap_pop(void) {
	int top = heap[0], node = heap[--nheap], i = 0;
	for (;;) {
		int k = 2 * i + 1;
		if (k >= nheap) break;
		if (k + 1 < nheap && cost[heap[k + 1]] < cost[heap[k]]) k++;
		if (cost[heap[k]] >= cost[node]) break;
		heap_set(i, heap[k]); i = k;
	}
	if (nheap) heap_set(i, node);
	return top;
}

static void find_route(void) {
	nroute = 0; passed = 0; news = 1;
	rgx = M.gx; rgy = M.gy; rage = 0;
	if (!nav_ok) return;
	if (!adj_ready) {
		for (uint32_t i = 0; i < nav.nn; i++) adj_first[i] = -1;
		for (uint32_t i = 0; i < nav.ne; i++) {
			adj_next[i * 2] = adj_first[nav.e[i].a]; adj_first[nav.e[i].a] = (int16_t)(i * 2);
			adj_next[i * 2 + 1] = adj_first[nav.e[i].b]; adj_first[nav.e[i].b] = (int16_t)(i * 2 + 1);
		}
		adj_ready = 1;
	}
	// searched from the goal, so that following prev[] from the player gives the route in order
	int from = nearest(M.gx, M.gy), to = nearest(M.x, M.y);
	if (from < 0 || to < 0) return;
	for (uint32_t i = 0; i < nav.nn; i++) { cost[i] = 0x7fffffff; prev[i] = -1; done[i] = 0; place[i] = -1; }
	cost[from] = 0; nheap = 0; heap_up(from);
	while (nheap) {
		int c = heap_pop();
		if (c == to) break;
		done[c] = 1;
		for (int k = adj_first[c]; k >= 0; k = adj_next[k]) {
			const Edge *e = &nav.e[k >> 1];
			int o = (k & 1) ? e->a : e->b;
			int w = e->kind == 2 ? e->len * 2 : e->len;   // joins may cross a kerb or hedge: prefer real paths
			if (!done[o] && cost[c] + w < cost[o]) { cost[o] = cost[c] + w; prev[o] = (int16_t)c; heap_up(o); }
		}
	}
	if (cost[to] == 0x7fffffff) return;
	int n = 0;
	for (int c = to; c >= 0 && n < MAXR; c = prev[c]) route[n++] = (int16_t)c;
	nroute = n;
}

// called with every position update (about 15 a second): only a new goal or leaving the route asks for a new one
static void route_update(void) {
	if (!M.goal) { nroute = 0; return; }
	rage++;
	if (dist(rgx, rgy, M.gx, M.gy) > 50 || (!nroute && rage > 75)) { find_route(); return; }
	if (rage < 8 || !nroute) return;
	rage = 0;
	int bd = 0x7fffffff, bi = 0, n = nroute;
	for (int i = 0; i < n; i++) {
		int d = dist(M.x, M.y, nav.n[route[i]].x, nav.n[route[i]].y);
		if (d < bd) { bd = d; bi = i; }
	}
	if (bd > 350) find_route();
	else if (bi != passed) { passed = bi; news = 1; }
}

// ---------------------------------------------------------------- drawing
static int bx0, by0, bx1, by1, mcx, mcy, mhalf;

static void cfill(int x, int y, int w, int h, uint32_t c) {  // clipped to the map box
	if (x < bx0) { w -= bx0 - x; x = bx0; }
	if (y < by0) { h -= by0 - y; y = by0; }
	if (x + w > bx1) w = bx1 - x;
	if (y + h > by1) h = by1 - y;
	if (w > 0 && h > 0) fill(x, y, w, h, c);
}
// world (tenths) -> screen, heading up
static void project(int x, int y, int *sx, int *sy) {
	int dx = x - M.x, dy = y - M.y, r = M.range * 10;
	*sx = mcx + (int)((int64_t)(dx * M.c + dy * M.s) / 1000 * mhalf / r);
	*sy = mcy - (int)((int64_t)(-dx * M.s + dy * M.c) / 1000 * mhalf / r);
}
static void line(int x0, int y0, int x1, int y1, int w, uint32_t c) {
	if ((x0 < bx0 && x1 < bx0) || (x0 > bx1 && x1 > bx1) || (y0 < by0 && y1 < by0) || (y0 > by1 && y1 > by1)) return;
	int dx = x1 - x0, dy = y1 - y0, n = iabs(dx) > iabs(dy) ? iabs(dx) : iabs(dy);
	if (n > 2000) return;
	if (!n) n = 1;
	for (int i = 0; i <= n; i += (w > 2 ? 2 : 1)) cfill(x0 + dx * i / n - w / 2, y0 + dy * i / n - w / 2, w, w, c);
}

// the town map behind everything, turned so that Jimmy looks up
static void draw_art(int size) {
	// 16.16 fixed point: steps through the picture for one screen pixel to the right (and, turned, one down)
	const int per = 64 * 65536 / art->unit;                        // picture pixels for one metre
	const int a = (int)((int64_t)M.range * per / mhalf);           // picture pixels for one screen pixel
	const int ac = (int)((int64_t)a * M.c / 1000), as = (int)((int64_t)a * M.s / 1000);
	const int w = art->w, h = art->h;
	int64_t cu = ((int64_t)(M.x - art->x0 * 10) * per) / 10, cv = ((int64_t)(art->y0 * 10 - M.y) * per) / 10;
	int64_t lim = (int64_t)8192 << 16;
	if (cu > lim || cu < -lim || cv > lim || cv < -lim) { cu = cv = -lim; }   // far outside: all background
	for (int j = 0; j < size; j++) {
		int sy = by0 + j, up = mhalf - j;
		if (sy < 0 || sy >= fbh) continue;
		int u = (int)(cu - (int64_t)mhalf * ac - (int64_t)up * as), v = (int)(cv + (int64_t)mhalf * as - (int64_t)up * ac);
		uint32_t *p = fb + sy * pitch + bx0;
		for (int i = 0; i < size; i++, u += ac, v -= as) {
			int tx = u >> 16, ty = v >> 16, k = 0;
			if ((unsigned)tx < (unsigned)w && (unsigned)ty < (unsigned)h) {
				int o = ty * w + tx;
				k = art->px[o >> 1] >> ((o & 1) * 4) & 15;
			}
			p[i] = art->pal[k];
		}
	}
}

static void draw_box(int x, int y, int size) {             // x, y: top left corner, inside the frame
	mhalf = size / 2;
	bx0 = x; by0 = y; bx1 = x + size; by1 = y + size;
	mcx = bx0 + mhalf; mcy = by0 + mhalf;
	{
		fill(bx0 - sc, by0 - sc, size + 2 * sc, size + 2 * sc, 0xFF706050u);
		if (art) draw_art(size); else fill(bx0, by0, size, size, 0xFF2A2018u);
		int lim = M.range * 10 * 3 / 2;
		for (int pass = art ? 2 : 0; pass < 2; pass++)                 // footpaths first, roads on top
			for (uint32_t i = 0; i < nav.ne; i++) {
				const Edge *e = &nav.e[i];
				const Node *a = &nav.n[e->a], *b = &nav.n[e->b];
				if (e->kind != 1 || (a->road && b->road) != pass) continue;
				int reach = lim + e->len;
				if (iabs(a->x - M.x) > reach || iabs(a->y - M.y) > reach) continue;
				int x0, y0, x1, y1;
				project(a->x, a->y, &x0, &y0); project(b->x, b->y, &x1, &y1);
				line(x0, y0, x1, y1, pass ? 3 * sc : sc, pass ? 0xFFB0A090u : 0xFF706458u);
			}
		int n = nroute;
		for (int pass = art ? 0 : 1; M.goal && n && pass < 2; pass++) {   // on the picture: a dark edge first
			int x0 = mcx, y0 = mcy, x1, y1, w = pass ? 2 * sc : 4 * sc;
			uint32_t c = !pass ? 0xFF101060u : art ? 0xFF3040FFu : 0xFF28C8FFu;
			for (int i = passed + 1 < n ? passed + 1 : n - 1; i < n; i++) {   // the nearest node is usually just behind Jimmy
				project(nav.n[route[i]].x, nav.n[route[i]].y, &x1, &y1);
				line(x0, y0, x1, y1, w, c);
				x0 = x1; y0 = y1;
			}
			project(M.gx, M.gy, &x1, &y1);
			line(x0, y0, x1, y1, w, c);
		}
		for (int i = 0; i < M.nl; i++) {
			int x, y;
			if (iabs(M.lx[i] - M.x) > lim || iabs(M.ly[i] - M.y) > lim) continue;
			project(M.lx[i], M.ly[i], &x, &y);
			cfill(x - 2 * sc, y - 2 * sc, 4 * sc, 4 * sc, 0xFF181410u);
			cfill(x - 3 * sc / 2, y - 3 * sc / 2, 3 * sc, 3 * sc, 0xFFFFBE5Au);
		}
		if (M.goal) {                                        // kept on the edge of the map when it is further away
			int x, y;
			project(M.gx, M.gy, &x, &y);
			int dx = x - mcx, dy = y - mcy, m = iabs(dx) > iabs(dy) ? iabs(dx) : iabs(dy), l = mhalf - 4 * sc;
			if (m > l) { x = mcx + dx * l / m; y = mcy + dy * l / m; }
			fill(x - 3 * sc, y - 3 * sc, 6 * sc, 6 * sc, 0xFF101010u);
			fill(x - 2 * sc, y - 2 * sc, 4 * sc, 4 * sc, 0xFF3C50FFu);
		}
		{                                                    // north, on the edge
			int l = mhalf - 7 * sc, m = iabs(M.s) > iabs(M.c) ? iabs(M.s) : iabs(M.c), x = mcx + M.s * l / (m ? m : 1), y = mcy - M.c * l / (m ? m : 1);
			for (int j = -5 * sc; j <= 5 * sc; j++) { int h = isqrt((uint32_t)(25 * sc * sc - j * j)); cfill(x - h, y + j, 2 * h, 1, 0xFF181410u); }
			for (int j = 0; j < 5 * sc; j++) {                // the letter
				int t = y - 5 * sc / 2 + j;
				cfill(x - 2 * sc, t, sc, 1, WHITE); cfill(x + sc, t, sc, 1, WHITE); cfill(x - 2 * sc + j * 3 / 5, t, sc, 1, WHITE);
			}
		}
		for (int i = 0; i < 5 * sc; i++) {                   // Jimmy: an arrow that always points up
			int w = i + 2;
			fill(mcx - w / 2 - 1, mcy - 3 * sc + i, w + 2, 1, 0xFF101010u);
			fill(mcx - w / 2, mcy - 3 * sc + i, w, 1, WHITE);
		}
	}
}

// The screen is slow memory. The map is drawn in normal memory, only when something moved and at most every second
// frame, and the finished picture is copied to the screen each frame.
static void draw_map(void) {
	static int last, had;
	int size = 84 * sc, x0 = 16 * sc, y0 = fbh - 24 * sc - size;
	if ((nav_ok || art) && M.range > 0 && x0 + size + sc <= fbw && y0 >= sc) {
		if (!box) draw_box(x0, y0, size);
		else {
			const int w = size + 2 * sc;
			last++;
			if (had != w || (news && last >= 2)) {
				uint32_t *f = fb; int a = fbw, b = fbh, c = pitch;
				news = 0; last = 0; had = w;
				fb = box; fbw = fbh = pitch = w;
				draw_box(sc, sc, size);
				fb = f; fbw = a; fbh = b; pitch = c;
			}
			for (int j = 0; j < w; j++) {
				const uint32_t *s = box + j * w;
				uint32_t *d = fb + (y0 - sc + j) * pitch + x0 - sc;
				const int r = 9 * sc, e = j < r ? r - j : j >= w - r ? j - (w - r) + 1 : 0;   // round corners: this row is shorter
				const int in = e ? r - isqrt((uint32_t)(r * r - e * e)) : 0, end = w - in;
				int i = in;
				for (; i + 4 <= end; i += 4) vst1q_u32(d + i, vld1q_u32(s + i));
				for (; i < end; i++) d[i] = s[i];
				if (e) for (i = 0; i < 2 * sc && in + i < end; i++) d[in + i] = d[end - 1 - i] = 0xFF706050u;
			}
		}
	}
	if (M.line[0]) {
		int w = width(&F_SMALL, M.line, 99) + 16;
		if (modern()) rounded(32, 505, w < 168 ? 168 : w, 24, 8, PANEL); else           // the modern look
		rect(32, 505, w < 168 ? 168 : w, 24, PANEL);
		say(&F_SMALL, 40, 510, M.line, 600, TEXT, PANEL);
	}
}
