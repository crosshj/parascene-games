"""Validate entity references and emit ROM tables. No game rules execute here."""
import argparse
import json
from pathlib import Path

# Numeric IDs are persisted in diary v2. Append new recruits, never reorder.
ROSTER = ['kael', 'lyra', 'theron', 'mira', 'bram', 'nyx', 'oren', 'pella', 'rhydan', 'seris', 'tavi', 'vesper']
ACTIVE = ROSTER[:4]
ITEMS = ['potion', 'herb', 'ether']


SIZE_ORDER = ('tiny', 'small', 'medium', 'large', 'huge', 'giant', 'titan', 'colossus')
DEFAULT_SIZE_CLASSES = {
    'tiny': {'width': 24, 'height': 24, 'foot_anchor': [12, 23]},
    'small': {'width': 32, 'height': 32, 'foot_anchor': [16, 31]},
    'medium': {'width': 48, 'height': 48, 'foot_anchor': [24, 47]},
    'large': {'width': 56, 'height': 48, 'foot_anchor': [28, 47]},
    'huge': {'width': 64, 'height': 48, 'foot_anchor': [32, 47]},
    'giant': {'width': 64, 'height': 64, 'foot_anchor': [32, 63]},
    'titan': {'width': 80, 'height': 64, 'foot_anchor': [40, 63]},
    'colossus': {'width': 80, 'height': 80, 'foot_anchor': [40, 79]},
}


def enemy_size_class(width, height, size_classes=DEFAULT_SIZE_CLASSES):
    """Return the smallest size class whose box fits width x height."""
    for name in SIZE_ORDER:
        spec = size_classes[name]
        if width <= spec['width'] and height <= spec['height']:
            return name
    raise ValueError(f'sprite {width}x{height} exceeds largest size class')


