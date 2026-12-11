/* Instruction hook and debug reads for the snes9x capture build. */
#include "snes_debug.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "snes9x.h"
#include "memmap.h"
#include "ppu.h"
#include "cpuexec.h"

static uint32_t current_frame;
static uint32_t frame_insns;
static uint64_t total_insns;
static uint64_t other_insns;
static uint32_t *hist;
static size_t hist_bytes;
static FILE *trace_file;
static uint32_t trace_lo, trace_hi;
static uint64_t trace_lines;
static int trace_cut;
enum { TRACE_CAP = 2000000 };

static void flag_text(char out[10]) {
	uint16_t p = 0;
	if (CheckNegative()) p |= 0x80;
	if (CheckOverflow()) p |= 0x40;
	if (CheckMemory()) p |= 0x20;
	if (CheckIndex()) p |= 0x10;
	if (CheckDecimal()) p |= 0x08;
	if (CheckFlag(IRQ)) p |= 0x04;
	if (CheckZero()) p |= 0x02;
	if (CheckCarry()) p |= 0x01;
	if (CheckEmulation()) p |= 0x100;
	const char *on = "NVMXDIZCE";
	const int bit[9] = {7, 6, 5, 4, 3, 2, 1, 0, 8};
	for (int i = 0; i < 9; i++)
		out[i] = (p & (1u << bit[i])) ? on[i] : (char)(on[i] + 32);
	out[9] = 0;
}

static uint32_t lorom_offset(uint32_t pc) {
	uint32_t bank = pc >> 16;
	uint16_t addr = (uint16_t)pc;
	if ((addr & 0x8000) == 0) return UINT32_MAX;
	if (bank == 0x7e || bank == 0x7f) return UINT32_MAX;
	bank &= 0x7f;
	if (bank >= 0x7e) return UINT32_MAX;
	return bank * 0x8000u + (addr & 0x7fffu);
}

static void snes_sample(uint32_t pc, uint8_t op) {
	frame_insns++;
	total_insns++;
	if (hist) {
		uint32_t off = lorom_offset(pc);
		if (off < hist_bytes) hist[off]++;
		else other_insns++;
	}
	if (!trace_file || current_frame < trace_lo || current_frame > trace_hi)
		return;
	if (trace_lines >= TRACE_CAP) {
		trace_cut = 1;
		return;
	}
	char flags[10];
	flag_text(flags);
	fprintf(trace_file, "%u %02x:%04x %02x A=%04x X=%04x Y=%04x S=%04x D=%04x DB=%02x P=%04x %s\n",
		current_frame, (unsigned)(pc >> 16), (unsigned)(pc & 0xffff), op,
		Registers.A.W, Registers.X.W, Registers.Y.W, Registers.S.W, Registers.D.W,
		Registers.DB, (unsigned)(Registers.P.W & 0xffff), flags);
	trace_lines++;
	if ((trace_lines & 4095) == 0) fflush(trace_file);
}

extern "C" void (*SnesProfileSample)(uint32_t pc, uint8_t op) = snes_sample;

extern "C" void snes_debug_set_frame(uint32_t frame) {
	current_frame = frame;
	frame_insns = 0;
}

extern "C" void snes_debug_read(struct SnesDebug *out) {
	memset(out, 0, sizeof *out);
	out->pc = Registers.PBPC;
	out->a = Registers.A.W;
	out->x = Registers.X.W;
	out->y = Registers.Y.W;
	out->s = Registers.S.W;
	out->d = Registers.D.W;
	out->db = Registers.DB;
	uint16_t p = 0;
	if (CheckNegative()) p |= 0x80;
	if (CheckOverflow()) p |= 0x40;
	if (CheckMemory()) p |= 0x20;
	if (CheckIndex()) p |= 0x10;
	if (CheckDecimal()) p |= 0x08;
	if (CheckFlag(IRQ)) p |= 0x04;
	if (CheckZero()) p |= 0x02;
	if (CheckCarry()) p |= 0x01;
	if (CheckEmulation()) p |= 0x100;
	out->p = p;
	out->halted = (CPU.Flags & HALTED_FLAG) ? 1 : 0;
	out->waiting = CPU.WaitingForInterrupt ? 1 : 0;
	out->in_dma = CPU.InDMA ? 1 : 0;
	out->in_hdma = CPU.InHDMA ? 1 : 0;
	out->vcounter = CPU.V_Counter;
	out->frame_insns = frame_insns;
	out->total_insns = total_insns;
	flag_text(out->flags);
}

extern "C" void snes_debug_mem(struct SnesMem *out) {
	memset(out, 0, sizeof *out);
	out->wram = Memory.RAM;
	out->wram_size = sizeof Memory.RAM;
	out->vram = Memory.VRAM;
	out->vram_size = sizeof Memory.VRAM;
	out->oam = PPU.OAMData;
	out->oam_size = sizeof PPU.OAMData;
	out->cgram = PPU.CGDATA;
	out->cgram_entries = sizeof PPU.CGDATA / sizeof PPU.CGDATA[0];
	out->fill = Memory.FillRAM;
	out->fill_size = 0x8000;
	out->rom = Memory.ROM;
	out->rom_size = Memory.CalculatedSize;
}

extern "C" int snes_profile_enable(int on) {
	free(hist);
	hist = NULL;
	hist_bytes = 0;
	other_insns = 0;
	if (!on) return 1;
	size_t bytes = Memory.CalculatedSize;
	if (bytes == 0 || bytes > 0x400000) return 0;
	hist = (uint32_t *)calloc(bytes, sizeof(uint32_t));
	if (!hist) return 0;
	hist_bytes = bytes;
	return 1;
}

extern "C" uint32_t *snes_profile_hist(size_t *bytes) {
	if (bytes) *bytes = hist_bytes;
	return hist;
}

extern "C" uint64_t snes_profile_other(void) {
	return other_insns;
}

extern "C" int snes_trace_open(const char *path) {
	if (trace_file) {
		fclose(trace_file);
		trace_file = NULL;
	}
	trace_lines = 0;
	trace_cut = 0;
	if (!path) return 1;
	trace_file = fopen(path, "w");
	return trace_file != NULL;
}

extern "C" void snes_trace_range(uint32_t lo, uint32_t hi) {
	trace_lo = lo;
	trace_hi = hi;
}

extern "C" int snes_trace_truncated(void) {
	if (trace_file) fflush(trace_file);
	return trace_cut;
}
