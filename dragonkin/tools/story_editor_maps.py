"""Expose the build's story maps and apply authored visual layers to the ROM."""
import hashlib
import json
import struct
from pathlib import Path

from PIL import Image
from tile_sheets import ROOT, object_library

EDITS = ROOT / "assets/story-map-edits.json"


def merged(base, edits):
    edit = edits.get(base["id"], {})
    if edit and edit["atlasRevision"] != base["atlasRevision"]:
        raise ValueError(f"{base['title']}: packed tilesheet changed since the map was edited")
    return dict(base, stamps=edit.get("stamps", []))


def apply_layers(doc, library):
    words = [[tile | fx << 14 | fy << 15 for tile,fx,fy in row] for row in doc["tiles"]]
    count = doc["tileCount"]
    for stamp in doc["stamps"]:
        obj = library.get(stamp.get("object")) if "object" in stamp else stamp
        if not obj or obj["sheet"] != doc["sheet"]:
            raise ValueError("Choose the map's tilesheet")
        size = obj.get("tileSize",8)
        cells = obj["cells"]
        x,y = stamp["x"],stamp["y"]
        if size not in (8,16) or x%8 or y%8 or min(x,y)<0 or not cells or not cells[0]:
            raise ValueError("Invalid tile placement")
        if x+len(cells[0])*size>doc["width"]*16 or y+len(cells)*size>doc["height"]*16:
            raise ValueError("Placement extends outside the map")
        scale = size//8
        for cy,row in enumerate(cells):
            if len(row)!=len(cells[0]): raise ValueError("Uneven tile rows")
            for cx,tile in enumerate(row):
                if tile == -1: continue
                flip = obj.get("flips",{}).get(f"{cx},{cy}",0)
                for dy in range(scale):
                    for dx in range(scale):
                        cols = 16//scale
                        char = (tile//cols*scale+(scale-1-dy if flip&2 else dy))*16 + tile%cols*scale+(scale-1-dx if flip&1 else dx)
                        if not 0<=char<count: raise ValueError("Selection includes unused atlas space")
                        words[y//8+cy*scale+dy][x//8+cx*scale+dx] = char | flip<<14
    if doc["group"] != "Interiors" and len({0,*(word for row in words for word in row)}) > 255:
        raise ValueError("Section exceeds the Mode 7 tile budget")
    return words


def export_maps(out, maps, blobs, story_chars, palettes, index_word):
    folder = out / "map-editor"
    folder.mkdir(exist_ok=True)
    rooms = next(item for item in maps if item["name"]=="veyrwood-town")["interior_atlas"]
    room_chars = sorted(rooms.tiles,key=rooms.tiles.get)
    room_colors = sorted(rooms.colors,key=rooms.colors.get)
    sheets, scenes = {}, {}
    edits=json.loads(EDITS.read_text())
    library={obj["id"]:obj for obj in object_library()}
    for i,item in enumerate(maps):
        name=item["name"]
        if item.get("village") or item.get("shared_room") or name in ("veyrwood-town","veyrwood-farm"): continue
        interior=bool(item.get("veyrwood_atlas"))
        key="interiors" if interior else item["region"]
        sheet="Story "+key
        chars,colors=(room_chars,room_colors) if interior else (story_chars,palettes[key])
        if sheet not in sheets:
            atlas=Image.new("RGB",(128,((len(chars)+15)//16)*8))
            for n,pixels in enumerate(chars):
                tile=Image.new("RGB",(8,8));tile.putdata([colors[c] for c in pixels])
                atlas.paste(tile,(n%16*8,n//16*8))
            atlas.save(folder/(key+".png"))
            sheets[sheet]=dict(size=8,spacing=0,group="story",path="build/map-editor/"+key+".png",packed=True)
        w,h=len(item["grid"][0]),len(item["grid"])
        rows=[]
        for y in range(h*2):
            row=[]
            for x in range(w*2):
                word=struct.unpack_from("<H",blobs[i],index_word(x,y)*2)[0]
                row.append([word&1023,(word>>14)&1,word>>15])
            rows.append(row)
        scene="story-"+name
        doc=dict(id=scene,title=item.get("title",name),sheet=sheet,baseSize=8,width=w,height=h,
                 group="Interiors" if interior else "Story sections",tiles=rows,stamps=[],tileCount=len(chars),
                 atlasRevision=hashlib.sha256(b"".join(bytes(c) for c in chars)).hexdigest())
        (folder/(scene+".json")).write_text(json.dumps(doc,separators=(",",":")))
        scenes[scene]=dict(title=doc["title"],group=doc["group"],path="build/map-editor/"+scene+".json")
        if scene in edits:
            words=apply_layers(merged(doc,edits),library)
            data=bytearray(blobs[i])
            for y,row in enumerate(words):
                for x,word in enumerate(row):struct.pack_into("<H",data,index_word(x,y)*2,word)
            blobs[i]=bytes(data)
    (folder/"catalog.json").write_text(json.dumps(dict(sheets=sheets,scenes=scenes)))
