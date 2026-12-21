/* Headless snes9x frontend: scripted input, screenshots, watches, traces, profiles. */
#include "snes_debug.h"
#include "libretro.h"

#include <ctype.h>
#include <dlfcn.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <zlib.h>

#define MAX_HOLDS 64
#define MAX_ACTIONS 8192
#define MAX_SHOTS 32
#define MAX_WATCH 32
#define MAX_DUMPS 32
#define MAX_LOGS 64
#define MAX_EXPECT 32
#define MAX_SAMPLES 96
#define MAX_SYMBOLS 16384
#define MAX_W 1024
#define MAX_H 512

struct When {
	int until;
	int n;
};

struct Hold {
	struct When when;
	int count;
	uint16_t buttons;
};

struct Shot {
	struct When when;
	char name[128];
	int taken;
	int width, height;
};

struct Watch {
	struct When when;
	char name[32];
	uint32_t addr;
	int bytes;
};

struct Dump {
	struct When when;
	char kind[16];
	char name[128];
	uint32_t offset;
	uint32_t length;
	int taken;
};

struct Expect {
	struct When when;
	uint32_t addr;
	int bytes;
	uint32_t value;
	int checked;
	int passed;
	uint32_t got;
};

/* Explicit preconditions for game-ROM integration tests. Never resolves a rule. */
struct Seed {
	struct When when;
	uint32_t addr, value;
	int bytes, applied;
};

struct Sample {
	int frame;
	struct SnesDebug cpu;
	int nwatch;
	char wname[8][32];
	uint32_t wval[8];
	char shot[128];
};

struct Sym {
	uint32_t addr;
	char *name;
};

static void *core;
static enum retro_pixel_format pixel_format = RETRO_PIXEL_FORMAT_0RGB1555;
static char save_dir[1024];
static char out_dir[1024];
static int load_sram, save_sram;
static unsigned unknown_cmd[24];
static int nunknown;
static uint16_t held_buttons;
static int presented;
static int frame_w = 256, frame_h = 224;
static uint8_t frame_rgb[MAX_W * MAX_H * 3];

struct Action {
	int kind; /* 0 pause, 1 goto, 2 press, 3 warp, 4 hunt, 5 await, 6 peon, 7 put */
	int n, x, y, map;
	uint16_t buttons;
};

static int frames_max;
static int do_movie;
static struct Action actions[MAX_ACTIONS];
static int nactions;
static FILE *movie_rgb;
static FILE *movie_pcm;
static int movie_frames, movie_samples, movie_w, movie_h;
static double movie_fps = 60.0;
static double movie_rate = 32040.0;
static int walk_i, walk_spent, walk_map = -1, walk_px = -1, walk_py = -1, walk_still, walk_fail;
static int title_frames, tail_frames, await_clear;
static int have_until;
static uint32_t until_addr, until_value;
static int until_bytes;
static int until_at = -1;
static int do_profile;
static int trace_lo, trace_hi;
static struct Hold holds[MAX_HOLDS];
static struct Shot shots[MAX_SHOTS];
static struct Watch watches[MAX_WATCH];
static struct Dump dumps[MAX_DUMPS];
static struct When logs[MAX_LOGS];
static struct Expect expects[MAX_EXPECT];
static int nholds, nshots, nwatches, ndumps, nlogs, nexpects;
static struct Sample samples[MAX_SAMPLES];
static int nsamples;
static struct Seed seeds[64];
static int nseeds;
static uint32_t *frame_insns;
static struct Sym symbols[MAX_SYMBOLS];
static int nsymbols;

static void (*retro_set_environment_p)(retro_environment_t);
static void (*retro_set_video_refresh_p)(retro_video_refresh_t);
static void (*retro_set_audio_sample_p)(retro_audio_sample_t);
static void (*retro_set_audio_sample_batch_p)(retro_audio_sample_batch_t);
static void (*retro_set_input_poll_p)(retro_input_poll_t);
static void (*retro_set_input_state_p)(retro_input_state_t);
static void (*retro_init_p)(void);
static void (*retro_deinit_p)(void);
static bool (*retro_load_game_p)(const struct retro_game_info *);
static void (*retro_unload_game_p)(void);
static void (*retro_run_p)(void);
static void (*retro_set_controller_port_device_p)(unsigned, unsigned);
static void (*retro_get_system_info_p)(struct retro_system_info *);
static void (*debug_read_p)(struct SnesDebug *);
static void (*debug_mem_p)(struct SnesMem *);
static uint32_t *(*profile_hist_p)(size_t *);
static uint64_t (*profile_other_p)(void);
static int (*trace_truncated_p)(void);

static void die(const char *msg) {
	fprintf(stderr, "snes_host: %s\n", msg);
	exit(3);
}

static void *need(const char *name) {
	void *sym = dlsym(core, name);
	if (!sym) {
		fprintf(stderr, "snes_host: %s is missing from the capture core\n", name);
		exit(3);
	}
	return sym;
}

static void remember(unsigned cmd) {
	for (int i = 0; i < nunknown; i++)
		if (unknown_cmd[i] == cmd) return;
	if (nunknown < 24) unknown_cmd[nunknown++] = cmd;
}

static void core_log(enum retro_log_level level, const char *fmt, ...) {
	if (level < RETRO_LOG_WARN) return;
	va_list ap;
	va_start(ap, fmt);
	fputs("snes9x: ", stderr);
	vfprintf(stderr, fmt, ap);
	va_end(ap);
}

static bool env_cb(unsigned cmd, void *data) {
	switch (cmd) {
	case RETRO_ENVIRONMENT_SET_PIXEL_FORMAT: {
		enum retro_pixel_format fmt = *(enum retro_pixel_format *)data;
		if (fmt != RETRO_PIXEL_FORMAT_0RGB1555 && fmt != RETRO_PIXEL_FORMAT_XRGB8888 &&
			fmt != RETRO_PIXEL_FORMAT_RGB565)
			return false;
		pixel_format = fmt;
		return true;
	}
	case RETRO_ENVIRONMENT_GET_CAN_DUPE:
		*(bool *)data = true;
		return true;
	case RETRO_ENVIRONMENT_GET_SYSTEM_DIRECTORY:
	case RETRO_ENVIRONMENT_GET_SAVE_DIRECTORY:
		*(const char **)data = save_dir;
		return true;
	case RETRO_ENVIRONMENT_GET_LOG_INTERFACE:
		((struct retro_log_callback *)data)->log = core_log;
		return true;
	case RETRO_ENVIRONMENT_SET_MESSAGE: {
		const struct retro_message *msg = data;
		if (msg && msg->msg) fprintf(stderr, "snes9x: %s\n", msg->msg);
		return true;
	}
	case RETRO_ENVIRONMENT_SET_VARIABLES:
	case RETRO_ENVIRONMENT_SET_INPUT_DESCRIPTORS:
	case RETRO_ENVIRONMENT_SET_CONTROLLER_INFO:
	case RETRO_ENVIRONMENT_SET_PERFORMANCE_LEVEL:
	case RETRO_ENVIRONMENT_SET_SYSTEM_AV_INFO:
	case RETRO_ENVIRONMENT_SET_GEOMETRY:
	case RETRO_ENVIRONMENT_SET_SUPPORT_ACHIEVEMENTS:
	case RETRO_ENVIRONMENT_SET_SUBSYSTEM_INFO:
		return true;
	default:
		remember(cmd);
		return false;
	}
}

