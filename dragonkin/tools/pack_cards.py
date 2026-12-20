"""Compile named story sequences into calls to the shared Mode 3 renderer."""
import json
import re
import sys
import textwrap
from pathlib import Path


def compile_card(card, defaults):
    options = {**defaults, **card}
    extra = options.keys() - {'heading', 'text', 'hold', 'fade', 'pause', 'width', 'spacing'}
    if extra:
        raise ValueError(f'unknown options {extra}')
    width = options.get('width', 28)
    spacing = options.get('spacing', 3)
    if not all(type(n) is int for n in (width, spacing)) or not (1 <= width <= 30 and 1 <= spacing <= 6):
        raise ValueError('width must be 1..30 and spacing 1..6')
    heading = options.get('heading')
    lines = []
    for paragraph in options['text'].splitlines():
        lines.extend(textwrap.wrap(paragraph, width, break_long_words=False, break_on_hyphens=False))
    height = (len(lines) - 1) * spacing + (4 if heading else 0)
    if not lines or height > 24:
        raise ValueError('empty or oversized card')
    row = (27 - height) // 2
    output = []

    def line(value, ink, position):
        if len(value) > width or not re.fullmatch(r"[A-Za-z0-9 .,!?'/>-]+", value):
            raise ValueError(f'unsupported glyph or line too long in {value!r}')
        output.append(f'\tCardLine {position}, CARD_{ink}, "{value}"')

    if heading:
        line(heading, 'MUTED', row)
        row += 4
    for value in lines:
        line(value, 'WHITE', row)
        row += spacing
    hold = round(options.get('hold', max(3, 1 + len(options['text'].split()) * 0.38)) * 60)
    step = round(options.get('fade', 0.5) * 60 / 16)
    pause = round(options.get('pause', 0.4) * 60)
    if not (1 <= hold <= 65535 and 1 <= step <= 255 and 1 <= pause <= 255):
        raise ValueError('hold, fade or pause outside frame counter range')
    return output + [f'\tPlayCard {hold}, {step}, {pause}']


def compile_sequences(data):
    output = []
    for name, cards in data['sequences'].items():
        if not re.fullmatch('[A-Za-z][A-Za-z0-9_]*', name) or not cards:
            raise ValueError(f'invalid or empty sequence {name!r}')
        output.extend([f'Cards_{name}:', '\t.accu 8', '\t.index 8', '\tjsr BeginCards'])
        for index, card in enumerate(cards):
            if index:
                output.append('\tjsr ClearCard')
            try:
                output.extend(compile_card(card, data.get('defaults', {})))
            except (ValueError, KeyError, TypeError) as error:
                raise ValueError(f'{name} card {index + 1}: {error}') from error
        output.append('\tjmp EndCards')
    return '\n'.join(output) + '\n'


if __name__ == '__main__':
    Path(sys.argv[2]).write_text(compile_sequences(json.loads(Path(sys.argv[1]).read_text())))
