#!/usr/bin/env python3
"""Pack Dragonkin's screen art into Super Nintendo tiles.

Same job as runner/tools/pack_screens.py: read the source PNGs, quantize
each to 255 colors plus transparent, and emit the bytes the program includes.

screens/parascene.png is the studio logo shown at boot. It is the same file
Runner uses.
screens/brokentoyz.png is the second splash, shown for the same time, then
the title screen.
screens/title.png is the wide game logo on the title screen.
screens/title-stack.png is the taller logo. It is converted and checked the
same way, and it is not linked into the ROM.

Runner's packer does not resize, because those PNGs are already display
size. These masters are 1024 pixels wide, so this one scales down by an
integer factor until the picture fits. It does not scale up. JPEG backgrounds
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
SCREEN_W = pl.SCREEN_W
SCREEN_H = pl.SCREEN_H
# The banner has to leave room below it for PRESS START and the copyright.
TITLE_MAX_H = 120
BLACK = 8
# Runner's cover is 320x240, with the prompt at y=176 and the copyright at
# y=220. This screen is 224 tall and sits centered in that card, 8 pixels down.
LOGO_Y = 44
PRESS_Y = 168
COPY_Y = 212
PRESS = "PRESS START"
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
    return tiles, tilemap, pal, got, colors


def main():
    if len(sys.argv) != 2:
        raise SystemExit("usage: pack_screens.py OUTPUT_DIR")
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)

    _div, bw, bh, boot_pal, boot_idx = load_art(
        RUNNER_SCREENS / "parascene.png", SCREEN_W, SCREEN_H, knock=False)
    boot_top = (SCREEN_H - bh) // 2
    boot_tiles, boot_map, boot_pal_raw, boot_rgb, _colors = pack_picture(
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
        SCREENS / "brokentoyz.png", SCREEN_W, SCREEN_H, knock=True)
    toy_tiles, toy_map, toy_pal_raw, toy_rgb, _colors = pack_picture(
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

    src_w, src_h, _pixels = pl.ps.read_png(SCREENS / "title.png")
    div, tw, th, title_pal, title_idx = load_art(
        SCREENS / "title.png", SCREEN_W, TITLE_MAX_H, knock=True)
    if LOGO_Y + th > PRESS_Y:
        raise SystemExit("title logo overlaps PRESS START")
    title_tiles, title_map, title_pal_raw, title_rgb, _title_colors = pack_picture(
        title_idx, tw, th, title_pal, LOGO_Y,
        ((PRESS, PRESS_Y, WHITE), (COPY, COPY_Y, DIM)))
    if len(title_tiles) > 0x6000:
        raise SystemExit("title tiles overlap the sprite characters")
    (out / "title.chr").write_bytes(title_tiles)
    (out / "title.map").write_bytes(title_map)
    (out / "title.pal").write_bytes(title_pal_raw)

    pl.write_png(out / "title-expected.png", SCREEN_W, SCREEN_H, title_rgb)
    write_inc(out / "title.inc", [(
        "TITLPACK",
        (
            ("TitleTiles", (out / "title.chr").as_posix()),
            ("TitleMap", (out / "title.map").as_posix()),
            ("TitlePal", (out / "title.pal").as_posix()),
        ),
    )])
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
        f"title.png: {src_w}x{src_h} -> {tw}x{th} (1/{div}), "
        f"{len(title_pal)} colors, {len(title_tiles) // 64} tiles, "
        f"press y={PRESS_Y}")

    src_w, src_h, _pixels = pl.ps.read_png(SCREENS / "title-stack.png")
    div, sw, sh, stack_pal, stack_idx = load_art(
        SCREENS / "title-stack.png", SCREEN_W, SCREEN_H, knock=True)
    stack_tiles, stack_map, stack_pal_raw, stack_rgb, _colors = pack_picture(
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
