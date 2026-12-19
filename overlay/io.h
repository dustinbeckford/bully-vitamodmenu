// Shorter loading times. The game opens, reads once and closes, thousands of times for every part of town. The port's author measured
// where that time goes (github.com/delon5/bully_vita): two opens in three look for a loose copy of a file that is not there, and almost
// all others open the same two archives (*.obb) again. Both are answered from memory here:
//   - an archive stays open; the game gets a small handle of ours that only knows its position
//   - a folder is listed once, and a file that is not in the list is not looked for on the card
// When in doubt the game's own way is taken. An empty file ux0:data/Bully/no_fastio turns this off.
// What it did is written to ux0:data/Bully/bmperf.txt (numbers only), the session before that is bmperf_old.txt.
#include <psp2/io/dirent.h>
#include <psp2/io/stat.h>

#define DATA "ux0:data/Bully/"
#define G_FOPEN  (BASE + 0xb467acu)
#define G_FCLOSE (BASE + 0xb46930u)
#define G_FREAD  (BASE + 0xb46800u)
#define G_FSEEK  (BASE + 0xb46724u)
#define G_FTELL  (BASE + 0xb465c4u)
#define G_FGETC  (BASE + 0xb46620u)
#define G_GETC   (BASE + 0xb468f4u)
#define G_FGETS  (BASE + 0xb46568u)
#define G_UNGETC (BASE + 0xb46774u)
#define G_FFLUSH (BASE + 0xb468a4u)
#define G_FWRITE (BASE + 0xb46860u)
#define G_MKDIR  (BASE + 0xb465b8u)
typedef void File;
static File *(*r_fopen)(const char *, const char *);
static int (*r_fclose)(File *);
static unsigned (*r_fread)(void *, unsigned, unsigned, File *);
static int (*r_fseek)(File *, long, int);
static long (*r_ftell)(File *);
static int (*r_fgetc)(File *);
static int (*r_getc)(File *);
static char *(*r_fgets)(char *, int, File *);
static int (*r_ungetc)(int, File *);
static int (*r_fflush)(File *);
static unsigned (*r_fwrite)(const void *, unsigned, unsigned, File *);
static int (*r_mkdir)(const char *, unsigned);

static struct {                                                    // since the start; only added to
	volatile uint32_t opens, open_us, quick, absent, reads, read_us, read_kb, other_reads, other_us, cached, lists, list_us, wrong, retries;
	volatile uint32_t big_stall, stalls, frames, slow_us;
} IO;
static uint32_t clock_us(void) { return (uint32_t)sceKernelGetSystemTimeWide(); }
static void count(volatile uint32_t *p, uint32_t v) { __sync_fetch_and_add(p, v); }
static SceUID io_lock = -1;
static void lock_io(void) { sceKernelLockMutex(io_lock, 1, 0); }
static void unlock_io(void) { sceKernelUnlockMutex(io_lock, 1); }
static int low(int c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }

// ---------------------------------------------------------------- archives
#define ARCS 4
static struct { char path[160]; volatile SceUID fd; int size; } arc[ARCS];
static volatile int narc;
#define HANDLES 48
typedef struct { int pos, arc; volatile int used; uint16_t flags, pad; } Handle;   // the game looks at the flags itself, at byte 12: 0x20 = end of file
static Handle hand_of[HANDLES];
static Handle *ours(const File *f) { return (const Handle *)f >= hand_of && (const Handle *)f < hand_of + HANDLES ? (Handle *)f : 0; }

