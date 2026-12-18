"""Menu frame and the m5x7 face used inside it.

Runner draws credits with Daniel Linssen's m5x7. The same outlines become
8x8 sprite tiles here: capitals, digits, and the punctuation signs already
use. Each tile is filled so a window row is one sprite deep. The metal and
the white ink are the same in every palette. Indices 1-8 are the eight
scanlines of that row, so one tile set steps down as the palette changes.
Blue is eight palettes, one per row of the battle menu. Gold is four
palettes, one per row of a sign. Four extra copies punch a 4x4 dither
through every opaque pixel. Color 0 is transparent, so the field shows
through as a sign fades.
"""
from pathlib import Path
import struct

from fontTools.pens.recordingPen import RecordingPen
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]
FONT = ROOT / "web" / "brand" / "m5x7.ttf"

CLEAR = 0
# Indices 1-8 are the eight scanlines of a row. The palette supplies the color.
DARK = 9
MID = 10
GRAY = 11
SHADOW = 13
WHITE = 15

# One character per pixel. The frame is original art in the silver-on-blue
# menu style: bright along the top and left, dark along the bottom and right,
# with the outside corner cut away.
FRAME = {
    "tl": (
        "   DDDDD",
        "  DWWWWW",
        " DWGGGGG",
        "DWGFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
    ),
    "tr": (
        "DDDDD   ",
        "WWWWWD  ",
        "GGGGGWD ",
        "FFFFFGMD",
        "FFFFFFMD",
        "FFFFFFMD",
        "FFFFFFMD",
        "FFFFFFMD",
    ),
    "bl": (
        "WGFFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
        "WGGGGGGG",
        "DMMMMMMM",
        " DDDDDDD",
    ),
    "br": (
        "FFFFFFMD",
        "FFFFFFMD",
        "FFFFFFMD",
        "FFFFFFMD",
        "FFFFFFMD",
        "GGGGGGMD",
        "MMMMMMMD",
        "DDDDDDD ",
    ),
    "t": (
        "DDDDDDDD",
        "WWWWWWWW",
        "GGGGGGGG",
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
    ),
    "b": (
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
        "GGGGGGGG",
        "MMMMMMMM",
        "DDDDDDDD",
    ),
    "l": (
        "WGFFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
        "WGFFFFFF",
    ),
    "r": (
        "FFFFFFMD",
        "FFFFFFMD",
        "FFFFFFMD",
        "FFFFFFMD",
        "FFFFFFMD",
        "FFFFFFMD",
        "FFFFFFMD",
        "FFFFFFMD",
    ),
    "fill": (
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
    ),
    # Two-pixel party HP strip. Margins stay window fill; W is the tone color.
    "hpbar": (
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
        "WWWWWWWW",
        "WWWWWWWW",
        "FFFFFFFF",
        "FFFFFFFF",
        "FFFFFFFF",
    ),
}

INK = {" ": CLEAR, "D": DARK, "W": WHITE, "G": GRAY, "M": MID}
FRAME_ORDER = ("fill", "tl", "tr", "bl", "br", "t", "b", "l", "r")
# Capitals, small letters, and digits. A descender's hook shares the shadow
# row, so g, j, p, q, and y still read inside the cell.
CHARACTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,-!?'/"
# 4x4 Bayer. A fade step clears every opaque pixel whose value is below the
# threshold, so the holes stay put and the field reads through them.
BAYER = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)
# 25%, 50%, 75%, then a last stipple that keeps one pixel in sixteen.
FADE_STEPS = (4, 8, 12, 15)


def snes_color(r, g, b):
    return r | (g << 5) | (b << 10)


def encode_4bpp(tile):
    planar = bytearray(32)
    for y in range(8):
        for x in range(8):
            color = tile[y * 8 + x]
            mask = 0x80 >> x
            for plane in range(4):
                if color & (1 << plane):
                    planar[(y * 2 if plane < 2 else 16 + y * 2) + (plane & 1)] |= mask
    return planar


def paint_frame(rows):
    tile = []
    for y, row in enumerate(rows):
        if len(row) != 8:
            raise ValueError(repr(row))
        for pixel in row:
            # Fill pixels take the scanline's own index, so the palette can
            # change color every line without a second tile.
            tile.append(y + 1 if pixel == "F" else INK[pixel])
    return tile


