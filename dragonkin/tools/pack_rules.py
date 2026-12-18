"""Validate entity references and emit ROM tables. No game rules execute here."""
import argparse
import json
from pathlib import Path

# Numeric IDs are persisted in diary v2. Append new recruits, never reorder.
ROSTER = ['kael', 'lyra', 'theron', 'mira', 'bram', 'nyx', 'oren', 'pella', 'rhydan', 'seris', 'tavi', 'vesper']
ACTIVE = ROSTER[:4]
ITEMS = ['potion', 'herb', 'ether']


def load(folder):
    result = {}
    for path in sorted(folder.glob('*.json')):
        row = json.loads(path.read_text(encoding='utf-8'))
        if row['id'] != path.stem or row['id'] in result:
            raise ValueError(f'{path}: duplicate or mismatched id')
        result[row['id']] = row
    if not result:
        raise ValueError(f'{folder}: no entities')
    return result


def pack(source, output):
    characters, equipment, items, enemies = [load(source / kind) for kind in
                                           ['characters', 'equipment', 'items', 'enemies']]
    gems = load(source / 'gems')
    materials = load(source / 'materials')
    rules = load(source / 'rules')['advancement']
    profiles = rules.get('profiles')
    if not isinstance(profiles, dict) or not profiles:
        raise ValueError('advancement: profiles required')
    for name, step in profiles.items():
        if not isinstance(name, str) or not name.replace('-', '').isalpha() or not isinstance(step, int) or not 1 <= step <= 255:
            raise ValueError(f'advancement: invalid profile {name}')
    for char in characters.values():
        if not 1 <= char['level'] <= 255 or not 0 <= char['hp'] <= char['max_hp'] <= 65535 or not 0 <= char['mp'] <= char['max_mp'] <= 255:
            raise ValueError(f"{char['id']}: invalid starting party record")
        if char.get('growth') not in profiles:
            raise ValueError(f"{char['id']}: unknown growth profile {char.get('growth')}")
        for slot in ['weapon', 'armor']:
            piece = equipment.get(char[slot])
            if piece is None or piece['kind'] != slot or char['id'] not in piece['usable_by']:
                raise ValueError(f"{char['id']}: invalid {slot} reference {char[slot]}")
    for piece in equipment.values():
        for owner in piece['usable_by']:
            if owner not in characters:
                raise ValueError(f"{piece['id']}: unknown character {owner}")
        if len(piece['sockets']) != piece['socket_count']:
            raise ValueError(f"{piece['id']}: socket count mismatch")
        for socket in piece['sockets']:
            if socket and socket['gem'] not in gems:
                raise ValueError(f"{piece['id']}: unknown gem {socket['gem']}")
        for material in (piece['craft_cost'] or {}):
            if material not in materials:
                raise ValueError(f"{piece['id']}: unknown material {material}")
    for gem in gems.values():
        for ingredient in gem.get('ingredients', []):
            if ingredient not in gems:
                raise ValueError(f"{gem['id']}: unknown gem {ingredient}")
    for item in items.values():
        if item['resource'] not in ['hp', 'mp']:
            raise ValueError(f"{item['id']}: invalid item resource")
        if item['field_amount'] != item['battle_amount'] or item['can_revive']:
            raise ValueError(f"{item['id']}: unsupported item effect")
    if set(characters) != set(ROSTER):
        raise ValueError('Character list must match the saved roster IDs')
    ordered = ROSTER
    gear = [None] + list(equipment.values())
    ids = {piece['id']: i for i, piece in enumerate(gear) if piece}
    lines = ['; Generated from data/*.json by pack_rules.py. Do not edit.']

    for i, name in enumerate(ordered):
        lines.append(f'.define HERO_{name.upper()} {i}')
    lines.append(f'.define HERO_COUNT {len(ordered)}')

    def table(name, values, word=False):
        values = list(values)
        maximum = 65535 if word else 255
        if any(not isinstance(v, int) or not 0 <= v <= maximum for v in values):
            raise ValueError(f'{name}: values must fit {16 if word else 8} bits')
        lines.extend([name + ':', '\t' + ('.dw ' if word else '.db ') + ', '.join(map(str, values))])

    for key in ['hp', 'max_hp', 'mp', 'max_mp', 'attack', 'defense', 'level', 'experience']:
        table('Initial_' + key, [characters[id][key] for id in ordered], key in ['hp', 'max_hp', 'experience'])
    for name, step in profiles.items():
        lines.append(f'.define GROWTH_{name.replace("-", "_").upper()} {step}')
    table('GrowthStep', [profiles[characters[id]['growth']] for id in ordered])
    for slot in ['weapon', 'armor']:
        table('Initial_' + slot, [ids[characters[id][slot]] for id in ordered])
    for id, index in ids.items():
        lines.append(f'.define EQUIP_{id.replace("-", "_").upper()} {index}')
    table('EquipmentKind', [0 if p is None else (1 if p['kind'] == 'weapon' else 2) for p in gear])
    table('EquipmentBonus', [0 if p is None else p.get('attack', p.get('defense')) for p in gear])
    table('EquipmentMight', [0 if p is None else sum(2 * s['level'] for s in p['sockets'] if s and s['gem'] == 'might') for p in gear])
    table('EquipmentAllowed', [0 if p is None else sum(1 << i for i, id in enumerate(ROSTER[:5]) if id in p['usable_by']) for p in gear])
    lines.append(f'.define EQUIPMENT_COUNT {len(gear)}')
    table('ItemAmount', [items[id]['field_amount'] for id in ITEMS])
    table('ItemResource', [int(items[id]['resource'] == 'mp') for id in ITEMS])
    table('InitialItems', [items[id]['starting_count'] for id in ITEMS])
    for name, value in rules.items():
        if name in ('id', 'profiles'):
            continue
        if not isinstance(value, int):
            raise ValueError(f'advancement: {name} must be an integer')
        lines.append(f'.define RULE_{name.upper()} {value}')
    wolf = enemies['briarwolf']
    for key in ['hp', 'attack', 'defense', 'speed']:
        if not isinstance(wolf[key], int):
            raise ValueError(f'briarwolf: missing {key}')
        lines.append(f'.define BRIARWOLF_{key.upper()} {wolf[key]}')
    for key in ['hp', 'attack', 'defense', 'speed']:
        table('Enemy_' + key, [e[key] if e[key] is not None else 0 for e in enemies.values()], key == 'hp')
    table('EnemySpeedKnown', [int(e['speed'] is not None) for e in enemies.values()])
    # Names stay packed alongside their numeric ids for Status and later screens.
    for group, rows in [('Character', [characters[id] for id in ordered]), ('Equipment', gear), ('Enemy', list(enemies.values())), ('Item', [items[id] for id in ITEMS])]:
        lines.append(group + 'NameTable:')
        lines.append('\t.dw ' + ', '.join(f'{group}Name{i}' for i in range(len(rows))))
        for i, row in enumerate(rows):
            lines.extend([f'{group}Name{i}:', '\t.db ' + json.dumps(row['name'] if row else 'None', ensure_ascii=True) + ', 0'])
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text('\n'.join(lines) + '\n', encoding='utf-8')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    try:
        pack(args.source, args.output)
    except (ValueError, KeyError) as error:
        parser.exit(1, f'Invalid game data: {error}\n')
