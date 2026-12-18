"""Validate entity references and emit ROM tables. No game rules execute here."""
import argparse
import json
from pathlib import Path

# Numeric IDs are persisted in diary v2. Append new recruits, never reorder.
ROSTER = ['kael', 'lyra', 'theron', 'mira', 'bram', 'nyx', 'oren', 'pella', 'rhydan', 'seris', 'tavi', 'vesper']
ACTIVE = ROSTER[:4]
ITEMS = ['potion', 'herb', 'ether']


def battle_formations(source, enemies, wild):
    """Validate reusable 8x8-grid layouts separately from encounter members."""
    path = source / 'battle-formations.json'
    document = json.loads(path.read_text(encoding='utf-8'))
    field = document.get('battlefield', {})
    bounds = (field.get('x'), field.get('y'), field.get('width'), field.get('height'))
    if any(type(value) is not int for value in bounds) or bounds[2] <= 0 or bounds[3] <= 0:
        raise ValueError('battle-formations: invalid battlefield bounds')
    # BG2 map rows 0-2 belong to the victory banner and rows 20-27 belong
    # to the battle menu. Enemy canvases are confined to rows 3-19.
    if (bounds[0] < 0 or bounds[1] < 24 or
            bounds[0] + bounds[2] > 256 or bounds[1] + bounds[3] > 160):
        raise ValueError('battle-formations: enemy field overlaps the reserved banner/menu regions')
    layouts = document.get('layouts')
    encounters = document.get('encounters')
    if not isinstance(layouts, list) or not layouts or not isinstance(encounters, list) or not encounters:
        raise ValueError('battle-formations: layouts and encounters are required')
    layout_by_id = {}
    for layout in layouts:
        layout_id = layout.get('id')
        positions = layout.get('positions')
        if not isinstance(layout_id, str) or layout_id in layout_by_id:
            raise ValueError(f'battle-formations: duplicate or invalid layout {layout_id}')
        if not isinstance(positions, list) or not 1 <= len(positions) <= 8:
            raise ValueError(f'{layout_id}: layout must contain 1..8 positions')
        for position in positions:
            if (not isinstance(position, list) or len(position) != 2 or
                    any(type(axis) is not int or not 0 <= axis <= 15 for axis in position)):
                raise ValueError(f'{layout_id}: positions use packed 4-bit 8px x/y coordinates')
        layout_by_id[layout_id] = positions
    species_ids = {enemy['id']: index + 1 for index, enemy in enumerate(wild)}
    encounter_ids = set()
    for encounter in encounters:
        encounter_id = encounter.get('id')
        if not isinstance(encounter_id, str) or encounter_id in encounter_ids:
            raise ValueError(f'battle-formations: duplicate or invalid encounter {encounter_id}')
        encounter_ids.add(encounter_id)
        layout_id = encounter.get('layout')
        positions = layout_by_id.get(layout_id)
        if positions is None:
            raise ValueError(f'{encounter_id}: unknown layout {layout_id}')
        types = encounter.get('types')
        if not isinstance(types, list) or not 1 <= len(types) <= 3:
            raise ValueError(f'{encounter_id}: encounters support 1..3 monster types')
        members = []
        seen_types = set()
        for group in types:
            enemy_id, count = group.get('enemy'), group.get('count')
            if enemy_id not in species_ids or type(count) is not int or not 1 <= count <= 8:
                raise ValueError(f'{encounter_id}: invalid monster type/count {enemy_id}/{count}')
            if enemy_id in seen_types:
                raise ValueError(f'{encounter_id}: combine repeated types in one count')
            seen_types.add(enemy_id)
            members.extend([enemy_id] * count)
        if len(members) > 8 or len(positions) < len(members):
            raise ValueError(f'{encounter_id}: layout/member count exceeds eight positions')
        rectangles = []
        for enemy_id, (grid_x, grid_y) in zip(members, positions):
            sprite = enemies[enemy_id].get('sprite')
            if not isinstance(sprite, dict):
                raise ValueError(f'{enemy_id}: sprite dimensions and anchors are required')
            width, height = sprite.get('width'), sprite.get('height')
            anchor = sprite.get('foot_anchor')
            if (type(width) is not int or type(height) is not int or
                    width < 8 or height < 8 or width > 96 or height > 96 or
                    width % 8 or height % 8 or
                    not isinstance(anchor, list) or len(anchor) != 2 or
                    any(type(value) is not int for value in anchor) or
                    not 0 <= anchor[0] < width or not 0 <= anchor[1] < height):
                raise ValueError(f'{enemy_id}: invalid 8px sprite canvas/foot anchor')
            # BG tilemaps position canvases on an 8px grid. Snap each frame's
            # pixel anchor down to its containing tile before deriving origin.
            x = grid_x * 8 - (anchor[0] // 8) * 8
            y = grid_y * 8 - (anchor[1] // 8) * 8
            if x < bounds[0] or y < bounds[1] or x + width > bounds[0] + bounds[2] or y + height > bounds[1] + bounds[3]:
                raise ValueError(f'{encounter_id}: {enemy_id} falls outside the battlefield')
            rect = (x, y, x + width, y + height)
            for other in rectangles:
                if rect[0] < other[2] and other[0] < rect[2] and rect[1] < other[3] and other[1] < rect[3]:
                    raise ValueError(f'{encounter_id}: layout {layout_id} overlaps enemy canvases')
            rectangles.append(rect)
        encounter['_members'] = members
    return layouts, encounters, species_ids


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
    # All battle enemies use enemies.png. Species IDs 1..N follow sheet order.
    wild = sorted((e for e in enemies.values() if 'sheet_cell' in e),
                  key=lambda e: e['sheet_cell'])
    if [e['sheet_cell'] for e in wild] != list(range(len(wild))) or len(wild) > 16:
        raise ValueError('enemies.png uses sequential cells 0 through 15')
    for e in wild:
        battle_name = e.get('battle_name', e['name'])
        if not 1 <= len(battle_name) <= 9 or not battle_name.isascii():
            raise ValueError(f"{e['id']}: battle name must fit nine ASCII characters")
        for key in ('hp', 'attack', 'speed'):
            if not isinstance(e.get(key), int) or not 1 <= e[key] <= 255:
                raise ValueError(f"{e['id']}: invalid {key}")
        if e['speed'] > 127:
            raise ValueError(f"{e['id']}: speed must fit a pair")
    layouts, encounters, species_ids = battle_formations(source, enemies, wild)
    wolf = enemies['briarwolf']
    for key in ('hp', 'attack', 'defense', 'speed'):
        table('Wood' + key.title(), [e[key] for e in [wolf, *wild]])
    enemy_ids = list(enemies)
    wood_name_labels = []
    wood_extra_names = []
    for slot_idx, e in enumerate([wolf, *wild]):
        battle_name = e.get('battle_name', e['name'])
        if battle_name == e['name']:
            wood_name_labels.append(f"EnemyName{enemy_ids.index(e['id'])}")
        else:
            label = f"WoodBattleName{slot_idx}"
            wood_name_labels.append(label)
            wood_extra_names.append(f"{label}:")
            wood_extra_names.append('\t.db ' + json.dumps(battle_name, ensure_ascii=True) + ', 0')
    lines.append('WoodNames:')
    lines.append('\t.dw ' + ', '.join(wood_name_labels))
    lines.extend(wood_extra_names)
    lines.append(f'.define BATTLE_FORMATION_COUNT {len(layouts)}')
    lines.append(f'.define BATTLE_ENCOUNTER_COUNT {len(encounters)}')
    lines.append('FormationLayoutPositions:')
    for layout in layouts:
        packed = [x | (y << 4) for x, y in layout['positions']]
        packed.extend([255] * (8 - len(packed)))
        lines.append('\t.db ' + ', '.join(map(str, packed)) + f' ; {layout["id"]}')
    lines.append('FormationEncounterLayout:')
    layout_ids = {layout['id']: index for index, layout in enumerate(layouts)}
    lines.append('\t.db ' + ', '.join(str(layout_ids[item['layout']]) for item in encounters))
    lines.append('FormationEncounterCount:')
    lines.append('\t.db ' + ', '.join(str(len(item['_members'])) for item in encounters))
    lines.append('FormationEncounterMembers:')
    for encounter in encounters:
        values = [species_ids[enemy_id] for enemy_id in encounter['_members']]
        values.extend([0] * (8 - len(values)))
        lines.append('\t.db ' + ', '.join(map(str, values)) + f' ; {encounter["id"]}')
    lines.append('.define BATTLE_MAX_ENEMY_TYPES 3')
    lines.append('FormationEncounterTypes:')
    for encounter in encounters:
        distinct = [species_ids[group['enemy']] for group in encounter['types']]
        distinct.extend([0] * (3 - len(distinct)))
        lines.append('\t.db ' + ', '.join(map(str, distinct)) + f' ; {encounter["id"]}')
    lines.append('FormationRandomPool:')
    # The battle core currently owns two enemy slots. Use its random table to
    # exercise singles and mixed formations within that supported capacity.
    random_ids = {'dew-moth', 'nut-imp', 'briar-pup', 'oak-shell',
                  'moth-and-imp', 'moth-and-pup', 'imp-and-shell', 'pup-and-shell'}
    random_pool = [index for index, item in enumerate(encounters)
                   if item['id'] in random_ids]
    if len(random_pool) != 8:
        raise ValueError('battle-formations: random pool must name eight encounters')
    lines.append('\t.db ' + ', '.join(map(str, random_pool)))
    wolf_encounters = [index for index, item in enumerate(encounters) if item['id'] == 'briarwolf']
    if len(wolf_encounters) != 1:
        raise ValueError('battle-formations: missing briarwolf encounter')
    lines.append(f'.define ENCOUNTER_BRIARWOLF {wolf_encounters[0]}')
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
