#!/usr/bin/env python3
"""Pack Dragonkin's screen art into Super Nintendo tiles.

Same job as runner/tools/pack_screens.py: read the source PNGs, quantize
each to 255 colors plus transparent, and emit the bytes the program includes.

screens/parascene.png is the studio logo shown at boot. It is the same file
Runner uses.
screens/brokentoyz.png is the second splash, shown for the same time, then
the title screen.
screens/title_full_2.png is the wide game logo on the title screen.
screens/title-stack.png is the taller logo. It is converted and checked the
same way, and it is not linked into the ROM.

Runner's packer does not resize, because those PNGs are already display
size. The other masters are 1024 pixels wide, so this one scales them down
by an integer factor until the picture fits. The brokentoyz card is kept
inside a smaller box so the wordmark does not run to the edges of the
screen. It does not scale up. JPEG backgrounds
are opaque black; near-black pixels become transparent so they do not spend
palette colors. The studio PNG already has a real alpha channel and is left
alone.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack_logo as pl
import snes_rom

ROOT = Path(__file__).resolve().parents[1]
RUNNER_SCREENS = ROOT.parent / "runner" / "screens"
SCREENS = ROOT / "screens"
TITLE_SOURCE = SCREENS / "title_full_2.png"
SCREEN_W = pl.SCREEN_W
SCREEN_H = pl.SCREEN_H
# The banner has to leave room below it for PRESS START and the copyright.
TITLE_MAX_H = 120
# Full width makes the brokentoyz wordmark touch both sides of the 256-wide screen.
TOY_MAX_W = 176
TOY_MAX_H = 88
BLACK = 8
# Runner's cover is 320x240, with the prompt at y=176 and the copyright at
# y=220. This screen is 224 tall and sits centered in that card, 8 pixels down.
LOGO_Y = 44
PRESS_Y = 168
COPY_Y = 212
PRESS = "PRESS START"
SOON = "COMING SOON!"
# One blank tile for the mark, one blank tile of gap, then the message.
# That keeps "COMING SOON!" centered once the mark is drawn in front.
SOON_LINE = "  " + SOON
# Joypad bits in $4218, high bit first. The mark is one dim glyph.
PREFIX = (
    (0x8000, "A"),
    (0x4000, "X"),
    (0x2000, "L"),
    (0x1000, "R"),
    (0x0080, "B"),
    (0x0040, "Y"),
    (0x0020, "select"),
    (0x0010, "start"),
    (0x0008, "up"),
    (0x0004, "down"),
    (0x0002, "left"),
    (0x0001, "right"),
)
COPY = "(C) 2026 PARASCENE, BROKENTOYZ"
WHITE = (255, 255, 255)
DIM = (48, 40, 56)


def glyph(rows):
    if len(rows) != 8 or any(len(row) != 8 or set(row) - set(".#") for row in rows):
        raise SystemExit("a menu glyph is not 8x8")
    return tuple(int(row.replace("#", "1").replace(".", "0"), 2) for row in rows)


GLYPHS = {
    " ": glyph(["........"] * 8),
    ">": glyph([
        "........",
        ".##.....",
        "..##....",
        "...##...",
        "..##....",
        ".##.....",
        "........",
        "........",
    ]),
    "<": glyph([
        "........",
        ".....##.",
        "....##..",
        "...##...",
        "....##..",
        ".....##.",
        "........",
        "........",
    ]),
    "(": glyph([
        "..##....",
        ".##.....",
        "##......",
        "##......",
        "##......",
        ".##.....",
        "..##....",
        "........",
    ]),
    ")": glyph([
        "....##..",
        ".....##.",
        "......##",
        "......##",
        "......##",
        ".....##.",
        "....##..",
        "........",
    ]),
    "0": glyph([
        ".####...",
        "##..##..",
        "##.##...",
        "###.##..",
        "##..##..",
        "##..##..",
        ".####...",
        "........",
    ]),
    "2": glyph([
        ".####...",
        "##..##..",
        "....##..",
        "..###...",
        ".##.....",
        "##......",
        "######..",
        "........",
    ]),
    "6": glyph([
        "..###...",
        ".##.....",
        "##......",
        "#####...",
        "##..##..",
        "##..##..",
        ".####...",
        "........",
    ]),
    "A": glyph([
        ".####...",
        "##..##..",
        "##..##..",
        "######..",
        "##..##..",
        "##..##..",
        "##..##..",
        "........",
    ]),
    "C": glyph([
        ".####...",
        "##..##..",
        "##......",
        "##......",
        "##......",
        "##..##..",
        ".####...",
        "........",
    ]),
    "D": glyph([
        "####....",
        "##..##..",
        "##..##..",
        "##..##..",
        "##..##..",
        "##..##..",
        "####....",
        "........",
    ]),
    "G": glyph([
        ".#####..",
        "##......",
        "##......",
        "##.###..",
        "##..##..",
        "##..##..",
        ".#####..",
        "........",
    ]),
    "I": glyph([
        "..##....",
        "..##....",
        "..##....",
        "..##....",
        "..##....",
        "..##....",
        "..##....",
        "........",
    ]),
    "E": glyph([
        "######..",
        "##......",
        "##......",
        "#####...",
        "##......",
        "##......",
        "######..",
        "........",
    ]),
    "M": glyph([
        "##..##..",
        "######..",
        "######..",
        "##..##..",
        "##..##..",
        "##..##..",
        "##..##..",
        "........",
    ]),
    "N": glyph([
        "##..##..",
        "###.##..",
        "######..",
        "##.###..",
        "##..##..",
        "##..##..",
        "##..##..",
        "........",
    ]),
    "O": glyph([
        ".####...",
        "##..##..",
        "##..##..",
        "##..##..",
        "##..##..",
        "##..##..",
        ".####...",
        "........",
    ]),
    "P": glyph([
        "#####...",
        "##..##..",
        "##..##..",
        "#####...",
        "##......",
        "##......",
        "##......",
        "........",
    ]),
    "R": glyph([
        "#####...",
        "##..##..",
        "##..##..",
        "#####...",
        "##.##...",
        "##..##..",
        "##..##..",
        "........",
    ]),
    "S": glyph([
        ".#####..",
        "##......",
        "##......",
        ".####...",
        "....##..",
        "....##..",
        "#####...",
        "........",
    ]),
    "T": glyph([
        "######..",
        "..##....",
        "..##....",
        "..##....",
        "..##....",
        "..##....",
        "..##....",
        "........",
    ]),
    "Y": glyph([
        "##..##..",
        "##..##..",
        ".####...",
        "..##....",
        "..##....",
        "..##....",
        "..##....",
        "........",
    ]),
    "B": glyph([
        "#####...",
        "##..##..",
        "##..##..",
        "#####...",
        "##..##..",
        "##..##..",
        "#####...",
        "........",
    ]),
    "K": glyph([
        "##..##..",
        "##.##...",
        "####....",
        "###.....",
        "##.##...",
        "##..##..",
        "##..##..",
        "........",
    ]),
    "Z": glyph([
        "######..",
        "....##..",
        "...##...",
        "..##....",
        ".##.....",
        "##......",
        "######..",
        "........",
    ]),
    "X": glyph([
        "##..##..",
        ".##.##..",
        "..##....",
        "..##....",
        "..##....",
        ".##.##..",
        "##..##..",
        "........",
    ]),
    "L": glyph([
        "##......",
        "##......",
        "##......",
        "##......",
        "##......",
        "##......",
        "######..",
        "........",
    ]),
    "up": glyph([
        "..##....",
        ".####...",
        "######..",
        "..##....",
        "..##....",
        "..##....",
        "..##....",
        "........",
    ]),
    "down": glyph([
        "..##....",
        "..##....",
        "..##....",
        "..##....",
        "######..",
        ".####...",
        "..##....",
        "........",
    ]),
    "left": glyph([
        "....##..",
        "...##...",
        "..##....",
        "######..",
        "..##....",
        "...##...",
        "....##..",
        "........",
    ]),
    "right": glyph([
        ".##.....",
        "..##....",
        "...##...",
        ".######.",
        "...##...",
        "..##....",
        ".##.....",
        "........",
    ]),
    "start": glyph([
        "##......",
        "####....",
        "######..",
        "######..",
        "######..",
        "####....",
        "##......",
        "........",
    ]),
    "select": glyph([
        "........",
        ".#####..",
        "##...##.",
        "##...##.",
        "##...##.",
        ".#####..",
        "........",
        "........",
    ]),
    "!": glyph([
        "..##....",
        "..##....",
        "..##....",
        "..##....",
        "........",
        "..##....",
        "..##....",
        "........",
    ]),
    ",": glyph([
        "........",
        "........",
        "........",
        "........",
        "..##....",
        "..##....",
        "...##...",
        "..##....",
    ]),
}


def scale_to(pixels, width, height, max_w, max_h):
    """Integer nearest downsample. A picture that already fits is unchanged."""
    div = max(-(-width // max_w), -(-height // max_h), 1)
    out_w = width // div
    out_h = height // div
    if out_w < 1 or out_h < 1:
        raise SystemExit(f"scaled picture is {out_w}x{out_h}")
    sample = div // 2
    out = []
    for y in range(out_h):
        sy = y * div + sample
        row = sy * width
        for x in range(out_w):
            out.append(pixels[row + x * div + sample])
    return div, out_w, out_h, out


def scale_title(pixels, width, height, max_w, max_h):
    """Downsample the full-resolution title and trim only excess black width."""
    div = max(width // max_w, -(-height // max_h), 1)
    out_w = width // div
    out_h = height // div
    if out_w < 1 or out_h < 1:
        raise SystemExit(f"scaled title is {out_w}x{out_h}")
    sample = div // 2
    scaled = [pixels[(y * div + sample) * width + x * div + sample]
              for y in range(out_h) for x in range(out_w)]
    if out_w > max_w:
        left = (out_w - max_w) // 2
        scaled = [scaled[y * out_w + left:y * out_w + left + max_w]
                  for y in range(out_h)]
        scaled = [pixel for row in scaled for pixel in row]
        out_w = max_w
    if out_h > max_h:
        top = (out_h - max_h) // 2
        scaled = scaled[top * out_w:(top + max_h) * out_w]
        out_h = max_h
    return div, out_w, out_h, scaled


def load_title(path, max_w, max_h):
    width, height, pixels = pl.ps.read_png(path)
    div, width, height, pixels = scale_title(pixels, width, height, max_w, max_h)
    return div, width, height, *pl.quantize(knock_black(pixels), width, height)


def knock_black(pixels):
    out = []
    for r, g, b, a in pixels:
        if a < 128 or (r < BLACK and g < BLACK and b < BLACK):
            out.append((0, 0, 0, 0))
        else:
            out.append((r, g, b, a))
    return out


def load_art(path, max_w, max_h, knock):
    width, height, pixels = pl.ps.read_png(path)
    div, width, height, pixels = scale_to(pixels, width, height, max_w, max_h)
    if knock:
        pixels = knock_black(pixels)
    palette, indexed = pl.quantize(pixels, width, height)
    return div, width, height, palette, indexed


def place(indexed, width, height, top):
    if width > SCREEN_W or top < 0 or top + height > SCREEN_H:
        raise SystemExit(f"art {width}x{height} at y={top} does not fit the screen")
    left = (SCREEN_W - width) // 2
    frame = bytearray(SCREEN_W * SCREEN_H)
    for y in range(height):
        row = indexed[y * width:(y + 1) * width]
        at = (top + y) * SCREEN_W + left
        frame[at:at + width] = row
    return frame


def color_index(palette, color):
    for i, have in enumerate(palette):
        if have == color:
            return i + 1
    if len(palette) >= 255:
        raise SystemExit("title palette has no room for the start text")
    palette.append(color)
    return len(palette)


def stamp_text(frame, palette, text, y, color):
    """Draw one centered 8x8 line into the mode-3 picture."""
    if y < 0 or y + 8 > SCREEN_H:
        raise SystemExit(f"text at y={y} does not fit the screen")
    index = color_index(palette, color)
    x0 = (SCREEN_W - len(text) * 8) // 2
    for n, ch in enumerate(text):
        bits = GLYPHS.get(ch)
        if bits is None:
            raise SystemExit(f"start screen has no glyph for {ch!r}")
        for row, bitsrow in enumerate(bits):
            at = (y + row) * SCREEN_W + x0 + n * 8
            for col in range(8):
                if bitsrow & (0x80 >> col):
                    frame[at + col] = index


def untile(blob):
    pixels = [0] * 64
    for pair in range(4):
        base = pair * 16
        shift = pair * 2
        for y in range(8):
            low = blob[base + y * 2]
            high = blob[base + y * 2 + 1]
            for x in range(8):
                bit = 0x80 >> x
                if low & bit:
                    pixels[y * 8 + x] |= 1 << shift
                if high & bit:
                    pixels[y * 8 + x] |= 1 << (shift + 1)
    return pixels


def prompt_row(frame, tiles, y):
    """One tilemap row, appending any new 8bpp tiles the line needs."""
    if y % 8:
        raise SystemExit(f"prompt row y={y} is not on a tile")
    blobs = [tiles[i:i + 64] for i in range(0, len(tiles), 64)]
    lookup = {blob: index for index, blob in enumerate(blobs)}
    row = y // 8
    entries = bytearray(32 * 2)
    for col in range(32):
        cell = []
        for py in range(8):
            start = ((row * 8 + py) * SCREEN_W) + col * 8
            cell.extend(frame[start:start + 8])
        blob = pl.tile_bytes(cell)
        index = lookup.get(blob)
        if index is None:
            index = len(blobs)
            lookup[blob] = index
            blobs.append(blob)
        entries[col * 2] = index & 0xFF
        entries[col * 2 + 1] = (index >> 8) & 0xFF
        got = untile(blobs[index])
        if got != cell:
            raise SystemExit("prompt tile does not round-trip")
    return b"".join(blobs), bytes(entries)


def add_tile(tiles, cell):
    blobs = [tiles[i:i + 64] for i in range(0, len(tiles), 64)]
    lookup = {blob: index for index, blob in enumerate(blobs)}
    blob = pl.tile_bytes(cell)
    index = lookup.get(blob)
    if index is None:
        if untile(blob) != cell:
            raise SystemExit("prefix tile does not round-trip")
        index = len(blobs)
        blobs.append(blob)
    return b"".join(blobs), index


def glyph_cell(name, color_i):
    bits = GLYPHS.get(name)
    if bits is None:
        raise SystemExit(f"no glyph for {name}")
    cell = [0] * 64
    for row, bitsrow in enumerate(bits):
        for col in range(8):
            if bitsrow & (0x80 >> col):
                cell[row * 8 + col] = color_i
    return cell


def write_inc(path, chunks):
    """chunks is (marker, [(label, filename), ...]). Sizes are label differences."""
    lines = []
    for marker, parts in chunks:
        lines.append(f'\t.db "{marker}"')
        for label, _name in parts:
            lines.append(f"\t.dw {label}End-{label}")
        for label, name in parts:
            lines.append(f"{label}:")
            lines.append(f'\t.incbin "{name}"')
            lines.append(f"{label}End:")
    path.write_text("\n".join(lines) + "\n")


def pack_picture(indexed, width, height, palette, top, lines=()):
    palette = list(palette)
    screen = place(indexed, width, height, top)
    for text, y, color in lines:
        stamp_text(screen, palette, text, y, color)
    colors = pl.snes_colors(palette)
    tiles, tilemap = pl.pack_tiles(screen)
    pal = pl.cgram(palette)
    got = snes_rom.render_bg_from_parts(tiles, tilemap, pal)
    if got != pl.paint(screen, SCREEN_W, SCREEN_H, colors):
        raise SystemExit("packed tiles do not round-trip to the screen")
    return tiles, tilemap, pal, got, colors, palette


def main():
    if len(sys.argv) != 2:
        raise SystemExit("usage: pack_screens.py OUTPUT_DIR")
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)

    _div, bw, bh, boot_pal, boot_idx = load_art(
        RUNNER_SCREENS / "parascene.png", SCREEN_W, SCREEN_H, knock=False)
    boot_top = (SCREEN_H - bh) // 2
    boot_tiles, boot_map, boot_pal_raw, boot_rgb, _colors, _boot_pal = pack_picture(
        boot_idx, bw, bh, boot_pal, boot_top)
    (out / "logo.chr").write_bytes(boot_tiles)
    (out / "logo.map").write_bytes(boot_map)
    (out / "logo.pal").write_bytes(boot_pal_raw)
    write_inc(out / "logo.inc", [(
        "LOGOPACK",
        (
            ("LogoTiles", (out / "logo.chr").as_posix()),
            ("LogoMap", (out / "logo.map").as_posix()),
            ("LogoPal", (out / "logo.pal").as_posix()),
        ),
    )])
    pl.write_png(out / "expected.png", SCREEN_W, SCREEN_H, boot_rgb)
    print(f"parascene.png: {bw}x{bh}, {len(boot_pal)} colors, {len(boot_tiles) // 64} tiles")

    src_w, src_h, _pixels = pl.ps.read_png(SCREENS / "brokentoyz.png")
    div, yw, yh, toy_pal, toy_idx = load_art(
        SCREENS / "brokentoyz.png", TOY_MAX_W, TOY_MAX_H, knock=True)
    toy_tiles, toy_map, toy_pal_raw, toy_rgb, _colors, _toy_pal = pack_picture(
        toy_idx, yw, yh, toy_pal, (SCREEN_H - yh) // 2)
    (out / "toy.chr").write_bytes(toy_tiles)
    (out / "toy.map").write_bytes(toy_map)
    (out / "toy.pal").write_bytes(toy_pal_raw)
    write_inc(out / "toy.inc", [(
        "TOYSPACK",
        (
            ("ToyTiles", (out / "toy.chr").as_posix()),
            ("ToyMap", (out / "toy.map").as_posix()),
            ("ToyPal", (out / "toy.pal").as_posix()),
        ),
    )])
    pl.write_png(out / "toy-expected.png", SCREEN_W, SCREEN_H, toy_rgb)
    print(
        f"brokentoyz.png: {src_w}x{src_h} -> {yw}x{yh} (1/{div}), "
        f"{len(toy_pal)} colors, {len(toy_tiles) // 64} tiles")

    src_w, src_h, _pixels = pl.ps.read_png(TITLE_SOURCE)
    div, tw, th, title_pal, title_idx = load_title(
        TITLE_SOURCE, SCREEN_W, TITLE_MAX_H)
    if LOGO_Y + th > PRESS_Y:
        raise SystemExit("title logo overlaps PRESS START")
    title_tiles, title_map, title_pal_raw, title_rgb, _title_colors, used = pack_picture(
        title_idx, tw, th, title_pal, LOGO_Y,
        ((PRESS, PRESS_Y, WHITE), (COPY, COPY_Y, DIM)))
    row = PRESS_Y // 8
    press_row = title_map[row * 64:(row + 1) * 64]
    soon = bytearray(place(title_idx, tw, th, LOGO_Y))
    stamp_text(soon, used, COPY, COPY_Y, DIM)
    if len(SOON_LINE) * 8 > SCREEN_W or (SCREEN_W - len(SOON_LINE) * 8) % 16:
        raise SystemExit("COMING SOON line is not centered on a tile")
    mark_col = (SCREEN_W - len(SOON_LINE) * 8) // 16
    if mark_col != 9 or (PRESS_Y // 8) * 32 + mark_col != 0x02A9:
        raise SystemExit("COMING SOON mark is not at tilemap $02A9")
    stamp_text(soon, used, SOON_LINE, PRESS_Y, WHITE)
    title_tiles, soon_row = prompt_row(soon, title_tiles, PRESS_Y)
    if soon_row[mark_col * 2:mark_col * 2 + 2] != b"\x00\x00":
        raise SystemExit("COMING SOON mark tile is not blank")
    dim = color_index(used, DIM)
    prefix_words = []
    for _mask, name in PREFIX:
        title_tiles, index = add_tile(title_tiles, glyph_cell(name, dim))
        prefix_words.append(index)
    if len(title_tiles) > 0x6000:
        raise SystemExit("title tiles overlap the sprite characters")
    check = bytearray(place(title_idx, tw, th, LOGO_Y))
    stamp_text(check, used, PRESS, PRESS_Y, WHITE)
    stamp_text(check, used, COPY, COPY_Y, DIM)
    _tiles, packed_press = prompt_row(check, title_tiles, PRESS_Y)
    if packed_press != press_row:
        raise SystemExit("PRESS START row does not match the title map")
    (out / "title.chr").write_bytes(title_tiles)
    (out / "title.map").write_bytes(title_map)
    (out / "title.pal").write_bytes(title_pal_raw)
    (out / "press.row").write_bytes(press_row)
    (out / "soon.row").write_bytes(soon_row)

    pl.write_png(out / "title-expected.png", SCREEN_W, SCREEN_H, title_rgb)
    write_inc(out / "title.inc", [(
        "TITLPACK",
        (
            ("TitleTiles", (out / "title.chr").as_posix()),
            ("TitleMap", (out / "title.map").as_posix()),
            ("TitlePal", (out / "title.pal").as_posix()),
        ),
    )])
    with (out / "title.inc").open("a") as inc:
        inc.write(
            "PressRow:\n"
            f'\t.incbin "{(out / "press.row").as_posix()}"\n'
            "PressRowEnd:\n"
            "SoonRow:\n"
            f'\t.incbin "{(out / "soon.row").as_posix()}"\n'
            "SoonRowEnd:\n"
        )
    lines = ["ButtonMask:"]
    for mask, _name in PREFIX:
        lines.append(f"\t.dw ${mask:04X}")
    lines.append("ButtonMaskEnd:")
    lines.append("PrefixWord:")
    for index in prefix_words:
        lines.append(f"\t.dw ${index:04X}")
    (out / "prompt.inc").write_text("\n".join(lines) + "\n")
    # The card is the start screen, centered the way a 256x224 picture sits
    # in Runner's 320x240 frame. The side margins are the same black.
    cover = bytearray(pl.COVER_W * pl.COVER_H * 3)
    left = (pl.COVER_W - SCREEN_W) // 2
    top = (pl.COVER_H - SCREEN_H) // 2
    for y in range(SCREEN_H):
        src = y * SCREEN_W * 3
        dst = ((top + y) * pl.COVER_W + left) * 3
        cover[dst:dst + SCREEN_W * 3] = title_rgb[src:src + SCREEN_W * 3]
    pl.write_png(out / "cover.png", pl.COVER_W, pl.COVER_H, cover)
    print(
        f"title_full_2.png: {src_w}x{src_h} -> {tw}x{th} (1/{div}), "
        f"{len(title_pal)} colors, {len(title_tiles) // 64} tiles, "
        f"press y={PRESS_Y}")

    src_w, src_h, _pixels = pl.ps.read_png(SCREENS / "title-stack.png")
    div, sw, sh, stack_pal, stack_idx = load_art(
        SCREENS / "title-stack.png", SCREEN_W, SCREEN_H, knock=True)
    stack_tiles, stack_map, stack_pal_raw, stack_rgb, _colors, _stack_pal = pack_picture(
        stack_idx, sw, sh, stack_pal, (SCREEN_H - sh) // 2)
    (out / "stack.chr").write_bytes(stack_tiles)
    (out / "stack.map").write_bytes(stack_map)
    (out / "stack.pal").write_bytes(stack_pal_raw)
    pl.write_png(out / "stack-expected.png", SCREEN_W, SCREEN_H, stack_rgb)
    print(
        f"title-stack.png: {src_w}x{src_h} -> {sw}x{sh} (1/{div}), "
        f"{len(stack_pal)} colors, {len(stack_tiles) // 64} tiles")


if __name__ == "__main__":
    main()