def contours(font, char):
    glyph_set = font.getGlyphSet()
    name = font.getBestCmap().get(ord(char))
    if name is None:
        raise ValueError(f"m5x7 has no {char!r}")
    pen = RecordingPen()
    glyph_set[name].draw(pen)
    shapes = []
    current = []
    for op, pts in pen.value:
        if op == "moveTo":
            current = [(pts[0][0] / 64, pts[0][1] / 64)]
        elif op == "lineTo":
            current.extend((x / 64, y / 64) for x, y in pts)
        elif op == "qCurveTo":
            raise ValueError(f"m5x7 {char!r} is not a pixel outline")
        elif op == "closePath":
            shapes.append(current)
            current = []
    advance, _lsb = font["hmtx"][name]
    return shapes, advance // 64


def inside(shapes, x, y):
    hits = 0
    for shape in shapes:
        count = len(shape)
        for index in range(count):
            x1, y1 = shape[index]
            x2, y2 = shape[(index + 1) % count]
            if (y1 > y) == (y2 > y):
                continue
            cross = (x2 - x1) * (y - y1) / (y2 - y1) + x1
            if x < cross:
                hits += 1
    return hits % 2 == 1


def paint_glyph(font, char, ink_color=WHITE):
    """m5x7 with a shadow one pixel down and right.

    A one-pixel left margin keeps narrow letters off the cell edge. M and W
    are wider than the other capitals, so they sit flush left and the shadow
    still lands inside the tile.
    """
    shapes, _advance = contours(font, char)
    hits = []
    for font_y in range(-2, 8):
        for font_x in range(0, 8):
            if inside(shapes, font_x + 0.5, font_y + 0.5):
                hits.append((font_x, font_y))
    origin = 0 if any(font_x >= 6 for font_x, _font_y in hits) else 1
    # The cell is the cap height plus one shadow row. A hook (y=-2) lands on
    # that bottom row and the joining pixel above it is dropped. A comma has
    # no hook, so its one descender pixel keeps the bottom row.
    has_hook = any(font_y <= -2 for _font_x, font_y in hits)
    tile = [scan + 1 for scan in range(8) for _ in range(8)]
    ink = set()
    for font_x, font_y in hits:
        if font_y <= -2:
            sy = 7
        elif font_y < 0:
            if has_hook:
                continue
            sy = 7
        else:
            sy = 6 - font_y
        sx = origin + font_x
        if 0 <= sx < 8 and 0 <= sy < 8:
            ink.add((sx, sy))
    for sx, sy in ink:
        tile[sy * 8 + sx] = ink_color
    for sx, sy in ink:
        tx, ty = sx + 1, sy + 1
        if tx < 8 and ty < 8 and (tx, ty) not in ink:
            tile[ty * 8 + tx] = SHADOW
    return loosen(tile)


def loosen(tile):
    """Keep the bottom scanline as window fill.

    A menu row is one tile, so a blank scanline there is the gap before the
    next line. A repeated body row is the one that gives way. Letters with
    no repeat only lose the shadow that was sitting on that scanline.
    """
    rows = [tile[y * 8:(y + 1) * 8][:] for y in range(8)]

    def ink_at(row):
        return tuple(pixel in (WHITE, 14) for pixel in row)

    drop = None
    for y in range(6, 0, -1):
        if any(ink_at(rows[y])) and ink_at(rows[y]) == ink_at(rows[y - 1]):
            drop = y
            break
    if drop is not None:
        del rows[drop]
        rows.append(None)
    elif any(ink_at(rows[7])) and not any(ink_at(rows[0])):
        rows = rows[1:] + [None]
    else:
        rows[7] = None
    out = []
    for y, row in enumerate(rows):
        for x in range(8):
            pixel = None if row is None else row[x]
            if pixel in (WHITE, 14, SHADOW):
                out.append(pixel)
            else:
                out.append(y + 1)
    return out


def paint_mark():
    """A right-pointing triangle. The face has no triangle, so this tile is drawn here."""
    ink = {
        (2, 1),
        (2, 2), (3, 2),
        (2, 3), (3, 3), (4, 3),
        (2, 4), (3, 4),
        (2, 5),
    }
    tile = [scan + 1 for scan in range(8) for _ in range(8)]
    for sx, sy in ink:
        tile[sy * 8 + sx] = WHITE
    for sx, sy in ink:
        tx, ty = sx + 1, sy + 1
        if tx < 8 and ty < 8 and (tx, ty) not in ink:
            tile[ty * 8 + tx] = SHADOW
    return tile


# A 40x8 gauge, five tiles wide. The ends step in by two pixels. The hollow
# uses the row's own fill so the window shows through. The meter is the two
# center rows, 36 pixels across, inset one pixel from each side wall.
GAUGE_FILL = 36


