"""Menu frame and the m5x7 face used inside it.

Runner draws credits with Daniel Linssen's m5x7. The same outlines become
8x8 sprite tiles here: capitals, digits, and the punctuation signs already
use. Each tile is filled so a window row is one sprite deep. Four
sprite palettes share the metal and the white ink, and each one carries a
different fill, so the same tiles step down the gradient. The blue
block is kept for other dialogs. Signs use the gold block. Four extra
copies punch a 4x4 dither through every opaque pixel. Color 0 is
transparent, so the field shows through as a sign fades.
"""
from pathlib import Path
import struct

from fontTools.pens.recordingPen import RecordingPen
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]
FONT = ROOT / "web" / "brand" / "m5x7.ttf"

CLEAR = 0
FILL = 1
DARK = 8
MID = 9
GRAY = 10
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
}

INK = {" ": CLEAR, "D": DARK, "W": WHITE, "G": GRAY, "M": MID, "F": FILL}
FRAME_ORDER = ("fill", "tl", "tr", "bl", "br", "t", "b", "l", "r")
# Capitals, small letters, and digits. A descender's hook shares the shadow
# row, so g, j, p, q, and y still read inside the cell.
CHARACTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,-!?'"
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
    for row in rows:
        if len(row) != 8:
            raise ValueError(repr(row))
        tile.extend(INK[pixel] for pixel in row)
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


def paint_glyph(font, char):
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
    tile = [FILL] * 64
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
        tile[sy * 8 + sx] = WHITE
    for sx, sy in ink:
        tx, ty = sx + 1, sy + 1
        if tx < 8 and ty < 8 and (tx, ty) not in ink:
            tile[ty * 8 + tx] = SHADOW
    return tile


def palette(fill, shade, shadow):
    colors = [0] * 16
    colors[FILL] = snes_color(*fill)
    colors[2] = snes_color(*shade)
    colors[DARK] = snes_color(4, 4, 8)
    colors[MID] = snes_color(13, 13, 18)
    colors[GRAY] = snes_color(22, 22, 26)
    colors[SHADOW] = snes_color(*shadow)
    colors[14] = snes_color(31, 28, 8)
    colors[WHITE] = snes_color(31, 31, 31)
    return b"".join(struct.pack("<H", color) for color in colors)


# Blue is the battle-menu block. Gold is the outdoor signboard at tile 817:
# its flat face is (19, 13, 5), with a lighter cap and a darker lower edge.
THEMES = (
    {
        "fills": ((5, 5, 18), (3, 3, 14), (1, 1, 10), (0, 0, 7)),
        "shades": ((3, 3, 14), (1, 1, 11), (0, 0, 8), (0, 0, 5)),
        "shadow": (0, 0, 4),
    },
    {
        "fills": ((22, 15, 6), (19, 13, 5), (14, 9, 3), (9, 6, 2)),
        "shades": ((19, 13, 5), (14, 9, 3), (9, 6, 2), (5, 3, 1)),
        "shadow": (5, 3, 1),
    },
)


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
    for index, name in enumerate(FRAME_ORDER):
        if name == "fill":
            glyph[ord(" ")] = first_tile + index
    names = {name: first_tile + index for index, name in enumerate(FRAME_ORDER)}
    solid = list(tiles)
    for threshold in FADE_STEPS:
        tiles.extend(dither_tile(tile, threshold) for tile in solid)
    last = first_tile + len(tiles) - 1
    if last > 511:
        raise ValueError(f"menu tile {last} does not fit in a sprite name")
    # Blue first, then gold. A dialog picks one 128-byte block.
    pal = b"".join(
        palette(fill, shade, theme["shadow"])
        for theme in THEMES
        for fill, shade in zip(theme["fills"], theme["shades"])
    )
    fills = THEMES[1]["fills"]
    shadow = THEMES[1]["shadow"]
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
        f".define MENU_SET {len(solid)}",
    ]
    rows = []
    for start in range(0, 128, 16):
        rows.append("\t.db " + ", ".join(str(value) for value in glyph[start:start + 16]))
    asm = "\n".join(defines + ["MenuGlyph:"] + rows) + "\n"
    return chr_bytes, pal, asm, solid, fills, shadow


def preview(path, tiles, fills, shadow):
    """A sample sign and its four dissolve steps, blown up."""
    text = ("Veyrhall Yard", "The old well is west")
    width, height = 28, 4
    scale = 4
    stages = [tiles] + [ [dither_tile(tile, threshold) for tile in tiles] for threshold in FADE_STEPS ]
    field = (18, 28, 12)
    rgb = []
    for stage in stages:
        band = _window_rgb(stage, fills, shadow, text, width, height, field)
        if rgb:
            rgb.extend([(field[0] * 255 // 31, field[1] * 255 // 31, field[2] * 255 // 31)] * width * 8 for _ in range(4))
        rgb.extend(band)
    _write_png(path, rgb, width * 8, scale)


def _window_rgb(tiles, fills, shadow, text, width, height, field):
    rgb = []
    for row in range(height):
        fill = fills[row]
        shade = tuple(max(0, channel - 2) for channel in fill)
        lookup = {
            CLEAR: field,
            FILL: fill,
            2: shade,
            DARK: (4, 4, 8),
            MID: (13, 13, 18),
            GRAY: (22, 22, 26),
            SHADOW: shadow,
            WHITE: (31, 31, 31),
        }
        for sy in range(8):
            line = []
            for col in range(width):
                if row == 0:
                    tile = tiles[1 if col == 0 else 2 if col == width - 1 else 5]
                elif row == 3:
                    tile = tiles[3 if col == 0 else 4 if col == width - 1 else 6]
                elif col == 0:
                    tile = tiles[7]
                elif col == width - 1:
                    tile = tiles[8]
                else:
                    line_text = text[row - 1]
                    char = line_text[col - 1] if col - 1 < len(line_text) else " "
                    tile = tiles[FRAME_ORDER.index("fill")] if char == " " else None
                    if tile is None:
                        tile = tiles[9 + CHARACTERS.index(char)]
                for sx in range(8):
                    r, g, b = lookup[tile[sy * 8 + sx]]
                    line.append((r * 255 // 31, g * 255 // 31, b * 255 // 31))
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