static void video_cb(const void *data, unsigned width, unsigned height, size_t pitch) {
	if (!data || width == 0 || height == 0 || width > MAX_W || height > MAX_H) return;
	const uint8_t *src = data;
	uint8_t *dst = frame_rgb;
	for (unsigned y = 0; y < height; y++) {
		const uint8_t *row = src + y * pitch;
		for (unsigned x = 0; x < width; x++) {
			uint8_t r, g, b;
			if (pixel_format == RETRO_PIXEL_FORMAT_XRGB8888) {
				r = row[x * 4 + 2];
				g = row[x * 4 + 1];
				b = row[x * 4 + 0];
			} else {
				uint16_t p = (uint16_t)row[x * 2] | ((uint16_t)row[x * 2 + 1] << 8);
				if (pixel_format == RETRO_PIXEL_FORMAT_RGB565) {
					r = (uint8_t)(((p >> 11) & 31) * 255 / 31);
					g = (uint8_t)(((p >> 5) & 63) * 255 / 63);
					b = (uint8_t)((p & 31) * 255 / 31);
				} else {
					r = (uint8_t)(((p >> 10) & 31) * 255 / 31);
					g = (uint8_t)(((p >> 5) & 31) * 255 / 31);
					b = (uint8_t)((p & 31) * 255 / 31);
				}
			}
			dst[(y * width + x) * 3 + 0] = r;
			dst[(y * width + x) * 3 + 1] = g;
			dst[(y * width + x) * 3 + 2] = b;
		}
	}
	frame_w = (int)width;
	frame_h = (int)height;
	presented = 1;
}

static int batch_this_frame;

static size_t audio_batch(const int16_t *data, size_t frames) {
	batch_this_frame = 1;
	if (movie_pcm && data && frames) {
		movie_samples += (int)fwrite(data, sizeof(int16_t) * 2, frames, movie_pcm);
	}
	return frames;
}

static void audio_sample(int16_t left, int16_t right) {
	if (!movie_pcm || batch_this_frame) return;
	int16_t sample[2] = {left, right};
	fwrite(sample, sizeof sample, 1, movie_pcm);
	movie_samples++;
}

static void input_poll(void) {}

static int16_t input_state(unsigned port, unsigned device, unsigned index, unsigned id) {
	(void)index;
	if (port != 0 || device != RETRO_DEVICE_JOYPAD || id > 15) return 0;
	return (held_buttons & (1u << id)) ? 1 : 0;
}

static void put_be32(FILE *fp, uint32_t v) {
	uint8_t b[4] = {(uint8_t)(v >> 24), (uint8_t)(v >> 16), (uint8_t)(v >> 8), (uint8_t)v};
	fwrite(b, 1, 4, fp);
}

static int write_png(const char *path, const uint8_t *rgb, int w, int h) {
	size_t stride = (size_t)w * 3 + 1;
	size_t raw_len = stride * (size_t)h;
	uint8_t *raw = malloc(raw_len);
	if (!raw) return 0;
	for (int y = 0; y < h; y++) {
		raw[(size_t)y * stride] = 0;
		memcpy(raw + (size_t)y * stride + 1, rgb + (size_t)y * w * 3, (size_t)w * 3);
	}
	uLongf bound = compressBound(raw_len);
	uint8_t *comp = malloc(bound);
	if (!comp) {
		free(raw);
		return 0;
	}
	if (compress2(comp, &bound, raw, raw_len, 6) != Z_OK) {
		free(raw);
		free(comp);
		return 0;
	}
	free(raw);
	FILE *fp = fopen(path, "wb");
	if (!fp) {
		free(comp);
		return 0;
	}
	fwrite("\x89PNG\r\n\x1a\n", 1, 8, fp);
	uint8_t ihdr[13];
	ihdr[0] = (uint8_t)(w >> 24); ihdr[1] = (uint8_t)(w >> 16);
	ihdr[2] = (uint8_t)(w >> 8); ihdr[3] = (uint8_t)w;
	ihdr[4] = (uint8_t)(h >> 24); ihdr[5] = (uint8_t)(h >> 16);
	ihdr[6] = (uint8_t)(h >> 8); ihdr[7] = (uint8_t)h;
	ihdr[8] = 8; ihdr[9] = 2; ihdr[10] = 0; ihdr[11] = 0; ihdr[12] = 0;
	uint8_t tag[4];
	memcpy(tag, "IHDR", 4);
	put_be32(fp, 13);
	fwrite(tag, 1, 4, fp);
	fwrite(ihdr, 1, 13, fp);
	put_be32(fp, crc32(crc32(0, tag, 4), ihdr, 13));
	memcpy(tag, "IDAT", 4);
	put_be32(fp, (uint32_t)bound);
	fwrite(tag, 1, 4, fp);
	fwrite(comp, 1, bound, fp);
	put_be32(fp, crc32(crc32(0, tag, 4), comp, bound));
	memcpy(tag, "IEND", 4);
	put_be32(fp, 0);
	fwrite(tag, 1, 4, fp);
	put_be32(fp, crc32(0, tag, 4));
	free(comp);
	fclose(fp);
	return 1;
}

static int join_out(char *dst, size_t n, const char *name) {
	if (!name[0] || name[0] == '/' || strstr(name, "..")) return 0;
	snprintf(dst, n, "%s/%s", out_dir, name);
	return 1;
}

static int parse_when(const char *s, struct When *out) {
	if (strcmp(s, "until") == 0) {
		out->until = 1;
		out->n = 0;
		return 1;
	}
	if (strncmp(s, "until+", 6) == 0 && isdigit((unsigned char)s[6])) {
		out->until = 1;
		out->n = atoi(s + 6);
		return 1;
	}
	if (!isdigit((unsigned char)s[0])) return 0;
	out->until = 0;
	out->n = atoi(s);
	return out->n > 0;
}

static int when_frame(struct When when) {
	if (!when.until) return when.n;
	if (until_at < 0) return -1;
	return until_at + when.n;
}

static int parse_u32(const char *s, int base, uint32_t *out) {
	char *end = NULL;
	if (s[0] == '0' && (s[1] == 'x' || s[1] == 'X')) {
		base = 16;
		s += 2;
	}
	if (!s[0]) return 0;
	unsigned long v = strtoul(s, &end, base);
	if (end && *end) return 0;
	*out = (uint32_t)v;
	return 1;
}

static int parse_buttons(const char *s, uint16_t *out) {
	static const struct { const char *name; int id; } names[] = {
		{"b", 0}, {"y", 1}, {"select", 2}, {"start", 3},
		{"up", 4}, {"down", 5}, {"left", 6}, {"right", 7},
		{"a", 8}, {"x", 9}, {"l", 10}, {"r", 11},
	};
	uint16_t mask = 0;
	char buf[64];
	snprintf(buf, sizeof buf, "%s", s);
	for (char *tok = strtok(buf, "+"); tok; tok = strtok(NULL, "+")) {
		int found = 0;
		for (size_t i = 0; i < sizeof names / sizeof names[0]; i++) {
			if (strcmp(tok, names[i].name) == 0) {
				mask |= (uint16_t)(1u << names[i].id);
				found = 1;
				break;
			}
		}
		if (!found) return 0;
	}
	*out = mask;
	return mask != 0;
}

