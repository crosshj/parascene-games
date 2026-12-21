"""Expand the linear part of the canonical path into normal director scripts."""
import textwrap
from pack_rules import ROSTER

FORMS = ['ember', 'stone', 'gale', 'tide', 'void', 'celestial']


def staging(step):
    """Return director beats before speech, before combat and before advance."""
    default = 'meet' if 'actor' in step else 'inspect'
    style = step.get('stage', default if 'terrain' not in step else 'none')
    if style == 'none':
        return [], [], []
    if style not in ('meet', 'inspect') or 'terrain' in step:
        raise ValueError(f"{step['id']}: invalid field staging {style}")
    challenge = 'enemy' in step and 'actor' in step
    return ([{'stage': style}], [{'stage': 'challenge'}] if challenge else [],
            [{'stage': 'join'}] if 'recruit' in step else [])


def expand(steps, campaign, scenes, dialogue, subjects, charts):
    milestones = campaign['milestones']
    scripts = scenes['sequences']
    rows = ['RegionalSteps:']
    journals = []
    roster, forms, keys = 0, 1, 0
    if steps[0]['id'] != 'raid' or steps[-1].get('at'):
        raise ValueError('start at raid and finish with a journal-only endpoint')
    for i, step in enumerate(steps):
        name, pos = step['id'], step['position']
        if i and pos <= steps[i-1]['position']:
            raise ValueError(f'{name}: positions must increase')
        if milestones.setdefault(name, pos) != pos:
            raise ValueError(f'{name}: conflicting milestone')
        label = 'Road_' + name
        if label in scripts:
            raise ValueError(f'duplicate scene {label}')
        title = step['title']
        lines = textwrap.wrap(step['hint'], 26, break_long_words=False)
        if len(title) > 26 or len(lines) > 5 or any(len(s) > 26 for s in lines):
            raise ValueError(f'{name}: oversized journal')
        journals.append(f'{label}_journal:')
        totals = f"Roster  {5 + bin(roster).count('1')}/12   Forms  {bin(forms).count('1')}/6"
        location = ' '
        if step.get('at'):
            chart = charts[step['at'][0]]
            location = 'Area  ' + chart['title']
            if chart['name'] == 'veyrwood-ruins':
                location = 'Area  VEYRWOOD RUINS'
            if len(location) > 26:
                raise ValueError(f'{name}: oversized journal location')
        for line in [title, location, *lines, f'Key pieces  {keys}/8', totals]:
            if '"' in line or not line.isascii():
                raise ValueError(f'{name}: invalid journal text')
            journals.append(f'\t.db "{line}",0')
        journals.append('\t.db 0')
        target = step.get('at')
        scene = 'Scene_' + label if target else '0'
        region, x, y = target or [255, 0, 0]
        sprite, solid = subjects.get(name, (0, 0))
        if sprite and region in (0, 1):
            raise ValueError(f'{name}: forest and tower own the subject slot')
        rows += [f'\t.dw {pos}, {scene}, {label}_journal-RegionalSteps, {roster}',
                 f'\t.db {region}, {x}, {y}, {forms}', f'\t.dw {sprite}', f'\t.db {solid}']
        if not target:
            continue
        if 'recruit' in step:
            roster |= 1 << ROSTER.index(step['recruit'])
        if 'form' in step:
            forms |= 1 << FORMS.index(step['form'])
        if 'key' in step:
            keys += 1
            if keys != step['key']:
                raise ValueError(f'{name}: key pieces out of order')
        advance = {'milestone': steps[i+1]['id']}
        commands = scripts[label] = []
        if 'card' in step:
            commands.extend([{'fadeOut': True}, {'card': step['card']}])
        enter, combat, leave = staging(step)
        commands.extend(enter)
        if 'pages' in step:
            dialogue[label] = step['pages']
            commands.append({'say': label})
        if 'enemy' in step:
            commands.extend(combat)
            commands.extend([{'rest': True}, {'battle': step['enemy']}])
        if 'after' in step:
            dialogue[label+'_after'] = step['after']
            commands.append({'say': label+'_after'})
        if 'choice' in step:
            if 'enemy' in step:
                raise ValueError('Put cancelable choices after the victory milestone')
            bit, first, second = step['choice']
            options = []
            for j, (prompt, answer) in enumerate((first, second)):
                dest = label + '_option' + str(j)
                dialogue[dest] = [('> ' if not j else '  ')+first[0]+'|'+('> ' if j else '  ')+second[0]]
                dialogue[dest+'_reply'] = [answer]
                scripts[dest] = ([{'decision': bit}] if j else []) + [{'say': dest+'_reply'}, *leave, advance]
                options.append([dest, dest])
            commands.append({'choice': options})
        else:
            commands.extend(leave)
            commands.append(advance)
    if keys != 8:
        raise ValueError('expected eight key pieces')
    return '\n'.join(rows + ['\t.dw $ffff'] + journals) + '\n'
