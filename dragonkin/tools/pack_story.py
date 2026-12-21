"""Compile story dialogue, campaign definitions and scene sequences for the ROM."""
import json
import re
import sys
from pathlib import Path

CONTROL = {'|': 1, '<': 2, '>': 3, ':': 4}
# PartyOff contains five field sprite sets. Kael is already on screen.
ACTORS = {name: 'HERO_' + name for name in
          'LYRA THERON MIRA BRAM'.split()}

# Opcodes understood by the scene director in src/campaign.asm.
OP_END = 0
OP_SAY = 1
OP_SOUND = 2
OP_WAIT = 3
OP_MILESTONE = 4
OP_CHOICE = 5
OP_BATTLE = 6
OP_PAUSE_MUSIC = 7
OP_RESUME_MUSIC = 8
OP_FADE_OUT = 9
OP_FADE_IN = 10
OP_CARD = 11
OP_DECISION = 12
OP_GOTO = 13
OP_MOVE = 14
OP_CAMERA = 15
OP_REWARD = 16
OP_IF_DECISION = 17
OP_OBJECTIVE = 18
OP_IF_OBJECTIVE = 19
OP_WALK_TO = 20
OP_TRAVEL = 21
OP_REST = 22
OP_STAGE = 23
STAGE_MOTIONS = ('meet', 'inspect', 'challenge', 'join')

SOUNDS = {'strike': 'SFX_STRIKE', 'dawn': 'SFX_DAWN', 'answer': 'SFX_ANSWER'}


def label_ok(name):
    if not re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*', name):
        raise ValueError(f'invalid label {name!r}')


def encode_text(text):
    parts = []
    literal = []

    def flush():
        if literal:
            value = ''.join(literal)
            if '"' in value or '\\' in value:
                raise ValueError(f'unsupported character in {value!r}')
            parts.append(f'"{value}"')
            literal.clear()

    for char in text:
        if char in CONTROL:
            flush()
            parts.append(str(CONTROL[char]))
        else:
            if ord(char) < 32 or ord(char) > 126:
                raise ValueError(f'unsupported character {char!r}')
            literal.append(char)
    flush()
    return ','.join(parts) if parts else '""'


def compile_dialogue(data):
    lines = ['; Generated from data/story/dialogue.json. Do not edit.']
    for name, entry in data.items():
        label_ok(name)
        pages = entry
        if not isinstance(pages, list) or not pages:
            raise ValueError(f'empty dialogue {name}')
        lines.append(f'{name}:')
        for index, page in enumerate(pages):
            actor = None
            text = page
            match = re.match(r'@([A-Z]+) (.*)$', page, re.S)
            if match:
                actor = match.group(1)
                text = match.group(2)
                if actor not in ACTORS:
                    raise ValueError(f'unknown step-out actor {actor}')
                lines.append(f'\tStepOut {ACTORS[actor]}')
            if not text or text.count('|') > 1:
                raise ValueError(f'{name}: expected one or two lines per page')
            for line in text.split('|'):
                if len(line) > 26:
                    raise ValueError(f'{name}: line longer than 26 cells: {line!r}')
            ending = ',0'
            if index == len(pages) - 1:
                ending = ',0,0'
            lines.append(f'\t.db {encode_text(text)}{ending}')
    return '\n'.join(lines) + '\n'


def milestone(milestones, name):
    if name is None:
        return None
    if name not in milestones:
        raise ValueError(f'unknown milestone {name!r}')
    value = milestones[name]
    if not 1 <= value < 65535:
        raise ValueError(f'milestone {name} outside 16 bits')
    return value


def tile_xy(tile):
    if isinstance(tile, str):
        label_ok(tile)
        return f'{tile}_X', f'{tile}_Y'
    x, y = tile
    if not (0 <= x <= 255 and 0 <= y <= 255):
        raise ValueError(f'invalid tile {tile}')
    return x, y


