#!/usr/bin/env python3
"""Header, checksum, and logo-block checks for the Dragonkin Super Nintendo ROM."""
import argparse
import struct
from pathlib import Path

TITLE = b"THE LAST DRAGONKIN   "
HEADER = 0x7FC0
CHECKSUM = 0x7FDC
SIZE = 128 * 1024
MARKER = b"LOGOPACK"
TOY_MARKER = b"TOYSPACK"
TITLE_MARKER = b"TITLPACK"
MENU_MARKER = b"MENUPACK"


def size_code(n=None):
    """Header rom-size byte. 1024 << code is the image length."""
    n = SIZE if n is None else n
    code = 0
    got = 1024
    while got < n:
        got <<= 1
        code += 1
        if code > 15:
            raise ValueError("ROM is too large")
    if got != n:
        raise ValueError("ROM size is not a power of two kilobytes")
    return code


def checksum_of(data):
    """16-bit sum of a power-of-two ROM, with the header pair contributing 0x1FE."""
    base = sum(data) - sum(data[CHECKSUM:CHECKSUM + 4])
    return (base + 0x1FE) & 0xFFFF


def fix_checksum(data):
    rom = bytearray(data)
    if len(rom) != SIZE:
        raise ValueError(f'ROM must be {SIZE} bytes before the checksum is written')
    csum = checksum_of(rom)
    comp = csum ^ 0xFFFF
    rom[CHECKSUM] = comp & 0xFF
    rom[CHECKSUM + 1] = (comp >> 8) & 0xFF
    rom[CHECKSUM + 2] = csum & 0xFF
    rom[CHECKSUM + 3] = (csum >> 8) & 0xFF
    return rom


def _payload(data, marker):
    at = data.find(marker)
    name = marker.decode('ascii').lower()
    if at < 0 or at + 14 > len(data):
        raise ValueError(f'ROM is missing the {name}')
    counts = struct.unpack_from('<HHH', data, at + 8)
    start = at + 14
    if start + sum(counts) > len(data):
        raise ValueError(f'{name} payload is truncated')
    return start, counts


def logo_payload(data):
    start, (tiles_n, map_n, pal_n) = _payload(data, MARKER)
    if tiles_n % 64 or not tiles_n or map_n != 32 * 32 * 2 or pal_n != 512:
        raise ValueError('logo payload is the wrong size')
    return start, tiles_n, map_n, pal_n


def toy_payload(data):
    start, (tiles_n, map_n, pal_n) = _payload(data, TOY_MARKER)
    if tiles_n % 64 or not tiles_n or map_n != 32 * 32 * 2 or pal_n != 512:
        raise ValueError('toy payload is the wrong size')
    return start, tiles_n, map_n, pal_n


def title_payload(data):
    start, (tiles_n, map_n, pal_n) = _payload(data, TITLE_MARKER)
    if tiles_n % 64 or not tiles_n or map_n != 32 * 32 * 2 or pal_n != 512:
        raise ValueError('title payload is the wrong size')
    return start, tiles_n, map_n, pal_n


def menu_payload(data):
    start, (chr_n, oam_n, pal_n) = _payload(data, MENU_MARKER)
    if chr_n % 32 or not chr_n or oam_n != 1088 or pal_n != 64:
        raise ValueError('menu payload is the wrong size')
    return start, chr_n, oam_n, pal_n


def validate(data):
    if len(data) != SIZE:
        raise ValueError(f'ROM must be a headerless {SIZE}-byte image')
    if data[HEADER:HEADER + 21] != TITLE:
        raise ValueError('ROM title is not The Last Dragonkin')
    if data[0x7FD5] != 0x20 or data[0x7FD6] != 0x00 or data[0x7FD7] != size_code() or data[0x7FD9] != 0x01:
        raise ValueError(f'ROM header is not a {SIZE // 1024}KB LoROM NTSC cartridge')
    stored = data[CHECKSUM + 2] | (data[CHECKSUM + 3] << 8)
    comp = data[CHECKSUM] | (data[CHECKSUM + 1] << 8)
    if stored != checksum_of(data) or comp != (stored ^ 0xFFFF) or (sum(data) & 0xFFFF) != stored:
        raise ValueError('ROM checksum does not match the image')
    reset = data[0x7FFC] | (data[0x7FFD] << 8)
    if not (0x8000 <= reset < 0xFFC0):
        raise ValueError('reset vector is outside the program')
    entry = reset - 0x8000
    if data[entry:entry + 3] != bytes((0x78, 0x18, 0xFB)):
        raise ValueError('reset vector does not enter the logo program')
    logo_payload(data)
    toy_payload(data)
    title_payload(data)
    return {'rom_bytes': len(data)}


