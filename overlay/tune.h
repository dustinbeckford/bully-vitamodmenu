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
