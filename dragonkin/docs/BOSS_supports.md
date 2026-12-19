# Boss supporting enemies

Solo bosses read as one large sprite on an empty left field. These supporting enemies exist so each boss fight can use a formation. The plan starts from the battlefield, then names the small and tiny creatures that fit those slots.

Unnumbered boss sprites are the keepers. Numbered `2` and `3` variants wait.

Wild Briarwolf stays a solo first fight. Random encounters stay random. The twelve story and raid bosses below are the fights that need a retinue.

## Formation limits

The enemy field is 152×128, starting at y=24. The party stands on the right from x=152. An encounter may use at most 3 distinct types and 8 members. Battle VRAM holds 125 art tiles for those types together.

Supporting canvases stay on the existing tiny and small classes:

| Role | Canvas | Title size | Why |
| --- | --- | --- | --- |
| Tiny pest | 24×24 | Dew Moth pest size | Three of these fit beside a 64×64 or 80×80 boss |
| Small attendant | 32×32 | S | One of these plus two tinies fits beside a 64×64 boss; two of these fit beside a human officer |

A 32×48 M-TALL soldier would match the Ashen Vanguard and Severance Pursuer in height, so those officers would stop reading as the boss. Rank support stays 32×32 S.

Worst-case VRAM, counting every tile on the canvas:

| Fight | Tiles |
| --- | --- |
| 64×64 boss + 32×32 + 24×24 | 89 / 125 |
| 80×64 Colossus + 32×32 + 24×24 | 105 / 125 |
| 80×80 Memory Warden + 24×24 | 109 / 125 |
| 80×80 Memory Warden + 32×32 + 24×24 | 125 / 125 |

The Memory Warden therefore takes a swarm of tinies. A 32×32 vault attendant would sit on the tile ceiling.

Current SNES runtime still owns two enemy slots. These formations are the art and layout target; the fight code will need more slots before they can appear together.

## Layouts

Bosses stand back-left. Supports stand toward the party. Boxes below were checked against the 152×128 field with no overlap.

**guardian-swarm** — 64×64 boss + 3× 24×24

**guardian-mixed** — 64×64 boss + 1× 32×32 + 2× 24×24

**giant-mixed** — 80×64 boss + 1× 32×32 + 2× 24×24

**giant-swarm** — 80×80 boss + 3× 24×24

**captain-squad** — 32×48 or 40×56 officer + 2× 32×32 + 1× 24×24

## Shared retinues

Supports are shared by faction or site so the same small sprite can appear in more than one boss fight.

| Boss | Layout | Supports |
| --- | --- | --- |
| Watchtower Warden 64×64 L | guardian-mixed | 1 Rootbound Mite, 2 Watchtower Shards |
| Hollowroot Guardian 64×64 L | guardian-swarm | 3 Rootling Bits |
| Rootbound Colossus 80×64 XL-WIDE | giant-mixed | 1 Briar Crawler, 2 Rootling Bits |
| Drowned Memory 64×64 L | guardian-mixed | 1 Saltworn Wisp, 2 Tide Motes |
| Astral Tidekeeper 64×64 L | guardian-swarm | 3 Star Motes |
| Sanctuary Sentinel 64×64 L | guardian-mixed | 1 Well Shade, 2 Sanctuary Motes |
| Ashen Vanguard 32×48 M-TALL | captain-squad | 2 Ashen Levy, 1 Ashen Torch |
| Ashen Commander 40×56 L-TALL | captain-squad | 2 Ashen Levy, 1 Ashen Torch |
| Ashen Tracker 32×48 M-TALL | captain-squad | 2 Ashen Levy, 1 Ashen Torch |
| Severance Envoy 40×56 L-TALL | captain-squad | 2 Severance Adepts, 1 Severance Spark |
| Aethernal Memory Warden 80×80 XL | giant-swarm | 3 Memory Motes |
| Severance Pursuer 32×48 M-TALL | captain-squad | 2 Severance Adepts, 1 Severance Spark |

Drowned Memory reuses Saltworn Wisp 32×32 S, which already has a sprite. The other thirteen supports are new.

## New supports

### Watchtower Shard 24×24 [ sprite, not added ]

Tiny broken masonry from the buried watchtower, still held together by root. Two of these crawl at the Watchtower Warden’s feet.

```
SNES-era 16-bit pixel art battle sprite of a Watchtower Shard, a broken piece of buried watchtower masonry still held together by living root.

Canvas: exactly 24×24 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The shard faces right, toward the party. Full body visible, lowest stones planted on the bottom edge of the canvas. Fill the 24×24 box without cropping.

A small walking chunk of weathered gray-brown stone with moss in the cracks and two or three root tendrils used as legs. No face, or only a faint carved notch. The pose is a battle idle: low, ready to scuttle.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/watchtower-shard.png`.

