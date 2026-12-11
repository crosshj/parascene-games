/* Shared by the snes9x capture core and the headless host. */
#ifndef DRAGONKIN_SNES_DEBUG_H
#define DRAGONKIN_SNES_DEBUG_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

struct SnesDebug {
	uint32_t pc;
	uint16_t a, x, y, s, d, p;
	uint8_t db;
	uint8_t halted;
	uint8_t waiting;
	uint8_t in_dma;
	uint8_t in_hdma;
	int32_t vcounter;
	uint32_t frame_insns;
	uint64_t total_insns;
	char flags[10];
};

struct SnesMem {
	uint8_t *wram;
	size_t wram_size;
	uint8_t *vram;
	size_t vram_size;
	uint8_t *oam;
	size_t oam_size;
	uint16_t *cgram;
	size_t cgram_entries;
	uint8_t *fill;
	size_t fill_size;
	uint8_t *rom;
	size_t rom_size;
};

void snes_debug_set_frame(uint32_t frame);
void snes_debug_read(struct SnesDebug *out);
void snes_debug_mem(struct SnesMem *out);
/* Histogram is one counter per LoROM byte. Returns 0 if it could not be allocated. */
int snes_profile_enable(int on);
uint32_t *snes_profile_hist(size_t *bytes);
uint64_t snes_profile_other(void);
/* Trace instructions on frames lo..hi inclusive. 0,0 disables writing. */
int snes_trace_open(const char *path);
void snes_trace_range(uint32_t lo, uint32_t hi);
int snes_trace_truncated(void);

#ifdef __cplusplus
}
#endif

#endif
