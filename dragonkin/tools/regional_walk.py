"""Play the regional path in headless snes9x. Only position and save cursor are seeded."""
import json
from pathlib import Path
import struct
import subprocess
import sys

from pack_rules import ROSTER
from pack_regions import FORMS, staging

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / 'build'
OUT = BUILD / 'regional-walk'
STORY = ROOT / 'data/story'
STEPS = json.loads((STORY/'regions.json').read_text())
# Each leg walks across a real seam. Keep the return legs explicit.
LEGS = {
    (2,3):(15,28,'down'), (3,2):(15,1,'up'),
    (2,6):(2,15,'left'), (6,2):(27,10,'right'),
    (6,7):(1,10,'left'), (7,6):(28,12,'right'),
    (7,8):(8,13,'up'), (8,7):(8,3,'up'),
    (6,11):(15,2,'up'), (11,6):(15,18,'down'),
    (11,12):(15,9,'up'), (12,11):(8,3,'up'),
    (7,9):(15,22,'down'), (9,7):(15,1,'up'),
    (9,10):(15,11,'up'), (10,9):(8,3,'up'),
    (3,13):(15,17,'down'), (13,3):(15,1,'up'),
    (0,91):(7,16,'up'), (91,0):(15,28,'down'),
    (2,0):(15,1,'up'), (0,4):(18,22,'up'),
    (4,5):(8,12,'down'), (5,4):(8,3,'up'), (4,0):(8,3,'up'),
    (0,2):(15,28,'down'), (7,14):(15,2,'up'),
    (14,15):(15,1,'up')
}
for spec in json.loads((STORY/'villages.json').read_text())['villages']:
    region, x, y = spec['entrance']
    LEGS[region,spec['id']] = (x,y+1,'up')
    LEGS[spec['id'],region] = (15,28,'down')


def legs(start, end):
    queue = [(start, [])]
    seen = {start}
    for here, path in queue:
        if here == end:
            return path
        for a,b in LEGS:
            if a == here and b not in seen:
                queue.append((b,path+[(a,b)]))
                seen.add(b)
    raise ValueError((start,end))


def check_formation(step, state):
    doc = json.loads((STORY.parent/'battle-formations.json').read_text())
    index = next(i for i,e in enumerate(doc['encounters']) if e['id'] == step['enemy'])
    fight = doc['encounters'][index]
    layout = next(i for i,l in enumerate(doc['layouts']) if l['id'] == fight['layout'])
    slots = doc['layouts'][layout]['slots']
    assert state[0x10e44] == index and state[0x10e40] == layout, step
    assert state[0x10e43] == len(slots), step
    if 'hp_budget' in fight:
        assert sum(state[0x10e7a:0x10e82]) == fight['hp_budget'], step
    members = []
    for group in fight['types']:
        enemy = json.loads((STORY.parent/'enemies'/(group['enemy']+'.json')).read_text())
        members.extend([enemy['sheet_cell']+1] * group['count'])
    assert sorted(state[0x10e72:0x10e72+len(slots)]) == sorted(members), step
    for offset, axis in ((0x10e82, 'x'), (0x10e8a, 'y')):
        assert list(state[offset:offset+len(slots)]) == [slot[axis] for slot in slots], step