static int parse_type(const char *s, int *bytes) {
	if (strcmp(s, "u8") == 0) { *bytes = 1; return 1; }
	if (strcmp(s, "u16") == 0) { *bytes = 2; return 1; }
	return 0;
}

static void parse_script(const char *path) {
	FILE *fp = fopen(path, "r");
	if (!fp) die("could not open the capture script");
	char line[512];
	int lineno = 0;
	while (fgets(line, sizeof line, fp)) {
		lineno++;
		char *hash = strchr(line, '#');
		if (hash) *hash = 0;
		char *tok[6];
		int n = 0;
		for (char *p = strtok(line, " \t\r\n"); p && n < 6; p = strtok(NULL, " \t\r\n"))
			tok[n++] = p;
		if (n == 0) continue;
		char err[128];
		snprintf(err, sizeof err, "script line %d is not valid", lineno);
		if (strcmp(tok[0], "frames") == 0 && n == 2) {
			frames_max = atoi(tok[1]);
		} else if (strcmp(tok[0], "load-sram") == 0 && n == 1) {
			load_sram = 1;
		} else if (strcmp(tok[0], "save-sram") == 0 && n == 1) {
			save_sram = 1;
		} else if (strcmp(tok[0], "profile") == 0 && n == 1) {
			do_profile = 1;
		} else if (strcmp(tok[0], "until") == 0 && n == 4) {
			if (have_until) die("only one until is allowed");
			if (!parse_u32(tok[1], 16, &until_addr) || !parse_type(tok[2], &until_bytes) ||
				!parse_u32(tok[3], 10, &until_value))
				die(err);
			have_until = 1;
		} else if (strcmp(tok[0], "trace") == 0 && n == 3) {
			trace_lo = atoi(tok[1]);
			trace_hi = atoi(tok[2]);
		} else if (strcmp(tok[0], "hold") == 0 && n == 4) {
			if (nholds >= MAX_HOLDS) die("too many holds");
			struct Hold *h = &holds[nholds];
			if (!parse_when(tok[1], &h->when) || (h->count = atoi(tok[2])) <= 0 ||
				!parse_buttons(tok[3], &h->buttons))
				die(err);
			nholds++;
		} else if (strcmp(tok[0], "shot") == 0 && n == 3) {
			if (nshots >= MAX_SHOTS) die("too many shots");
			if (!parse_when(tok[1], &shots[nshots].when)) die(err);
			snprintf(shots[nshots].name, sizeof shots[nshots].name, "%s", tok[2]);
			nshots++;
		} else if (strcmp(tok[0], "seed") == 0 && n == 5) {
			if (nseeds >= 64) die("too many fixture seeds");
			struct Seed *seed = &seeds[nseeds++];
			if (!parse_when(tok[1], &seed->when) || !parse_u32(tok[2], 16, &seed->addr) ||
				!parse_type(tok[3], &seed->bytes) || !parse_u32(tok[4], 10, &seed->value) ||
				seed->value > (seed->bytes == 1 ? 255u : 65535u)) die(err);
		} else if (strcmp(tok[0], "watch") == 0 && n == 5) {
			if (nwatches >= MAX_WATCH) die("too many watches");
			struct Watch *w = &watches[nwatches];
			if (!parse_when(tok[1], &w->when) || !parse_u32(tok[3], 16, &w->addr) ||
				!parse_type(tok[4], &w->bytes))
				die(err);
			snprintf(w->name, sizeof w->name, "%s", tok[2]);
			nwatches++;
		} else if (strcmp(tok[0], "log") == 0 && n == 2) {
			if (nlogs >= MAX_LOGS) die("too many logs");
			if (!parse_when(tok[1], &logs[nlogs])) die(err);
			nlogs++;
		} else if (strcmp(tok[0], "dump") == 0 && n == 6) {
			if (ndumps >= MAX_DUMPS) die("too many dumps");
			struct Dump *d = &dumps[ndumps];
			if (!parse_when(tok[1], &d->when) || !parse_u32(tok[3], 16, &d->offset) ||
				!parse_u32(tok[4], 10, &d->length) || d->length == 0)
				die(err);
			snprintf(d->kind, sizeof d->kind, "%s", tok[2]);
			snprintf(d->name, sizeof d->name, "%s", tok[5]);
			ndumps++;
		} else if (strcmp(tok[0], "movie") == 0 && n == 1) {
			do_movie = 1;
		} else if (strcmp(tok[0], "goto") == 0 && n == 3) {
			if (nactions >= MAX_ACTIONS) die("too many walk steps");
			actions[nactions].kind = 1;
			actions[nactions].x = atoi(tok[1]);
			actions[nactions].y = atoi(tok[2]);
			nactions++;
		} else if (strcmp(tok[0], "pause") == 0 && n == 2) {
			if (nactions >= MAX_ACTIONS) die("too many walk steps");
			actions[nactions].kind = 0;
			actions[nactions].n = atoi(tok[1]);
			if (actions[nactions].n < 1) die(err);
			nactions++;
		} else if (strcmp(tok[0], "press") == 0 && n == 3) {
			if (nactions >= MAX_ACTIONS) die("too many walk steps");
			actions[nactions].kind = 2;
			actions[nactions].n = atoi(tok[1]);
			if (actions[nactions].n < 1 || !parse_buttons(tok[2], &actions[nactions].buttons))
				die(err);
			nactions++;
		} else if (strcmp(tok[0], "warp") == 0 && n == 2) {
			if (nactions >= MAX_ACTIONS) die("too many walk steps");
			actions[nactions].kind = 3;
			actions[nactions].map = atoi(tok[1]);
			nactions++;
		} else if (strcmp(tok[0], "hunt") == 0 && n == 1) {
			if (nactions >= MAX_ACTIONS) die("too many walk steps");
			actions[nactions].kind = 4;
			nactions++;
		} else if (strcmp(tok[0], "await") == 0 && n == 1) {
			if (nactions >= MAX_ACTIONS) die("too many walk steps");
			actions[nactions].kind = 5;
			nactions++;
		} else if (strcmp(tok[0], "peon") == 0 && n == 3) {
			if (nactions >= MAX_ACTIONS) die("too many walk steps");
			actions[nactions].kind = 6;
			actions[nactions].x = atoi(tok[1]);
			actions[nactions].y = atoi(tok[2]);
			nactions++;
		} else if (strcmp(tok[0], "put") == 0 && n == 3) {
			if (nactions >= MAX_ACTIONS) die("too many walk steps");
			actions[nactions].kind = 7;
			actions[nactions].x = atoi(tok[1]);
			actions[nactions].y = atoi(tok[2]);
			nactions++;
		} else if (strcmp(tok[0], "expect") == 0 && n == 5) {
			if (nexpects >= MAX_EXPECT) die("too many expects");
			struct Expect *e = &expects[nexpects];
			if (!parse_when(tok[1], &e->when) || !parse_u32(tok[2], 16, &e->addr) ||
				!parse_type(tok[3], &e->bytes) || !parse_u32(tok[4], 10, &e->value))
				die(err);
			nexpects++;
		} else {
			die(err);
		}
	}
	fclose(fp);
	if (frames_max < 1 || frames_max > (nactions ? 600000 : 200000))
		die("frames must be from 1 to 200000, or 600000 for a movie");
	for (int i = 0; i < nshots; i++)
		if (!shots[i].when.until && shots[i].when.n > frames_max)
			die("a shot frame is past the end of the run");
	if ((trace_lo || trace_hi) && (trace_lo < 1 || trace_hi < trace_lo || trace_hi > frames_max))
		die("trace range is outside the run");
}

