"""Generate packed Mode 1 local charts and a world route diagram."""
from collections import deque
from functools import lru_cache
import json
from pathlib import Path
import struct
import sys

from PIL import Image, ImageDraw
from pack_field_assets import _planar_tile, snes_color
from pack_window import FONT, TTFont, paint_glyph, WHITE

# Indexed atlas ink. OBJ colors and pulse are owned by the chart screen.
COLORS = ['101924','24374a','354f60','61828a','dfbc79','ffe9b0','f8f0d9',
          '86c9bd','b8804c','967150','273434','648474','93ad87','253442','dca348','111925']
FONT_FACE = TTFont(FONT)
WORLD = {
    15:(34,36), 14:(34,72), 7:(34,108), 9:(34,150), 10:(34,187),
    8:(94,139), 6:(94,102), 11:(94,69), 12:(94,36),
    1:(158,36), 0:(158,76), 2:(158,113), 3:(158,149), 13:(158,187),
    4:(222,76), 5:(222,113)
}
SHORT = {1:'WATCHTOWER', 5:'VAULT', 6:'MARCHES', 10:'EMPIRE', 12:"KHAR'DUUM",
         15:'DOMINION', 16:'VILLAGE', 48:'LANTERN', 49:'MARKET', 91:'RUINS'}