def check_subject(step, field):
    assert list(field[0x109c6:0x109c9]) == step['at'], step
    sprite, solid, loaded = struct.unpack_from('<HBH', field, 0x109ce)
    if 'terrain' in step:
        assert sprite == 0, step
        return
    assert sprite and loaded == sprite, step
    assert solid == int('actor' in step), step
    first, end = field[0x161:0x163]
    assert end == first + 1, step
    offset = 0x10c00 + first*4
    assert field[offset+2:offset+4] == bytes([66, 0x3c]), step
    assert field[0x10e00 + first//4] & (2 << (2*(first%4))), step


def check_motion(step, motion, state):
    # The runner always faces north. Check the actual resident OAM entry,
    # including the camera shift from the director's player movement.
    assert state[0x109b4] == 4, (step['id'], motion)
    kind, x, y, lift, face = struct.unpack_from('<BHHBB', state, 0x109d4)
    assert ('meet', 'inspect', 'challenge', 'join')[kind] == motion and face == 1, step
    assert struct.unpack_from('<H', state, 0x109a2)[0] == step['position'], step
    home = step['at'][2] * 16
    if motion in ('meet', 'inspect'):
        assert lift > 0 and y == home, step
    else:
        assert home < y < struct.unpack_from('<H', state, 20)[0], step
    slot = state[0x161]
    assert state[0x162] == slot+1, step
    camera = struct.unpack_from('<HH', state, 0x16)
    offset = 0x10c00 + 4*slot
    assert list(state[offset:offset+3]) == [x-camera[0], y-lift-camera[1], 66], step


def play(sram, first, stop):
    dest = OUT / str(STEPS[first]['position'])
    dest.mkdir(parents=True,exist_ok=True)
    (dest/'input.srm').write_bytes(sram)
    script = ['load-sram','hold 710 3 start','hold 790 3 a','hold 840 3 a']
    def put(t,x,y,direction,frames=3):
        script.extend([f'seed {t} 7e0011 u16 {16*x}', f'seed {t} 7e0014 u16 {16*y+1}',
                       f'hold {t} {frames} {direction}'])
    def tap(t):
        script.append(f'hold {t} 3 a')
    motions = []
    def capture_motion(step, time, commands):
        for command in commands:
            motion = command['stage']
            name = step['id']+'-'+motion
            motions.append((step, motion, name))
            script.extend([f'shot {time} {name}.png', f'dump {time} wram 0 131072 {name}.bin'])
    now = 970
    current = sram[160]
    for step in STEPS[first:stop]:
        region,x,y = step['at']
        for a,b in legs(current,region):
            put(now,*LEGS[a,b],24)
            if (a,b) == (0,4):
                tap(now+36)
            now += 145
            script.append(f'shot {now-5} map-{b}.png')
        current = region
        put(now,x,y+1,'up')
        now += 10
        script.append(f"shot {now-1} {step['id']}-field.png")
        script.append(f"dump {now-1} wram 0 131072 {step['id']}-field.bin")
        tap(now)
        enter, combat, leave = staging(step)
        if 'card' not in step:
            capture_motion(step, now+10, enter)
        now += {'Refuge':410,'Embers':670}.get(step.get('card'),0)
        script.append(f"shot {now+40} {step['id']}.png")
        for _ in step.get('pages',[]):
            now += 65
            tap(now)
        if 'choice' in step:
            script.append(f'hold {now+40} 3 down')
            tap(now+80)
            tap(now+145)
            now += 145
        capture_motion(step, now+10, combat)
        if 'enemy' not in step:
            capture_motion(step, now+10, leave)
        if 'enemy' in step:
            script.append(f'shot {now+250} battle.png')
            script.append(f'dump {now+250} wram 0 131072 formation.bin')
            for j in range(51):
                tap(now+205+j*64)
            now += 3520
        now += 75
        script.append(f"dump {now-5} wram 0 131072 {step['id']}.bin")
    for addr,v in [(0x800,7),(0x801,0),(0x809,34),(0x80b,0),(0x80c,0)]:
        script.append(f'seed {now} 7f{addr:04x} u8 {v}')
    tap(now)
    script += [f'frames {now+100}', 'save-sram']
    (dest/'input').write_text('\n'.join(script)+'\n')
    with (dest/'log').open('w') as log:
        subprocess.run([sys.executable, 'tools/capture.py', 'build/dragonkin.sfc','--script',str(dest/'input'),
                        '--out',str(dest),'--symbols','none'],cwd=ROOT,stdout=log,stderr=log,check=True)
    for step, motion, name in motions:
        check_motion(step, motion, (dest/(name+'.bin')).read_bytes())
    decisions = struct.unpack_from('<I', sram, 170)[0]
    roster = struct.unpack_from('<H', sram, 114)[0]
    forms = 1
    for previous in STEPS[:first]:
        if 'form' in previous:
            forms |= 1 << FORMS.index(previous['form'])
    for i in range(first,stop):
        step = STEPS[i]
        if 'enemy' in step:
            check_formation(step, (dest/'formation.bin').read_bytes())
        check_subject(step, (dest/(step['id']+'-field.bin')).read_bytes())
        state = (dest/(step['id']+'.bin')).read_bytes()
        pos = struct.unpack_from('<H',state,0x109a2)[0]
        if 'choice' in step:
            decisions |= 1 << step['choice'][0]
        if 'recruit' in step:
            roster |= 1 << ROSTER.index(step['recruit'])
        if 'form' in step:
            forms |= 1 << FORMS.index(step['form'])
        print(step['id'],state[66],pos,flush=True)
        assert struct.unpack_from('<I',state,0x109a4)[0] == decisions, step
        assert struct.unpack_from('<H',state,0x10875)[0] == roster, step
        assert state[0x109c9] == forms, step
        assert state[120] == 0 and state[288] == 0, step
        assert state[66] == step['at'][0] and pos == STEPS[i+1]['position'], dest
    result = (dest/'output.srm').read_bytes()
    assert struct.unpack_from('<HI',result,168) == (STEPS[stop]['position'], decisions)
    assert struct.unpack_from('<H',result,114)[0] == roster
    return result


def main():
    sram = Path(sys.argv[1] if len(sys.argv)>1 else ROOT/'tests/fixtures/campaign-v6/thornpath.srm').read_bytes()
    while True:
        position = struct.unpack_from('<H',sram,168)[0]
        first = next(i for i,s in enumerate(STEPS) if s['position']==position)
        if first == len(STEPS)-1:
            break
        stop = first + 1
        if 'enemy' not in STEPS[first]:
            while stop < min(first+6,len(STEPS)-1) and 'enemy' not in STEPS[stop]:
                stop += 1
        sram = play(sram,first,stop)


if __name__ == '__main__':
    main()