### Rootbound Mite 32×32 S [ sprite, not added ]

A small root-and-armor crawler that woke with the Watchtower Warden. One mite stands between the warden and the party.

```
SNES-era 16-bit pixel art battle sprite of a Rootbound Mite, a small crawler of roots and old watchtower armor.

Canvas: exactly 32×32 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The mite faces right, toward the party. Full body visible, feet planted on the bottom edge of the canvas. Fill the 32×32 S box without cropping.

A squat beetle-like body plated with rusted bronze and gray stone, with root legs and a mossy back. It should read as a lesser cousin of the Watchtower Warden. The pose is a battle idle: crouched, mandibles or root-claws ready.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/rootbound-mite.png`.

### Rootling Bit 24×24 [ sprite, not added ]

One living root from the Briarwild packs. Three of these guard the Hollowroot Guardian; two of them attend the Rootbound Colossus. Rootling Pack stays the 48×48 M random cluster.

```
SNES-era 16-bit pixel art battle sprite of a Rootling Bit, one small living root from a Briarwild pack.

Canvas: exactly 24×24 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The rootling faces right, toward the party. Full body visible, feet planted on the bottom edge of the canvas. Fill the 24×24 box without cropping.

A tiny humanoid of twisted brown root and green shoots, with a simple knot face and twig arms. It should look like one member of the existing Rootling Pack, drawn alone. The pose is a battle idle: upright, ready to grab.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/rootling-bit.png`.

### Briar Crawler 32×32 S [ sprite, not added ]

A thorned Briarwild crawler that unfolds with the Rootbound Colossus. One crawler stands in front of the gate guardian.

```
SNES-era 16-bit pixel art battle sprite of a Briar Crawler, a thorned crawler from the roots of the Root-Crowned Gate.

Canvas: exactly 32×32 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The crawler faces right, toward the party. Full body visible, feet planted on the bottom edge of the canvas. Fill the 32×32 S box without cropping.

A low four-legged body of dark root and briar, with a thorn ridge along the back and a blunt wooden head. It should feel like a piece of the Rootbound Colossus that learned to walk. The pose is a battle idle: hunched, ready to lunge.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/briar-crawler.png`.

### Tide Mote 24×24 [ sprite, not added ]

A droplet of the Drowned Shrine’s broken light. Two motes circle the Drowned Memory.

```
SNES-era 16-bit pixel art battle sprite of a Tide Mote, a small living droplet of shrine-water and broken light.

Canvas: exactly 24×24 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The mote faces right, toward the party. Full body visible, lowest water planted on the bottom edge of the canvas. Fill the 24×24 box without cropping.

A compact bead of teal seawater with a pale memory-glow in the center and two small wave-arms. No human face. The pose is a battle idle: hovering just above the ground, ready to splash forward.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/tide-mote.png`.

### Star Mote 24×24 [ sprite, not added ]

A fleck of the Tide Observatory’s false sky. Three motes descend with the Astral Tidekeeper.

```
SNES-era 16-bit pixel art battle sprite of a Star Mote, a small fleck of salt, starlight, and a forgotten name.

Canvas: exactly 24×24 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The mote faces right, toward the party. Full body visible, lowest salt-crystal planted on the bottom edge of the canvas. Fill the 24×24 box without cropping.

A small four-point star of pale gold and cold white, with a salt-crystal core and a faint teal edge like the observatory glass. No letters. The pose is a battle idle: hovering, points sharp.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/star-mote.png`.

### Sanctuary Mote 24×24 [ sprite, not added ]

Ancestral lamplight from the Old Well stair. Two motes rise with the Sanctuary Sentinel.

```
SNES-era 16-bit pixel art battle sprite of a Sanctuary Mote, a small ancestral lamp-flame from the Old Well sanctuary.

Canvas: exactly 24×24 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The mote faces right, toward the party. Full body visible, lowest flame or bronze foot planted on the bottom edge of the canvas. Fill the 24×24 box without cropping.

A tiny bronze well-lamp with a teal-gold flame and a faint signet ring around the light. No human face. The pose is a battle idle: hovering, flame upright.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/sanctuary-mote.png`.

### Well Shade 32×32 S [ sprite, not added ]

A lesser well-spirit in the Sanctuary Sentinel’s shadow. One shade stands on the stair with the guardian.