def compile_campaign(data):
    milestones = data['milestones']
    lines = ['; Generated from data/story/campaign.json. Do not edit.']
    if len(set(milestones.values())) != len(milestones):
        raise ValueError('duplicate campaign position')
    opening = data['opening']
    if opening.get('morning') != [0, 0] or next(iter(opening)) != 'morning':
        raise ValueError('opening needs an unconditional morning fallback')
    if list(opening) != sorted(opening, key=milestones.get):
        raise ValueError('opening must be in milestone order')
    # Assembly scans these tables using byte offsets. Never wrap past a sentinel.
    for key, stride in dict(opening=4, routes=11, bosses=15, interactions=9,
                            markers=7, journal=6).items():
        if len(data[key]) * stride >= 256:
            raise ValueError(f'{key} exceeds the 8-bit table index')
    for name, value in milestones.items():
        milestone(milestones, name)
        label_ok(name)
        lines.append(f'.define MILESTONE_{name.upper()} {value}')

    # Descending thresholds also let migration find the last completed step.
    lines.append('OpeningStages:')
    for name, (festival, song) in reversed(list(data['opening'].items())):
        lines.append(f'\t.dw {milestone(milestones, name)}')
        lines.append(f'\t.db {festival}, {song}')

    lines.append('CampaignRoutes:')
    for route in data.get('routes', []):
        required = milestone(milestones, route.get('requires'))
        blocked = route.get('blocked')
        blocked_label = blocked if blocked else '0'
        if required is None:
            lines.append(f'\t.db {route["from"]}, {route["to"]}')
            lines.append('\t.dw 0')
            lines.append('\t.db 0')
        else:
            lines.append(f'\t.db {route["from"]}, {route["to"]}')
            lines.append(f'\t.dw {required}')
            lines.append('\t.db 1')
        lines.append(f'\t.dw {blocked_label}')
        challenge = route.get('challenge')
        if challenge:
            at = milestone(milestones, challenge['when'])
            if not at or not required or at >= required:
                raise ValueError(f'challenge must precede route unlock: {route}')
            lines.append(f"\t.dw {at}, Scene_{challenge['scene']}")
        else:
            lines.append('\t.dw 0, 0')
    lines.append('\t.db $ff')

    lines.append('CampaignBosses:')
    for boss in data.get('bosses', []):
        required = milestone(milestones, boss.get('requires'))
        tile = boss.get('tile')
        if tile is None:
            tx, ty, exact = 0, 0, 0
        else:
            tx, ty, exact = tile[0], tile[1], 1
        if 'approach' in boss:
            # Type 2 identifies a scripted approach.
            exact = 2
        victory = milestone(milestones, boss.get('victory'))
        until = milestone(milestones, boss.get('until'))
        encounter = boss.get('encounter', 255)
        lines.append(f'\t.db {boss["map"]}, {tx}, {ty}, {exact}')
        lines.append(f'\t.dw {0 if required is None else required}')
        lines.append(f'\t.db {0 if required is None else 1}')
        lines.append(f'\t.dw {0 if until is None else until}')
        lines.append(f'\t.db {0 if until is None else 1}')
        lines.append(f'\t.dw {0 if victory is None else victory}')
        lines.append(f'\t.db {encounter}')
        victory_scene = boss.get('victoryScene')
        if victory_scene:
            label_ok(victory_scene)
            lines.append(f'\t.dw Scene_{victory_scene}')
        else:
            lines.append('\t.dw 0')
    lines.append('\t.db $ff')

    lines.append('CampaignApproaches:')
    for index, boss in enumerate(data['bosses']):
        if 'approach' in boss:
            trigger = boss['approach']
            label_ok(trigger['scene'])
            lines.append(f'\t.db {boss["map"]}, {trigger["row"]}, {index * 15}')
            lines.append(f'\t.dw Scene_{trigger["scene"]}')
    lines.append('\t.db $ff')

    lines.append('CampaignInteractions:')
    for item in data.get('interactions', []):
        when = milestone(milestones, item.get('when'))
        tile = tile_xy(item['tile'])
        scene = item['scene']
        label_ok(scene)
        exact = 1 if item.get('exact') else 0
        lines.append(f'\t.db {item["map"]}, {tile[0]}, {tile[1]}')
        lines.append(f'\t.dw {0 if when is None else when}')
        lines.append(f'\t.db {0 if when is None else 1}, {exact}')
        lines.append(f'\t.dw Scene_{scene}')
    lines.append('\t.db $ff')

    unlock = milestone(milestones, data['skills']['emberWyrm'])
    lines.append(f'.define EMBER_WYRM_THRESHOLD {unlock}')

    lines.append('CampaignMarkers:')
    for name, marker in data.get('markers', {}).items():
        required = milestone(milestones, name)
        until_name = data.get('markerUntil', {}).get(name)
        until = milestone(milestones, until_name)
        lines.append(f'\t.db {marker[0]}')
        lines.append(f'\t.dw {required}')
        lines.append(f'\t.dw {65535 if until is None else until}')
        x, y = tile_xy(marker[1] if len(marker) == 2 else marker[1:])
        lines.append(f'\t.db {x}, {y}')
    lines.append('\t.db $ff')

    journal = data.get('journal', {})
    for name, rows in journal.items():
        label_ok(name)
        lines.append(f'Journal_{name}:')
        for row in rows:
            if len(row) > 28:
                raise ValueError(f'journal line too long: {row!r}')
            lines.append(f'\t.db "{row}",0')
        lines.append('\t.db 0')
    lines.append('CampaignJournal:')
    for name in journal:
        required = milestone(milestones, name)
        until_name = data.get('journalUntil', {}).get(name)
        until = milestone(milestones, until_name)
        lines.append(f'\t.dw {required}')
        lines.append(f'\t.dw {65535 if until is None else until}')
        lines.append(f'\t.dw Journal_{name}-TownTextStart')
    lines.append('\t.dw $ffff')
    return '\n'.join(lines) + '\n'


