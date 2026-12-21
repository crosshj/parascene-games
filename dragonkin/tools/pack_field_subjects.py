"""Compile named 16x16 field subjects for one shared SNES OBJ slot."""
import re
import struct

from PIL import Image
from pack_field_assets import _planar_tile


def encode(path, palette):
    with Image.open(path) as image:
        if image.size != (16, 16):
            raise ValueError(f'{path}: expected a 16x16 sprite')
        rgba = list(image.convert('RGBA').getdata())
    if not any(a >= 128 for *_, a in rgba):
        raise ValueError(f'{path}: empty sprite')
    # Index zero is transparent even when the nearest visible color is black.
    pixels = [0 if a < 128 else min(range(1, 16), key=lambda i:
              sum((v-c)**2 for v, c in zip((r,g,b), palette[i])))
              for r,g,b,a in rgba]
    return b''.join(_planar_tile([pixels[start + y*16 + x]
                                  for y in range(8) for x in range(8)])
                    for start in (0, 8, 128, 136))


def compile_subjects(entries, folder, palette_bytes):
    palette = [tuple((word >> shift & 31)*8 for shift in (0, 5, 10))
               for word, in struct.iter_unpack('<H', palette_bytes)]
    if len(palette) != 16:
        raise ValueError('expected one SNES OBJ palette')
    tiles, bindings = {}, {}
    for entry in entries:
        fields = [k for k in ('actor', 'object', 'terrain') if k in entry]
        if not fields:
            if entry.get('at'):
                raise ValueError(f"{entry['id']}: missing field subject")
            continue
        if len(fields) != 1 or not entry.get('at'):
            raise ValueError(f"{entry['id']}: expected one subject at a location")
        kind = fields[0]
        name = entry[kind]
        if not re.fullmatch('[a-z0-9]+(-[a-z0-9]+)*', name):
            raise ValueError(f'invalid field subject {name!r}')
        if kind == 'terrain':
            continue
        data = encode(folder / (name+'.png'), palette)
        label = tiles.setdefault(data, f'FieldSubject{len(tiles)}')
        bindings[entry['id']] = (label, int(kind == 'actor'))
    lines = []
    for data, label in tiles.items():
        lines.append(label + ':')
        for offset in range(0, 128, 16):
            lines.append('\t.db ' + ','.join(map(str, data[offset:offset+16])))
    return bindings, '\n'.join(lines) + '\n'