static int is_arc(const char *s, const char *mode) {
	int n = 0;
	while (s[n]) n++;
	if (n < 5 || n > 150 || mode[0] != 'r' || mode[1] == '+' || (mode[1] && mode[2] == '+')) return 0;
	return s[n - 4] == '.' && low(s[n - 3]) == 'o' && low(s[n - 2]) == 'b' && low(s[n - 1]) == 'b';
}
static int find_arc(const char *s) {                               // -1: not there, or not to be had this way
	for (int i = 0; i < narc; i++) { const char *a = arc[i].path, *b = s; while (*a && *a == *b) { a++; b++; } if (*a == *b) return i; }
	int at = -1;
	lock_io();
	for (int i = 0; i < narc; i++) { const char *a = arc[i].path, *b = s; while (*a && *a == *b) { a++; b++; } if (*a == *b) at = i; }
	if (at < 0 && narc < ARCS) {
		SceUID f = sceIoOpen(s, SCE_O_RDONLY, 0);
		if (f >= 0) {
			SceOff size = sceIoLseek(f, 0, SCE_SEEK_END);
			if (size > 0 && size < 0x7FFF0000) {
				int k = 0;
				while (s[k]) { arc[narc].path[k] = s[k]; k++; }
				arc[narc].path[k] = 0; arc[narc].fd = f; arc[narc].size = (int)size;
				__sync_synchronize();
				at = narc++;
			} else sceIoClose(f);
		}
	}
	unlock_io();
	return at;
}
static int from_card(int a, void *to, int n, int pos) {                 // straight from the card; everything asked for, or less at an error
	int got = 0;
	uint32_t t = clock_us();
	for (int tries = 0; got < n; ) {
		int r = sceIoPread(arc[a].fd, (char *)to + got, (SceSize)(n - got), pos + got);
		if (r > 0) { got += r; continue; }
		if (r == 0 || ++tries > 3) break;
		// the card was away for a moment (standby): a new handle. The old one is left alone, somebody else may be reading with it
		count(&IO.retries, 1);
		sceKernelDelayThread(50000);
		SceUID f = sceIoOpen(arc[a].path, SCE_O_RDONLY, 0);
		if (f >= 0) arc[a].fd = f;
	}
	count(&IO.reads, 1); count(&IO.read_us, clock_us() - t); count(&IO.read_kb, (uint32_t)(got + 512) >> 10);
	return got;
}

// small pieces (tables, headers, single letters) come out of these; big ones go straight to where the game wants them
#define LINE_SIZE 8192
#define LINES 32
#define AHEAD_BY 8                                                 // read one after the other: so many at once
static char (*lines)[LINE_SIZE];                                   // LINES of them, then AHEAD_BY to read into
static struct { int arc, at; uint32_t used; } line_of[LINES];      // at: which piece of the archive, -1 = none
static uint32_t line_clock;
static int line_last = -9, line_arc = -1;
#define SMALL 2048
static int small_read(int a, char *to, int n, int pos) {           // within one line
	int at = pos / LINE_SIZE, off = pos - at * LINE_SIZE, k = -1, old = 0;
	lock_io();
	for (int i = 0; i < LINES; i++) {
		if (line_of[i].at == at && line_of[i].arc == a) { k = i; break; }
		if (line_of[i].used < line_of[old].used) old = i;
	}
	if (k >= 0) count(&IO.cached, 1);
	else {
		int many = line_arc == a && line_last == at - 1 ? AHEAD_BY : 1;
		char *in = many > 1 ? lines[LINES] : lines[old];
		line_of[old].at = -1;
		int want = many * LINE_SIZE, rest = arc[a].size - at * LINE_SIZE;
		if (want > rest) want = rest;
		int got = from_card(a, in, want, at * LINE_SIZE);
		for (int m = 0; m < many && m * LINE_SIZE < got; m++) {
			if (got < want && got < (m + 1) * LINE_SIZE) break;        // an error: keep only whole pieces
			if (m) { old = 0; for (int i = 1; i < LINES; i++) if (line_of[i].used < line_of[old].used) old = i; }
			if (many > 1) memcpy(lines[old], in + m * LINE_SIZE, LINE_SIZE);
			line_of[old].arc = a; line_of[old].at = at + m; line_of[old].used = ++line_clock;
			if (!m) k = old;
			line_last = at + m; line_arc = a;
		}
	}
	if (k >= 0) { memcpy(to, lines[k] + off, (unsigned)n); line_of[k].used = ++line_clock; }
	unlock_io();
	return k >= 0 ? n : 0;
}
static int arc_read(Handle *h, void *to, int n) {
	int a = h->arc, got = 0, left = arc[a].size - h->pos;
	if (left < 0) left = 0;
	if (n > left) { n = left; h->flags |= 0x20; }
	if (n >= SMALL || !lines) got = n > 0 ? from_card(a, to, n, h->pos) : 0;
	else while (got < n) {
		int part = LINE_SIZE - (h->pos + got) % LINE_SIZE;
		if (part > n - got) part = n - got;
		int r = small_read(a, (char *)to + got, part, h->pos + got);
		if (!r) break;
		got += r;
	}
	h->pos += got;
	return got;
}

