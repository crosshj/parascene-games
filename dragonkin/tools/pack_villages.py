"""Regional settlements reuse Veyrwood's exterior atlas and service rooms."""
import json
import struct
from pathlib import Path
from pack_veyrwood_town import _snes_word
from pack_town_interiors import ENTER_NORTH, EXIT_SOUTH


def exterior(town, doors, buildings):
    # Copy metatiles, including both screen quadrants across x/y = 16.
    tiles = bytearray(town['tilemap'])
    grid = [row[:] for row in town['grid']]

    def copy(x, y, sx, sy, solid=False):
        for dx in range(2):
            for dy in range(2):
                a = 2 * _snes_word(x*2+dx, y*2+dy)
                b = 2 * _snes_word(sx*2+dx, sy*2+dy)
                tiles[a:a+2] = town['tilemap'][b:b+2]
        grid[y][x] = 'keepn' if solid else 'G'

    # Keep every perimeter tile and the two-cell gate. Leave the rear open.
    for y in range(1, 29):
        for x in range(1, 31):
            copy(x, y, 10, 28)
    for x in range(1, 31):
        copy(x, 0, 6, 0, True)  # uninterrupted wall behind Veyrwood rooftops
    for y in range(23, 29):
        for x in (15, 16):
            copy(x, y, x, 14)
    for x in range(min([15, *doors.values()]), max([16, *doors.values()])+1):
        copy(x, 23, 15, 14)
    for role, door in doors.items():
        sx, sy, _ = buildings[role]
        for dy in range(3):
            for dx in range(3):
                x = door-1+dx
                if not 1 <= x <= 30 or grid[20+dy][x] != 'G':
                    raise ValueError(f'overlapping village building: {role}')
                copy(x, 20+dy, sx+dx, sy+dy, True)
        if role == 'inn':
            for n in range(4):
                word = _snes_word(door*2 + n%2, 42 + n//2)
                struct.pack_into('<H', tiles, 2*word, town['inn_sign'] + n)
    # A 16px sign straddles the middle of the 32px road. Both halves
    # can be read from the crossroads, directly below it.
    sx, sy = town['services']['job-board']
    for dx in range(2):
        for dy in range(2):
            a = 2 * _snes_word(31+dx, 44+dy)
            b = 2 * _snes_word(2*sx+dx, 2*sy+dy)
            tiles[a:a+2] = town['tilemap'][b:b+2]
    return grid, bytes(tiles)


def add_villages(maps, town, house):
    config = json.loads((Path(__file__).resolve().parents[1]/'data/story/villages.json').read_text())
    # Fixed service order preserves room IDs even when a door is removed
    # or moved. A diary inside a retired room can still exit to the gate.
    services = ('weapon shop', 'inn', 'apothecary', 'armor shop')
    rooms = []
    first_room = len(maps) + len(config['villages'])
    for spec in config['villages']:
        i = spec['id']
        if i != len(maps):
            raise ValueError('Append village IDs without reordering saved maps')
        name = spec['name'].lower().replace(' ', '-')
        region, x, y = spec['entrance']
        field = maps[region]
        if spec.get('addHouse'):
            house(field['grid'], x, y-2)
        field['warps'].extend((x+d, y, i, 15+d, 28, 3) for d in range(2))
        doors = spec.get('doors', config['doors'])
        grid, tiles = exterior(town, doors, config['buildings'])
        warps = [(15+d,29,region,x+d,y,EXIT_SOUTH) for d in range(2)]
        maps.append(dict(name=name, title=spec['name'].upper(), grid=grid, tilemap=tiles,
                         region='woods', village=True, spawn=(15,28), warps=warps,
                         subtile={(15,22):8, (16,22):6}))
        for role in services:
            door = doors.get(role)
            source = config['buildings'][role][2]
            room = maps[source]
            target = first_room + len(rooms)
            if door is not None:
                warps.append((door,23,target,*room['spawn'],ENTER_NORTH))
            exit_x, exit_y = room['warps'][0][:2]
            rooms.append(dict(room, name=name+'-'+role.replace(' ','-'), title=role.upper(),
                              role=role, shared_room=source,
                              warps=[(exit_x,exit_y,i,door or 15,23,EXIT_SOUTH)]))
    maps.extend(rooms)
    if len(maps) != 91:
        raise ValueError("Keep diary map 91 reserved for the Veyrwood ruins")
    maps.append(ruined_veyrwood(town))


def ruined_veyrwood(town):
    """Keep the actual streets, walls and doorsteps. No working shops or festival actors."""
    source = town['tilemap']
    tiles = bytearray(source)
    grid = [row[:] for row in town['grid']]
    def cell(x, y, sx, sy):
        for dx in range(2):
            for dy in range(2):
                a = 2*_snes_word(2*x+dx,2*y+dy)
                b = 2*_snes_word(2*sx+dx,2*sy+dy)
                tiles[a:a+2] = source[b:b+2]
    for x,y in [*town['lamps'], *town['services'].values()]:
        cell(x,y,10,28)
        grid[y][x] = 'G'
    # A few walls survive above exposed foundations. Keep the whole central
    # path passable and remove collision with the missing upper floors.
    for (x,y), (role,_,half) in town['doors'].items():
        if half or role == 'kael' or (x,y) in ((4,8),(19,8),(9,20),(28,23)):
            continue
        for col in range(x-1,x+2):
            for row in (y-3,y-2):
                if row < 1:
                    continue
                cell(col,row,10,28)
                grid[row][col] = 'G'
            if (col+y)%3:
                cell(col,y-1,6,0)
            grid[y-1][col] = 'keepn'
    return dict(name='veyrwood-ruins', title='VEYRWOOD', village=True,
                region='woods', grid=grid, tilemap=bytes(tiles), spawn=(15,28),
                warps=town['warps'][:2])