def _gauge_grid(filled, yellow):
    ink = 14 if yellow else WHITE
    # Seven pixels of frame. The last scanline stays the window fill, the
    # same gap the letters leave under a line.
    grid = [[y + 1 for _ in range(40)] for y in range(8)]
    for x in range(2, 38):
        grid[0][x] = WHITE
        grid[6][x] = DARK
    grid[1][1] = WHITE
    grid[1][38] = MID
    grid[5][1] = GRAY
    grid[5][38] = DARK
    for y, left, right in ((2, WHITE, MID), (3, WHITE, MID), (4, GRAY, DARK)):
        grid[y][0] = left
        grid[y][39] = right
    for index in range(min(filled, GAUGE_FILL)):
        x = 2 + index
        grid[3][x] = ink
        grid[4][x] = ink
    return grid


def _gauge_tile(grid, col):
    tile = []
    for y in range(8):
        tile.extend(grid[y][col * 8:(col + 1) * 8])
    return tile


def gauge_tiles():
    """White caps and segments, then the three yellow tiles for a full gauge."""
    tiles = []
    for count in range(7):
        tiles.append(_gauge_tile(_gauge_grid(count, False), 0))
    for count in range(9):
        tiles.append(_gauge_tile(_gauge_grid(6 + count, False), 1))
    for count in range(7):
        tiles.append(_gauge_tile(_gauge_grid(30 + count, False), 4))
    full = _gauge_grid(GAUGE_FILL, True)
    tiles.append(_gauge_tile(full, 0))
    tiles.append(_gauge_tile(full, 1))
    tiles.append(_gauge_tile(full, 4))
    return tiles


def palette(steps, shadow):
    """One row: eight scanline colors, then the shared metal and ink."""
    if len(steps) != 8:
        raise ValueError(f"a menu row needs 8 scanline colors, got {len(steps)}")
    colors = [0] * 16
    for index, step in enumerate(steps):
        colors[1 + index] = snes_color(*step)
    colors[DARK] = snes_color(4, 4, 8)
    colors[MID] = snes_color(13, 13, 18)
    colors[GRAY] = snes_color(22, 22, 26)
    colors[SHADOW] = snes_color(*shadow)
    colors[14] = snes_color(31, 28, 8)
    colors[WHITE] = snes_color(31, 31, 31)
    return b"".join(struct.pack("<H", color) for color in colors)


def band_widths(span, count):
    """Most bands share the base width. The extra pixels sit on the last bands."""
    base, extra = divmod(span, count)
    return [base] * (count - extra) + [base + 1] * extra


def row_steps(row_count, fill_start, fill_end, bands):
    """Paint `bands` across the interior scanlines, one 8-color palette per row."""
    height = row_count * 8
    colors = [None] * height
    cursor = fill_start
    for band, width in zip(bands, band_widths(fill_end - fill_start + 1, len(bands))):
        for _ in range(width):
            colors[cursor] = band
            cursor += 1
    if cursor != fill_end + 1:
        raise ValueError(f"gradient stopped at {cursor}, interior ends at {fill_end}")
    for index, color in enumerate(colors):
        if color is None:
            colors[index] = bands[0] if index < fill_start else bands[-1]
    return [tuple(colors[row * 8 + scan] for scan in range(8)) for row in range(row_count)]


def resample(stops, count):
    """`count` colors spaced along the polyline through `stops`."""
    lengths = []
    total = 0.0
    for start, end in zip(stops, stops[1:]):
        length = sum((end[channel] - start[channel]) ** 2 for channel in range(3)) ** 0.5
        lengths.append(length)
        total += length
    samples = []
    for index in range(count):
        distance = total * index / (count - 1)
        walked = 0.0
        for length, start, end in zip(lengths, stops, stops[1:]):
            if walked + length + 1e-9 >= distance or end == stops[-1]:
                blend = 0 if length == 0 else min(1, (distance - walked) / length)
                samples.append(tuple(
                    int(round(start[channel] + (end[channel] - start[channel]) * blend))
                    for channel in range(3)
                ))
                break
            walked += length
    return tuple(samples)


# The battle interior is 58 pixels (the metal lip takes three at each end of
# the 64). The reference steps once every three pixels, nineteen bands, from
# a light blue down to near-black. Red and green ride eleven behind the blue
# until they hit zero. A sign is 32 pixels, so the same three-pixel bands
# make nine steps along the brown the signboard already used.
BLUE_SHADOW = (0, 0, 4)
GOLD_SHADOW = (5, 3, 1)
BLUE_BANDS = tuple((max(0, blue - 11), max(0, blue - 11), blue) for blue in range(22, 3, -1))
GOLD_BANDS = resample(
    ((22, 15, 6), (19, 13, 5), (14, 9, 3), (9, 6, 2), (5, 3, 1)),
    9,
)
# Fill starts on scanline 3 of the top row and stops before the bottom lip.
BLUE_ROWS = row_steps(8, 3, 60, BLUE_BANDS)
GOLD_ROWS = row_steps(4, 3, 28, GOLD_BANDS)