static int wram_off(uint32_t addr, size_t *off) {
	uint32_t bank = addr >> 16;
	if (bank == 0x7e) { *off = addr & 0xffff; return 1; }
	if (bank == 0x7f) { *off = 0x10000u + (addr & 0xffff); return 1; }
	if (bank == 0 && addr <= 0x1ffff) { *off = addr; return 1; }
	return 0;
}

static int read_wram(uint32_t addr, int bytes, uint32_t *out) {
	struct SnesMem mem;
	debug_mem_p(&mem);
	size_t off;
	if (!wram_off(addr, &off) || off + (size_t)bytes > mem.wram_size) return 0;
	uint32_t v = mem.wram[off];
	if (bytes == 2) v |= (uint32_t)mem.wram[off + 1] << 8;
	*out = v;
	return 1;
}

static int write_wram(uint32_t addr, int bytes, uint32_t value) {
	struct SnesMem mem;
	debug_mem_p(&mem);
	size_t off;
	if (!wram_off(addr, &off) || off + (size_t)bytes > mem.wram_size) return 0;
	mem.wram[off] = value & 255;
	if (bytes == 2) mem.wram[off + 1] = (value >> 8) & 255;
	return 1;
}

static uint16_t movie_buttons(void) {
	uint32_t phase = 0, map = 0, px = 0, py = 0, battle = 0, pwx = 0, pwy = 0;
	if (!read_wram(0x7e0002, 1, &phase)) return 0;
	/* Splashes play themselves. Start is pressed once the title can take it. */
	if (phase < 2) return 0;
	if (phase == 2) {
		title_frames++;
		/* Movies linger on the title; short captures keep the old quick start. */
		int ready = do_movie ? 420 : 45;
		int hold = do_movie ? 18 : 9;
		if (title_frames >= ready && title_frames < ready + hold) return (uint16_t)(1u << 3);
		return 0;
	}
	read_wram(0x7e0042, 1, &map);
	read_wram(0x7e0011, 2, &px);
	read_wram(0x7e0014, 2, &py);
	if (walk_i >= nactions) {
		tail_frames++;
		return 0;
	}
	struct Action *step = &actions[walk_i];
	walk_spent++;
	if (step->kind == 0 || step->kind == 2) {
		uint16_t held = step->kind == 2 ? step->buttons : 0;
		if (walk_spent >= step->n) {
			walk_i++;
			walk_spent = 0;
		}
		return held;
	}
	if (walk_fail) return 0;
	if (step->kind == 6 || step->kind == 7) {
		uint32_t wx = (uint32_t)step->x * 16u;
		uint32_t wy = (uint32_t)step->y * 16u;
		if (step->kind == 6) {
			if (!write_wram(0x7e0118, 2, wx) || !write_wram(0x7e011a, 2, wy) ||
				!write_wram(0x7e0123, 1, 0)) {
				walk_fail = 1;
				return 0;
			}
			fprintf(stderr, "snes_host: placed peon at %d,%d\n", step->x, step->y);
		} else {
			/* Pixel words sit above the fraction bytes. */
			if (!write_wram(0x7e0010, 1, 0) || !write_wram(0x7e0011, 2, wx) ||
				!write_wram(0x7e0013, 1, 0) || !write_wram(0x7e0014, 2, wy)) {
				walk_fail = 1;
				return 0;
			}
			fprintf(stderr, "snes_host: placed walker at %d,%d\n", step->x, step->y);
		}
		walk_i++;
		walk_spent = 0;
		walk_still = 0;
		walk_px = -1;
		return 0;
	}
	if (step->kind == 5) {
		/* Mash A through battle and victory until the field is back. */
		if (!read_wram(0x7e0120, 1, &battle)) return 0;
		if (battle == 0) {
			await_clear++;
			if (await_clear >= 45) {
				fprintf(stderr, "snes_host: returned to the field\n");
				walk_i++;
				walk_spent = 0;
				await_clear = 0;
			}
			return 0;
		}
		await_clear = 0;
		if (walk_spent > 6000) {
			fprintf(stderr, "snes_host: battle did not finish\n");
			walk_fail = 1;
			return 0;
		}
		return (walk_spent % 18) < 4 ? (uint16_t)(1u << 8) : 0;
	}
	if (step->kind == 4) {
		/* Walk toward the peon until contact starts a battle. */
		static const uint16_t circle[4] = {
			(uint16_t)(1u << 7), (uint16_t)(1u << 5), (uint16_t)(1u << 6), (uint16_t)(1u << 4),
		};
		if (!read_wram(0x7e0120, 1, &battle)) return 0;
		if (battle) {
			fprintf(stderr, "snes_host: started a battle\n");
			walk_i++;
			walk_spent = 0;
			walk_still = 0;
			return 0;
		}
		if (walk_spent > 3600) {
			fprintf(stderr, "snes_host: could not find the peon\n");
			walk_fail = 1;
			return 0;
		}
		if (!read_wram(0x7e0118, 2, &pwx) || !read_wram(0x7e011a, 2, &pwy)) return 0;
		int goal_x = (int)pwx;
		int goal_y = (int)pwy;
		int err_x = (int)px - goal_x;
		int err_y = (int)py - goal_y;
		if ((int)px == walk_px && (int)py == walk_py) walk_still++;
		else {
			walk_still = 0;
			walk_px = (int)px;
			walk_py = (int)py;
		}
		/* Trees block a straight line; orbit until a lane opens. */
		if (walk_still > 30) {
			return circle[(walk_spent / 20) & 3];
		}
		uint16_t buttons = 0;
		int abs_x = err_x < 0 ? -err_x : err_x;
		int abs_y = err_y < 0 ? -err_y : err_y;
		if (abs_x > 2 && abs_x >= abs_y) {
			buttons |= err_x < 0 ? (uint16_t)(1u << 7) : (uint16_t)(1u << 6);
			return buttons;
		}
		if (abs_y > 2) {
			buttons |= err_y < 0 ? (uint16_t)(1u << 5) : (uint16_t)(1u << 4);
		}
		return buttons;
	}
	if (step->kind == 3) {
		if ((int)map == step->map) {
			fprintf(stderr, "snes_host: entered map %d\n", step->map);
			walk_map = (int)map;
			walk_i++;
			walk_spent = 0;
			walk_still = 0;
			return 0;
		}
		if (walk_spent > 45) {
			fprintf(stderr, "snes_host: missed the warp onto map %d (still on %u at %d,%d)\n",
				step->map, map, (int)((px + 4) >> 4), (int)((py + 11) >> 4));
			walk_fail = 1;
		}
		return 0;
	}
	int feet_x = ((int)px + 4) >> 4;
	int feet_y = ((int)py + 11) >> 4;
	if (walk_map < 0) walk_map = (int)map;
	if ((int)map != walk_map) {
		int next_map = (walk_i + 1 < nactions && actions[walk_i + 1].kind == 3)
			? actions[walk_i + 1].map : -1;
		if ((int)map == next_map) {
			walk_map = (int)map;
			walk_i++;
			walk_spent = 0;
			walk_still = 0;
			walk_px = -1;
			return 0;
		}
		fprintf(stderr, "snes_host: left map %d for map %u on the way to %d,%d (standing %d,%d)\n",
			walk_map, map, step->x, step->y, feet_x, feet_y);
		walk_fail = 1;
		return 0;
	}
	/* The sprite is centered when its origin sits on the tile corner. The feet then
	   have a margin inside the cell, so a one-tile path does not catch the wall. */
	int goal_x = step->x * 16;
	int goal_y = step->y * 16;
	int err_x = (int)px - goal_x;
	int err_y = (int)py - goal_y;
	if (feet_x == step->x && feet_y == step->y && err_x >= -2 && err_x <= 2 && err_y >= -2 && err_y <= 2) {
		walk_i++;
		walk_spent = 0;
		walk_still = 0;
		walk_px = -1;
		return 0;
	}
	if (walk_spent > 240) {
		fprintf(stderr, "snes_host: stuck on the way to %d,%d on map %d (standing %d,%d)\n",
			step->x, step->y, walk_map, feet_x, feet_y);
		walk_fail = 1;
		return 0;
	}
	if ((int)px == walk_px && (int)py == walk_py) walk_still++;
	else {
		walk_still = 0;
		walk_px = (int)px;
		walk_py = (int)py;
	}
	uint16_t buttons = 0;
	int abs_x = err_x < 0 ? -err_x : err_x;
	int abs_y = err_y < 0 ? -err_y : err_y;
	/* Slide along the free axis, then orbit if a tree is in the way. */
	if (walk_still > 30) {
		static const uint16_t circle[4] = {
			(uint16_t)(1u << 7), (uint16_t)(1u << 5), (uint16_t)(1u << 6), (uint16_t)(1u << 4),
		};
		return circle[(walk_spent / 20) & 3];
	}
	int nudge = walk_still > 18 && walk_still < 28;
	if (nudge ? abs_x <= abs_y : abs_x > 2 && abs_x >= abs_y) {
		buttons |= err_x < 0 ? (uint16_t)(1u << 7) : (uint16_t)(1u << 6);
		return buttons;
	}
	if (nudge || abs_y > 2) {
		buttons |= err_y < 0 ? (uint16_t)(1u << 5) : (uint16_t)(1u << 4);
	}
	return buttons;
}