// ---------------------------------------------------------------- files that are not there
// A folder's list may only say "not there", and only after the card has said the same four times. If the card ever disagrees, that folder
// is never answered from memory again.
#define DIRS 64
#define NAMES 12288
static struct { uint32_t key; int first, n, state, agreed; } dir[DIRS];   // state: 0 free, 1 listed, 2 always ask the card
static uint32_t *names;                                            // what is in the folders, as numbers made from the names
static int ndir, nnames, fresh_starts;
static uint32_t hash(const char *s, int n) { uint32_t h = 2166136261u; for (int i = 0; i < n; i++) h = (h ^ (uint32_t)(unsigned char)low(s[i])) * 16777619u; return h; }
static void forget_dirs(void) { ndir = nnames = 0; }

static int list_dir(const char *path, int cut, uint32_t key) {     // gives its place in dir, or -1. Locked
	static SceIoDirent e;
	char p[200];
	if (ndir >= DIRS || nnames > NAMES - 64) {
		if (++fresh_starts > 20) return -1;
		forget_dirs();
	}
	for (int i = 0; i < cut; i++) p[i] = path[i];
	p[cut] = 0;
	int d = ndir++, r = 0;
	uint32_t t = clock_us();
	dir[d].key = key; dir[d].first = nnames; dir[d].n = 0; dir[d].agreed = 0; dir[d].state = 2;
	SceUID f = sceIoDopen(p);
	if (f >= 0) {
		while ((r = sceIoDread(f, &e)) > 0 && nnames < NAMES) {
			int n = 0;
			while (n < (int)sizeof(e.d_name) && e.d_name[n]) n++;
			names[nnames++] = hash(e.d_name, n);
			dir[d].n++;
		}
		sceIoDclose(f);
		if (r == 0) dir[d].state = 1; else nnames = dir[d].first;
	} else if ((uint32_t)f == 0x80010002u) dir[d].state = 1;         // no such folder: nothing in it
	count(&IO.lists, 1); count(&IO.list_us, clock_us() - t);
	return d;
}
static int split(const char *s, int *cut, uint32_t *key, uint32_t *name) {   // 0: not a path to answer for
	int n = 0, at = -1;
	if (!names || s[0] != 'u' || s[1] != 'x' || s[2] != '0' || s[3] != ':') return 0;
	for (; s[n]; n++) {
		unsigned char c = (unsigned char)s[n];
		if (n > 180 || c < 32 || c > 126 || c == '\\' || c == '*' || c == '?') return 0;
		if (c == '/') at = n;
		if (c == '.' && s[n + 1] == '.') return 0;
	}
	if (at < 5 || at == n - 1 || s[n - 1] == '.' || s[n - 1] == ' ') return 0;
	*cut = at; *key = hash(s, at); *name = hash(s + at + 1, n - at - 1);
	return 1;
}
static int known_absent(const char *s, int *maybe) {               // 1: surely not there. maybe = the folder to compare with the card's answer, or -1
	int cut, d = -1, found = 0, no = 0;
	uint32_t key, name;
	*maybe = -1;
	if (!split(s, &cut, &key, &name)) return 0;
	lock_io();
	for (int i = 0; i < ndir; i++) if (dir[i].key == key) { d = i; break; }
	if (d < 0) d = list_dir(s, cut, key);
	if (d >= 0 && dir[d].state == 1) {
		const uint32_t *p = names + dir[d].first;
		for (int i = 0; i < dir[d].n; i++) if (p[i] == name) { found = 1; break; }
		if (!found) { if (dir[d].agreed >= 4) no = 1; else *maybe = d; }
	}
	unlock_io();
	return no;
}
static void compare(const char *s, int d, int opened) {            // the list said "not there": what did the card say?
	int cut;
	uint32_t key, name;
	if (!split(s, &cut, &key, &name)) return;
	lock_io();
	if (d < ndir && dir[d].key == key) {
		if (opened) { dir[d].state = 2; count(&IO.wrong, 1); } else dir[d].agreed++;
	}
	unlock_io();
}