def _box_rect(grid_x, grid_y, width, height, anchor):
    x = grid_x * 8 - (anchor[0] // 8) * 8
    y = grid_y * 8 - (anchor[1] // 8) * 8
    return (x, y, x + width, y + height)


def _overlaps(a, b):
    return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]


def validate_formations(document, enemies, wild):
    """Validate enemy-agnostic size-class layouts and match encounter members."""
    if not isinstance(document, dict):
        raise ValueError('battle-formations: expected a JSON object')
    field = document.get('battlefield', {})
    bounds = (field.get('x'), field.get('y'), field.get('width'), field.get('height'))
    if any(type(value) is not int for value in bounds) or bounds[2] <= 0 or bounds[3] <= 0:
        raise ValueError('battle-formations: invalid battlefield bounds')
    # BG2 map rows 0-2 belong to the victory banner, rows 20-27 belong to the
    # battle menu, and row 19 (y=152..159) stays clear as a bottom margin.
    if (bounds[0] < 0 or bounds[1] < 24 or
            bounds[0] + bounds[2] > 256 or bounds[1] + bounds[3] > 152):
        raise ValueError('battle-formations: enemy field overlaps reserved banner, menu, or bottom margin')
    size_classes = document.get('size_classes', DEFAULT_SIZE_CLASSES)
    if not isinstance(size_classes, dict) or any(name not in size_classes for name in SIZE_ORDER):
        raise ValueError('battle-formations: size_classes must define ' + ', '.join(SIZE_ORDER))
    for name in SIZE_ORDER:
        spec = size_classes[name]
        w, h, anchor = spec.get('width'), spec.get('height'), spec.get('foot_anchor')
        if (type(w) is not int or type(h) is not int or w < 8 or h < 8 or w % 8 or h % 8 or
                not isinstance(anchor, list) or len(anchor) != 2 or
                any(type(v) is not int for v in anchor) or not 0 <= anchor[0] < w or not 0 <= anchor[1] < h):
            raise ValueError(f'battle-formations: invalid size class {name}')
    rank = {name: index for index, name in enumerate(SIZE_ORDER)}
    layouts = document.get('layouts')
    encounters = document.get('encounters')
    if not isinstance(layouts, list) or not layouts or not isinstance(encounters, list) or not encounters:
        raise ValueError('battle-formations: layouts and encounters are required')
    layout_by_id = {}
    for layout in layouts:
        layout_id = layout.get('id')
        slots = layout.get('slots')
        if not isinstance(layout_id, str) or not layout_id.strip() or layout_id in layout_by_id:
            raise ValueError(f'battle-formations: duplicate or invalid layout {layout_id}')
        if not isinstance(slots, list) or not 1 <= len(slots) <= 8:
            raise ValueError(f'{layout_id}: layout must contain 1..8 slots')
        slot_rects = []
        for idx, slot in enumerate(slots):
            if not isinstance(slot, dict):
                raise ValueError(f'{layout_id}: slot {idx + 1} must be an object with x, y, size')
            gx, gy, size = slot.get('x'), slot.get('y'), slot.get('size')
            if (type(gx) is not int or type(gy) is not int or
                    not 0 <= gx <= 31 or not 0 <= gy <= 27):
                raise ValueError(f'{layout_id}: slot {idx + 1} needs 8px grid coordinates (x 0..31, y 0..27)')
            if size not in rank:
                raise ValueError(f'{layout_id}: slot {idx + 1} has unknown size class {size}')
            spec = size_classes[size]
            rect = _box_rect(gx, gy, spec['width'], spec['height'], spec['foot_anchor'])
            if rect[0] < bounds[0] or rect[1] < bounds[1] or rect[2] > bounds[0] + bounds[2] or rect[3] > bounds[1] + bounds[3]:
                raise ValueError(f'{layout_id}: slot {idx + 1} ({size}) falls outside the battlefield')
            for other_idx, other in enumerate(slot_rects):
                if _overlaps(rect, other):
                    raise ValueError(f'{layout_id}: slot {idx + 1} overlaps slot {other_idx + 1}')
            slot_rects.append(rect)
        layout_by_id[layout_id] = slots
    species_ids = {enemy['id']: index + 1 for index, enemy in enumerate(wild)}
    enemy_ranks = {}
    for enemy in wild:
        sprite = enemy.get('sprite')
        if not isinstance(sprite, dict):
            raise ValueError(f"{enemy['id']}: sprite dimensions and anchors are required")
        w, h, anchor = sprite.get('width'), sprite.get('height'), sprite.get('foot_anchor')
        if (type(w) is not int or type(h) is not int or
                w < 8 or h < 8 or w > 96 or h > 96 or w % 8 or h % 8 or
                not isinstance(anchor, list) or len(anchor) != 2 or
                any(type(v) is not int for v in anchor) or not 0 <= anchor[0] < w or not 0 <= anchor[1] < h):
            raise ValueError(f"{enemy['id']}: invalid 8px sprite canvas/foot anchor")
        enemy_ranks[enemy['id']] = rank[enemy_size_class(w, h, size_classes)]
    encounter_ids = set()
    for encounter in encounters:
        encounter_id = encounter.get('id')
        if not isinstance(encounter_id, str) or not encounter_id.strip() or encounter_id in encounter_ids:
            raise ValueError(f'battle-formations: duplicate or invalid encounter {encounter_id}')
        encounter_ids.add(encounter_id)
        layout_id = encounter.get('layout')
        slots = layout_by_id.get(layout_id)
        if slots is None:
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
        if len(members) != len(slots):
            raise ValueError(f'{encounter_id}: has {len(members)} enemies but layout {layout_id} has {len(slots)} slots')
        # Match largest enemies into the largest, backmost (leftmost) slots.
        sorted_members = sorted(members, key=lambda eid: (-enemy_ranks[eid], eid))
        sorted_slots = sorted(range(len(slots)), key=lambda i: (-rank[slots[i]['size']], slots[i]['x'], slots[i]['y']))
        assigned = [None] * len(slots)
        for enemy_id, slot_idx in zip(sorted_members, sorted_slots):
            slot = slots[slot_idx]
            if enemy_ranks[enemy_id] > rank[slot['size']]:
                ename = SIZE_ORDER[enemy_ranks[enemy_id]]
                raise ValueError(f'{encounter_id}: {enemy_id} ({ename}) does not fit {slot["size"]} slot {slot_idx + 1} in {layout_id}')
            assigned[slot_idx] = enemy_id
        rectangles = []
        for enemy_id, slot in zip(assigned, slots):
            sprite = enemies[enemy_id]['sprite']
            rect = _box_rect(slot['x'], slot['y'], sprite['width'], sprite['height'], sprite['foot_anchor'])
            if rect[0] < bounds[0] or rect[1] < bounds[1] or rect[2] > bounds[0] + bounds[2] or rect[3] > bounds[1] + bounds[3]:
                raise ValueError(f'{encounter_id}: {enemy_id} falls outside the battlefield')
            for other in rectangles:
                if _overlaps(rect, other):
                    raise ValueError(f'{encounter_id}: layout {layout_id} overlaps enemy canvases')
            rectangles.append(rect)
        encounter['_members'] = assigned
    return layouts, encounters, species_ids, document


def battle_formations(source, enemies, wild):
    path = source / 'battle-formations.json'
    document = json.loads(path.read_text(encoding='utf-8'))
    return validate_formations(document, enemies, wild)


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
    if [e['sheet_cell'] for e in wild] != list(range(len(wild))) or len(wild) > 64:
        raise ValueError('one enemy per sheet cell; cells must be sequential from zero')
    for e in wild:
        battle_name = e.get('battle_name', e['name'])
        if not 1 <= len(battle_name) <= 9 or not battle_name.isascii():
            raise ValueError(f"{e['id']}: battle name must fit nine ASCII characters")
        for key in ('hp', 'attack', 'speed'):
            if not isinstance(e.get(key), int) or not 1 <= e[key] <= 255:
                raise ValueError(f"{e['id']}: invalid {key}")
        if e['speed'] > 127:
            raise ValueError(f"{e['id']}: speed must fit a pair")
        for key in ('experience', 'crowns'):
            val = e.get(key)
            if type(val) is not int or not 0 <= val <= 65535:
                raise ValueError(f"{e['id']}: invalid {key}")
    layouts, encounters, species_ids, formation_doc = battle_formations(source, enemies, wild)
    wolf = enemies['briarwolf']
    for key in ('hp', 'attack', 'defense', 'speed'):
        table('Wood' + key.title(), [e[key] for e in [wolf, *wild]])
    table('WoodExperience', [e['experience'] for e in [wolf, *wild]], word=True)
    table('WoodCrowns', [e['crowns'] for e in [wolf, *wild]], word=True)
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
    lines.append('FormationLayoutPosX:')
    for layout in layouts:
        xs = [slot['x'] for slot in layout['slots']]
        xs.extend([255] * (8 - len(xs)))
        lines.append('\t.db ' + ', '.join(map(str, xs)) + f' ; {layout["id"]}')
    lines.append('FormationLayoutPosY:')
    for layout in layouts:
        ys = [slot['y'] for slot in layout['slots']]
        ys.extend([255] * (8 - len(ys)))
        lines.append('\t.db ' + ', '.join(map(str, ys)) + f' ; {layout["id"]}')
    lines.append('FormationEncounterLayout:')
    layout_ids = {layout['id']: index for index, layout in enumerate(layouts)}
    lines.append('\t.db ' + ', '.join(str(layout_ids[item['layout']]) for item in encounters))
    lines.append('FormationEncounterCount:')
    lines.append('\t.db ' + ', '.join(str(len(item['_members'])) for item in encounters))
    # A solo story fight may use a different HP budget from a roaming squad.
    for item in encounters:
        if 'solo_hp' in item and (len(item['_members']) != 1 or
                                  type(item['solo_hp']) is not int or not 1 <= item['solo_hp'] <= 255):
            raise ValueError(f"{item['id']}: solo_hp requires one enemy and 1..255 HP")
    lines.append('FormationSoloHp:')
    lines.append('\t.db ' + ', '.join(str(item.get('solo_hp', 0)) for item in encounters))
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
    index_by_id = {item['id']: index for index, item in enumerate(encounters)}
    pool_ids = formation_doc.get('random_pool')
    if pool_ids is None:
        pool_ids = [
            'dew-moth', 'nut-imp', 'briar-pup', 'oak-shell',
            'moth-and-imp', 'moth-and-pup', 'imp-and-shell', 'pup-and-shell',
        ]
    pools = formation_doc.get('random_pools')
    if pools is None:
        pools = [pool_ids] * 16
    if not isinstance(pools, list) or len(pools) != 16:
        raise ValueError('battle-formations: random_pools must contain 16 map pools')
    random_pool = []
    pool_counts = []
    pool_offsets = []
    for map_id, pool in enumerate(pools):
        if not isinstance(pool, list) or not 1 <= len(pool) <= 255:
            raise ValueError(f'battle-formations: random_pools[{map_id}] must contain 1..255 encounters')
        pool_offsets.append(len(random_pool))
        pool_counts.append(len(pool))
        for eid in pool:
            if not isinstance(eid, str) or eid not in index_by_id:
                raise ValueError(f'battle-formations: unknown random_pools[{map_id}] encounter {eid}')
            random_pool.append(index_by_id[eid])
        if len(random_pool) > 255:
            raise ValueError('battle-formations: concatenated random pools exceed 255 encounters')
    lines.append(f'.define FORMATION_RANDOM_COUNT {pool_counts[0]}')
    lines.append('.define FORMATION_MAP_COUNT 16')
    lines.append('FormationPoolCount:')
    lines.append('\t.db ' + ', '.join(map(str, pool_counts)))
    lines.append('FormationPoolOffset:')
    lines.append('\t.db ' + ', '.join(map(str, pool_offsets)))
    lines.append('FormationRandomPool:')
    lines.append('\t.db ' + ', '.join(map(str, random_pool)))
    sites = formation_doc.get('boss_sites', [])
    if not isinstance(sites, list) or len(sites) > 32:
        raise ValueError('battle-formations: boss_sites must be a list of at most 32 fights')
    site_maps, site_xs, site_ys, site_enc = [], [], [], []
    for site in sites:
        if not isinstance(site, dict):
            raise ValueError('battle-formations: boss site must be an object')
        encounter = site.get('encounter')
        if encounter not in index_by_id:
            raise ValueError(f'battle-formations: unknown boss encounter {encounter}')
        for key, bucket, limit in (('map', site_maps, 15), ('x', site_xs, 63), ('y', site_ys, 63)):
            value = site.get(key)
            if type(value) is not int or not 0 <= value <= limit:
                raise ValueError(f'battle-formations: invalid boss site {key}')
            bucket.append(value)
        site_enc.append(index_by_id[encounter])
    lines.append(f'.define BOSS_SITE_COUNT {len(sites)}')
    lines.append('BossSiteCount:')
    lines.append(f'\t.db {len(sites)}')
    lines.append('BossSiteMap:')
    lines.append('\t.db ' + (', '.join(map(str, site_maps)) if site_maps else '0'))
    lines.append('BossSiteX:')
    lines.append('\t.db ' + (', '.join(map(str, site_xs)) if site_xs else '0'))
    lines.append('BossSiteY:')
    lines.append('\t.db ' + (', '.join(map(str, site_ys)) if site_ys else '0'))
    lines.append('BossSiteEncounter:')
    lines.append('\t.db ' + (', '.join(map(str, site_enc)) if site_enc else '0'))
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