static uint16_t buttons_at(int frame) {
	uint16_t mask = 0;
	for (int i = 0; i < nholds; i++) {
		int start = when_frame(holds[i].when);
		if (start >= 0 && frame >= start && frame < start + holds[i].count)
			mask |= holds[i].buttons;
	}
	return mask;
}

static struct Sample *sample_for(int frame, const struct SnesDebug *cpu) {
	for (int i = 0; i < nsamples; i++)
		if (samples[i].frame == frame && !samples[i].shot[0]) return &samples[i];
	if (nsamples >= MAX_SAMPLES) die("too many logged frames");
	struct Sample *s = &samples[nsamples++];
	memset(s, 0, sizeof *s);
	s->frame = frame;
	s->cpu = *cpu;
	return s;
}

static void add_watch(struct Sample *s, const char *name, uint32_t value) {
	if (s->nwatch >= 8) return;
	snprintf(s->wname[s->nwatch], sizeof s->wname[s->nwatch], "%s", name);
	s->wval[s->nwatch] = value;
	s->nwatch++;
}

static int dump_bytes(const struct Dump *d, const char *path) {
	struct SnesMem mem;
	debug_mem_p(&mem);
	const uint8_t *src = NULL;
	size_t n = 0;
	if (strcmp(d->kind, "wram") == 0) { src = mem.wram; n = mem.wram_size; }
	else if (strcmp(d->kind, "vram") == 0) { src = mem.vram; n = mem.vram_size; }
	else if (strcmp(d->kind, "oam") == 0) { src = mem.oam; n = mem.oam_size; }
	else if (strcmp(d->kind, "cgram") == 0) {
		src = (const uint8_t *)mem.cgram;
		n = mem.cgram_entries * sizeof(uint16_t);
	} else if (strcmp(d->kind, "fill") == 0) { src = mem.fill; n = mem.fill_size; }
	else return 0;
	if (!src || (size_t)d->offset + d->length > n) return 0;
	FILE *fp = fopen(path, "wb");
	if (!fp) return 0;
	fwrite(src + d->offset, 1, d->length, fp);
	fclose(fp);
	return 1;
}

static int cmp_sym(const void *a, const void *b) {
	const struct Sym *x = a;
	const struct Sym *y = b;
	if (x->addr < y->addr) return -1;
	if (x->addr > y->addr) return 1;
	return 0;
}

static void load_symbols(const char *path) {
	FILE *fp = fopen(path, "r");
	if (!fp) die("could not open the symbol file");
	char line[256];
	int labels = 0;
	while (fgets(line, sizeof line, fp)) {
		if (line[0] == '[') {
			labels = strncmp(line, "[labels]", 8) == 0;
			continue;
		}
		if (!labels) continue;
		unsigned bank, pc;
		char name[160];
		if (sscanf(line, "%x:%x %159s", &bank, &pc, name) != 3) continue;
		if (nsymbols >= MAX_SYMBOLS) break;
		symbols[nsymbols].addr = (bank << 16) | pc;
		symbols[nsymbols].name = strdup(name);
		nsymbols++;
	}
	fclose(fp);
	qsort(symbols, (size_t)nsymbols, sizeof symbols[0], cmp_sym);
	printf("symbols %d\n", nsymbols);
}

static int symbol_at_or_below(uint32_t pc) {
	int lo = 0, hi = nsymbols - 1, found = -1;
	while (lo <= hi) {
		int mid = (lo + hi) / 2;
		if (symbols[mid].addr <= pc) {
			found = mid;
			lo = mid + 1;
		} else {
			hi = mid - 1;
		}
	}
	return found;
}

static void label_at(uint32_t pc, char *dst, size_t n) {
	dst[0] = 0;
	if (nsymbols == 0) return;
	/* LoROM mirrors the same bytes at bank $00 and bank $80. WLA labels use $80. */
	uint32_t candidates[2];
	int count = 1;
	candidates[0] = pc;
	if ((pc & 0x8000) && (pc >> 16) < 0x7e)
		candidates[count++] = pc ^ 0x800000u;
	int best = -1;
	uint32_t best_delta = 0xffffffffu;
	for (int i = 0; i < count; i++) {
		int found = symbol_at_or_below(candidates[i]);
		if (found < 0) continue;
		uint32_t delta = candidates[i] - symbols[found].addr;
		if ((symbols[found].addr >> 16) != (candidates[i] >> 16)) continue;
		if (delta < best_delta) {
			best = found;
			best_delta = delta;
		}
	}
	if (best < 0 || best_delta > 0x8000) return;
	if (best_delta == 0) snprintf(dst, n, "%s", symbols[best].name);
	else snprintf(dst, n, "%s+0x%x", symbols[best].name, best_delta);
}

static void json_escape(FILE *fp, const char *s) {
	for (; *s; s++) {
		if (*s == '\\' || *s == '"') fputc('\\', fp);
		fputc(*s, fp);
	}
}