// ---------------------------------------------------------------- what the game calls instead
static File *my_fopen(const char *s, const char *mode) {
	int maybe = -1;
	if (!s || !mode) return r_fopen(s, mode);
	if (is_arc(s, mode)) {
		int a = find_arc(s);
		if (a >= 0) for (int i = 0; i < HANDLES; i++)
			if (!hand_of[i].used && __sync_bool_compare_and_swap(&hand_of[i].used, 0, 1)) {
				hand_of[i].pos = 0; hand_of[i].arc = a; hand_of[i].flags = 0;
				count(&IO.quick, 1);
				return &hand_of[i];
			}
	} else if (mode[0] == 'r' && mode[1] != '+' && !(mode[1] && mode[2] == '+') && known_absent(s, &maybe)) { count(&IO.absent, 1); return 0; }
	uint32_t t = clock_us();
	File *f = r_fopen(s, mode);
	count(&IO.opens, 1); count(&IO.open_us, clock_us() - t);
	if (maybe >= 0) compare(s, maybe, f != 0);
	if (mode[0] != 'r') { lock_io(); forget_dirs(); unlock_io(); }    // a new file: look again
	return f;
}
static int my_mkdir(const char *s, unsigned mode) {
	int r = r_mkdir(s, mode);
	if (r >= 0) { lock_io(); forget_dirs(); unlock_io(); }
	return r;
}
static int my_fclose(File *f) {
	Handle *h = ours(f);
	if (!h) return r_fclose(f);
	__sync_synchronize();
	h->used = 0;
	return 0;
}
static unsigned my_fread(void *to, unsigned size, unsigned n, File *f) {
	Handle *h = ours(f);
	if (h) return size && n ? (unsigned)arc_read(h, to, (int)(size * n)) / size : 0;
	uint32_t t = clock_us();
	unsigned got = r_fread(to, size, n, f);
	count(&IO.other_reads, 1); count(&IO.other_us, clock_us() - t);
	return got;
}
static int my_fseek(File *f, long off, int how) {
	Handle *h = ours(f);
	if (!h) return r_fseek(f, off, how);
	int64_t to = (how == 1 ? h->pos : how == 2 ? arc[h->arc].size : 0) + (int64_t)off;
	if (how < 0 || how > 2 || to < 0 || to > 0x7FFFFFFF) return -1;
	h->pos = (int)to;
	h->flags &= (uint16_t)~0x20;
	return 0;
}
static long my_ftell(File *f) { Handle *h = ours(f); return h ? h->pos : r_ftell(f); }
static int one_byte(Handle *h) { unsigned char c; return arc_read(h, &c, 1) == 1 ? c : -1; }
static int my_fgetc(File *f) { Handle *h = ours(f); return h ? one_byte(h) : r_fgetc(f); }
static int my_getc(File *f) { Handle *h = ours(f); return h ? one_byte(h) : r_getc(f); }
static char *my_fgets(char *s, int n, File *f) {
	Handle *h = ours(f);
	int k = 0, c = 0;
	if (!h) return r_fgets(s, n, f);
	while (k < n - 1 && c != '\n' && (c = one_byte(h)) >= 0) s[k++] = (char)c;
	if (n > 0) s[k] = 0;
	return k ? s : 0;
}
static int my_ungetc(int c, File *f) {
	Handle *h = ours(f);
	if (!h) return r_ungetc(c, f);
	if (c < 0 || h->pos < 1) return -1;
	h->pos--; h->flags &= (uint16_t)~0x20;
	return c & 255;
}
static int my_fflush(File *f) { return ours(f) ? 0 : r_fflush(f); }
static unsigned my_fwrite(const void *p, unsigned size, unsigned n, File *f) { return ours(f) ? 0 : r_fwrite(p, size, n, f); }