def compile_scenes(data, dialogue, milestones):
    lines = ['; Generated from data/story/scenes.json. Do not edit.']
    sequences = data.get('sequences', {})

    def target(key):
        if key not in sequences:
            raise ValueError(f'unknown scene {key}')
        return 'Scene_' + key

    for name, commands in sequences.items():
        label_ok(name)
        lines.append(f'Scene_{name}:')
        for command in commands:
            if not isinstance(command, dict) or len(command) != 1:
                raise ValueError(f'{name}: each command has one operation: {command!r}')
            op, arg = next(iter(command.items()))
            if op in ('wait', 'battle') and not 0 <= arg <= 255:
                raise ValueError(f'{name}: {op} must fit in a byte')
            if op == 'choice':
                if len(arg) != 2 or command is not commands[-1]:
                    raise ValueError(f'{name}: terminate with exactly two options')
                lines.append(f'\t.db {OP_CHOICE}')
                for page, dest in arg:
                    if len(dialogue[page]) != 1 or dialogue[page][0].startswith('@'):
                        raise ValueError(f'{page}: need one static choice page')
                    lines.append(f'\t.dw {page}, {target(dest)}')
            elif op == 'reward':
                gold, bonds = arg['gold'], arg['bonds']
                if not 0 <= gold <= 65535 or not 1 <= bonds <= 255:
                    raise ValueError(f'{name}: invalid reward')
                hero = 255 if arg['to'] == 'party' else ACTORS[arg['to']]
                lines.append(f'\t.db {OP_REWARD}')
                lines.append(f'\t.dw {gold}, {target(arg["full"])}')
                lines.append(f'\t.db {hero}, {bonds}')
            elif op == 'say':
                if arg not in dialogue:
                    raise ValueError(f'{name}: missing dialogue {arg}')
                lines.append(f'\t.db {OP_SAY}')
                lines.append(f'\t.dw {arg}')
            elif op == 'sound':
                lines.append(f'\t.db {OP_SOUND}, {SOUNDS[arg]}')
            elif op == 'wait':
                lines.append(f'\t.db {OP_WAIT}, {int(arg)}')
            elif op == 'milestone':
                lines.append(f'\t.db {OP_MILESTONE}')
                lines.append(f'\t.dw {milestone(milestones, arg)}')
            elif op == 'battle':
                lines.append(f'\t.db {OP_BATTLE}, {int(arg)}')
            elif op == 'pauseMusic':
                lines.append(f'\t.db {OP_PAUSE_MUSIC}')
            elif op == 'resumeMusic':
                lines.append(f'\t.db {OP_RESUME_MUSIC}')
            elif op == 'fadeOut':
                lines.append(f'\t.db {OP_FADE_OUT}')
            elif op == 'fadeIn':
                lines.append(f'\t.db {OP_FADE_IN}')
            elif op == 'card':
                label_ok(arg)
                lines.append(f'\t.db {OP_CARD}')
                lines.append(f'\t.dw Cards_{arg}')
            elif op in ('decision', 'objective', 'ifDecision', 'ifObjective'):
                code = dict(decision=OP_DECISION, objective=OP_OBJECTIVE,
                            ifDecision=OP_IF_DECISION, ifObjective=OP_IF_OBJECTIVE)[op]
                bit = arg[0] if op.startswith('if') else arg
                if not 0 <= bit < (32 if 'decision' in op.lower() else 16):
                    raise ValueError(f'{name}: invalid {op} bit {bit}')
                lines.append(f'\t.db {code}, {bit // 8}, {1 << (bit % 8)}')
                if op.startswith('if'):
                    lines.append(f'\t.dw {target(arg[1])}')
            elif op == 'goto':
                label_ok(arg)
                lines.append(f'\t.db {OP_GOTO}')
                lines.append(f'\t.dw {target(arg)}')
            elif op == 'stage':
                if arg not in STAGE_MOTIONS:
                    raise ValueError(f'{name}: unknown stage motion {arg}')
                lines.append(f'\t.db {OP_STAGE}, {STAGE_MOTIONS.index(arg)}')
            elif op == 'rest' and arg is True:
                lines.append(f'\t.db {OP_REST}')
            elif op == 'travel':
                region, x, y = arg
                if not all(type(v) is int and 0 <= v < 32 for v in arg) or region > 16:
                    raise ValueError(f'{name}: invalid outdoor destination {arg}')
                lines.append(f'\t.db {OP_TRAVEL}, {region}, {x}, {y}')
            elif op == 'walkTo':
                x, y = tile_xy(arg)
                lines.append(f'\t.db {OP_WALK_TO}, {x}, {y}')
            elif op == 'move':
                lines.append(f'\t.db {OP_MOVE}, {int(arg[0])}, {int(arg[1])}')
            elif op == 'camera':
                lines.append(f'\t.db {OP_CAMERA}, {int(arg[0])}, {int(arg[1])}')
            else:
                raise ValueError(f'{name}: unknown command {op}')
        lines.append(f'\t.db {OP_END}')
    return '\n'.join(lines) + '\n'


