// Live tuning of the game's own handling table (handling.cfg as the game keeps it in memory; the same layout on the PC
// and the Vita). The game's leftover debug function ModifyHandlingValue changes the same numbers in place.
// Needs TUNE_TABLE (address of row 0) defined. Every row is checked before it is touched, and the original is kept.
#define TUNE_ROWS 120
#define TUNE_SIZE 0xDCu
enum { H_MASS = 1, H_INVMASS = 2, H_TURN = 3, H_BUOY = 11, H_GRIP = 12, H_GEARS = 13, H_POWER = 32, H_TOP = 33, H_BRAKE = 36, H_STEER = 39 };
static struct { float gear[18], power, top, grip, brake, steer; signed char kept, weighed; } tune_old[TUNE_ROWS];

static volatile float *tune_row(int r) {
	volatile float *f;
	float one;
	if (r < 0 || r >= TUNE_ROWS) return 0;
	f = (volatile float *)(TUNE_TABLE + (unsigned)r * TUNE_SIZE);
	if (*(volatile int *)f != r || !(f[H_MASS] > 20.0f && f[H_MASS] < 300000.0f)) return 0;
	one = f[H_MASS] * f[H_INVMASS];
	if (!(one > 0.99f && one < 1.01f) || !(f[H_TOP] > 0.0f && f[H_TOP] < 50.0f) || !(f[H_GRIP] > 0.0f && f[H_GRIP] < 100.0f)) return 0;
	return f;
}
static float tune_pct(int p, int most) { return (float)(p < 50 ? 50 : p > most ? most : p) / 100.0f; }

// percent of the original; 100 everywhere puts it back exactly
static int tune_set(int r, int top, int power, int grip, int brake, int steer) {
	volatile float *f = tune_row(r);
	float t = tune_pct(top, 200);
	int i;
	if (!f) return 0;
	if (!tune_old[r].kept) {
		for (i = 0; i < 18; i++) tune_old[r].gear[i] = f[H_GEARS + i];
		tune_old[r].power = f[H_POWER]; tune_old[r].top = f[H_TOP]; tune_old[r].grip = f[H_GRIP];
		tune_old[r].brake = f[H_BRAKE]; tune_old[r].steer = f[H_STEER];
		tune_old[r].kept = 1;
	}
	for (i = 0; i < 18; i++) f[H_GEARS + i] = tune_old[r].gear[i] * t;
	f[H_TOP] = tune_old[r].top * t;
	f[H_POWER] = tune_old[r].power * tune_pct(power, 300) * (t > 1.0f ? t : 1.0f);   // a higher top speed needs the power for it
	f[H_GRIP] = tune_old[r].grip * tune_pct(grip, 200);
	f[H_BRAKE] = tune_old[r].brake * tune_pct(brake, 250);
	f[H_STEER] = tune_old[r].steer * tune_pct(steer, 140);
	return 1;
}
// cars copy their weight when they are made: this is done once, before there are any
static int tune_weight(int r, int pct) {
	volatile float *f = tune_row(r);
	float k = (float)pct / 100.0f;
	if (!f || tune_old[r].weighed || pct < 25 || pct > 500) return 0;
	tune_old[r].weighed = 1;
	f[H_TURN] *= k; f[H_BUOY] *= k;
	f[H_INVMASS] /= k; f[H_MASS] *= k;
	return 1;
}

// Single numbers of a row, as main.lua lists them: "row:field:value" (percent of the game's own value) or
// "row:field:valuea" (the value itself), comma-separated. Only fields that change how a car handles are taken;
// grip, brakes and steering stay with tune_set. Every list puts the old numbers back first.
#define FIX_MAX 64
static const unsigned long long fix_fields = (1ull << 3) | (1ull << 7) | (1ull << 8) | (1ull << 9) | (1ull << 37) | (1ull << 40) |
	(1ull << 41) | (1ull << 43) | (1ull << 44) | (1ull << 47) | (1ull << 48) | (1ull << 49);
static struct { short row, field; float old; } fix_kept[FIX_MAX];
static int fix_nkept;
static float *fix_old(int r, int f, volatile float *row) {
	int i;
	for (i = 0; i < fix_nkept; i++) if (fix_kept[i].row == r && fix_kept[i].field == f) return &fix_kept[i].old;
	if (fix_nkept >= FIX_MAX) return 0;
	fix_kept[fix_nkept].row = (short)r; fix_kept[fix_nkept].field = (short)f; fix_kept[fix_nkept].old = row[f];
	return &fix_kept[fix_nkept++].old;
}
// numbers as main.lua writes them ("-0.62", "180"); the Vita plugin has no C library, so no strtod
static float fix_num(const char **pp) {
	const char *p = *pp;
	float v = 0.0f, f = 0.1f;
	int neg = 0;
	if (*p == '-') { neg = 1; p++; }
	while (*p >= '0' && *p <= '9') v = v * 10.0f + (float)(*p++ - '0');
	if (*p == '.') { p++; while (*p >= '0' && *p <= '9') { v += f * (float)(*p++ - '0'); f *= 0.1f; } }
	*pp = p;
	return neg ? -v : v;
}
static int tune_fixes(const char *list) {
	int i, n = 0;
	const char *p = list;
	for (i = 0; i < fix_nkept; i++) {
		volatile float *row = tune_row(fix_kept[i].row);
		if (row) row[fix_kept[i].field] = fix_kept[i].old;
	}
	while (p && *p) {
		int r, f; float v; volatile float *row; float *old;
		r = (int)fix_num(&p); if (*p != ':') break; p++;
		f = (int)fix_num(&p); if (*p != ':') break; p++;
		v = fix_num(&p);
		row = tune_row(r);
		if (row && f > 0 && f < 55 && (fix_fields >> f & 1) && (old = fix_old(r, f, row)) != 0) {
			float to = *p == 'a' ? v : *old * v / 100.0f;
			if (to == to && to > -1000.0f && to < 1000000.0f) { row[f] = to; n++; }
		}
		while (*p && *p != ',') p++;
		if (*p == ',') p++;
	}
	return n;
}