// ---------------------------------------------------------------- a reserve for when the game's memory is full
// The game has a fixed amount of memory and does not check whether it got any: it writes to address 0 and crashes. When its own memory
// gives nothing, the piece comes from here instead.
#define G_MALLOC   (BASE + 0xb466ccu)
#define G_MALLOC2  (BASE + 0xb73120u)                              // the library keeps these two as plain pointers as well
#define G_CALLOC   (BASE + 0xb46804u)
#define G_REALLOC  (BASE + 0xb46604u)
#define G_MEMALIGN (BASE + 0xb46928u)
#define G_FREE     (BASE + 0xb468b8u)
#define G_FREE2    (BASE + 0xb73124u)
#define SPARE_SIZE (12 * 1024 * 1024)
static void *(*r_malloc)(unsigned), *(*r_calloc)(unsigned, unsigned), *(*r_realloc)(void *, unsigned), *(*r_memalign)(unsigned, unsigned);
static void (*r_free)(void *);
typedef struct Piece { uint32_t size, free; struct Piece *prev; uint32_t magic; } Piece;   // in front of every piece, 16 bytes; they lie one after the other
#define PIECE_MAGIC 0x50534D42u
static char *spare;
static SceUID spare_lock = -1;
static struct { volatile uint32_t times, now, most, failed; } SP;
static int is_spare(const void *p) { return spare && (const char *)p >= spare && (const char *)p < spare + SPARE_SIZE; }
static Piece *after(Piece *p) { char *n = (char *)(p + 1) + p->size; return n < spare + SPARE_SIZE ? (Piece *)n : 0; }
static void *spare_get(unsigned align, unsigned n) {
	void *out = 0;
	if (!spare || n > SPARE_SIZE / 2 || align > 4096 || (align & (align - 1))) { count(&SP.failed, 1); return 0; }
	if (align < 16) align = 16;
	n = n ? (n + 15) & ~15u : 16;
	sceKernelLockMutex(spare_lock, 1, 0);
	for (Piece *p = (Piece *)spare; p; p = after(p)) {
		if (!p->free || p->size < n) continue;
		char *at = (char *)(((uint32_t)(p + 1) + align - 1) & ~(align - 1));
		unsigned gap = (unsigned)(at - (char *)(p + 1));
		while (gap && gap < 32) { at += align; gap += align; }       // room for a piece in front
		if (p->size < gap + n) continue;
		if (gap) {
			Piece *q = (Piece *)at - 1, *f = after(p);
			q->size = p->size - gap; q->prev = p; q->free = 1; q->magic = PIECE_MAGIC;
			p->size = gap - 16;
			if (f) f->prev = q;
			p = q;
		}
		if (p->size >= n + 48) {
			Piece *f = after(p), *q = (Piece *)((char *)(p + 1) + n);
			q->size = p->size - n - 16; q->free = 1; q->prev = p; q->magic = PIECE_MAGIC;
			p->size = n;
			if (f) f->prev = q;
		}
		p->free = 0;
		out = p + 1;
		SP.times++; SP.now += p->size;
		if (SP.now > SP.most) SP.most = SP.now;
		break;
	}
	sceKernelUnlockMutex(spare_lock, 1);
	if (!out) count(&SP.failed, 1);
	return out;
}
static void spare_put(void *v) {
	Piece *p = (Piece *)v - 1, *f;
	sceKernelLockMutex(spare_lock, 1, 0);
	if (p->magic == PIECE_MAGIC && !p->free) {
		SP.now -= p->size;
		p->free = 1;
		if ((f = after(p)) && f->free) { f->magic = 0; p->size += f->size + 16; if ((f = after(p))) f->prev = p; }
		if (p->prev && p->prev->free) { Piece *b = p->prev; p->magic = 0; b->size += p->size + 16; if ((f = after(b))) f->prev = b; }
	}
	sceKernelUnlockMutex(spare_lock, 1);
}
static void *my_malloc(unsigned n) { void *p = r_malloc(n); return p ? p : spare_get(16, n); }
static void *my_memalign(unsigned a, unsigned n) { void *p = r_memalign(a, n); return p ? p : spare_get(a, n); }
static void *my_calloc(unsigned k, unsigned n) {
	void *p = r_calloc(k, n);
	if (p || (n && k > 0x7FFFFFFFu / n) || !(p = spare_get(16, k * n))) return p;
	for (unsigned i = 0; i < k * n; i++) ((char *)p)[i] = 0;
	return p;
}
static void my_free(void *p) { if (is_spare(p)) spare_put(p); else r_free(p); }
static void *my_realloc(void *p, unsigned n) {
	if (!is_spare(p)) {
		void *q = r_realloc(p, n);
		if (q || !n) return q;
		if (!(q = spare_get(16, n)) || !p) return q;
		unsigned old = (((uint32_t *)p)[-1] & ~7u) - 4;                // newlib keeps the size in front of every piece
		memcpy(q, p, old < n ? old : n);
		r_free(p);
		return q;
	}
	if (!n) { spare_put(p); return 0; }
	unsigned old = ((Piece *)p - 1)->size;
	if (n <= old) return p;
	void *q = my_malloc(n);
	if (q) { memcpy(q, p, old); spare_put(p); }
	return q;
}

