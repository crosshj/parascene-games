#!/usr/bin/env python3
"""Read editor metadata and validate saves for the local Node dev server."""
import base64
import struct
import contextlib
import sys
import zlib
import hashlib
import json
import os
from pathlib import Path
from tempfile import NamedTemporaryFile, TemporaryDirectory

from tile_sheets import SHEETS, object_cells
import pack_field_assets as field
import pack_veyrwood_town as town
from story_editor_maps import EDITS, merged, apply_layers

ROOT = town.ROOT
MAPS = {
    "farm": ROOT / "assets/veyrwood-farm.json",
    "objects": ROOT / "assets/tile-objects.json",
    "field": field.SOURCE_MAP,
    "town": ROOT / "assets/veyrwood-town.json",
    "formations": ROOT / "data/battle-formations.json",
}


def _size_class(width, height):
    import pack_rules
    return pack_rules.enemy_size_class(width, height)


def enemy_catalog():
    from PIL import Image
    import pack_battle
    rows = []
    for path in sorted((ROOT / "data/enemies").glob("*.json")):
        rec = json.loads(path.read_bytes())
        if "sheet_cell" not in rec:
            continue
        sprite = rec["sprite"]
        w, h = sprite["width"], sprite["height"]
        img_rel = f"assets/enemies/{rec['id']}.png"
        frame = Image.open(ROOT / img_rel).convert("RGBA")
        colors = [pack_battle.poster(px[:3]) if px[3] else None for px in frame.getdata()]
        unique = set()
        for ty in range(h // 8):
            for tx in range(w // 8):
                tile = tuple(colors[(ty * 8 + py) * w + tx * 8 + px]
                             for py in range(8) for px in range(8))
                if any(c is not None for c in tile):
                    unique.add(tile)
        rows.append({
            "id": rec["id"],
            "name": rec["name"],
            "sheet_cell": rec["sheet_cell"],
            "hp": rec["hp"],
            "attack": rec["attack"],
            "defense": rec["defense"],
            "speed": rec["speed"],
            "width": w,
            "height": h,
            "foot_anchor": sprite["foot_anchor"],
            "size_class": _size_class(w, h),
            "unique_tiles": len(unique),
            "image": img_rel,
            "boss": rec["id"] == "briarwolf",
        })
    rows.sort(key=lambda r: r["sheet_cell"])
    return rows


def format_formations_json(doc):
    lines = [
        "{",
        f'  "grid": {json.dumps(doc.get("grid", "8px"))},',
        f'  "position_packing": {json.dumps(doc.get("position_packing", "separate-x-y-bytes"))},',
        f'  "battlefield": {json.dumps(doc["battlefield"])},',
    ]
    if "size_classes" in doc:
        lines.append('  "size_classes": {')
        items = list(doc["size_classes"].items())
        for i, (k, v) in enumerate(items):
            comma = "," if i + 1 < len(items) else ""
            lines.append(f'    {json.dumps(k)}: {json.dumps(v)}{comma}')
        lines.append("  },")
    lines.append('  "layouts": [')
    for i, layout in enumerate(doc["layouts"]):
        comma = "," if i + 1 < len(doc["layouts"]) else ""
        lines.append(f'    {json.dumps(layout)}{comma}')
    lines.append("  ],")
    lines.append('  "encounters": [')
    for i, enc in enumerate(doc["encounters"]):
        clean = {k: v for k, v in enc.items() if not k.startswith("_")}
        comma = "," if i + 1 < len(doc["encounters"]) else ""
        lines.append(f'    {json.dumps(clean)}{comma}')
    if "random_pool" in doc:
        lines.append("  ],")
        lines.append('  "random_pool": [')
        for i, eid in enumerate(doc["random_pool"]):
            comma = "," if i + 1 < len(doc["random_pool"]) else ""
            lines.append(f'    {json.dumps(eid)}{comma}')
        lines.append("  ]")
        if "random_pools" in doc:
            lines[-1] = "  ],"
            lines.append('  "random_pools": [')
            for i, pool in enumerate(doc["random_pools"]):
                comma = "," if i + 1 < len(doc["random_pools"]) else ""
                lines.append(f'    {json.dumps(pool)}{comma}')
            lines.append("  ]")
            if "boss_sites" in doc:
                lines[-1] = "  ],"
                lines.append('  "boss_sites": [')
                for i, site in enumerate(doc["boss_sites"]):
                    comma = "," if i + 1 < len(doc["boss_sites"]) else ""
                    lines.append(f'    {json.dumps(site)}{comma}')
                lines.append("  ]")
        elif "boss_sites" in doc:
            lines[-1] = "  ],"
            lines.append('  "boss_sites": [')
            for i, site in enumerate(doc["boss_sites"]):
                comma = "," if i + 1 < len(doc["boss_sites"]) else ""
                lines.append(f'    {json.dumps(site)}{comma}')
            lines.append("  ]")
    else:
        lines.append("  ]")
    lines.append("}")
    return ("\n".join(lines) + "\n").encode("utf-8")


def story_catalog():
    out = ROOT / "build"
    path = out / "map-editor/catalog.json"
    if not path.exists():
        import pack_story_field
        with contextlib.redirect_stdout(sys.stderr):
            pack_story_field.bake(out)
    return json.loads(path.read_bytes())


STORY = story_catalog()
SHEETS.update(STORY["sheets"])


def story_doc(key, edits):
    return merged(json.loads((ROOT / STORY["scenes"][key]["path"]).read_bytes()), edits)


def doc_revision(doc):
    return revision(json.dumps(doc, sort_keys=True).encode())


IMAGES = (
    {entry["path"] for entry in SHEETS.values()}
    | {"docs/veyrwood-town-plan.png", "screens/battle/forest.png"}
    | {f"assets/enemies/{p.stem}.png" for p in (ROOT / "assets/enemies").glob("*.png")}
)


def revision(data):
    return hashlib.sha256(data).hexdigest()


def encode_map(key, original, changes):
    if key == "formations":
        import copy
        import pack_rules
        doc = copy.deepcopy(changes)
        enemies = pack_rules.load(ROOT / "data/enemies")
        wild = [e for e in enemies.values() if "sheet_cell" in e]
        wild.sort(key=lambda e: e["sheet_cell"])
        layouts, encounters, _, _ = pack_rules.validate_formations(doc, enemies, wild)
        for item in [*layouts, *encounters]:
            if not item["id"].strip():
                raise ValueError("Layout and encounter IDs cannot be blank")
        enc_ids = {item["id"] for item in encounters}
        if "briarwolf" not in enc_ids:
            raise ValueError("The scripted briarwolf encounter cannot be removed")
        if "random_pool" in doc:
            pool = doc["random_pool"]
            if not isinstance(pool, list) or not 1 <= len(pool) <= 255:
                raise ValueError("random_pool must contain 1..255 encounters")
            for eid in pool:
                if not isinstance(eid, str) or eid not in enc_ids:
                    raise ValueError(f"Unknown encounter in random_pool: {eid}")
        if "random_pools" in doc:
            pools = doc["random_pools"]
            if not isinstance(pools, list) or len(pools) != 16:
                raise ValueError("random_pools must contain 16 map pools")
            for pool in pools:
                if not isinstance(pool, list) or not 1 <= len(pool) <= 255:
                    raise ValueError("each random_pools entry must contain 1..255 encounters")
                for eid in pool:
                    if not isinstance(eid, str) or eid not in enc_ids:
                        raise ValueError(f"Unknown encounter in random_pools: {eid}")
        tile_counts = {e["id"]: e["unique_tiles"] for e in enemy_catalog()}
        for enc in encounters:
            needed = 1 + sum(tile_counts[g["enemy"]] for g in enc["types"])
            if needed > 126:
                raise ValueError(f"{enc['id']}: needs {needed} VRAM tiles (max 126)")
        return format_formations_json(doc)
    if key == "objects":
        names = set()
        ids = set()
        for obj in changes:
            obj_id = obj.get("id")
            if not isinstance(obj_id, str) or not obj_id or obj_id in ids:
                raise ValueError("Objects need unique IDs")
            ids.add(obj_id)
            name = obj["name"]
            if not isinstance(name, str) or not name.strip() or (obj["sheet"], name) in names:
                raise ValueError("Each object needs a unique name on its sheet")
            names.add((obj["sheet"], name))
            list(object_cells(obj))
        for scene in ("town", "farm", "field"):
            layout = json.loads(MAPS[scene].read_bytes())
            used = {entry["object"] for entry in layout.get("stamps", []) if "object" in entry}
            if scene == "farm":
                used.update(("farm-crop", "farm-orchard"))
            if [o for o in changes if o["id"] in used] == [o for o in original if o["id"] in used]:
                continue
            if scene == "town":
                town.story_map(layout, changes)
            elif scene == "farm":
                from pack_town_interiors import draw_farm
                draw_farm(layout, changes)
            else:
                with TemporaryDirectory() as out:
                    field.pack_field(Path(out), MAPS[scene], changes)
        definitions = {obj["id"]:obj for obj in changes}
        for key, edit in json.loads(EDITS.read_bytes()).items():
            if any("object" in s for s in edit["stamps"]):
                apply_layers(story_doc(key,{key:edit}), definitions)
        return (json.dumps(changes, indent=2) + "\n").encode()
    if key == "town":
        if isinstance(changes, dict):
            festival = changes["festival"]
            if set(festival) != set(original["festival"]) or any(
                    not isinstance(cell, list) or len(cell) != 2 or
                    any(type(n) is not int for n in cell) for cell in festival.values()):
                raise ValueError("Festival positions must be pairs of tile coordinates")
            original["festival"] = festival
            changes = changes["stamps"]
        for stamp in changes:
            if "object" in stamp:
                continue
            if "cells" in stamp:
                if any(type(stamp[k]) is not int for k in ("x", "y")):
                    raise ValueError("Invalid object position")
                continue
            if stamp["sheet"] == "FF1":
                continue
            entry = SHEETS[stamp["sheet"]]
            if entry["group"] != "town" or any(type(stamp[k]) is not int for k in ("sx", "sy", "w", "h", "x", "y")):
                raise ValueError("Invalid town stamp")
            stamp["file"] = entry["path"]
        original["stamps"] = changes
        town.story_map(original)  # Includes connectivity, collision and VRAM checks.
        return (json.dumps(original, indent=2) + "\n").encode()
    if isinstance(changes, dict):
        original["stamps"] = changes["stamps"]
        changes = changes["tiles"]
    if len(changes) != original["height"] or any(len(row) != original["width"] for row in changes):
        raise ValueError("Field dimensions changed")
    for row in changes:
        for tile, h, v in row:
            if type(tile) is not int or not 0 <= tile < 1755 or h not in (0, 1) or v not in (0, 1):
                raise ValueError("Invalid field tile")
    original["tiles"] = changes
    if key == "farm":
        from pack_town_interiors import draw_farm
        draw_farm(original)
        return (json.dumps(original, indent=2) + "\n").encode()
    return json.dumps(original, separators=(",", ":")).encode() + b"\n"


class Conflict(ValueError):
    pass


def save(kind, key, body):
    sheet = SHEETS[key] if kind == "sheet" else None
    story = kind == "map" and key in STORY["scenes"]
    if sheet and sheet.get("packed"):
        raise ValueError("This tilesheet is generated by the story build")
    path = EDITS if story else ROOT / sheet["path"] if sheet else MAPS[key]
    old = path.read_bytes()
    if story:
        edits = json.loads(old)
        doc = story_doc(key, edits)
    if body["revision"] != (doc_revision(doc) if story else revision(old)):
        raise Conflict("File changed on disk. Reopen before saving.")
    if story:
        doc["stamps"] = body["changes"]["stamps"]
        apply_layers(doc, {obj["id"]:obj for obj in json.loads(MAPS["objects"].read_bytes())})
        edits[key] = {"atlasRevision":doc["atlasRevision"], "stamps":doc["stamps"]}
        data = (json.dumps(edits, indent=2)+"\n").encode()
    elif sheet:
        data = base64.b64decode(body["png"], validate=True)
        if data[:16] != old[:16] or data[16:24] != old[16:24] or len(data) < 33:
            raise ValueError("The PNG must preserve the sheet dimensions")
    else:
        data = encode_map(key, json.loads(old), body["changes"])
    with NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
        tmp.write(data)
    try:
        if sheet:
            try:
                town.pack_sprites.read_png(Path(tmp.name))
            except (SystemExit, struct.error, IndexError, ArithmeticError) as error:
                raise ValueError("Invalid PNG") from error
        elif key == "field":
            with TemporaryDirectory() as out:
                field.pack_field(Path(out), Path(tmp.name))
        if path.read_bytes() != old:
            raise Conflict("File changed during validation.")
        os.chmod(tmp.name, path.stat().st_mode)
        os.replace(tmp.name, path)
    finally:
        Path(tmp.name).unlink(missing_ok=True)
    return doc_revision(doc) if story else revision(data)


if __name__ == "__main__":
    if sys.argv[1:] == ["catalog"]:
        print(json.dumps(dict(sheets=SHEETS, festival=dict(colors=town.FESTIVAL_COLORS,
                              actors=town.FESTIVAL_ACTORS, crate=town.CRATE), scenes=STORY["scenes"], images=sorted(IMAGES),
                              maps={k: p.relative_to(ROOT).as_posix() for k, p in MAPS.items()},
                              enemies=enemy_catalog())))
    elif sys.argv[1] == "read-story":
        doc = story_doc(sys.argv[2], json.loads(EDITS.read_bytes()))
        print(json.dumps(dict(map=doc, revision=doc_revision(doc))))
    else:
        try:
            with contextlib.redirect_stdout(sys.stderr):
                result = save(sys.argv[1], sys.argv[2], json.load(sys.stdin))
            print(result)
        except Conflict as error:
            print(error, file=sys.stderr)
            sys.exit(3)
        except (ValueError, KeyError, IndexError, TypeError, OSError, zlib.error) as error:
            print(error, file=sys.stderr)
            sys.exit(2)