def bind_encounters(encounters, campaign, scenes):
    """Resolve story references only after all generated scenes are present."""
    ids = {entry['id']: i for i, entry in enumerate(encounters)}
    def resolve(name):
        if name not in ids:
            raise ValueError(f'Unknown story formation {name!r}')
        return ids[name]
    for commands in scenes['sequences'].values():
        for command in commands:
            if 'battle' in command:
                command['battle'] = resolve(command['battle'])
    for boss in campaign['bosses']:
        if 'encounter' in boss:
            boss['encounter'] = resolve(boss['encounter'])
            if 'approach' in boss:
                commands = scenes['sequences'][boss['approach']['scene']]
                if {'battle': boss['encounter']} not in commands:
                    raise ValueError('Approach and victory must reference the same encounter')


def main():
    story = Path(sys.argv[1])
    out = Path(sys.argv[2])
    dialogue = json.loads((story / 'dialogue.json').read_text())
    campaign = json.loads((story / 'campaign.json').read_text())
    scenes = json.loads((story / 'scenes.json').read_text())
    from pack_regions import expand
    encounters = json.loads((story.parent / 'battle-formations.json').read_text())['encounters']
    from pack_field_subjects import compile_subjects
    steps = json.loads((story/'regions.json').read_text())
    subjects, art = compile_subjects(steps, story.parents[1]/'assets/field-subjects',
                                     (out/'story-actor.pal').read_bytes()[:32])
    (out/'field-subjects.inc').write_text(art)
    charts = json.loads((out/'chart-maps.json').read_text())
    table = expand(steps, campaign, scenes, dialogue, subjects, charts)
    bind_encounters(encounters, campaign, scenes)
    import textwrap
    table += 'VillageSigns:\n'
    for village in json.loads((story/'villages.json').read_text())['villages']:
        label = 'VillageSign' + str(village['id'])
        greeting = "This is " + village['name'] + "."
        dialogue[label] = ['|'.join(textwrap.wrap(greeting, 26)), 'Work In Progress.|Come back soon.']
        table += f'\t.dw {label}\n'
    sequences = scenes['sequences']
    for route in campaign['routes']:
        if 'challenge' in route and route['challenge']['scene'] not in sequences:
            raise ValueError(f'missing challenge scene for {route}')
        if route.get('requires') and route.get('blocked') not in dialogue:
            raise ValueError(f'missing gate message for {route}')
    for item in campaign['interactions']:
        if item['scene'] not in sequences:
            raise ValueError(f'missing interaction sequence for {item}')
    for boss in campaign['bosses']:
        if 'victory' in boss and {'milestone': boss['victory']} not in sequences[boss['victoryScene']]:
            raise ValueError(f'victory scene must advance to {boss["victory"]}')
    out.mkdir(parents=True, exist_ok=True)
    (out / 'dialogue.inc').write_text(compile_dialogue(dialogue))
    (out / 'campaign.inc').write_text(compile_campaign(campaign))
    (out / 'scenes.inc').write_text(compile_scenes(scenes, dialogue, campaign['milestones']) + table)


if __name__ == '__main__':
    main()