// ---------------------------------------------------------------- putting it all in place, before the game has opened anything
static uint32_t outside(uint32_t got);                             // 0: not linked yet
static int there(const char *path) { SceIoStat st; return sceIoGetstat(path, &st) >= 0; }
static void *more_memory(const char *name, int size) {
	void *b = 0;
	SceUID u = sceKernelAllocMemBlock(name, SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, (SceSize)size, 0);
	return u >= 0 && sceKernelGetMemBlockBase(u, &b) >= 0 ? b : 0;
}
static int fast_io, has_spare;
// The port fills the library's slots one after the other while this thread is already watching. Only when the last one has its address are
// all of them final: anything put in earlier is overwritten again, or calls a function that is not there yet (the crashes at 0x2d87e8).
#define GOT_LAST (BASE + 0xb46970u)                                // the last entry of .rel.plt, glGenFramebuffers
__attribute__((noinline)) static int linked(void) {
	if (!outside(GOT_LAST)) return 0;
	__sync_synchronize();
	return 1;
}
// Starts that never got as far as the game: after two in a row the fast files and the reserve stay off, until bmstart.txt is deleted.
#define START_FILE DATA "bmstart.txt"
static int bad_starts;
__attribute__((noinline)) static int start_allowed(void) {
	char c = '0';
	SceUID f = sceIoOpen(START_FILE, SCE_O_RDONLY, 0);
	if (f >= 0) { if (sceIoRead(f, &c, 1) != 1) c = '0'; sceIoClose(f); }
	bad_starts = c >= '1' && c <= '9' ? c - '0' : 0;
	if (bad_starts >= 2) return 0;
	c = (char)('1' + bad_starts);
	f = sceIoOpen(START_FILE, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
	if (f < 0) return 1;
	sceIoWrite(f, &c, 1);
	sceIoClose(f);
	return 1;
}
static void start_worked(void) { if (bad_starts < 2) sceIoRemove(START_FILE); }   // some time after the first picture
static void swap(uint32_t at, void *to) { *(volatile uint32_t *)at = (uint32_t)to; }
#define TAKE(p, at) ((p) = (__typeof__(p))outside(at))
__attribute__((noinline)) static int hook_files(void) {                                      // 0: not linked yet, try again
	if (!linked() || !TAKE(r_fopen, G_FOPEN) || !TAKE(r_fclose, G_FCLOSE) || !TAKE(r_fread, G_FREAD) || !TAKE(r_fseek, G_FSEEK) || !TAKE(r_ftell, G_FTELL)) return 0;
	if (there(DATA "no_fastio")) return 1;
	io_lock = sceKernelCreateMutex("bm_io", 0, 0, 0);
	char *m = more_memory("bm_io", 0x60000);                         // 320 KB of lines, 48 KB of names
	if (io_lock < 0 || !m) return 1;
	lines = (char (*)[LINE_SIZE])m;
	names = (uint32_t *)(m + (LINES + AHEAD_BY) * LINE_SIZE);
	for (int i = 0; i < LINES; i++) line_of[i].at = -1;
	// the ones the port does not have itself are still asked for other files, as before
	if (TAKE(r_fgetc, G_FGETC)) swap(G_FGETC, my_fgetc);
	if (TAKE(r_getc, G_GETC)) swap(G_GETC, my_getc);
	if (TAKE(r_fgets, G_FGETS)) swap(G_FGETS, my_fgets);
	if (TAKE(r_ungetc, G_UNGETC)) swap(G_UNGETC, my_ungetc);
	if (TAKE(r_fflush, G_FFLUSH)) swap(G_FFLUSH, my_fflush);
	if (TAKE(r_fwrite, G_FWRITE)) swap(G_FWRITE, my_fwrite);
	if (TAKE(r_mkdir, G_MKDIR)) swap(G_MKDIR, my_mkdir);
	swap(G_FCLOSE, my_fclose); swap(G_FREAD, my_fread); swap(G_FSEEK, my_fseek); swap(G_FTELL, my_ftell);
	__sync_synchronize();
	swap(G_FOPEN, my_fopen);                                         // last: only now are there handles of ours
	fast_io = 1;
	return 1;
}
__attribute__((noinline)) static int hook_memory(void) {
	if (!linked() || !TAKE(r_malloc, G_MALLOC) || !TAKE(r_calloc, G_CALLOC) || !TAKE(r_realloc, G_REALLOC) || !TAKE(r_memalign, G_MEMALIGN) || !TAKE(r_free, G_FREE) || !outside(G_MALLOC2) || !outside(G_FREE2)) return 0;
	if (there(DATA "no_spare")) return 1;
	spare_lock = sceKernelCreateMutex("bm_spare", 0, 0, 0);
	char *m = spare_lock < 0 ? 0 : more_memory("bm_spare", SPARE_SIZE);
	if (!m) return 1;
	Piece *p = (Piece *)m;
	p->size = SPARE_SIZE - 16; p->free = 1; p->prev = 0; p->magic = PIECE_MAGIC;
	spare = m;
	uint32_t old_free = rd(G_FREE), old_malloc = rd(G_MALLOC);
	swap(G_FREE, my_free);                                           // first: nothing of ours is ever given to the other one
	if (rd(G_FREE2) == old_free) swap(G_FREE2, my_free);
	swap(G_REALLOC, my_realloc);
	__sync_synchronize();
	swap(G_CALLOC, my_calloc); swap(G_MEMALIGN, my_memalign); swap(G_MALLOC, my_malloc);
	if (rd(G_MALLOC2) == old_malloc) swap(G_MALLOC2, my_malloc);
	has_spare = 1;
	return 1;
}

// ---------------------------------------------------------------- how it went: a line every half a minute, and one for every long wait
static char note[4096];
static volatile int note_n;
static int perf_bytes;
static void put_text(char *b, int *n, int max, const char *s) { while (*s && *n < max - 1) b[(*n)++] = *s++; b[*n] = 0; }
static void put_num(char *b, int *n, int max, const char *name, uint32_t v) {
	char t[12]; int k = 12; t[--k] = 0;
	do { t[--k] = (char)('0' + v % 10); v /= 10; } while (v);
	put_text(b, n, max, name); put_text(b, n, max, t + k);
}
static void frame_time(void) {                                     // once for every picture
	static uint32_t last, reads, us, opens, kb, quick, absent;
	uint32_t now = clock_us(), gap = now - last;
	if (last && gap > 1500000u && gap < 600000000u) {                // a loading screen without pictures, or standby
		char b[200]; int n = 0;
		put_num(b, &n, 200, "wait ", gap / 1000); put_num(b, &n, 200, " ms: card reads ", IO.reads - reads); put_num(b, &n, 200, " in ", (IO.read_us - us) / 1000);
		put_num(b, &n, 200, " ms, ", IO.read_kb - kb); put_num(b, &n, 200, " KB; opens ", IO.opens - opens); put_num(b, &n, 200, ", saved ", IO.quick - quick + IO.absent - absent);
		put_text(b, &n, 200, "\n");
		int at = note_n;
		if (at + n < (int)sizeof(note)) { memcpy(note + at, b, (unsigned)n); __sync_synchronize(); note_n = at + n; }
		IO.stalls++;
		if (gap > IO.big_stall) IO.big_stall = gap;
	} else if (last) { IO.frames++; IO.slow_us += gap; }
	last = now; reads = IO.reads; us = IO.read_us; opens = IO.opens; kb = IO.read_kb; quick = IO.quick; absent = IO.absent;
}
static volatile uint32_t draw_us;                                  // what the plugin's own pictures cost
static void perf_write(int first) {
	static uint32_t frames, us, draw;
	char b[700]; int n = 0;
	if (first) {
		sceIoRemove(DATA "bmperf_old.txt"); sceIoRename(DATA "bmperf.txt", DATA "bmperf_old.txt");
		put_num(b, &n, 700, "Bully Modern 1.6: fast files ", (uint32_t)fast_io); put_num(b, &n, 700, ", reserve ", (uint32_t)has_spare); put_num(b, &n, 700, ", failed starts before ", (uint32_t)bad_starts); put_text(b, &n, 700, "\n");
	} else {
		uint32_t f = IO.frames - frames, u = IO.slow_us - us;
		SceKernelFreeMemorySizeInfo fm; fm.size = sizeof(fm);
		put_num(b, &n, 700, "pictures/10s ", u ? (uint32_t)((uint64_t)f * 10000000u / u) : 0);
		put_num(b, &n, 700, ", own us each ", f ? (draw_us - draw) / f : 0);
		put_num(b, &n, 700, " | total: opens ", IO.opens); put_num(b, &n, 700, " in ms ", IO.open_us / 1000);
		put_num(b, &n, 700, ", archives ", IO.quick); put_num(b, &n, 700, ", absent ", IO.absent); put_num(b, &n, 700, ", wrong ", IO.wrong);
		put_num(b, &n, 700, ", lists ", IO.lists); put_num(b, &n, 700, " in ms ", IO.list_us / 1000);
		put_num(b, &n, 700, " | card reads ", IO.reads); put_num(b, &n, 700, " in ms ", IO.read_us / 1000); put_num(b, &n, 700, ", KB ", IO.read_kb);
		put_num(b, &n, 700, ", from memory ", IO.cached); put_num(b, &n, 700, ", again ", IO.retries);
		put_num(b, &n, 700, ", others ", IO.other_reads); put_num(b, &n, 700, " in ms ", IO.other_us / 1000);
		put_num(b, &n, 700, " | reserve used ", SP.times); put_num(b, &n, 700, ", now KB ", SP.now >> 10); put_num(b, &n, 700, ", most KB ", SP.most >> 10); put_num(b, &n, 700, ", refused ", SP.failed);
		if (sceKernelGetFreeMemorySize(&fm) >= 0) put_num(b, &n, 700, ", system free KB ", (uint32_t)fm.size_user >> 10);
		put_text(b, &n, 700, "\n");
		frames = IO.frames; us = IO.slow_us; draw = draw_us;
	}
	if (perf_bytes > 200000) return;
	SceUID f = sceIoOpen(DATA "bmperf.txt", SCE_O_WRONLY | SCE_O_CREAT | SCE_O_APPEND, 0666);
	if (f < 0) return;
	if (note_n) { sceIoWrite(f, note, (SceSize)note_n); perf_bytes += note_n; note_n = 0; }
	sceIoWrite(f, b, (SceSize)n);
	perf_bytes += n;
	sceIoClose(f);
}

// ---------------------------------------------------------------- the game's own frame limiter
// It aims at 30 pictures a second and sleeps too long: about 28 come out even when the work is done in time. A higher aim lets it through.
#define APP (BASE + 0xe2a598u)                                     // the Application; its aim is the float at 0x1c
static volatile int fps_aim;                                       // from the script (Q); 0 = leave it alone
static float fps_was;
static void fps_set(void) {
	uint32_t a = rd(APP);
	if (a < 0x80000000u || (a & 3)) return;
	volatile float *f = (volatile float *)(a + 0x1c);
	float v = *f;
	if (fps_aim) {
		if (v >= 20.0f && v <= 31.0f) fps_was = v;                     // only a value that makes sense is replaced
		if (fps_was > 0 && v == fps_was) *f = (float)fps_aim;
	} else if (fps_was > 0 && v > 31.0f && v <= 60.0f) *f = fps_was;
}