def dither_tile(tile, threshold):
    out = []
    for index, color in enumerate(tile):
        x = index % 8
        y = index // 8
        if color != CLEAR and BAYER[y & 3][x & 3] < threshold:
            out.append(CLEAR)
        else:
            out.append(color)
    return out


def bake_window(first_tile):
    font = TTFont(FONT)
    tiles = [paint_frame(FRAME[name]) for name in FRAME_ORDER]
    glyph = [0] * 128
    for char in CHARACTERS:
        glyph[ord(char)] = first_tile + len(tiles)
        tiles.append(paint_glyph(font, char))
    glyph[ord(">")] = first_tile + len(tiles)
    tiles.append(paint_mark())
    for index, name in enumerate(FRAME_ORDER):
        if name == "fill":
            glyph[ord(" ")] = first_tile + index
    names = {name: first_tile + index for index, name in enumerate(FRAME_ORDER)}
    solid = list(tiles)
    for threshold in FADE_STEPS:
        tiles.extend(dither_tile(tile, threshold) for tile in solid)
    # Thin HP bar sits after the fade copies so yellow/gauge VRAM slots stay put.
    hpbar_id = first_tile + len(tiles)
    tiles.append(paint_frame(FRAME["hpbar"]))
    # Field dialogue never dissolves. Store these after the fade sets so the
    # new punctuation cannot move the battle gauges or the party sprites.
    dialogue_base = first_tile + len(tiles)
    for code, char in enumerate("<>:", 2):
        glyph[code] = code
        tiles.append(paint_glyph(font, char))
    glyph[5] = 5
    triangle = [y + 1 for y in range(8) for _ in range(8)]
    for y in range(4):
        for x in range(y, 7 - y):
            triangle[(y + 3) * 8 + x + 1] = SHADOW
            triangle[(y + 2) * 8 + x] = WHITE
    tiles.append(triangle)
    last = first_tile + len(tiles) - 1
    if last > 511:
        raise ValueError(f"menu tile {last} does not fit in a sprite name")
    # Blue is eight palettes (the battle menu). Gold is four (a sign).
    pal = b"".join(palette(steps, BLUE_SHADOW) for steps in BLUE_ROWS)
    pal += b"".join(palette(steps, GOLD_SHADOW) for steps in GOLD_ROWS)
    chr_bytes = b"".join(encode_4bpp(tile) for tile in tiles)
    defines = [
        f".define MENU_FILL {names['fill']}",
        f".define MENU_TL {names['tl']}",
        f".define MENU_TR {names['tr']}",
        f".define MENU_BL {names['bl']}",
        f".define MENU_BR {names['br']}",
        f".define MENU_T {names['t']}",
        f".define MENU_B {names['b']}",
        f".define MENU_L {names['l']}",
        f".define MENU_R {names['r']}",
        f".define MENU_DIALOGUE {dialogue_base}",
        f".define MENU_HPBAR {hpbar_id}",
        f".define MENU_SET {len(solid)}",
    ]
    rows = []
    for start in range(0, 128, 16):
        rows.append("\t.db " + ", ".join(str(value) for value in glyph[start:start + 16]))
    # Yellow name letters, then the gauge tiles. Battle uploads both over the
    # sign-fade copies it does not draw. The gauge frame is silver in every
    # row palette; only the two-pixel strip turns yellow when the gauge is full.
    letters = []
    for char in "KaelLyraTheronMira":
        if char not in letters:
            letters.append(char)
    yellow_base = first_tile + len(solid)
    if yellow_base + len(letters) > 256:
        raise ValueError(f"yellow names at {yellow_base} do not fit a glyph byte")
    yellow_glyph = [0] * 128
    yellow_tiles = []
    for char in letters:
        yellow_glyph[ord(char)] = yellow_base + len(yellow_tiles)
        yellow_tiles.append(paint_glyph(font, char, 14))
    yellow_rows = []
    for start in range(0, 128, 16):
        yellow_rows.append("\t.db " + ", ".join(str(value) for value in yellow_glyph[start:start + 16]))
    yellow_chr = b"".join(encode_4bpp(tile) for tile in yellow_tiles)
    yellow_db = []
    for start in range(0, len(yellow_chr), 16):
        chunk = yellow_chr[start:start + 16]
        yellow_db.append("\t.db " + ", ".join(str(b) for b in chunk))
    gauges = gauge_tiles()
    gauge_base = yellow_base + len(yellow_tiles)
    if gauge_base + len(gauges) > yellow_base + len(solid):
        raise ValueError("gauge tiles spill out of the sign-fade slots battle can reuse")
    # Tile 224 is Lyra's battle stand. The gauges have to stay below it.
    if gauge_base + len(gauges) > 224:
        raise ValueError("gauge tiles collide with the companion sprites at tile 224")
    if gauge_base + len(gauges) - 1 > 255:
        raise ValueError(f"gauge tiles at {gauge_base} do not fit a name byte")
    gauge_chr = b"".join(encode_4bpp(tile) for tile in gauges)
    gauge_db = []
    for start in range(0, len(gauge_chr), 16):
        chunk = gauge_chr[start:start + 16]
        gauge_db.append("\t.db " + ", ".join(str(b) for b in chunk))
    vram = 0x6000 + yellow_base * 16
    defines.append(f".define YELLOW_VRAM ${vram:04X}")
    defines.append(f".define GAUGE_LO {gauge_base}")
    defines.append(f".define GAUGE_VRAM ${vram + len(yellow_tiles) * 16:04X}")
    asm = "\n".join(
        defines
        + ["MenuGlyph:"]
        + rows
        + ["YellowGlyph:"]
        + yellow_rows
        + ["YellowChr:"]
        + yellow_db
        + ["YellowChrEnd:"]
        + ["GaugeChr:"]
        + gauge_db
        + ["GaugeChrEnd:"]
    ) + "\n"
    return chr_bytes, pal, asm, solid, GOLD_ROWS, BLUE_ROWS