static void write_cpu_json(FILE *fp, const struct SnesDebug *cpu) {
	char label[160];
	label_at(cpu->pc, label, sizeof label);
	fprintf(fp,
		"\"pc\":\"%02x:%04x\",\"label\":\"",
		(cpu->pc >> 16) & 0xff, cpu->pc & 0xffff);
	json_escape(fp, label);
	fprintf(fp,
		"\",\"a\":%u,\"x\":%u,\"y\":%u,\"s\":%u,\"d\":%u,\"db\":%u,\"p\":%u,\"flags\":\"%s\","
		"\"vcounter\":%d,\"insns\":%u,\"waiting\":%u,\"dma\":%u,\"hdma\":%u,\"halted\":%u",
		cpu->a, cpu->x, cpu->y, cpu->s, cpu->d, cpu->db, cpu->p, cpu->flags,
		cpu->vcounter, cpu->frame_insns, cpu->waiting, cpu->in_dma, cpu->in_hdma, cpu->halted);
}

static int extreme_frames(int count, int *idx, int want_max) {
	int n = 0;
	for (int rank = 0; rank < count; rank++) {
		int best = -1;
		for (int i = 1; i <= frames_max; i++) {
			int skip = 0;
			for (int k = 0; k < n; k++) if (idx[k] == i) skip = 1;
			if (skip) continue;
			if (best < 0 || (want_max ? frame_insns[i] > frame_insns[best]
				: frame_insns[i] < frame_insns[best]))
				best = i;
		}
		if (best < 0) break;
		idx[n++] = best;
	}
	return n;
}

static void write_report(const char *core_name, const char *core_version, int code) {
	char path[1200];
	snprintf(path, sizeof path, "%s/report.json", out_dir);
	FILE *fp = fopen(path, "w");
	if (!fp) die("could not write report.json");
	uint64_t insns_sum = 0, insns_min = UINT64_MAX, insns_max = 0;
	for (int i = 1; i <= frames_max; i++) {
		uint32_t n = frame_insns[i];
		insns_sum += n;
		if (n < insns_min) insns_min = n;
		if (n > insns_max) insns_max = n;
	}
	if (insns_min == UINT64_MAX) insns_min = 0;
	fprintf(fp, "{\n  \"core\": \"%s %s\",\n  \"frames\": %d,\n  \"presented\": %s,\n",
		core_name, core_version, frames_max, presented ? "true" : "false");
	fprintf(fp, "  \"picture\": \"%dx%d\",\n  \"exit\": %d,\n", frame_w, frame_h, code);
	if (have_until)
		fprintf(fp, "  \"until_frame\": %d,\n", until_at);
	fprintf(fp, "  \"insns\": {\"min\": %llu, \"max\": %llu, \"avg\": %llu},\n",
		(unsigned long long)insns_min, (unsigned long long)insns_max,
		frames_max ? (unsigned long long)(insns_sum / (uint64_t)frames_max) : 0);
	int busy[8], quiet[8];
	int nbusy = extreme_frames(8, busy, 1);
	int nquiet = extreme_frames(8, quiet, 0);
	fprintf(fp, "  \"busiest_frames\": [");
	for (int i = 0; i < nbusy; i++)
		fprintf(fp, "%s{\"frame\": %d, \"insns\": %u}", i ? ", " : "", busy[i], frame_insns[busy[i]]);
	fprintf(fp, "],\n  \"lightest_frames\": [");
	for (int i = 0; i < nquiet; i++)
		fprintf(fp, "%s{\"frame\": %d, \"insns\": %u}", i ? ", " : "", quiet[i], frame_insns[quiet[i]]);
	fprintf(fp, "],\n  \"samples\": [\n");
	for (int i = 0; i < nsamples; i++) {
		struct Sample *s = &samples[i];
		fprintf(fp, "    {\"frame\": %d, ", s->frame);
		write_cpu_json(fp, &s->cpu);
		if (s->shot[0]) {
			fprintf(fp, ", \"shot\": \"");
			json_escape(fp, s->shot);
			fprintf(fp, "\"");
		}
		fprintf(fp, ", \"watches\": {");
		for (int w = 0; w < s->nwatch; w++) {
			fprintf(fp, "%s\"", w ? ", " : "");
			json_escape(fp, s->wname[w]);
			fprintf(fp, "\": %u", s->wval[w]);
		}
		fprintf(fp, "}}%s\n", i + 1 == nsamples ? "" : ",");
	}
	fprintf(fp, "  ],\n  \"expects\": [\n");
	for (int i = 0; i < nexpects; i++) {
		fprintf(fp, "    {\"checked\": %s, \"passed\": %s, \"want\": %u, \"got\": %u}%s\n",
			expects[i].checked ? "true" : "false", expects[i].passed ? "true" : "false",
			expects[i].value, expects[i].got, i + 1 == nexpects ? "" : ",");
	}
	fprintf(fp, "  ]");
	if (do_profile) {
		size_t bytes = 0;
		uint32_t *hist = profile_hist_p(&bytes);
		fprintf(fp, ",\n  \"profile\": {\"other_insns\": %llu, \"top\": [\n",
			(unsigned long long)profile_other_p());
		int picked[20];
		int np = 0;
		if (hist) {
			for (int rank = 0; rank < 20; rank++) {
				size_t best = 0;
				int any = 0;
				for (size_t i = 0; i < bytes; i++) {
					int skip = 0;
					for (int k = 0; k < np; k++) if ((size_t)picked[k] == i) skip = 1;
					if (skip || hist[i] == 0) continue;
					if (!any || hist[i] > hist[best]) {
						best = i;
						any = 1;
					}
				}
				if (!any) break;
				picked[np++] = (int)best;
			}
		}
		uint64_t total = 0;
		for (int i = 1; i <= frames_max; i++) total += frame_insns[i];
		for (int i = 0; i < np; i++) {
			uint32_t count = hist[picked[i]];
			/* LoROM byte back to a bank-$80 CPU address, which is where WLA labels live. */
			uint32_t off = (uint32_t)picked[i];
			uint32_t pc = 0x800000u | ((off / 0x8000) << 16) | (off & 0x7fff) | 0x8000;
			char label[160];
			label_at(pc, label, sizeof label);
			double pct = total ? (100.0 * (double)count / (double)total) : 0;
			fprintf(fp, "    {\"pc\": \"%02x:%04x\", \"label\": \"", (pc >> 16) & 0xff, pc & 0xffff);
			json_escape(fp, label);
			fprintf(fp, "\", \"count\": %u, \"percent\": %.2f}%s\n",
				count, pct, i + 1 == np ? "" : ",");
		}
		fprintf(fp, "  ]}");
	}
	fprintf(fp, "\n}\n");
	fclose(fp);
	printf("report %s\n", path);
}

static void print_unknown(void) {
	if (!nunknown) return;
	fprintf(stderr, "snes_host: unhandled emulator requests:");
	for (int i = 0; i < nunknown; i++) fprintf(stderr, " %u", unknown_cmd[i]);
	fputc('\n', stderr);
}