def rgb(color):
    def channel(value):
        return (value << 3) | (value >> 2)

    return channel(color & 31), channel((color >> 5) & 31), channel((color >> 10) & 31)


def unpack_planes(raw, pairs):
    pixels = [0] * 64
    for pair in range(pairs):
        shift = pair * 2
        base = pair * 16
        for y in range(8):
            low = raw[base + y * 2]
            high = raw[base + y * 2 + 1]
            for x in range(8):
                bit = 7 - x
                pixels[y * 8 + x] |= ((low >> bit) & 1) << shift
                pixels[y * 8 + x] |= ((high >> bit) & 1) << (shift + 1)
    return pixels


def unpack_tile(raw):
    return unpack_planes(raw, 4)


def render_bg_from_parts(tiles_raw, tilemap, palette):
    """Draw one 256x224 mode-3 background from its packed parts."""
    tiles = [unpack_tile(tiles_raw[i:i + 64]) for i in range(0, len(tiles_raw), 64)]
    colors = [rgb(palette[i] | (palette[i + 1] << 8)) for i in range(0, 512, 2)]
    out = bytearray(256 * 224 * 3)
    for row in range(28):
        for col in range(32):
            entry = tilemap[(row * 32 + col) * 2] | (tilemap[(row * 32 + col) * 2 + 1] << 8)
            index = entry & 0x3FF
            if index >= len(tiles):
                raise ValueError('tilemap points outside the picture tiles')
            tile = tiles[index]
            for y in range(8):
                for x in range(8):
                    pixel = colors[tile[y * 8 + x]]
                    at = ((row * 8 + y) * 256 + col * 8 + x) * 3
                    out[at:at + 3] = bytes(pixel)
    return bytes(out)


def render_marked(data, marker):
    loaders = {MARKER: logo_payload, TOY_MARKER: toy_payload, TITLE_MARKER: title_payload}
    start, tiles_n, map_n, pal_n = loaders[marker](data)
    blob = data[start:start + tiles_n + map_n + pal_n]
    return render_bg_from_parts(blob[:tiles_n], blob[tiles_n:tiles_n + map_n], blob[tiles_n + map_n:])


def render(data):
    """Draw the 256x224 studio logo stored for the PPU."""
    return render_marked(data, MARKER)


def overlay_menu(picture, chr_bytes, oam, pal_bytes):
    """Draw one 544-byte object table onto a 256x224 RGB picture."""
    out = bytearray(picture)
    colors = [rgb(pal_bytes[i] | (pal_bytes[i + 1] << 8)) for i in range(0, len(pal_bytes), 2)]
    tiles = [unpack_planes(chr_bytes[i:i + 32], 2) for i in range(0, len(chr_bytes), 32)]
    high = oam[512:544]
    for i in range(128):
        x = oam[i * 4]
        y = oam[i * 4 + 1]
        name = oam[i * 4 + 2]
        attr = oam[i * 4 + 3]
        extra = (high[i // 4] >> ((i % 4) * 2)) & 3
        x |= (extra & 1) << 8
        name |= (attr & 1) << 8
        if y >= 224 or name >= len(tiles):
            continue
        pal = (attr >> 1) & 7
        tile = tiles[name]
        for py in range(8):
            sy = (y + py) & 0xFF
            if sy >= 224:
                continue
            for px in range(8):
                sx = x + px
                if sx >= 256:
                    continue
                index = tile[py * 8 + px]
                if index == 0:
                    continue
                color = colors[pal * 16 + index]
                at = (sy * 256 + sx) * 3
                out[at:at + 3] = bytes(color)
    return bytes(out)


def render_title(data):
    """Draw the title screen, including PRESS START and the copyright."""
    return render_marked(data, TITLE_MARKER)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('rom', type=Path)
    parser.add_argument('--fix', action='store_true', help='Write the SNES checksum into the ROM')
    args = parser.parse_args()
    data = args.rom.read_bytes()
    if args.fix:
        data = fix_checksum(data)
        args.rom.write_bytes(data)
    print(validate(data))


if __name__ == '__main__':
    main()