```
SNES-era 16-bit pixel art battle sprite of a Well Shade, a lesser spirit of well-water and sanctuary stone.

Canvas: exactly 32×32 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The shade faces right, toward the party. Full body visible, feet planted on the bottom edge of the canvas. Fill the 32×32 S box without cropping.

A compact hooded attendant in a long teal well-water cloak with weathered bronze shoulder plates and a bronze hem. The hood is pointed and empty-dark, with no cute cartoon face. One arm holds a small bronze sanctuary lamp out to the right, flame a simple cream teardrop. The silhouette must read at a glance: pointed hood, cloak, lamp. Shorter and simpler than the Sanctuary Sentinel. No spear, no shield, no letters. Serious SNES monster style. The pose is a battle idle: upright, attending the stair, facing right.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/well-shade.png`.

### Ashen Levy 32×32 S [ sprite, not added ]

A rank soldier of the Veyrwood raid. Two levy stand with the Vanguard, the Commander, and the Tracker. They stay shorter than the named officers.

```
SNES-era 16-bit pixel art battle sprite of an Ashen Levy, a rank soldier of the force that raids Veyrwood.

Canvas: exactly 32×32 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The levy stands in three-quarter view facing right, toward the party. Full body visible, feet planted on the bottom edge of the canvas. Fill the 32×32 S box without cropping.

A short human soldier in an ash-gray cloak with a small red Ashen insignia, leather armor, and a short blade or spear. Face hidden by a simple mask or hood. The pose is a battle idle: advancing, weapon ready. Keep the figure compact so a 32×48 officer still reads as the leader.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/ashen-levy.png`.

### Ashen Torch 24×24 [ sprite, not added ]

A tiny raid torchbearer or signal ember. One torch marks the Ashen line.

```
SNES-era 16-bit pixel art battle sprite of an Ashen Torch, a tiny raid torchbearer or living signal ember.

Canvas: exactly 24×24 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The torch faces right, toward the party. Full body visible, feet or lowest flame planted on the bottom edge of the canvas. Fill the 24×24 box without cropping.

A short Ashen raid runner in the same ash-gray hooded cloak, mask, leather, and red insignia as the Ashen Levy. One hand holds a wooden torch whose flame leans right. The pose is a battle idle: advancing right, torch raised toward the party.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/ashen-torch.png`.

### Severance Adept 32×32 S [ sprite, not added ]

A lesser masked agent of Severance. Two adepts stand with the Envoy and with the Pursuer.

```
SNES-era 16-bit pixel art battle sprite of a Severance Adept, a lesser masked agent of the Severance faction.

Canvas: exactly 32×32 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The adept stands in three-quarter view facing right, toward the party. Full body visible, feet planted on the bottom edge of the canvas. Fill the 32×32 S box without cropping.

Exactly one figure. Match the Severance Envoy and Pursuer: dark hooded cloak, hard mask, leather, short steel blade, small Severance mark. A faint memory-glow can sit on the blade edge. The pose is a battle idle: weapon drawn, facing right. Keep the figure compact so a 40×56 envoy or 32×48 pursuer still reads as the leader.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/severance-adept.png`.

### Severance Spark 24×24 [ sprite, not added ]

A tiny severance ember or signal-flare mote. One spark travels with the faction’s agents.

```
SNES-era 16-bit pixel art battle sprite of a Severance Spark, a tiny fractured memory-ember used as a faction signal.

Canvas: exactly 24×24 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

This is an object, not a character. No person, no hood, no face, no legs, no animal.

The spark faces right, toward the party. Full body visible, lowest flame planted on the bottom edge of the canvas. Fill the 24×24 box without cropping, about 16 to 20 pixels wide.

A single chunky hovering ember: a round dark steel core wrapped in a violet-white flame, with the flame licking up and to the right. High contrast, big simple shapes, easy to read at native size. The pose is a battle idle: hovering, flame leaning right.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/severance-spark.png`.

### Memory Mote 24×24 [ sprite, not added ]

A loose fragment of the vault’s preserved memories. Three motes orbit the Aethernal Memory Warden. They stay 24×24 so the 80×80 warden still fits in VRAM.

```
SNES-era 16-bit pixel art battle sprite of a Memory Mote, a small loose fragment of preserved vault memory.

Canvas: exactly 24×24 pixels, native resolution, no scaling, no anti-aliasing, no blur.
Transparent background. Dark 1-pixel outline. Hard pixel edges. Limited palette of 15 visible colors plus transparency.

The mote faces right, toward the party. Full body visible, lowest shard planted on the bottom edge of the canvas. Fill the 24×24 box without cropping.

A small pale memory-crystal with a soft violet-white glow and one or two ghost-wisps, matching the Aethernal Memory Warden’s floating shards. No human face. The pose is a battle idle: hovering, glow steady.

Match the existing Dragonkin battle sprites: chunky readable silhouette, hard pixel edges, no text, no UI, no background scenery, no drop shadow.
```

Save as `dragonkin/assets/enemies/memory-mote.png`.