def preview(path, tiles, gold_rows, blue_rows):
    """A sample sign, its four dissolve steps, and an empty battle menu."""
    text = ("Veyrhall Yard", "The old well is inside")
    width, height = 28, 4
    scale = 4
    stages = [tiles] + [[dither_tile(tile, threshold) for tile in tiles] for threshold in FADE_STEPS]
    field = (18, 28, 12)
    gap = (field[0] * 255 // 31, field[1] * 255 // 31, field[2] * 255 // 31)
    rgb = []
    for stage in stages:
        band = _window_rgb(stage, gold_rows, GOLD_SHADOW, text, width, height, field)
        if rgb:
            rgb.extend([gap] * width * 8 for _ in range(4))
        rgb.extend(band)
    rgb.extend([gap] * width * 8 for _ in range(8))
    rgb.extend(_window_rgb(tiles, blue_rows, BLUE_SHADOW, None, width, 8, field))
    _write_png(path, rgb, width * 8, scale)


def _window_rgb(tiles, row_colors, shadow, text, width, height, field):
    rgb = []
    for row in range(height):
        lookup = {
            CLEAR: field,
            DARK: (4, 4, 8),
            MID: (13, 13, 18),
            GRAY: (22, 22, 26),
            SHADOW: shadow,
            WHITE: (31, 31, 31),
        }
        for index, step in enumerate(row_colors[row]):
            lookup[1 + index] = step
        for sy in range(8):
            line = []
            for col in range(width):
                if row == 0:
                    tile = tiles[1 if col == 0 else 2 if col == width - 1 else 5]
                elif row == height - 1:
                    tile = tiles[3 if col == 0 else 4 if col == width - 1 else 6]
                elif col == 0:
                    tile = tiles[7]
                elif col == width - 1:
                    tile = tiles[8]
                elif not text:
                    tile = tiles[FRAME_ORDER.index("fill")]
                else:
                    line_text = text[row - 1]
                    char = line_text[col - 1] if col - 1 < len(line_text) else " "
                    tile = tiles[FRAME_ORDER.index("fill")] if char == " " else None
                    if tile is None:
                        tile = tiles[9 + CHARACTERS.index(char)]
                for sx in range(8):
                    red, green, blue = lookup[tile[sy * 8 + sx]]
                    line.append((red * 255 // 31, green * 255 // 31, blue * 255 // 31))
            rgb.append(line)
    return rgb


def _write_png(path, rgb, width, scale):
    big_w, big_h = width * scale, len(rgb) * scale
    raw = bytearray()
    for line in rgb:
        for _ in range(scale):
            raw.append(0)
            for r, g, b in line:
                raw.extend((r, g, b) * scale)
    import zlib
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", big_w, big_h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    path.write_bytes(png)
