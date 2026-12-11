# Aetheryn fields

The browser prototype in `dragonkin/browser-prototype/index.html` is the place list. The opening walk is drawn in the connected-fields canvas. Later chapters are drawn in the first-road canvas and the wider-Aetheryn canvas. Promotional sheets are style only: [world-posters.md](world-posters.md).

A field is one SNES upload. The current field machinery is 30×30 metatiles, and every block here fits in that. The nametable ceiling is 32×32, two tiles past that working size. A seam is a shared edge two fields have to meet. A destination is a later trip by road, sea, a stair, the sky, or a key. Destinations do not add a seam until a chapter actually walks across it.

The prototype’s chapter counter has three titles and only two values. It stays on chapter 0 until the raid starts, then it becomes chapter 1. Nothing ever sets chapter 2. The Era II and Era III regions are in the atlas and stay sealed.

## Chapter 0 — Before the Ashes

Four walked fields. The picture is the connected-fields canvas.

| Field | Size | Joins |
| --- | --- | --- |
| Veyrwood | 30×30 | Northeast seam to the watchtower. South seam to Briarwild. East edge is the lookout, with no road down. |
| Old Watchtower | 16×30 | South door is Lower Courtyard. The warden fight is on the Veyrwood approach. |
| Briarwild | 30×30 | North seam is Thornpath. South seam is the Root-Crowned Gate. |
| Ashen Coast | 30×30 | North seam is the coast road. The far rows are sea. |

Veyrwood holds the festival, the well, the yard, the three lantern clearings, the courier, the hunter, the echoes, the seals, and the river. The sanctuary stair is under the Old Well. North Clearing, Lantern Grove, and South Trail stay one site each. The hunter’s map and the festival bell are separate. The first-flame echo and a sanctuary seal are separate.

The northern lane is the raid’s approach. It is not a door.

Two open marks on Briarwild are spare ground for the next chapter.

## Chapter 1 — The First Road

The raid reuses Veyrwood. The refuge names come from the prototype’s own pickup lines.

| Beat | Ground |
| --- | --- |
| Alarm and the square | Northern lane, Village Square |
| Evacuation choice | Sanctuary stair under the Old Well, or the river path |
| The commander | Fallen Log Bridge |
| The escape | Ridge, into Thornpath |

Briarwild hubs that stay: Thornpath, Hunter’s Rest, Warden’s Steps, Root-Crowned Gate. New sites sit off that spine.

| Place | Returns to |
| --- | --- |
| Lantern drawing, river account, keeper’s note | Hunter’s Rest. The quest starts at Thornpath. |
| Ashen Tracker | The fight is at Warden’s Steps. |
| Ashen map, coded order, key notation | The Old Well. |
| Ilyan Vey | His own refuge marker. |
| Field journal, refuge map, Severance split | Ilyan Vey. |
| First road | West edge near Hunter’s Rest. Lands at Lantern Settlement. |

The well chamber is 16×12. The sanctuary stair comes down from the Old Well into the envoy’s floor. The far door opens the vault and is shut until the First Ember Key is known.

The vault is 16×24 and off the continent. Exit stair, Threshold Hall, Memory gallery, Mercy alcove, and Origin archive, then the Threefold atrium, Echo bridge, and Genesis chamber. The exit stair is the other side of the well-chamber door.

## Later fields

Chapter 2 is the timeskip. The prototype never starts it, and these regions have no quests. Each field below is the path that connects the names on its region card, plus the door the world edge uses. A dead end is a place with no further region.

Hollow Marches, 30×20. East gate is Lantern Settlement, the landing of the first road. The road runs west through Gravenhold. Gravenhold’s west gate is the capital road. Gravenhold’s north gate is the ice road. The City Without Names is a south spur and a dead end.

Elarion, 30×24. East gate is the Gilded Market. The Crown District is north of the market, and the Crown berth on its high side is the sky dock. The Scholar’s Quarter is west of the crown and a dead end. A stair in the market drops to the Undercity.

Undercity, 16×16. One room under the market. The stair is the only door.

Sahr Vey, 30×20. North gate is the Glass Oasis, the landing of the desert road from Elarion. Qasr Alun is south of the oasis and the end of that road. A stair at the oasis drops to the Buried Empire.

Buried Empire, 16×16. One chamber under the oasis. The stair is the only door.

Nivareth, 30×20. South gate is Frosthold, the other end of the ice road from Gravenhold. The prototype never says how that gap is crossed. Wintermere is north of the hold and has the stair underground. The Shattered Glacier is the north end. It faces empty ocean toward the woods and has no path there.

Khar’Duum, 30×16. Ironhold is the landing of the Wintermere stair. The Grand Foundry is the middle of the cavern. The Crystal Galleries are the deep end and a dead end.

Thalassar, 30×20. Pelagion is the harbor, the landing of the sea trip from Pearl Jetty. Coralspire is further out. The Abyssal Crossing is the deep end and a dead end. The return is the same harbor.

Aetherion, 30×16. Celestara is the dock, the landing of the Crown berth. The Floating Gardens are the next platform. The Starfall Archive is the far platform and the door to the Dominion.

Architect’s Dominion, 24×24. The Crucible is the landing from the Starfall Archive. The Endless Archive is the middle. The Silent Kingdom is the end of the atlas and a dead end.

## World edges

Every edge has two ends. A blank end is a dead end on purpose.

| Edge | From | To | Kind |
| --- | --- | --- | --- |
| Approach | Watchtower approach | Lower Courtyard | Walked seam |
| Ridge | Ridge | Thornpath | Walked seam |
| Coast road | Root-Crowned Gate | Coast road | Walked seam |
| Northern lane | Northern lane |  | None |
| Lookout | Coastal Lookout |  | None |
| Sanctuary stair | Old Well | Well chamber | Stair |
| Vault door | Well chamber | Vault exit stair | Key |
| First road | Briarwild west gate | Lantern Settlement | Pier |
| Capital road | Gravenhold west | Gilded Market | Walked seam |
| Ice road | Gravenhold north | Frosthold | Pier |
| Desert road | Elarion south | Glass Oasis | Pier |
| Crown berth | Crown District | Celestara | Sky pad |
| Last sky | Starfall Archive | Crucible | Sky pad |
| Harbor | Pearl Jetty | Pelagion | Pier |
| Winter stair | Wintermere | Ironhold | Under |
| Market stair | Gilded Market | Undercity | Under |
| Oasis stair | Glass Oasis | Buried Empire | Under |

## Wider Aetheryn

Aetheryn is five lands in open ocean. Nivareth is the northern continent, and Khar’Duum is under those mountains. The heartland, with Elarion and the Hollow Marches, is its own continent, and the capital road is a walked gap in the tree line. The opening woods are another continent. Sahr Vey is a warm continent of its own. A southern continent is cold and has no name yet, and it has no field. The prototype never wrote these crossings. On the story ROM they use tiles that already exist. A walked seam is an opening in the trees. A pier is the wooden bridge tile, used for the first road, the ice road, the desert road, and Pearl Jetty. A stair is the dungeon door, one tile, for the well, the vault, the undercity, Khar’Duum, and the Buried Empire. A sky pad is the stone floor at the Crown berth and again on Aetherion. Villages are one cottage, or two in Elarion. Each region has its own palette, baked from the same tiles. The ROM uploads that palette with the map. It does not recolor the sheets.

The pictures are the connected-fields canvas, the first-road canvas, the wider-Aetheryn canvas, and the geography canvas. That last one is the rough land. Named patches are the 30×30 fields. The water between the continents, the far coasts, and the island chain are blank on purpose, so later story can occupy them without moving these doors.