@lru_cache(None)
def glyph(c):
    pixels = [(i%8,i//8) for i,v in enumerate(paint_glyph(FONT_FACE,c)) if v == WHITE]
    if not pixels:
        return 3, []
    left = min(x for x,y in pixels)
    return max(x for x,y in pixels)-left+2, [(x-left,y) for x,y in pixels]


def width(text):
    return sum(glyph(c)[0] for c in text)-1


def label(draw, x, y, text, color=6, center=False):
    if center:
        x -= width(text)//2
    for c in text:
        size, dots = glyph(c)
        for dx,dy in dots:
            draw.point((x+dx,y+dy),color)
        x += size


def frame(title, tab):
    image = Image.new('P',(256,224))
    image.putpalette(bytes.fromhex(''.join(COLORS)))
    d = ImageDraw.Draw(image)
    d.rectangle((4,4,251,219),outline=9)
    d.rectangle((6,6,249,217),outline=2)
    d.rectangle((8,8,247,23),fill=1)
    label(d,13,12,title,5)
    label(d,242-width(tab),12,tab,7)
    for x,y in [(5,5),(250,5),(5,218),(250,218)]:
        d.rectangle((x-1,y-1,x+1,y+1),fill=4)
    return image,d


def local(maps, index, dx, dy):
    m = maps[index]
    image,d = frame(SHORT[12] if index == 12 else m['title'], '< > WORLD')
    w,h = m['width'],m['height']
    x0,y0 = 32+dx,37+dy
    d.rectangle((x0-2,y0-2,x0+6*w+1,y0+5*h+1),outline=8)
    for i,code in enumerate(m['collision']):
        x,y = x0+6*(i%w), y0+5*(i//w)
        wall = code & 15
        d.rectangle((x,y,x+5,y+4),fill=4)
        if wall:
            l,t,r,b = {2:(0,0,5,2),4:(0,2,5,4),6:(0,0,2,4),8:(3,0,5,4)}.get(wall,(0,0,5,4))
            d.rectangle((x+l,y+t,x+r,y+b),fill=1)
            d.line((x+l,y+t,x+r,y+t),fill=2)
    exits = {}
    for x,y,target,*_ in m['warps']:
        exits.setdefault(target,(x,y))
    legend = []
    for n,(target,(x,y)) in enumerate(exits.items(),1):
        px,py = x0+x*6+3,y0+y*5+2
        d.rectangle((px-5,py-5,px+5,py+5),fill=0,outline=7)
        label(d,px,py-3,str(n),6,True)
        name = SHORT.get(target,maps[target]['title'])
        if target >= 55 and 'SHOP' in name:
            name = name.replace(' SHOP','')
        legend.append(str(n)+' '+name)
    rows = ['']
    for item in legend:
        line = (rows[-1]+'    '+item).strip()
        if width(line)>232:
            rows.append(item)
        else:
            rows[-1]=line
    if len(rows)>2:
        raise ValueError(f"Too many exits on {m['name']}")
    for y,line in enumerate(rows):
        label(d,128,194+y*11,line,7,True)
    return image


def world(maps, links):
    image,d = frame('WORLD ROUTES','< > LOCAL')
    for a,(x,y) in WORLD.items():
        for b in links[a]:
            if b not in WORLD or b <= a:
                continue
            u,v = WORLD[b]
            d.line((x,y,u,v),fill=1,width=3)
            d.line((x,y,u,v),fill=8)
    for i,(x,y) in WORLD.items():
        d.ellipse((x-5,y-5,x+5,y+5),fill=1,outline=4)
        d.rectangle((x-1,y-1,x+1,y+1),fill=5)
        name = SHORT.get(i,maps[i]['title'])
        start = max(10,min(x-width(name)//2,246-width(name)))
        d.rectangle((start-1,y+7,start+width(name),y+15),fill=0)
        label(d,start,y+8,name,6)
    label(d,128,207,'BLUE  PARTY      GOLD  DESTINATION',7,True)
    return image


def encode(image):
    # First DMA copies the 32x28 tilemap. The second continues at tile zero.
    tiles, words = {},bytearray()
    data = image.tobytes()
    for y in range(0,224,8):
        for x in range(0,256,8):
            start = 256*y+x
            tile = b''.join(data[i:i+8] for i in range(start,start+2048,256))
            words.extend(struct.pack('<H',tiles.setdefault(tile,len(tiles))))
    return bytes(words)+b''.join(_planar_tile(tile) for tile in tiles)


def routes(maps):
    links = []
    for m in maps:
        targets = {}
        for x,y,dest,*_ in m['warps']:
            targets.setdefault(dest,(x,y))
        links.append(targets)
    # Veyrwood's well and the ruined square are campaign interactions.
    links[0][4] = (18,21)
    links[0][91] = links[0][16]
    result = []
    for origin in range(len(maps)):
        first = {origin:(255,255)}
        queue = deque([origin])
        while queue:
            node = queue.popleft()
            for dest,cell in links[node].items():
                if dest not in first:
                    first[dest] = cell if node == origin else first[node]
                    queue.append(dest)
        result.append([first.get(i,(255,255)) for i in range(len(maps))])
    return links,result


def main(out):
    maps = json.loads((out/'chart-maps.json').read_text())
    links, next_exit = routes(maps)
    pages, records = {}, []
    def store(image, name):
        blob = encode(image)
        if len(blob)>32768:
            raise ValueError(f'{name}: chart exceeds one bank')
        key = pages.setdefault(blob, name)
        return f'AtlasPage_{key}',len(blob)-1792

    world_image = world(maps,links)
    world_image.save(out/'world-routes.png')
    global_page = store(world_image,'World')
    for i,m in enumerate(maps):
        # Each room, town or ruin belongs to its first outdoor ancestor.
        parent = i
        visited = set()
        while parent not in WORLD:
            if parent in visited:
                raise ValueError(f"Missing outdoor parent for {m['name']}")
            visited.add(parent)
            parent = min(links[parent])
        wx,wy = WORLD[parent]
        dx,dy = (32-m['width'])*3, (30-m['height'])*5//2
        if min(dx,dy)<0:
            raise ValueError(f"{m['name']}: local chart scale too large")
        if i in (0,16):
            page = global_page
            dx = dy = 0
        else:
            image = local(maps,i,dx,dy)
            image.save(out/f"chart-{m['name']}.png")
            page = store(image,str(i))
        records.append((*page,wx-7,wy-7,dx+28,dy+32))
    lines = []
    for blob,name in pages.items():
        path = out/f'atlas-{name}.bin'
        path.write_bytes(blob)
        lines.extend([f'.section "Atlas {name}" superfree',f'AtlasPage_{name}:',
                      f'\t.incbin "{path.resolve().as_posix()}"','.ends'])
    lines += ['.section "Atlas tables" superfree','AtlasPal:',
              '\t.dw '+','.join(str(snes_color(bytes.fromhex(c))) for c in COLORS),
              'AtlasRecords:']
    # Sixteen bytes per map including the offset into the exit table.
    for i,(page,length,wx,wy,x,y) in enumerate(records):
        lines.extend([f'\t.dw {page},{length},{2*i*len(maps)}',
                      f'\t.db :{page},{wx},{wy},{x},{y},0,0,0,0,0'])
    lines += ['AtlasExits:']
    for row in next_exit:
        lines.append('\t.db '+','.join(str(v) for pair in row for v in pair))
    lines += ['.ends']
    (out/'atlas.inc').write_text('\n'.join(lines)+'\n')
    print(len(maps),'locations,',len(pages),'unique charts,',sum(map(len,pages)),'bytes')


if __name__ == '__main__':
    main(Path(sys.argv[1]))