/* Only transfer cartridge RAM. Each run still boots the ROM from reset. */
static void transfer_sram(int writing) {
	void *(*data)(unsigned) = need("retro_get_memory_data");
	size_t (*size)(unsigned) = need("retro_get_memory_size");
	void *ram = data(RETRO_MEMORY_SAVE_RAM);
	size_t bytes = size(RETRO_MEMORY_SAVE_RAM);
	if (!ram || !bytes) die("cartridge has no SRAM");
	char path[1100];
	join_out(path, sizeof path, writing ? "output.srm" : "input.srm");
	FILE *fp = fopen(path, writing ? "wb" : "rb");
	if (!fp) die("could not open SRAM file");
	if (writing) {
		if (fwrite(ram, 1, bytes, fp) != bytes) die("could not export SRAM");
	} else if (fread(ram, 1, bytes, fp) != bytes || fgetc(fp) != EOF || ferror(fp)) {
		die("input.srm must match cartridge SRAM size");
	}
	if (fclose(fp)) die("could not close SRAM file");
}

int main(int argc, char **argv) {
	const char *core_path = NULL, *rom_path = NULL, *script_path = NULL, *symbols = NULL;
	for (int i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--core") == 0 && i + 1 < argc) core_path = argv[++i];
		else if (strcmp(argv[i], "--rom") == 0 && i + 1 < argc) rom_path = argv[++i];
		else if (strcmp(argv[i], "--script") == 0 && i + 1 < argc) script_path = argv[++i];
		else if (strcmp(argv[i], "--out") == 0 && i + 1 < argc)
			snprintf(out_dir, sizeof out_dir, "%s", argv[++i]);
		else if (strcmp(argv[i], "--symbols") == 0 && i + 1 < argc) symbols = argv[++i];
		else die("usage: snes_host --core DYLIB --rom ROM --script FILE --out DIR [--symbols SYM]");
	}
	if (!core_path || !rom_path || !script_path || !out_dir[0])
		die("usage: snes_host --core DYLIB --rom ROM --script FILE --out DIR [--symbols SYM]");
	snprintf(save_dir, sizeof save_dir, "%s", out_dir);
	parse_script(script_path);
	if (symbols) load_symbols(symbols);

	core = dlopen(core_path, RTLD_NOW);
	if (!core) {
		fprintf(stderr, "snes_host: %s\n", dlerror());
		return 3;
	}
	retro_set_environment_p = need("retro_set_environment");
	retro_set_video_refresh_p = need("retro_set_video_refresh");
	retro_set_audio_sample_p = need("retro_set_audio_sample");
	retro_set_audio_sample_batch_p = need("retro_set_audio_sample_batch");
	retro_set_input_poll_p = need("retro_set_input_poll");
	retro_set_input_state_p = need("retro_set_input_state");
	retro_init_p = need("retro_init");
	retro_deinit_p = need("retro_deinit");
	retro_load_game_p = need("retro_load_game");
	retro_unload_game_p = need("retro_unload_game");
	retro_run_p = need("retro_run");
	retro_set_controller_port_device_p = need("retro_set_controller_port_device");
	retro_get_system_info_p = need("retro_get_system_info");
	void (*set_frame)(uint32_t) = need("snes_debug_set_frame");
	debug_read_p = need("snes_debug_read");
	debug_mem_p = need("snes_debug_mem");
	int (*profile_on)(int) = need("snes_profile_enable");
	profile_hist_p = need("snes_profile_hist");
	profile_other_p = need("snes_profile_other");
	int (*trace_open)(const char *) = need("snes_trace_open");
	void (*trace_range)(uint32_t, uint32_t) = need("snes_trace_range");
	trace_truncated_p = need("snes_trace_truncated");

	struct retro_system_info info;
	memset(&info, 0, sizeof info);
	retro_get_system_info_p(&info);
	const char *core_name = info.library_name ? info.library_name : "snes9x";
	const char *core_version = info.library_version ? info.library_version : "";

	retro_set_environment_p(env_cb);
	retro_set_video_refresh_p(video_cb);
	retro_set_audio_sample_p(audio_sample);
	retro_set_audio_sample_batch_p(audio_batch);
	retro_set_input_poll_p(input_poll);
	retro_set_input_state_p(input_state);
	retro_init_p();
	struct retro_game_info game;
	memset(&game, 0, sizeof game);
	game.path = rom_path;
	if (!retro_load_game_p(&game)) {
		print_unknown();
		die("the ROM did not load");
	}
	if (load_sram) transfer_sram(0);
	retro_set_controller_port_device_p(0, RETRO_DEVICE_JOYPAD);
	if (do_movie) {
		void (*get_av)(struct retro_system_av_info *) = need("retro_get_system_av_info");
		struct retro_system_av_info av;
		memset(&av, 0, sizeof av);
		get_av(&av);
		if (av.timing.fps > 1.0) movie_fps = av.timing.fps;
		if (av.timing.sample_rate > 1.0) movie_rate = av.timing.sample_rate;
		char rgb_path[1200], pcm_path[1200];
		snprintf(rgb_path, sizeof rgb_path, "%s/movie.rgb", out_dir);
		snprintf(pcm_path, sizeof pcm_path, "%s/movie.pcm", out_dir);
		movie_rgb = fopen(rgb_path, "wb");
		movie_pcm = fopen(pcm_path, "wb");
		if (!movie_rgb || !movie_pcm) die("could not open the movie capture");
		printf("movie %dx%d %.3f fps, audio %.0f Hz\n", frame_w, frame_h, movie_fps, movie_rate);
	}
	if (do_profile && !profile_on(1))
		die("could not allocate the instruction profile");
	if (!do_profile) profile_on(0);
	if (trace_lo) {
		char trace_path[1200];
		snprintf(trace_path, sizeof trace_path, "%s/trace.log", out_dir);
		if (!trace_open(trace_path)) die("could not open trace.log");
		trace_range((uint32_t)trace_lo, (uint32_t)trace_hi);
		printf("trace %s\n", trace_path);
	}

	frame_insns = calloc((size_t)frames_max + 1, sizeof(uint32_t));
	if (!frame_insns) die("out of memory");
	memset(frame_rgb, 0, sizeof frame_rgb);
	int halted = 0;
	for (int frame = 1; frame <= frames_max; frame++) {
		set_frame((uint32_t)frame);
		batch_this_frame = 0;
		for (int i = 0; i < nseeds; i++) {
			struct Seed *seed = &seeds[i];
			if (when_frame(seed->when) != frame) continue;
			struct SnesMem mem;
			debug_mem_p(&mem);
			size_t off;
			if (!wram_off(seed->addr, &off) || off + (size_t)seed->bytes > mem.wram_size)
				die("fixture seed is outside WRAM");
			mem.wram[off] = seed->value & 255;
			if (seed->bytes == 2) mem.wram[off + 1] = seed->value >> 8;
			seed->applied = 1;
		}
		held_buttons = (nactions ? movie_buttons() : 0) | buttons_at(frame);
		retro_run_p();
		if (movie_rgb && presented) {
			fwrite(frame_rgb, 1, (size_t)frame_w * (size_t)frame_h * 3, movie_rgb);
			movie_frames++;
			movie_w = frame_w;
			movie_h = frame_h;
		}
		if (nactions && (tail_frames >= (do_movie ? 480 : 180) || walk_fail)) frames_max = frame;
		struct SnesDebug cpu;
		debug_read_p(&cpu);
		frame_insns[frame] = cpu.frame_insns;
		if (cpu.halted) {
			halted = frame;
			frames_max = frame;
			break;
		}
		if (have_until && until_at < 0) {
			uint32_t got = 0;
			if (read_wram(until_addr, until_bytes, &got) && got == until_value)
				until_at = frame;
		}
		int want_sample = 0;
		for (int i = 0; i < nlogs; i++) if (when_frame(logs[i]) == frame) want_sample = 1;
		for (int i = 0; i < nwatches; i++) if (when_frame(watches[i].when) == frame) want_sample = 1;
		for (int i = 0; i < nshots; i++) if (when_frame(shots[i].when) == frame) want_sample = 1;
		struct Sample *sample = want_sample ? sample_for(frame, &cpu) : NULL;
		for (int i = 0; i < nwatches; i++) {
			if (when_frame(watches[i].when) != frame) continue;
			uint32_t got = 0;
			if (!read_wram(watches[i].addr, watches[i].bytes, &got))
				die("a watch address is outside WRAM");
			add_watch(sample, watches[i].name, got);
		}
		for (int i = 0; i < nexpects; i++) {
			if (when_frame(expects[i].when) != frame) continue;
			uint32_t got = 0;
			if (!read_wram(expects[i].addr, expects[i].bytes, &got))
				die("an expect address is outside WRAM");
			expects[i].checked = 1;
			expects[i].got = got;
			expects[i].passed = got == expects[i].value;
		}
		for (int i = 0; i < ndumps; i++) {
			if (when_frame(dumps[i].when) != frame) continue;
			char path[1200];
			if (!join_out(path, sizeof path, dumps[i].name) || !dump_bytes(&dumps[i], path))
				die("a dump could not be written");
			dumps[i].taken = 1;
			printf("dump %d %s\n", frame, dumps[i].name);
		}
		for (int i = 0; i < nshots; i++) {
			if (when_frame(shots[i].when) != frame) continue;
			char path[1200];
			if (!join_out(path, sizeof path, shots[i].name) ||
				!write_png(path, frame_rgb, frame_w, frame_h))
				die("a screenshot could not be written");
			shots[i].taken = 1;
			shots[i].width = frame_w;
			shots[i].height = frame_h;
			if (sample) snprintf(sample->shot, sizeof sample->shot, "%s", shots[i].name);
			char label[160];
			label_at(cpu.pc, label, sizeof label);
			printf("shot %d %s %dx%d pc=%02x:%04x %s insns=%u\n",
				frame, shots[i].name, frame_w, frame_h,
				(cpu.pc >> 16) & 0xff, cpu.pc & 0xffff, label, cpu.frame_insns);
		}
		if (sample && !sample->shot[0]) {
			char label[160];
			label_at(cpu.pc, label, sizeof label);
			printf("frame %d pc=%02x:%04x %s %s insns=%u",
				frame, (cpu.pc >> 16) & 0xff, cpu.pc & 0xffff, label, cpu.flags, cpu.frame_insns);
			for (int w = 0; w < sample->nwatch; w++)
				printf(" %s=%u", sample->wname[w], sample->wval[w]);
			fputc('\n', stdout);
		}
	}

	char last_path[1200];
	snprintf(last_path, sizeof last_path, "%s/last.png", out_dir);
	if (!write_png(last_path, frame_rgb, frame_w, frame_h)) die("could not write last.png");
	struct SnesDebug last_cpu;
	debug_read_p(&last_cpu);
	struct Sample *last = sample_for(frames_max, &last_cpu);
	snprintf(last->shot, sizeof last->shot, "%s", "last.png");
	printf("shot %d last.png %dx%d pc=%02x:%04x insns=%u\n",
		frames_max, frame_w, frame_h, (last_cpu.pc >> 16) & 0xff, last_cpu.pc & 0xffff,
		last_cpu.frame_insns);

	int code = 0;
	if (halted) {
		fprintf(stderr, "snes_host: CPU halted at frame %d\n", halted);
		code = 3;
	}
	for (int i = 0; i < nseeds; i++) if (!seeds[i].applied) code = code ? code : 1;
	for (int i = 0; i < nshots; i++) if (!shots[i].taken) code = code ? code : 1;
	for (int i = 0; i < ndumps; i++) if (!dumps[i].taken) code = code ? code : 1;
	for (int i = 0; i < nexpects; i++) {
		if (!expects[i].checked || !expects[i].passed) {
			fprintf(stderr, "snes_host: expect want %u got %u\n", expects[i].value, expects[i].got);
			code = code ? code : 1;
		}
	}
	if (have_until && until_at < 0) {
		fprintf(stderr, "snes_host: until condition was not reached in %d frames\n", frames_max);
		code = code == 3 ? 3 : 2;
	} else if (have_until) {
		printf("until %d\n", until_at);
	}
	if (trace_lo && trace_truncated_p())
		fprintf(stderr, "snes_host: trace truncated at 2000000 lines\n");
	uint64_t insns_sum = 0, insns_min = UINT64_MAX, insns_max = 0;
	for (int i = 1; i <= frames_max; i++) {
		insns_sum += frame_insns[i];
		if (frame_insns[i] < insns_min) insns_min = frame_insns[i];
		if (frame_insns[i] > insns_max) insns_max = frame_insns[i];
	}
	printf("insns min=%llu avg=%llu max=%llu\n",
		(unsigned long long)(insns_min == UINT64_MAX ? 0 : insns_min),
		frames_max ? (unsigned long long)(insns_sum / (uint64_t)frames_max) : 0,
		(unsigned long long)insns_max);
	if (do_profile) {
		size_t bytes = 0;
		uint32_t *hist = profile_hist_p(&bytes);
		if (hist && bytes) {
			size_t best = 0;
			for (size_t i = 1; i < bytes; i++) if (hist[i] > hist[best]) best = i;
			uint32_t pc = 0x800000u | (((uint32_t)best / 0x8000) << 16) | ((uint32_t)best & 0x7fff) | 0x8000;
			char label[160];
			label_at(pc, label, sizeof label);
			double pct = insns_sum ? (100.0 * (double)hist[best] / (double)insns_sum) : 0;
			printf("profile top %02x:%04x %s %.2f%%\n", (pc >> 16) & 0xff, pc & 0xffff, label, pct);
		}
	}
	if (movie_rgb) {
		fclose(movie_rgb);
		fclose(movie_pcm);
		char info_path[1200];
		snprintf(info_path, sizeof info_path, "%s/movie.info", out_dir);
		FILE *info = fopen(info_path, "w");
		if (!info) die("could not write movie.info");
		fprintf(info, "width %d\nheight %d\nframes %d\nfps %.6f\nrate %.6f\nsamples %d\n",
			movie_w, movie_h, movie_frames, movie_fps, movie_rate, movie_samples);
		fclose(info);
		printf("movie %d frames, %d audio samples\n", movie_frames, movie_samples);
		if (walk_fail || walk_i < nactions) {
			fprintf(stderr, "snes_host: walk ended early at step %d of %d\n", walk_i, nactions);
			code = code ? code : 1;
		}
	}
	if (save_sram && !code) transfer_sram(1);
	write_report(core_name, core_version, code);
	retro_unload_game_p();
	retro_deinit_p();
	dlclose(core);
	return code;
}
