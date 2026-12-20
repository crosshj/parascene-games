# The Last Dragonkin — what the game is

> The story order for the SNES version is [CANONICAL_path.md](CANONICAL_path.md). This file describes the browser prototype.

This file is the game in `dragonkin/browser-prototype/index.html`, for a version of that game on another machine. Words in backticks are lines the game speaks or writes down. `{name}`, `{n}`, and `{place}` stand in for a value filled in at the time. Page titles, button captions, build numbers, and the web page’s controls are left out. The plot retelling is [STORY_dragonkin.md](STORY_dragonkin.md). When they differ, this file is the game.

The game is one morning in Veyrwood, the night the village falls, and the first answers in the forest and on the coast. It stops after Ilyan Vey stays at the refuge. Era II and Era III are named and have no quests. Nothing sets chapter 2.

## Chapter

A new game is chapter 0, `Veyrwood — Before the Ashes`. Beginning the raid sets chapter 1, `Chapter 1 — The First Road`. Any other number would read `Chapter 2 — Embers of the Past`, and nothing writes that number.

The game opens with: `You arrive in Veyrwood on the morning of the Lantern Festival. The village is preparing for its yearly celebration.`

## Starting state

Coins: 180. Region: Veyrwood. Tile: 0, the northwest corner.

Active party, in turn order: Kael, Lyra, Theron, Mira. Bram is already on the reserve roster and is not in the party. The other six companions are not recruited.

Inventory: Potion 5, Herb 3, Ether 2, Iron Ore 3, Beast Hide 2, Ancient Root 0. No Pearl Shards.

Gems, all level 1 with 0 XP: Ember, Tide, Guardian, Might, Gale.

| Character | Weapon | Attack | Sockets | Armor | Defense | Sockets |
| --- | --- | --- | --- | --- | --- | --- |
| Kael | Hearthfang | +4 | Ember, empty | Village Scale Vest | +3 | Guardian |
| Lyra | Wayfarer Sword | +4 | Might, empty | Leather Coat | +2 | empty |
| Theron | Ashwood Bow | +3 | Tide | Scholar Mantle | +2 | empty |
| Mira | Tideglass Rod | +2 | Gale | Seafarer Robe | +2 | empty |

Every later recruit, until something is forged for them, has a Starter Weapon (+1 attack, one empty socket) and Travel Clothes (+1 defense, one empty socket).

Dragon form is dormant. The form name is already `Ember Wyrm`, and that name is already in the discovered list.

The Chronicle already contains one line: `The Vael’Thar guarded a memory older than the kingdoms.`

Bonds are empty, which means 0. Every quest starts `locked`. The raid has not begun.

## People

Kael Varyn is sixteen, Vael’Thar, a secluded dragonkin tribe in Veyrwood. The tribe protects an ancient sanctuary and a memory older than the kingdoms. His mother is never named. His personal defense stat is stored and never used in a fight. The same is true of every character’s defense stat. Armor defense is what fights use. Attack is used.

| Id | Name | Race | Role | Lv | HP | MP | Atk | Def | How they join |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| kael | Kael | Dragonkin | Ancestral fighter | 3 | 48 | 18 | 12 | 8 | Already in the party. `A young survivor carrying a power he does not understand.` |
| lyra | Lyra | Human | Swordswoman | 3 | 43 | 12 | 13 | 7 | Already in the party. `A sharp-tongued traveler who claims she only helps for the coin.` |
| theron | Theron | Sylvan | Scholar / archer | 3 | 35 | 28 | 9 | 6 | Already in the party. `A quiet historian with a suspiciously deep knowledge of old dragon lore.` |
| mira | Mira | Thalassi | Healer | 3 | 38 | 30 | 8 | 7 | Already in the party. `A gentle healer who hears memories in flowing water.` |
| bram | Bram | Dwarrow | Engineer | 2 | 52 | 10 | 12 | 12 | Already on the reserve roster. `A practical inventor whose business instincts are rarely practical.` |
| oren | Oren | Human | Spellblade | 2 | 50 | 16 | 10 | 13 | South Trail, tile 35. `A spellblade whose family legacy was built on a political lie.` |
| seris | Seris | Forsaken | Spirit mage | 2 | 34 | 34 | 7 | 6 | Whispering Clearing, tile 8. `A mysterious wanderer whose memories have been tampered with.` |
| rhydan | Rhydan | Dragonkin | Heavy warrior | 2 | 58 | 12 | 15 | 11 | Old Watchtower tile, tile 40. `An exiled dragonkin who distrusts the stories told about his people.` |
| pella | Pella | Veyari | Beast tamer | 2 | 36 | 22 | 10 | 7 | Lantern Grove, tile 12. `A beast tamer whose curiosity leads her to creatures other people overlook.` |
| nyx | Nyx | Auralith | Shadow specialist | 2 | 32 | 32 | 8 | 8 | Ruined Alcove, tile 45. `A trained shadow operative learning to choose her own purpose.` |
| tavi | Tavi | Sylvan | Martial artist | 2 | 40 | 20 | 11 | 8 | North Clearing, tile 6. `A martial artist whose humor hides a fear of disappointing the people he loves.` |
| ves | Vesper | Thalassi | Arcane controller | 2 | 39 | 18 | 13 | 7 | Coastal Lookout, tile 42. `An arcane controller whose family was erased after uncovering the Architects’ purpose.` |

The party holds at most four and at least one. Reserves can be swapped in outside battle. The last character cannot be removed. Adding someone places them at the end of the turn order.

Each recruit joins the reserve, not the active party. A second visit says only `You find the place quiet for now.` and still allows any other talk on that tile.

- Oren, tile 35: `Oren, a former royal guard, offers his shield and experience to protect travelers on the road.`
- Seris, tile 8: `A pale-haired stranger watches the tree line. “You carry an echo that does not belong to you,” she says. Seris agrees to travel with you, though she refuses to explain how she knows your name.`
- Rhydan, tile 40: `A scarred dragonkin blocks the trail. After a tense exchange about the Vael’Thar, Rhydan decides he would rather learn the truth beside Kael than chase rumors alone.` Talking here while the warden can still rise starts that fight and recruits Rhydan on the same visit.
- Pella, tile 12: `Pella emerges from behind a tree, insisting she has been following the party for three days and was absolutely not lost.`
- Nyx, tile 45: `A crystalline figure awakens in a ruined alcove. Nyx asks to see the world beyond the chamber.`
- Tavi, tile 6: `Tavi is calming a stubborn woodland beast. After a brief misunderstanding, the beast decides Kael smells trustworthy.`
- Vesper, tile 42: `Vesper studies a weathered sea chart. She recognizes Kael’s relic and offers to guide the party through forbidden coastal routes.`

Those seven tiles use the Veyrwood talk script. That script also runs in the Old Watchtower region, because that region has no talk of its own. It does not run in Briarwild, the Ashen Coast, or the memory vault. Bram’s yard line is separate and is below.

Bram’s introduction from the brush plays on the first victory of any fight, even though he is already on the roster: `A stocky engineer emerges from the brush. “You handled that reasonably. I am Bram. I build things that make handling things easier.” Bram is now available in the roster.` The Training Yard’s unused line plays only if Bram is absent from the roster, which a fresh game never is: `Bram: “That training dummy is a disgrace to engineering. I can make you a better one. For a modest fee.”` He would then join the reserve. A fresh yard visit says: `Bram: “If it has moving parts, I can improve it. If it does not, I can add moving parts.”`

Named people who are not companions: Lio, a child at the festival; his grandmother, unnamed, who taught the village song; Lyra’s older sister, unnamed, who taught Lyra a verse; Ilyan Vey; Vaelor, no other name. The elder, baker, courier, hunters, lighthouse keeper, pearl diver, Sylvan scout, older guard, refuge leader, and sanctuary keeper are unnamed. Kael’s mother is unnamed. The Seven Architects have no individual names. No Ascendant appears in person.

## The world

The world is Aetheryn. The atlas says: `Travel between currently playable regions. The atlas records all ten major territories; future-era destinations remain visible but sealed in this prototype build.` It then lists thirteen regions, eight of them sealed.

The peoples, as the game states them: `Dragonkin: descendants of ancient dragon-blooded lineages. Their ancestral abilities are tied to memory, emotion, and the First Flame.` `Humans: adaptable peoples whose kingdoms grew around trade routes and old ruins.` `Sylvans: forest peoples who preserve histories through living memory and song.` `Dwarrow: underground city-builders and master artisans.` `Thalassi: aquatic peoples who believe the sea remembers every life it has touched.` Forsaken, Veyari, and Auralith are companion races and are not given their own paragraph. The Hollow Marches are Forsaken settlements. Aetherion is the floating Auralith cities.

`Dragonkin civilization was never a single unified culture. Seven houses carried different responsibilities and philosophies.` The story’s separate line is `The Seven Houses: Vael’Thar, Ashkara, Thal’Veyr, Korvath, Zephyra, Noctyra, and Elyndor each carried a different dragonkin tradition. Their disagreements helped shape the ancient rebellion.`

| House | Charge | Line |
| --- | --- | --- |
| Vael’Thar | Ancestral memory | Never forget those who came before. |
| Ashkara | Fire and guardianship | Strength exists to protect, not dominate. |
| Thal’Veyr | Water and healing | Life is a responsibility. |
| Korvath | Earth and craftsmanship | What you create outlives you. |
| Zephyra | Wind and exploration | No living thing should be owned. |
| Noctyra | Shadows and secrets | Truth must be protected. |
| Elyndor | Celestial knowledge | Knowledge without compassion is dangerous. |

Thal’Veyr is also the name of a dragonkin refuge older than the coastal kingdoms. The sea remembers that name. Official histories erased it.

The world history, always available: `The dragonkin rebellion began when Memory Keepers discovered that Aetheryn was not the first world. The Preservationists sought a way to free the world without destroying it; the Severance faction wanted the Genesis Engine destroyed; the Ascendants wanted dragonkin to control it. The Architects exploited those divisions.`

The story words the same split as: `Preservationists sought a safe path to freedom; Severance demanded the Engine’s destruction; Ascendants wanted dragonkin to take control.`

The bell note, always available: `A forgotten bell was placed at the edge of the old forest road. Its fragments were scattered to prevent a sealed guardian from being disturbed. The bell does not summon the dead; it preserves the names of people erased from the record.`

The story opens under `Chapter 1: Before the Ashes — Lantern Festival Day`. `Kael Varyn is a sixteen-year-old member of the Vael’Thar, a secluded dragonkin tribe living in Veyrwood. The tribe protects an ancient sanctuary and a memory older than the kingdoms.` `Today is the Lantern Festival. The village is full of ordinary worries, friendly rivalries, and small celebrations. None of its people know that an armed force is approaching through the forest.`

The card `Current objectives` always lists these, and it does not remove them after they are done: `Explore the village.` `Speak with the villagers in the square.` `Visit the old well and training yard.` `Prepare for the Lantern Festival.` `Follow local requests and learn the names of the people who call Veyrwood home.` `Investigate the old watchtower when the elder’s field note points you there.`

When the mother’s quest is complete, a card titled `A Mother’s Last Promise` says: `Kael learned that his mother belonged to the Preservationists but refused to let any faction claim the sanctuary. She divided its seal and left him the freedom to choose what should be protected.`

Quest journal note, always visible: `Some quests begin through ordinary conversations. Revisit familiar places after major story events; characters remember what you have done. Era II and Era III questlines are recorded in the design atlas but are not playable in this early build.` Every quest is listed from the start, including locked ones, so the journal text below is readable before the quest begins.

## Regions

Travel, including choosing the region you are already in, says `The party travels to {name}.` and places the party on tile 0. Choosing the current region still does that, so it sends the party back to the northwest corner. Sealed regions cannot be entered. A region the game does not know is replaced with Veyrwood.

The level ranges are labels. They do not change enemy stats.

| Id | Name | Label | Opens when | Card text | Places named on the card |
| --- | --- | --- | --- | --- | --- |
| veyrwood | Veyrwood | Lv. 1–4 | Always | The Vael’Thar home forest. Familiar paths conceal older secrets. | Village Square, Old Well, Training Yard, Mosslight Clearing |
| briarwild | Briarwild | Lv. 3–6 | The briarwolf quest is complete, or the village has fallen | A tangled woodland where the roots grow around forgotten stone roads. | Thornpath, Fallen Shrine, Hunter’s Rest, Root-Crowned Gate |
| watchtower | Old Watchtower | Lv. 5–8 | The Watchtower Warden has been defeated | A broken sentinel built over a sealed memory chamber. | Lower Courtyard, Collapsed Archive, Memory Chamber, Summit |
| ashen_coast | Ashen Coast | Lv. 8–12 | The Well That Remembers has been claimed | A salt-worn coast where the tide returns fragments of lost histories. | Driftglass Shore, Saltmarket, Drowned Steps, Tide Observatory |
| memory_vault | First Ember Memory Vault | Lv. 10–13 | The Second Objective is complete | An ancient chamber outside ordinary time, accessible only to the bearer or guardians of the First Ember Key. | Threshold Hall, Threefold Gallery, Memory Atrium, Genesis Record Chamber |
| elarion | Elarion | Era II | Never | Human capital; planned for the seven-year timeskip. | Crown District, Gilded Market, Undercity, Scholar’s Quarter |
| kharduum | Khar’Duum | Era II | Never | The underground Dwarrow kingdom; planned region. | Ironhold, Grand Foundry, Crystal Galleries |
| thalassar | Thalassar | Era II | Never | The underwater Thalassi kingdoms; planned region. | Pelagion, Coralspire, Abyssal Crossing |
| sahrvey | Sahr Vey | Era II | Never | Desert kingdoms and buried civilizations; planned region. | Qasr Alun, Glass Oasis, Buried Empire |
| nivareth | Nivareth | Era II | Never | Frozen frontier and ancient observatories; planned region. | Frosthold, Wintermere, Shattered Glacier |
| hollowmarches | The Hollow Marches | Era II | Never | Forsaken settlements and forgotten battlefields; planned region. | Gravenhold, Lantern Settlement, City Without Names |
| aetherion | Aetherion | Era II | Never | Floating Auralith cities above the clouds; planned region. | Celestara, Floating Gardens, Starfall Archive |
| dominion | Architect’s Dominion | Era III | Never | The Seven Architects’ territories; final campaign region. | Crucible, Endless Archive, Silent Kingdom |

Mosslight Clearing, Drowned Steps, Threefold Gallery, and Memory Atrium are card names only. They are not tile names. The coast opens when the well reward is claimed, which is after the warden dies and after the player claims the quest. The Old Watchtower region opens at the moment the warden dies, before that claim. Beating the Rootbound Colossus says the coast road is open. That sentence is not the coast’s unlock.

An unknown region name falls back to the label Veyrwood.

## The map

Every region is the same 7 by 7 grid. Index = row × 7 + column. Row 0 is north. Column 0 is west. Every tile can be walked. There are no walls.

Arriving in a region says one of these. The vault line only in the vault, the Briarwild line only in Briarwild, and the Veyrwood line in every other region, including the coast and the watchtower.

- Vault: `Explore the First Ember Memory Vault. The three memory sigils are hidden in its side chambers.`
- Briarwild: `Explore the Briarwild, where old roads vanish beneath living roots.`
- Everywhere else: `Explore Veyrwood, visit familiar places, and speak with the people who live here.`

A tile with no name below uses the region default: `Veyrwood Forest Path`, `Briarwild Trail`, `Watchtower Ruins`, `Ashen Coast`, or `Memory Vault Passage`.

| Tile | Veyrwood | Briarwild | Old Watchtower | Ashen Coast | Memory vault |
| --- | --- | --- | --- | --- | --- |
| 2 | Hunter’s Lookout | Foxfire Turn | | | |
| 3 | | Thornpath Entrance | Lower Courtyard | Driftglass Shore | Threshold Hall |
| 4 | | | | North Star-Plate | |
| 5 | | | | | |
| 6 | North Clearing | | | | |
| 8 | Whispering Clearing | Briar Hollow | Guardroom | | Memory Gallery |
| 10 | | Fallen Shrine | Broken Stair | Saltmarket | |
| 12 | Lantern Grove | | | | |
| 16 | | Old Sylvan Camp | Old Barracks | | |
| 17 | Fallen Log Bridge | Rootbridge | Collapsed Archive | Tide Steps | Mercy Alcove |
| 18 | Old Well | | | Sunken Star-Plate | |
| 24 | Village Square | Whispering Stones | Memory Chamber | Drowned Shrine | Threefold Atrium |
| 31 | Training Yard | Hunter’s Rest | Sentinel Hall | Pearl Jetty | Genesis Record Chamber |
| 32 | | Mosswell | Sealed Passage | West Star-Plate | |
| 35 | South Trail | | | | |
| 38 | | Murmur Glade | Spiral Gallery | Tide Observatory | Echo Bridge |
| 40 | Old Watchtower | Warden’s Steps | Warden’s Gate | | Origin Archive |
| 42 | Coastal Lookout | | | | |
| 43 | Courier’s Rest | | | | |
| 45 | Ruined Alcove | Root-Crowned Gate | Summit | Stormwatch Point | Exit Stair |

Rest is only at Briarwild tile 31. It costs 20 crowns and restores HP and MP for the active party only. `The party rests at Hunter’s Rest. The fire burns low, and for once nobody is in a hurry to speak. HP and MP fully restored for 20 crowns.` Too poor: `The hunter’s camp asks for 20 crowns to cover food and supplies.`

## What walking does

One step can print more than one line. The checks run in this order. A check with a region name runs only there. A check without a region name runs on that tile index everywhere, unless the mother’s-seal check just succeeded, because everything from the lens check downward is attached to that seal check’s else.

1. Memory vault, quest `active`, tiles 8, 24, or 40, not yet taken. The sigil is named by visit order, not by which tile: Memory, then Mercy, then Freedom. `A memory sigil awakens: {name} ({n}/3). Its light forms a line of text: “A world is not preserved by keeping it unchanged.”` The third: `All three sigils are restored. The central seal asks for the three principles in the correct order. Open the Quest Journal to align them.` The quest becomes `puzzle`.
2. Briarwild, witness quest `active`, tiles 11, 29, or 44. By visit order: `a field journal signed by Ilyan Vey`, `a charcoal map showing the old Dragonkin refuge`, `a testimony describing why the Severance faction split`. `A witness record is recovered: {record} ({n}/3).` The third: `The records identify Ilyan Vey, a Dragonkin who deserted the Severance faction. Return to the refuge marker at tile 34 and speak with him.` The quest becomes `ready`.
3. Briarwild, after the fall, aftermath quest `active`, tiles 1, 19, or 34. By visit order: `a child’s charcoal drawing of the lantern arch`, `a guard’s account of the river crossing`, `a folded note written by a sanctuary keeper`. `A survivor entrusts Kael with {witness} ({n}/3). Each testimony remembers someone who helped others escape.` The third: `The three testimonies tell one story: Kael’s mother quietly prepared the refuge long before the attack. Return to Hunter’s Rest (tile 31) and speak with the survivors.` The quest becomes `ready`.
4. Briarwild, Second Objective `active`, tiles 7, 25, or 41. By visit order: `a torn Ashen field map marked with a route beneath the Old Well`, `a coded order identifying the sanctuary seal as the primary target`, `a witness notation naming the object “the First Ember Key”`. `Kael recovers {clue} ({n}/3). The order confirms the attackers were searching for an object, not simply destroying the village.` The third: `The three records reveal the hidden name: the First Ember Key. Return to the Old Well in Veyrwood (tile 18). The old passage may finally open.` The quest becomes `ready`.
5. Veyrwood only, mother’s quest `active`, tiles 5, 26, or 44. By visit order: `a copper memory-disc`, `a ribbon sealed with the Vael’Thar crest`, `a fragment of the sanctuary’s blue glass`. `Kael recovers {piece} ({n}/3). The object warms in his hand, as if it recognizes him.` The third: `The three pieces form the signet carried by Kael’s mother. Return to the Old Well (tile 18); the stones below it have begun to answer.` The quest becomes `ready`. If this one matches, the rest of the list does not run.
6. Ashen Coast, lighthouse quest `active`, tiles 5, 22, or 42. `A tideglass lens-fragment is recovered ({n}/3). The pieces carry the same faint memory-song.` The third: `The three lens-fragments align. Return to the Drowned Shrine at tile 24.` The quest becomes `ready`.
7. Ashen Coast, observatory quest `active`, tiles 4, 18, or 32. `A star-plate locks into the observatory’s floor ({n}/3). Its markings describe the sky above an older world.` The third: `All three star-plates are aligned. Return to the Tide Observatory at tile 38.` The quest becomes `ready`.
8. Ashen Coast, star-names quest `active`, tiles 12, 27, or 46. By visit order: `a child’s lullaby`, `a harbor registry`, `a farewell spoken beneath an unfamiliar moon`. `The observatory releases {label} from its memory vault ({n}/3).` The third: `Three fragments form a single testimony. Return to the pearl diver at the Tide Observatory approach (tile 31).` The quest becomes `ready`.
9. Briarwild, bell quest `active`, tiles 5, 22, or 42. `A silver bell-fragment hums beneath the roots ({n}/3).` The third: `The three fragments resonate together. Return to the Root-Crowned Gate.` The quest becomes `ready`.
10. Briarwild, whispers quest `active`, tiles 8, 24, or 38. `A trapped voice releases a memory-fragment ({n}/3). The sound resembles a name spoken through leaves.` The third: `The three voices join into one clear note. Return to the Fallen Shrine.` The quest becomes `ready`.
11. Briarwild, sylvan quest `active`, tiles 16, 32, or 40. `You recover a bundle of moon-moss medicine ({n}/3).` The third: `The medicine bundles are ready. Return to the hunter’s camp.` The quest becomes `ready`.
12. Any region, courier quest `active`, tile 43. `You find a weatherproof satchel beneath a fallen branch. A delivery seal bears the village baker’s mark. Return it to the square.` The quest becomes `ready`.
13. Any region, hunter quest `active`, tile 2. `You recover the hunter’s map from a broken trail marker. Its notes reveal a safer route through Briarwild. Return to the hunter at the Whispering Clearing.` The quest becomes `ready`.
14. Any region, timber quest `active`, tile 17. `You gather a bundle of straight, dry timber. Bram can use it to repair the village practice dummy. Return to the Training Yard.` The quest becomes `ready`.
15. Any region, names quest `active`, tiles 6, 12, or 35. `Recovered a keepsake from Veyrwood ({n}/3). Each object carries a name Kael remembers.` The elder later speaks each name aloud. The names are not written anywhere in the program. The third: `All three keepsakes are recovered. Return to the village square and speak with the elder.` The quest becomes `ready`.
16. Any region, echoes quest `active`, tiles 2, 16, or 44. By visit order, the Chronicle gains `The Festival Bell`, `A Child’s Promise`, and `The First Flame`. `An Ancestral Echo awakens ({n}/3). A forgotten memory settles into the Chronicle.` The third: `Three Ancestral Echoes have been gathered. Return to the old well.` The quest becomes `ready`.
17. Otherwise, if the region is Briarwild: `{place}: wind moves through the roots like distant conversation.`
18. Otherwise tile 18, in every remaining region: `An elderly villager studies the old well. “The stones remember more than we do,” she mutters.`
19. Otherwise tile 31: `A pair of young villagers practice with wooden swords. One challenges Kael to a friendly spar.` There is no spar fight.
20. Otherwise tile 24: `Festival lanterns sway above the square. Someone is burning the sweet cakes again.`
21. Otherwise tiles 6, 12, or 35: if the lantern quest is `active` and that tile is new, `You recover a festival lantern component ({n}/3).` The third: `All three lantern components have been found. Return to the village square.` The quest becomes `ready`. If not, `You search the clearing. The forest is quiet, but old footprints cross the path.`
22. Otherwise: `You explore another quiet lane in Veyrwood.`

So a walk across the Drowned Shrine, coast tile 24, says the sweet-cakes line. Talking there is the shrine. A vault sigil on tile 24 also adds the cakes line, because the sigil check does not stop the later checks.

## What talking does

Talk in the memory vault, the Ashen Coast, or Briarwild uses that region’s script and then stops. Everywhere else, including the Old Watchtower region, uses the Veyrwood script on the same tile numbers. One talk can print several lines. Fights that start here replace the screen immediately.

### Veyrwood script

**Tile 24, Village Square.** If the lanterns are complete and the song quest is locked, Lio starts it. If the song quest is active and both Lyra’s verse and the elder’s verse have been heard, the quest becomes `ready`. A ready courier quest then completes: `The baker recognizes the seal and thanks Kael. Quest complete: The Courier’s Last Mile. Reward: 65 crowns and 1 Ether.` A ready names quest completes next: `The elder accepts the keepsakes and speaks each name aloud. Quest complete: The Names We Carry. Reward: 100 crowns and an Ancestral Memory Core.` Then these three lines always print: `Lyra: “If this festival has another speech about ancestral responsibility, I am leaving.”` `Kael: “You came here for the food.”` `Lyra: “And I intend to honor that commitment.”` Then a ready lantern quest completes: `The lantern keeper thanks the party. Quest complete: A Festival Mended. Reward: 90 crowns and 2 potions.`

Lio’s start: `The lanterns rise above Veyrwood. A child named Lio hums a melody while tying a ribbon to the festival arch. “My grandmother says this song helped the village remember one another when the roads were closed. Will you hear how it goes?” Quest started: The Song Before Dawn. Speak with Lyra at the Training Yard (31), then the elder at the Old Well (18), and return here.`

When both verses are in: `The melody returns in full: a simple promise that no name should be left outside the circle of memory. Lio asks what the village should do with the song. Open the Quest Journal to choose.`

**Tile 18, Old Well.** In order:

- If the Second Objective is locked, the tracker quest is complete, and the mother’s quest is complete, the well starts the Second Objective. It does not stop the rest of this list.
- If the Second Objective is `ready`, the Severance Envoy fight starts and the talk stops. `The old well opens onto a chamber that was never part of the sanctuary plans. A masked envoy steps from the memory vault carrying a blade etched with the Severance faction’s mark. “The key must not survive. No one should be allowed to choose what comes after the Engine.” The party prepares to defend the evidence.`
- If it is `choice` or `complete`, the key line for that state prints, and the list continues.
- If the mother’s quest is `ready`, the Sanctuary Sentinel fight starts and the talk stops. `The signet opens a seam beneath the well. A guardian rises from the sanctuary stair, its voice carrying the memory of Kael’s mother: “If he comes here, let him choose what he becomes.” The Sentinel tests whether Kael seeks only vengeance or can protect what remains.`
- If the mother’s quest is locked, the well quest is complete, and the song quest is complete, the mother’s quest starts and the talk stops.
- If the mother’s quest is complete: `The sanctuary stair remains open. Kael keeps his mother’s signet close, not as an answer to every question, but as proof that she trusted him with a choice.`
- If the song quest is active and the elder has not yet taught the verse, she does so now.
- A ready echoes quest completes: `The old well resonates with the three echoes. Quest complete: Echoes of Yesterday. Reward: 80 crowns and an Ancestral Memory Core.`
- If the names quest is locked and the lanterns are complete, the names quest starts: `Quest started: The Names We Carry. Recover keepsakes at forest clearings 6, 12, and 35, then return to the village square.`
- If the echoes quest is locked and the names quest is complete, the echoes quest starts: `Quest started: Echoes of Yesterday. Search tiles 2, 16, and 44 for memories preserved in the forest.`
- Then, on every well talk that did not stop for a fight or for the mother’s quest starting: `Elder: “The Vael’Thar were entrusted with a memory older than the kingdoms. Never mistake silence for ignorance.”` and `The elder gives Kael a sealed field note. It mentions an old sanctuary beneath the forest.` If the well quest is still locked, it starts: `Quest started: The Well That Remembers. Investigate the old watchtower at tile 40.`

The Second Objective start: `The old well answers the field order in Kael’s hands. Beneath the rim, a second inscription appears: “The First Ember Key opens the memory vault, not the Genesis Engine.” Theron recognizes the phrase from the tracker’s redacted order. Quest started: The Second Objective. Search the Briarwild for three records at tiles 7, 25, and 41, then return here.`

While the key is waiting for a choice: `The First Ember Key rests in Kael’s hands. It is not a weapon or a control device. It opens a sealed memory vault. The party still has to decide who should carry it and what should be done with its knowledge. Open the Quest Journal to choose.`

After the choice, carry: `Kael carries the First Ember Key. It hums when he approaches old Dragonkin inscriptions.` Protect: `The First Ember Key remains protected by the refuge keepers. Mira visits the chamber to ensure its memory is treated as a responsibility, not a prize.`

The mother’s quest start: `The old well answers the restored festival song with a second melody, one Kael remembers from childhood. The elder recognizes the signet pattern scratched beneath the rim. “Your mother came here before you were born. She left three pieces of her sanctuary seal so no single faction could claim the passage.” Quest started: A Mother’s Last Promise. Recover the seal pieces at tiles 5, 26, and 44, then return here.`

The elder’s verse: `Elder: “That melody was sung before the Vael’Thar built their sanctuary. It was never a war song. It was a promise that every child, stranger, and wanderer belonged beside the same fire.” The elder teaches Kael the missing verse.`

**Tile 31, Training Yard.** Lyra’s verse, if the song is active and she has not given it. Then a ready timber quest completes: `Bram uses the timber to rebuild the practice dummy, then hands Kael two iron bars left over from the frame. Quest complete: A Better Practice Dummy. Reward: 45 crowns and 2 Iron Ore.` Then, if timber is locked and any fight has been won, timber starts: `Quest started: A Better Practice Dummy. Find straight timber near the Fallen Log Bridge at tile 17 and bring it back to Bram.` Then, if lanterns are locked, lanterns start: `Quest started: A Festival Mended. Find missing lantern components in the forest clearings at 6, 12, and 35.` Then Bram’s yard line.

Lyra’s verse: `Lyra listens to Lio’s melody, then quietly adds a verse she learned from her older sister. “I used to think songs like this were childish. Then I spent a winter on the road and realized they are how people carry home with them.” She asks Kael to remember the tune.`

**Tile 35, South Trail.** If the courier quest is locked, it starts. Otherwise: `The courier checks the trail again. “If the satchel turns up, the baker needs it before sunset.”` Then Oren’s recruit.

Courier start: `A tired courier asks for help. His satchel slipped from his pack on the trail. Quest started: The Courier’s Last Mile. Search Courier’s Rest at tile 43, then return the satchel to the village square.`

**Tile 8, Whispering Clearing.** A ready hunter quest completes: `The hunter studies the map and marks a forgotten road. Quest complete: The Hunter’s Mark. Reward: 55 crowns and a Gale Gem.` If it is locked and any fight has been won, it starts. Then Seris’s recruit.

Hunter start: `A hunter asks Kael to retrieve a map lost near the northern lookout. Quest started: The Hunter’s Mark. Search tile 2 and return here.`

**Tile 40.** If the well quest is active and the warden is not yet defeated: `The watchtower stones match the elder’s field note. A buried guardian awakens, its body formed from roots and old armor.` The Watchtower Warden fight starts. Then Rhydan’s recruit.

**Tiles 12, 45, 6, and 42** recruit Pella, Nyx, Tavi, and Vesper. **Any other tile:** `A villager waves. “Enjoy the festival, Kael.”`

### Briarwild

The checks stop at the first match.

**Tile 34, and the memory-vault quest is complete.** This is Ilyan.

- Witness locked: `A cloaked Dragonkin steps from the trees. “My name is Ilyan Vey. I served the Severance faction until I learned what Vaelor was truly seeking. He believes destroying the Genesis Engine will free us, but his commanders have begun treating every disagreement as betrayal. Find my three records at tiles 11, 29, and 44. They explain why our faction broke apart.” Quest started: The Witness Who Stayed.`
- Ready: the Severance Pursuer fight. `A signal flare cuts through the canopy. Ilyan recognizes the response: “They found me.” A Severance Pursuer arrives to silence the witness and reclaim the records.`
- Choice: `Ilyan waits beside the refuge marker. The records are safe, but their future is yours to decide. Open the Quest Journal.`
- Complete: `Ilyan has chosen to remain with the refuge. He will help the survivors understand the faction conflict without asking them to join it.`
- Any other witness state: `Ilyan: “The Severance faction began as a demand for freedom. Somewhere along the way, some of its leaders decided freedom meant nobody could disagree with them.”`

If the vault quest is not complete, tile 34 is not Ilyan. It falls through the list below.

**Tile 3, after the fall.** Aftermath locked starts The Names Beyond Ridge: `At the Thornpath entrance, a small group of Veyrwood survivors has made a temporary refuge. An older guard recognizes Kael’s mother’s signet. “She prepared this road before any of us knew there would be an evacuation.” Quest started: The Names Beyond Ridge. Recover three survivor testimonies at tiles 1, 19, and 34, then return to Hunter’s Rest (31).` Aftermath complete: `The refuge has become a small settlement. The survivors are rebuilding without pretending the old home can simply be replaced.` Otherwise: `The refuge leader watches the trail. “People keep arriving. Some have stories. Some only have names.”`

**Tile 31, after the fall.** This replaces the Sylvan scout. Ready: `The survivors gather around the Hunter’s Rest fire. The three testimonies are ready. Open the Quest Journal to decide whether Kael tells them what he learned about his mother or lets them keep the refuge free of another burden.` Complete, if Kael told the truth: `The guard has begun recording the truth about Kael’s mother in the refuge ledger. Theron helps preserve every witness account.` Complete, if he sheltered it: `Mira helps the survivors establish a quiet memorial. The refuge is allowed to become a home before it becomes a place of history.` Otherwise: `The hunter has given the survivors the larger shelter. “The fire is small, but nobody has to sit outside it.”` Rest is still available here.

**Tile 40, after the fall, aftermath complete, and the tracker quest `active`.** The Ashen Tracker fight starts and the talk stops. `A masked scout steps from the Warden’s Steps. The Ashen insignia on his cloak matches the attackers at Veyrwood. He carries a field order bearing Vaelor’s seal. The scout raises his weapon rather than surrendering the document.`

**Tile 45, after the fall.** This replaces the bell gate. `The ridge overlooks the distant smoke where Veyrwood stood. The survivors have begun marking the names of those who reached safety. No one calls this place home yet.` The bell cannot be started, continued, or fought here after the fall. Fragments can still be walked if the quest was already active.

**Tile 10, Fallen Shrine.** Ready: the Hollowroot Guardian fight. `The three voices gather beneath the shrine. A guardian rises from the roots, not to attack the party, but to keep the memory buried. Seris whispers: “It is afraid of being forgotten.”` Locked: `Quest started: The Forest That Whispers. Seris hears three voices trapped in the Briarwild. Find their fragments at Briar Hollow (8), Whispering Stones (24), and Murmur Glade (38), then return here.` Seris does not have to be in the party. Complete: `The shrine is quiet now. Seris can still hear the three voices, but they no longer sound afraid.` Otherwise: `Seris: “The shrine is not haunted. It is remembering people who were never given a proper goodbye.”`

**Tile 31, before the fall.** Ready completes The Lost Sylvan: `The scout returns to the trail and gives the party four healing herbs. Quest complete: The Lost Sylvan. Reward: 90 crowns and 4 Herbs.` Locked: `A wounded Sylvan scout asks for moon-moss medicine. Quest started: The Lost Sylvan. Gather medicine at Old Sylvan Camp (16), Mosswell (32), and Warden’s Steps (40), then return here.` Otherwise: `The hunter keeps watch over the trail. “The forest is dangerous, but it is not our enemy.”`

**Tile 45, before the fall.** If the bell is `ready`, the Rootbound Colossus fight starts. `The bell-fragments awaken the gate. Beneath the roots, an ancient guardian unfolds from the earth. Theron recognizes the markings: this was built to protect a passage, not imprison it.` If the bell is locked and the whispers quest is complete, the bell quest starts: `Quest started: The Bell Beneath Roots. A hidden passage answers the memory-fragments. Find three silver bell-fragments at tiles 5, 22, and 42, then return to the Root-Crowned Gate.` If the bell is complete: `The old gate stands open. Beyond it, the coast road waits. The bell now rings only when someone remembers the forgotten.` If the whispers are complete and the bell is in some other state: `The Root-Crowned Gate opens a little farther. Beyond it, the old road continues toward the coast.`

**Any other Briarwild tile:** `{place}: the Briarwild holds its breath around the party.`

### Ashen Coast

**Tile 10, Saltmarket.** Locked starts the lighthouse quest: `The keeper of Saltmarket shows Kael a cracked tideglass lens. “The observatory used this to read memories carried by the tide. Three pieces were swept inland. Find them at Driftglass Shore (5), Tide Steps (22), and Stormwatch Point (42).” Quest started: The Lighthouse That Remembers.` Driftglass Shore is tile 3; the fragment tile 5 has no coast name. Tide Steps is tile 17; the fragment is tile 22, which also has no coast name. Stormwatch Point is tile 45; the fragment is tile 42, which has no coast name. Complete: `The lighthouse keeper keeps the restored lens covered when the tide is high. “Some memories deserve shelter, not display.”` Otherwise: `The keeper watches the horizon. “The tide brings back what the world tries to bury.”`

**Tile 24, Drowned Shrine.** If the lighthouse quest is `ready`, the Drowned Memory fight starts. `The lens catches a memory beneath the waves. A figure made of seawater and broken light rises from the shrine. Mira recognizes the shape as a memory given a guardian’s duty.` Otherwise: `The Drowned Shrine is older than the coastal kingdoms. Its carvings show dragonkin carrying a light through a flooded city.`

**Tile 38, Tide Observatory.** If the lighthouse quest is not complete: `The Tide Observatory remains dark. The lighthouse lens must be restored before its star mechanism can awaken.` If the observatory quest is locked: `The restored lens casts three constellations across the observatory floor. An inscription reads: “The first world was not beneath the sea, but reflected in it.” Quest started: The Observatory’s Last Lesson. Align the star-plates at tiles 4, 18, and 32, then return here.` Ready: the Astral Tidekeeper fight. `The star-plates ignite. A guardian of salt, starlight, and forgotten names descends from the ceiling. Theron realizes the observatory mapped a sky that no longer exists.` Complete: `The observatory’s mechanism now turns slowly. Its star-map records a constellation absent from Aetheryn’s current sky.` Otherwise: `The observatory waits. The three star-plates remain out of alignment.`

**Tile 31, Pearl Jetty.** If the observatory quest is complete and star-names is locked: `The pearl diver recognizes the impossible constellation in Theron’s notes. “My grandmother sang a lullaby about a harbor that never existed. The observatory kept more than maps. Find its three memory testimonies at tiles 12, 27, and 46. Quest started: The Names Beneath the Stars.”` Ready: `The diver waits while the party decides what should happen to the testimony. Open the Quest Journal to make the choice.` Complete: `The pearl diver has begun teaching the old lullaby to the children of Saltmarket. The words are no longer hidden.` Otherwise: `A pearl diver offers supplies and tells the party that the observatory bell has not rung in decades.` No supplies are added.

**Any other coast tile:** `{place}: the tide leaves pale glass and fragments of old songs along the shore.`

### Memory vault

**Tile 31.** Locked: `The First Ember Key opens the threshold. A voice without a body speaks: “The Engine remembers a world before this one. Restore the three principles at tiles 8, 24, and 40, then align them in the Chronicle.” Quest started: The First Ember Memory Vault.` The alignment is the Quest Journal, not the Chronicle tab. Ready: the Aethernal Memory Warden fight. `The Genesis record chamber opens. A guardian assembled from preserved memories rises before the party. It speaks with thousands of voices: “You may remember the world. You may not mistake memory for ownership.”` Complete: `The record chamber is quiet. The preserved testimony now waits in the Chronicle, beyond the reach of any single faction.` Otherwise, including during the puzzle: `The chamber awaits three principles: Memory, Mercy, and Freedom.`

**Any other vault tile:** `{place}: fragments of an older world shimmer in the walls.`

## Quests

A quest moves through `locked`, `active`, `ready`, and `complete`. Some fights and decisions also use `boss`, `choice`, and `puzzle`. `Side stories, local requests, and discoveries are recorded here. Quest choices and completion flags persist in your save.` The vault puzzle says `The seal remembers three principles. Align them in the right order.` The only words it accepts are Memory, Mercy, and Freedom, and it can be cleared.

A quest reward listed on a fight is on top of the standard victory, which is defined in the combat section. A quest reward listed on a conversation does not grant a level.

| Id | Journal title | Journal text | Starts | Finishes |
| --- | --- | --- | --- | --- |
| lanterns | A Festival Mended | Recover three missing lantern components and return to the village square. | Training Yard, any time | Square, when ready. 90 crowns, 2 Potions. `The lantern keeper thanks the party.` |
| well | The Well That Remembers | Read the elder’s field note, then investigate the old watchtower at tile 40. | Old Well, any time | Defeat the Watchtower Warden, then claim in the journal. The claim is the awakening. |
| wolf | A Thorn in the Trail | Defeat the briarwolf threatening the forest path. | The story sets it active as the fight starts | Victory while it is active. No extra crowns. `The forest path is safer now.` |
| names | The Names We Carry | After the festival is repaired, recover three personal keepsakes from Veyrwood’s forest clearings. | Old Well, once lanterns are complete | Square. 100 crowns, an Ancestral Memory Core. The elder speaks each name aloud. The names are not in the program. |
| echoes | Echoes of Yesterday | Find three Ancestral Echoes preserved in the forest and return to the old well. | Old Well, once names are complete | Old Well. 80 crowns, an Ancestral Memory Core. |
| courier | The Courier’s Last Mile | Recover a courier’s missing satchel at tile 43 and return it to the village square. | South Trail | Square. 65 crowns, 1 Ether. |
| hunter | The Hunter’s Mark | Recover a hunter’s map at tile 2 and return it to the Whispering Clearing. | Whispering Clearing, after any victory | Same tile. 55 crowns, a Gale Gem. |
| wood | A Better Practice Dummy | Gather straight timber at tile 17 and bring it to Bram at the Training Yard. | Training Yard, after any victory | Same tile. 45 crowns, 2 Iron Ore. `Bram uses the timber to rebuild the practice dummy, then hands Kael two iron bars left over from the frame.` |
| whispers | The Forest That Whispers | Recover three trapped memory-fragments in Briarwild and face the guardian beneath the Fallen Shrine. | Fallen Shrine | Hollowroot, while the quest is still `ready`. 140 crowns, an Ancestral Memory Core. `Quest complete: The Forest That Whispers. Reward: 140 crowns and an Ancestral Memory Core. Seris remembers one of the voices.` |
| sylvan | The Lost Sylvan | Find three bundles of moon-moss medicine for a wounded scout in Briarwild. | Hunter’s Rest, before the fall | Same tile, before the fall. 90 crowns, 4 Herbs. After the fall this tile no longer completes it. |
| bell | The Bell Beneath Roots | Recover three silver fragments, awaken the hidden gate, and face its ancient guardian. | Root-Crowned Gate, before the fall, after whispers are complete | Rootbound Colossus. 220 crowns, 3 Ancient Root, an Ancestral Memory Core. `Quest complete: The Bell Beneath Roots. Reward: 220 crowns, 3 Ancient Root, and an Ancestral Memory Core. The hidden passage opens.` After the fall the gate tile no longer starts or finishes this. |
| coast | The Lighthouse That Remembers | Recover three tideglass lens-fragments and uncover the memory beneath the Drowned Shrine. | Saltmarket | Drowned Memory. 260 crowns, 3 Pearl Shards, a Tide Gem. `Quest complete: The Lighthouse That Remembers. Reward: 260 crowns, 3 Pearl Shards, and a Tide Gem. The lighthouse lens is restored, and the coast road opens toward the old observatory.` |
| observatory | The Observatory’s Last Lesson | After restoring the lighthouse, align three star-plates and challenge the guardian of the Tide Observatory. | Tide Observatory, after the lighthouse quest | Astral Tidekeeper. 340 crowns, 4 Pearl Shards, a Storm Gem. `Quest complete: The Observatory’s Last Lesson. Reward: 340 crowns, 4 Pearl Shards, and a Storm Gem. Theron copies the impossible constellation into the Chronicle.` |
| starNames | The Names Beneath the Stars | Recover three testimonies from the observatory’s memory vault, then decide who should inherit the truth. | Pearl Jetty, after the observatory quest | Journal choice. |
| festivalSong | The Song Before Dawn | Rebuild the Lantern Festival, listen to two memories from Veyrwood, then decide how the village song should be carried forward. | Square, after lanterns | Journal choice, after both verses. |
| mothersPromise | A Mother’s Last Promise | Recover the three pieces of Kael’s mother’s sanctuary seal and face the guardian beneath the Old Well. | Old Well, after the well quest and the song quest | Sanctuary Sentinel. 320 crowns, an Ancestral Memory Core. `Quest complete: A Mother’s Last Promise. Reward: 320 crowns and an Ancestral Memory Core. Beneath the well, Kael finds his mother’s final message: she did not ask him to avenge her. She asked him to decide what kind of future deserved protecting.` |
| aftermath | The Names Beyond Ridge | Gather three survivor testimonies in the Briarwild refuge and decide how much of Kael’s mother’s secret to share. | Thornpath, after the fall | Journal choice. Also starts the tracker quest. |
| vaelorTrail | A Trail of Cinders | Confront an Ashen Tracker carrying orders from Vaelor. | The aftermath choice | Ashen Tracker. 210 crowns, 2 Iron Ore. `Quest complete: A Trail of Cinders. The tracker’s field order bears Vaelor’s seal and confirms Veyrwood was targeted for something beneath the sanctuary. Reward: 210 crowns and 2 Iron Ore. The document names Vaelor, but its second objective remains redacted.` |
| sanctuaryTruth | The Second Objective | Follow the Ashen field order, recover three records in Briarwild, and defend the First Ember Key in the hidden vault. | Old Well, after the tracker quest and the mother’s quest | Severance Envoy, then the journal choice. The fight itself pays 280 crowns and 2 Ancient Root. `The Severance Envoy is defeated. The First Ember Key emerges from the chamber, intact. The vault contains a record from before the current world: the Genesis Engine was built to preserve a memory, not to rule the living. Reward: 280 crowns and 2 Ancient Root. Open the Quest Journal to decide who should protect the key.` |
| memoryVault | The First Ember Memory Vault | Enter the sealed chamber, restore three memory sigils, solve the principles puzzle, and face its guardian. | Vault center, tile 31 | Aethernal Memory Warden, after the puzzle. 460 crowns, an Ancestral Memory Core, a Mending Gem. `Quest complete: The First Ember Memory Vault. Reward: 460 crowns, an Ancestral Memory Core, and a Mending Gem. The final record reveals the Engine’s original directive: “Remember us, but do not repeat us.” Theron adds the testimony to the Chronicle.` |
| witness | The Witness Who Stayed | Find Ilyan Vey’s three records, defend him from a Severance pursuer, and decide how the refuge should respond. | Briarwild tile 34, after the vault quest | Severance Pursuer, then the journal choice. The fight pays 220 crowns and 2 Ancient Root. `The Severance Pursuer is defeated. Ilyan reveals the faction’s original disagreement: some wanted to destroy the Engine, while others wanted to end the Architects’ control without erasing the memories it protects. He confirms Vaelor now leads the destruction faction. Reward: 220 crowns and 2 Ancient Root. Open the Quest Journal to decide how to handle Ilyan’s testimony.` |

The forced order of the main story is: lanterns, then the song, and also the well quest, which can be done before the lanterns. The mother’s quest needs both the claimed well quest and the completed song. The raid needs the mother’s quest. The refuge testimonies need the fall. The tracker needs that choice. The Second Objective needs the tracker. The vault region needs the key choice. Ilyan needs the vault.

Side work that does not wait for the raid: the briarwolf, the courier, the hunter, the timber, the keepsakes, the echoes, the Briarwild voices, the medicine, the bell, and the whole coast chain from the lens through the Thal’Veyr choice. The medicine turn-in and the bell gate have to happen before the fall, because those tiles change jobs afterward. The coast region itself needs the well reward, so the coast chain can be finished before the raid once that reward is claimed.

### Choices

Each choice can be taken once.

**The song.** The choices are `Keep the song among the keepers` and `Teach it to the village`. Keepers (`private`): 90 crowns, Lyra’s bond +2. `Kael asks the elder to keep the song among those who understand its history. Lyra promises to carry it wherever the road takes her. Lio ties the festival ribbon around Kael’s wrist. Reward: 90 crowns and Lyra’s bond increases.` Chronicle: `The Song Before Dawn remained with the memory-keepers. Lio learned it from the elder, and Lyra promised to carry it beyond Veyrwood. The song was not hidden; it was entrusted.` The story then titles the result `The Song Before Dawn` and begins `The Lantern Festival became more than a village celebration.` It then says Kael entrusted the melody to the memory-keepers, and Lyra promised to carry it beyond Veyrwood.

Village (`shared`): 90 crowns, and +1 bond with every active character, including Kael. `Kael invites the whole village to learn the song. The children change the melody before the final lantern is lit, and even the elder laughs. The song now belongs to everyone willing to remember. Reward: 90 crowns and a bond increase with each active companion.` Chronicle: `The Song Before Dawn was taught to the whole village. Children changed its verses, travelers carried it onward, and the memory-keepers welcomed every new voice.` The Story card then says Kael invited the whole village to learn the melody, allowing every generation to add a verse.

**The star testimonies.** The choices are `Publish the testimony` and `Keep it protected`. Publish: 180 crowns, a Storm Gem, Theron’s bond +2. `You publish the testimony in the Saltmarket archive. Theron believes truth must be available to everyone, even when it hurts. The diver asks that the families be allowed to speak for themselves. Reward: 180 crowns, a Storm Gem, and Theron’s bond increases.` Chronicle: `The names of the Thal’Veyr refuge were read aloud in Saltmarket. Some descendants recognized the lullaby; others asked for time before their family histories became public.`

Shelter: 180 crowns, a Tide Gem, Mira’s bond +2. `You entrust the testimony to the diver families. Mira believes remembrance should begin with the people whose lives were taken from history. Reward: 180 crowns, a Tide Gem, and Mira’s bond increases.` Chronicle: `The Thal’Veyr testimony was placed under the diver families’ protection. The names remain known to those who carry them, but no kingdom can claim ownership of their grief.`

**The refuge.** `Choose what Kael tells the survivors.` The choices are `Tell them the truth` and `Let them rebuild first`. Tell them (`truth`): 110 crowns, Theron’s bond +2, and the tracker quest becomes active. `Kael tells the survivors that his mother prepared the refuge and divided the seal to keep it beyond the reach of every faction. Theron helps record the testimony. The truth gives the survivors a history they can claim, though it also gives them more to carry. Reward: 110 crowns and Theron’s bond increases.` Chronicle: `The Names Beyond Ridge: Kael told the survivors that his mother had prepared the refuge and divided the sanctuary seal to keep every faction from controlling it. The refuge ledger preserves her choice.` The Story tab, once the village has fallen and this choice is the truth, says `The refuge ledger now preserves the truth about Kael’s mother and the road she prepared.`

Shelter (`shelter`): 3 Herbs, Mira’s bond +2, no crowns, and the tracker quest becomes active. `Kael keeps his mother’s role private for now. Mira helps the survivors make a memorial for those who reached the ridge and those who did not. The truth is not denied; it is given time. Reward: 3 Herbs and Mira’s bond increases.` Chronicle: `The Names Beyond Ridge: Kael let the survivors rebuild before sharing his mother’s secret. Mira organized a memorial and kept the refuge focused on the living.` The Story tab then says `The survivors have chosen to build a home before turning their grief into a public history.`

Either choice then says: `New objective: A Trail of Cinders. An Ashen Tracker has been seen near the Warden’s Steps (tile 40).`

**The key.** `Choose how the First Ember Key will be protected.` The choices are `Kael carries the key` and `Entrust it to the refuge`. Carry: Kael’s bond +2, an Ancestral Memory Core, no crowns. `Kael takes the First Ember Key. He will carry the responsibility himself rather than let another faction decide what may be remembered. Kael’s ancestral bond deepens. Reward: Ancestral Memory Core.` Chronicle: `Kael chose to carry the First Ember Key. He accepts that the truth may be dangerous, but refuses to let fear decide who is allowed to remember.` The Story tab says `Kael chose to carry the key, accepting responsibility for what it may reveal.`

Protect: Mira’s bond +2, a Tide Gem. `Kael entrusts the First Ember Key to the refuge keepers, with Mira overseeing its protection. The key is not hidden forever; it is safeguarded until the truth can be shared responsibly. Mira’s bond deepens. Reward: Tide Gem.` Chronicle: `Kael entrusted the First Ember Key to the refuge keepers under Mira’s care. The memory vault will be opened only when its testimony can be protected from those who would use it as a weapon.` The Story tab says `The refuge keepers now protect the key and its knowledge from factions seeking control.`

The vault region opens after either choice. The Story tab’s card `The Second Objective` appears as soon as the quest is no longer locked: `The Ashen field order led Kael back to the Old Well, where he discovered the First Ember Key: a key to a memory vault containing records from before Aetheryn.` Until the choice, it ends `The party is tracing the records left by the Ashen operation.`

**Ilyan.** The choices are `Share testimony` and `Keep protected`. Public: 180 crowns, a Storm Gem, Theron’s bond +2. `Ilyan’s testimony is copied into the refuge ledger. Theron helps preserve the record, and its contents are shared with the surviving communities. Reward: 180 crowns, a Storm Gem, and +2 Theron bond.` Chronicle: `Ilyan Vey’s testimony was shared with the refuge. It revealed that the Severance faction split over whether liberation required destroying the Genesis Engine or dismantling the Architects’ control while preserving the memories inside it.`

Private: 180 crowns, 3 Potions, Mira’s bond +2. `Ilyan’s testimony is entrusted to the refuge keepers. Mira helps establish a safe place for him to remain. Reward: 180 crowns, 3 Potions, and +2 Mira bond.` Chronicle: `Ilyan Vey’s testimony was entrusted to the refuge keepers. They chose to protect the witness and allow the survivors to decide when they were ready to hear the full history.`

That choice is the last scene the program will play.

**The vault puzzle.** While the vault quest is `puzzle`, the journal offers Memory, Mercy, Freedom, and Reset. The only accepted order is Memory, then Mercy, then Freedom. Each press says `The seal receives {word}. ({n}/3)`. A wrong word clears the sequence: `The sigils dim. The order is incorrect, but the chamber allows another attempt.` Reset says `The principle sequence is reset.` Success sets the quest to `ready`: `The three principles align: Memory, Mercy, Freedom. The Genesis record chamber is open. Return to its center at tile 31.`

**The well claim.** Only from the quest list, and only while the quest is `ready`. It pays 120 crowns and a Storm Gem, and it is `Kael’s first dragon awakening: Ember Wyrm.` This is the moment dragon form becomes usable. Defeating the warden does not awaken him by itself. The warden’s death says: `The warden falls. A memory sigil appears in the tower wall. Return to the quest journal to claim your reward.`

### Chronicle lines earned by quests

These are the lines a playthrough can add, besides the opening Vael’Thar line and the choice lines above. The echoes list is separate from these lore lines.

- `The courier’s satchel carried medicine for an elderly baker. A small delivery kept a small promise alive.`
- `The names of Veyrwood’s lost are preserved in Kael’s Chronicle.`
- `Three echoes reveal that the dragonkin were memory-keepers across more than one world.`
- `The hunter’s map marks an old road beneath the Briarwild roots.`
- `A Sylvan scout survived the Briarwild blight because strangers chose to help.`
- `The voices beneath the Briarwild belonged to a family erased from the old records. The shrine kept their names when the kingdoms would not.`
- `The Bell Beneath Roots guarded a sealed passage and the names of the first memory-keepers. The Architects did not create the dragonkin; they feared what the dragonkin remembered.`
- `The Tideglass Observatory preserved a memory of a dragonkin refuge that existed before the current kingdoms. The sea remembers a name the official histories erased: Thal’Veyr.`
- `The Tide Observatory mapped the sky of a previous world. The Architects did not merely alter history; they replaced the heavens when they began Aetheryn.`
- `Kael’s mother belonged to the Preservationists, but refused to surrender the sanctuary to any faction. She divided its seal so no faction could use the passage alone. Her final message asked Kael to choose protection without surrendering his freedom.`
- `Veyrwood fell during the Lantern Festival. The surviving Vael’Thar escaped into the forest, carrying the village song and the memory of those who protected the evacuation.`
- `The Ashen Tracker carried a field order signed by Vaelor. It confirms the Veyrwood operation was deliberate, but the order refers to a second objective: the recovery of something beneath the sanctuary.`
- `The First Ember Key opens a memory vault containing testimony from before the Genesis Engine. The Severance faction wanted the key destroyed because the vault proves that freedom and destruction are not the same choice.`
- `The First Ember Memory Vault preserved the testimony of a world before Aetheryn. The Genesis Engine was designed to carry forward the memories and choices of its people, not to grant the Architects ownership over the future. Its first directive was: “Remember us, but do not repeat us.”`
- `Ilyan Vey revealed that the Severance faction fractured over two competing ideas: destroy the Genesis Engine outright, or free the living from the Architects while preserving the Engine’s memory archive. Vaelor’s campaign has adopted the first position, but not every Severance member agrees.`

The mother’s victory line, which is the log rather than the Chronicle: `Beneath the well, Kael finds his mother’s final message: she did not ask him to avenge her. She asked him to decide what kind of future deserved protecting.` The Story tab then says she belonged to the Preservationists, refused to let any faction claim the sanctuary, divided its seal, and left him the freedom to choose what should be protected.

The tracker’s log is the quest-table sentence, which ends `The document names Vaelor, but its second objective remains redacted.` The Story tab, after that quest, says `The Ashen Tracker’s field order confirms Vaelor directed the operation. His next destination remains unknown.` Before it, and after the fall, the Story tab says `A scout bearing Vaelor’s insignia has been sighted near the Warden’s Steps.`

The envoy’s log: `The vault contains a record from before the current world: the Genesis Engine was built to preserve a memory, not to rule the living.`

The vault’s log repeats the directive and says Theron adds the testimony to the Chronicle.

The pursuer’s log: Ilyan confirms Vaelor now leads the destruction faction. Some wanted to destroy the Engine. Others wanted to end the Architects’ control without erasing the memories it protects.

The Chronicle calls itself `An atlas of discoveries, ancestral memories, companions, and the history behind Aetheryn.` Ancestral Echoes list the collected names. The count is written as `{n}/3`, and with none collected it says nothing has been recovered yet. Crossing the ridge also appends `The Lanterns Beyond the Ridge` to that same list, so the count can read higher than 3. The houses are titled `The Seven Great Houses`.

Pair scenes, if one ever completed, would add `{title}: {name} and {name} grew closer.`

## The raid

The Story tab shows `Beyond the Festival` until the mother’s quest is complete: `The fall of Veyrwood is a major story chapter. It unlocks after Kael completes the Old Well mystery and learns his mother's last promise.`

Then `New chapter: The Night the Lanterns Fell`. `The sanctuary seal has been restored, but the truth beneath the Old Well has drawn attention. On the night of the next festival, unfamiliar signals appear beyond the tree line.` `This is a multi-stage story sequence. Your choices shape who Kael protects first and which companion carries the memory of Veyrwood.` The player begins it. The raid does not start by itself.

Beginning it sets chapter 1 and raid stage 1. The log inserts, at the front: `The Lantern Festival is interrupted by an alarm from the northern trail. The fall of Veyrwood begins.`

**Stage 1, the square.** `The Night the Lanterns Fell — The Square`. `An alarm bell interrupts the festival. The village guard is trying to hold the northern lane while families gather in the square. Kael and Lyra take position beside the lantern arch.` The fight is the Ashen Vanguard. `The Ashen Vanguard advances through the lantern smoke. Lyra calls the party into formation while villagers hurry toward the square.` Victory moves to stage 2, plus 60 crowns: `The Vanguard retreats from the square. The party earns 60 additional crowns while the villagers prepare to evacuate.`

**Stage 2, the evacuation.** `The Evacuation`. `The first attackers withdraw. The villagers need a safe route before the commander reaches the square. Kael cannot be everywhere at once.` `Choose the first priority. Both routes save lives, but the companions remember what Kael chose to protect.`

- `Guide the children and elders to the sanctuary`: Mira’s bond +2. `Kael asks Mira to guide the children and elders through the sanctuary passage. She promises to keep them together.`
- `Hold the river path so families can escape`: Lyra’s bond +2. `Kael asks Lyra to hold the river path and keep the families moving. She answers with a firm nod.`

**Stage 3, the bridge.** `The Bridge of Ash`. `With the evacuation underway, the Ashen Commander blocks the old bridge. The party must hold the crossing long enough for the last villagers to reach the forest road.` If the sanctuary was chosen: `Mira stays with the children while Kael’s party returns to the bridge.` If the river was chosen: `Lyra leads the river-path group while Kael’s party returns to the bridge.` The fight says: `The Ashen Commander raises a signal blade. The old bridge shudders as the party takes its stand.` Victory moves to stage 4, plus 90 crowns: `The Ashen Commander falls back and the bridge is clear. The survivors have a narrow path beyond the ridge.`

**Stage 4.** `The Last Road`. `The commander is defeated, but the village cannot be held. Lyra finds Kael at the old boundary stone. The sanctuary passage is open, and the surviving villagers are moving into the forest.` `There is no victory in what happened here. There is only the next choice: get everyone beyond the ridge before dawn.` The player leads them across.

Leading them across sets stage 5, marks the village fallen, keeps chapter 1, moves the party to Briarwild tile 3, and pays 180 crowns and 3 Potions. `The survivors cross the ridge before dawn. Behind them, the lanterns of Veyrwood disappear among the trees. Kael does not promise revenge. He promises to remember every name. Reward: 180 crowns and 3 Potions.`

The chapter ends as `Chapter complete: The Night the Lanterns Fell`. `Veyrwood is lost, but its people are not forgotten. Kael carries the village song, his mother's signet, and the names of those who made it out. The road ahead leads into the Briarwild and toward the truth about Vaelor.` Sanctuary: `Children and elders were guided through the sanctuary first. Mira remembers Kael’s decision.` River: `The river path was held open for families escaping the square. Lyra remembers Kael’s decision.` `The next chapter will continue from the forest refuge.`

Until the village falls, the story can start the Wild Briarwolf, and it can be fought again. `The first encounter is a story event, not a disposable combat test. It introduces the danger gathering beyond the festival paths.` It is the fight that can complete A Thorn in the Trail. `A briarwolf bursts from the undergrowth, driven toward the village by something deeper in the forest. Lyra steps between it and the road. “Festival can wait. Keep it away from the children.”` A later win does not complete the quest twice. It still pays a standard victory and the wolf’s materials.

After the fall, the Story tab’s refuge card is `Chapter 1: The Refuge Beyond the Ridge`. `Kael and the survivors have reached the Briarwild. The old village is gone, but its people are beginning to make a place for one another.` Until the aftermath choice, it says `The survivors are piecing together what happened before the attack. Visit the Thornpath entrance and speak with the refuge leader.`

## Where the prototype stops

Ilyan’s choice is the last scene. He stays. Vaelor’s next destination is never named. No quest, travel, or chapter value opens Elarion, Khar’Duum, Thalassar, Sahr Vey, Nivareth, the Hollow Marches, Aetherion, or the Architect’s Dominion. Void Wyrm and Celestial Dragon are named and never unlock. Romance is not implemented. It remains reserved for the post-timeskip era, when the characters are adults.

## Combat

Fights are turn-based. The active party acts in party order, skipping anyone at 0 HP. Then the enemy acts once. Then the round number increases. The battle starts on round 1. There is no active-time bar.

A failed action does not spend the turn. That covers short MP, no gem, no potion, no ether, a dragon call that cannot be answered, and a Team Art that cannot be paid for or has no partner.

**Attack.** Damage is at least 2: attack + weapon attack + Might bonus − enemy defense. The Might bonus is 2 per level of each Might Gem socketed on that character’s weapon and armor. No other gem adds to this swing.

**Personal skill.** The move is Healing Art, Arcane Shot, Gadget, or Special Technique, from the role.

- Healer, Mira only: 5 MP. The living ally with the lowest HP fraction recovers 24, capped at max.
- Scholar / archer, Theron only: 4 MP. Damage is at least 3: 14 + level × 2 − enemy defense.
- Engineer, Bram only: no MP. Damage is at least 3: 12 + level × 2 − enemy defense.
- Everyone else: no MP. Damage is at least 3: 13 + level × 2 − enemy defense.

**Cast socketed gem.** 4 MP. The gem is the first filled socket, weapon sockets first, then armor. The player cannot pick among sockets. A Mending Gem heals the living ally with the lowest HP fraction for 20 + level × 4. Every other kind, including Tide, Guardian, Gale, Storm, Ancestral, and fusion gems, deals 10 + level × 5 damage and ignores defense.

**Team Art.** The first row in the table below where the acting character is in the pair and the other member is in the active party and alive. Each partner pays 4 MP. Each technique key can be used once per battle. Damage is at least 5: base + acting level × 2 + partner level × 2 + (the two bonds summed) × 3 − enemy defense. A missing bond is 0.

A heal effect then restores up to 10 HP to each living ally. The heal is described as Mira’s tide even when the pair is Mira and Seris. A guard effect sets a party brace against the next enemy attack.

| Order | Pair | Name | Move | Base | Besides damage |
| --- | --- | --- | --- | --- | --- |
| 1 | Kael, Lyra | Dawnbreakers | Twin Horizon | 26 | |
| 2 | Theron, Mira | Tidal Comet | Tidal Comet | 20 | Heal |
| 3 | Bram, Oren | Iron Tempest | Iron Tempest | 28 | Brace |
| 4 | Seris, Rhydan | Echo Rend | Echo Rend | 30 | |
| 5 | Pella, Tavi | Wild Spiral | Wild Spiral | 24 | `Pella’s companion creature creates an opening for Tavi’s rushing strike.` |
| 6 | Nyx, Vesper | Eclipse Weave | Eclipse Weave | 26 | |
| 7 | Kael, Rhydan | Dragonhearth | Twin Dragon Roar | 34 | `Kael and Rhydan synchronize their ancestral fire.` |
| 8 | Mira, Seris | Last Requiem | Mercy of the Remembered | 22 | Heal. `Mira steadies a fading memory while Seris gives it a voice.` |
| 9 | Bram, Theron | Arcane Artillery | Calculated Cataclysm | 32 | `Theron marks a weak point for Bram’s precision device.` |
| 10 | Lyra, Nyx | Silent Dawn | Silent Dawn | 30 | `Lyra draws the enemy’s guard while Nyx strikes from its blind side.` |

The card lines for the first four damage moves and for Tidal Comet: `Kael and Lyra strike in a coordinated cross-cut.` `Theron marks the target while Mira channels a restorative tide.` `Bram launches a clockwork volley as Oren drives it forward.` `Seris exposes a memory fracture for Rhydan to shatter.` `Nyx binds the target in shadow while Vesper folds arcane force through it.` Rows 5 and 7 through 10 already quote their card lines.

With no living partner, the art cannot be used. Each art can be used once per battle. Both partners need at least 4 MP.

**Dragon Convergence.** Kael’s turn only, once per battle, and only after the well reward is claimed. No MP cost. The selected form’s battle numbers:

| Form | Damage | What else the battle does |
| --- | --- | --- |
| Gale Drake | 30 | Nothing else. |
| Ember Wyrm, and any form that is not the three below | 26 | Nothing else. `{form} erupts around Kael for {damage} damage.` |
| Tide Serpent | 18 | Every active character, including a character at 0 HP, recovers 12 HP, capped at max. A downed ally therefore returns at 12 HP. `Tide Serpent restores the party as it strikes.` |
| Stone Colossus | 12 | The party braces. `Stone Colossus braces the party behind ancient scales.` |

Unavailable: `The dragon blood cannot answer this call yet.` The turn is not spent.

**Defend.** That character reduces the next single-target enemy hit against them by 7.

**Potion.** The living ally with the lowest HP fraction recovers 25, capped at max. One potion is spent even if they were already full. It cannot be used when none remain.

**Ether.** The living ally with the lowest MP fraction recovers 12 MP, capped at max. One ether is spent even if they were already full. It cannot be used when none remain.

Herb is not on the battle menu.

**The enemy’s turn.** One random living ally. Damage is at least 1: enemy attack − 7 if that ally is defending − 6 if the party is braced − half the armor defense, rounded down. The brace comes from Stone Colossus or from Iron Tempest. It applies to that one hit and then clears, along with every Defend.

On the enemy turn of rounds 3, 6, 9, and so on, some bosses also pulse. The pulse ignores Defend and the brace. It uses the full armor defense, not half of it. It happens after the single hit and before the brace clears.

**A lost fight.** There is no retreat command. If every active character is at 0 HP after the enemy’s turn, each of them is set to 35% of max HP, rounded up, the fight is deleted, and no reward is given. `The party retreats and regroups. Everyone recovers some strength.`

If a boss’s quest was set to `boss` before the first blow, a loss leaves it there. The talk that starts the fight looks for `ready` or, for the tracker, `active`. These fights cannot be started again after a loss: Sanctuary Sentinel, Severance Envoy, Ashen Tracker, Drowned Memory, Astral Tidekeeper, Rootbound Colossus, Aethernal Memory Warden, Severance Pursuer. The well, the shrine, and the other sites still have their ordinary lines. Hollowroot can be fought again, because its quest stays `ready` until the win. The Watchtower Warden, the Ashen Vanguard, the Ashen Commander, and the Wild Briarwolf can be fought again, because their progress advances only on the win.

**A win.** The game announces 32 experience and 45 crowns. The 32 experience is not stored. There is no experience stat. Then the quest effects below. Then every active character, including a character at 0 HP, gains 1 level, 3 max HP, 1 attack, a full heal to the new max, and 4 MP up to their max. Max MP and defense do not grow. Reserve characters do not grow. Then every owned gem gains 12 XP. A gem levels when its XP reaches level × 20, keeps the remainder, and stops at level 10. At level 10 the XP still increases. Then 45 crowns are added. Then the material drops in the enemy tables. Then, on the first win of the game, Bram’s brush introduction.

### Enemies

A region encounter is one full-health enemy. Briarwild and the coast pick uniformly from three names that share one stat line. The drop is 2 of that item, on top of the 45 crowns.

| Name | HP | Atk | Def | Where | Drop |
| --- | --- | --- | --- | --- | --- |
| Mossback Stag | 66 | 9 | 3 | Veyrwood encounter | 2 Beast Hide |
| Briarbound Stalker, Thornback Boar, or Rootling Pack | 92 | 13 | 5 | Briarwild encounter | 2 Ancient Root |
| Archive Sentinel | 118 | 16 | 7 | Old Watchtower encounter | 2 Iron Ore |
| Saltworn Wisp, Reefback Crab, or Tidebound Shade | 158 | 20 | 8 | Ashen Coast encounter | 2 Pearl Shards |
| Echo Warden | 174 | 23 | 9 | Memory vault encounter | 2 Ancient Root |

If Kael is already awakened, a Briarbound Stalker win adds Gale Drake to the discovered list once: `A wind-carved scale remains after the battle. Gale Drake is now available.` An Archive Sentinel win adds Stone Colossus once: `The sentinel’s core resonates with Kael. Stone Colossus is now available.` Those forms can already be selected from the quest flags, without these fights. A fight before the awakening does not bank the discovery.

| Name | HP | Atk | Def | Starts | On the win, besides the standard victory |
| --- | --- | --- | --- | --- | --- |
| Wild Briarwolf | 58 | 8 | 2 | From the story, until the fall | 2 Beast Hide and 1 Iron Ore. Completes the wolf quest if it is active. |
| Watchtower Warden | 82 | 11 | 4 | Veyrwood-script tile 40 | 2 Ancient Root and 2 Iron Ore. Well quest becomes `ready`. The watchtower region opens. |
| Hollowroot Guardian | 154 | 18 | 7 | Fallen Shrine, quest `ready` | Quest reward in the quest table. |
| Ashen Vanguard | 214 | 19 | 8 | Raid stage 1 | +60 crowns. Stage 2. |
| Rootbound Colossus | 236 | 19 | 8 | Gate, bell `ready` | Quest reward. At half HP, attack +5 and defense −2, to a minimum of 3. |
| Drowned Memory | 268 | 22 | 9 | Drowned Shrine, lighthouse `ready` | Quest reward. At half HP, attack +6 and defense −3, minimum 3. |
| Sanctuary Sentinel | 286 | 23 | 10 | Old Well, mother’s quest `ready` | Quest reward. At half HP, attack +6 and defense −3, minimum 4. |
| Ashen Tracker | 292 | 24 | 10 | Warden’s Steps, after the aftermath choice | Quest reward. |
| Ashen Commander | 326 | 25 | 11 | Raid stage 3 | +90 crowns. Stage 4. At half HP, attack +7 and defense −3, minimum 4. |
| Astral Tidekeeper | 342 | 25 | 11 | Observatory, quest `ready` | Quest reward. At half HP, attack +7 and defense −3, minimum 4. |
| Severance Pursuer | 352 | 26 | 11 | Ilyan’s tile, witness `ready` | 220 crowns, 2 Ancient Root, and the testimony choice. |
| Severance Envoy | 368 | 27 | 12 | Old Well, Second Objective `ready` | 280 crowns, 2 Ancient Root, and the key choice. At half HP, attack +8 and defense −4, minimum 4. |
| Aethernal Memory Warden | 426 | 29 | 13 | Vault center, quest `ready` | Quest reward. At half HP, attack +9 and defense −4, minimum 4. |

Half-HP lines, once each, and only if the blow did not end the fight:

- Sentinel: `PHASE TWO — The Sentinel lowers its weapon. It now speaks in the voice of Kael’s mother, not to comfort him, but to ask whether he can protect people without becoming the thing he hates. Its defenses fall as the seal’s memory is exposed.` The opening line is her memory saying `If he comes here, let him choose what he becomes.` The Sentinel tests whether Kael seeks only vengeance or can protect what remains.
- Envoy: `PHASE TWO — The Envoy reveals a fractured memory-blade. The chamber projects two possible futures: one where the Engine is destroyed, and one where it is controlled by a new faction. The Envoy attacks to prevent a third possibility.` The opening challenge is: `The key must not survive. No one should be allowed to choose what comes after the Engine.`
- Commander: `PHASE TWO — The commander abandons formation and fights with desperate force. The party holds the bridge together, refusing to give ground.`
- Tidekeeper: `PHASE TWO — The Tidekeeper turns the star-map upside down. The battlefield bends beneath a sky that belongs to another world. Its attacks intensify, but its exposed core can now be struck harder.`
- Colossus: `PHASE TWO — The Colossus sheds its outer stone shell. A pulse of ancestral light exposes the core beneath it. Its attacks grow stronger, but its defenses weaken.`
- Drowned Memory: `PHASE TWO — The tide pulls back, revealing a constellation of names beneath the shrine. The guardian fractures into three flowing shapes. Mira hears the voice of a child asking not to be forgotten.`
- Memory Warden: `PHASE TWO — The Warden separates into three overlapping memories: a world ending, a child being carried to safety, and a sunrise that never happened in Aetheryn. Theron realizes the Engine preserved not the world itself, but the possibility that its people could begin again.`

The round-3 pulse, and every third enemy turn after that:

- Commander: every living ally, at least 2, from (attack + 2 − armor) / 2. `The commander signals a coordinated volley. The party braces together as the bridge fills with dust and sparks.`
- Envoy: every living ally, at least 3, from (attack + 5 − armor) / 2. `The Envoy releases a severance pulse through the memory chamber. Every living ally is struck; the party must guard together.`
- Sentinel: every living ally, at least 2, from (attack + 3 − armor) / 2. `The well releases a measured pulse of ancestral memory. Every living ally is struck by the wave; the Sentinel is testing the whole party, not Kael alone.`
- Tidekeeper: every living ally, at least 3, from (attack + 4 − armor) / 2. `The false constellation falls across the party. A pulse of distant starlight strikes everyone.`
- Drowned Memory: every living ally, at least 2, from (attack + 2 − armor) / 2. `A high tide sweeps across the shrine, striking every living ally. Guard before the next surge.`
- Memory Warden: every living ally, at least 3, from (attack + 5 − armor) / 2. `The Warden releases a memory pulse. Each ally briefly experiences a life that belonged to someone else, and the whole party is struck by the resonance.`
- Colossus: every living ally except the one who took the single hit, at least 2, from (attack + 3 − armor) / 2. `The Colossus sends a rootquake through the arena. The rest of the party is caught in the shockwave. Defend or end the fight quickly.`

The pulse does not check Defend. The line tells you to guard anyway.

Encounter start: `A {name} emerges in {region}!`

## Dragon forms

`Kael’s dragon blood is not a weapon he can simply command. Each form awakens through memory, trust, and the relics hidden across Aetheryn.`

Before the well reward, the First Flame has not taken a shape he can use: `The First Flame stirs beneath Kael’s skin, but its shape remains beyond his reach.` After it: `The First Flame answers Kael’s call. Dragon form can now be activated during his battle turn.` Ember Wyrm is already the selected form, so the discovered list starts at 1. Until the awakening, no form can be called, including Ember Wyrm. Choosing a form says `Kael attunes to the {name} bloodline.`

`Complete the first major memory trial by defeating the Watchtower Warden and claiming The Well That Remembers reward. Further forms emerge as Kael learns what the dragonkin were created to protect.`

The card text is not the battle effect. The battle effect is in the combat table.

| Form | Card text | Unlocks |
| --- | --- | --- |
| Ember Wyrm | A balanced assault form. Increases Kael’s physical damage. | With the awakening. |
| Tide Serpent | A restorative form. Kael’s gem casts also heal the party. | With the well reward, the same moment as the awakening. |
| Stone Colossus | A defensive form. Reduces damage from enemy attacks. | After the warden is defeated, once the awakening is claimed. |
| Gale Drake | A swift form. Kael’s attacks strike harder against weakened foes. | When the briarwolf quest is complete. |
| Void Wyrm | A high-risk form that disrupts enemy enhancements and resistances. Later-era manifestation. | Never. |
| Celestial Dragon | The ultimate balanced manifestation, tied to the truth of the Genesis Engine. Final-era unlock. | Never. |

## Gems, equipment, crafting, and items

Gems gain 12 XP from each win. The next level costs the current level times 20 XP. The cap is 10. Sell value is the base price times (1 + level × 0.25), rounded down. A socketed gem cannot be sold until it is removed.

A gem may sit in only one socket of the same weapon or armor. The same gem may sit on two different characters at once.

| Kind | Name | Type | Base price | What it claims |
| --- | --- | --- | --- | --- |
| ember | Ember Gem | Elemental | 40 | Fire magic; grows toward Flame Burst. |
| tide | Tide Gem | Elemental | 40 | Water magic and minor recovery. |
| gale | Gale Gem | Elemental | 40 | Wind magic and speed. |
| guard | Guardian Gem | Support | 55 | Raises defense and reduces incoming damage. |
| might | Might Gem | Support | 55 | Raises physical attack. |
| mend | Mending Gem | Support | 60 | Restores a little HP each turn. |
| spark | Storm Gem | Elemental | 65 | Lightning damage and chance to stun. |
| ancestral | Ancestral Memory Core | Ancestral | 120 | A fragment of dragonkin memory. Strengthens Kael’s bond with his heritage. |

A cast follows the socket rule in the combat section. Might’s attack bonus is in the Attack rule. Mend heals on that cast, not at the start of a turn. These card promises do not happen: Flame Burst, Tide recovery, speed, Guardian defense, Storm stun, and an Ancestral bond.

Gems gain experience from battles. They can be leveled, combined, fused, or sold. A gem levels after earning XP. The game says higher levels improve its spell or passive effect. Fusion consumes two gems to create a stronger gem. Combination recipes create new gem types. Each weapon and armor piece has its own sockets. Socketed gems can be removed outside combat.

Fusion needs two different, unequipped gems of the same kind. The result’s level is one higher than the higher of the two, capped at 10, with 0 XP. The same gem twice does nothing. A socketed gem has to come off first. Different kinds are a combination, not a fusion.

Combinations consume one unequipped gem of each ingredient and make a level-1 result. Once a combination has been made, that result is added to the shop at 110 crowns.

| Ingredients | Result |
| --- | --- |
| Ember + Gale | Inferno Gem |
| Tide + Guardian | Sanctuary Gem |
| Gale + Storm | Tempest Gem |

Each result is type Fusion, described as `A combined elemental technique.` A missing ingredient stops the combination. The shop sells every kind currently defined, at the base price, level 1. It refuses the purchase when the crowns are short.

`Bram can turn field materials into better gear. Boss relics unlock the strongest recipes. Crafted gear replaces the selected character’s current piece.` Fusion takes two unequipped gems of the same type and makes one gem a level higher. It needs at least two gems. Crafting is for one character at a time and replaces that weapon or armor. The old piece is gone. Gems that were in it stay in the gem list and are no longer socketed. Boss recipes stay locked until the warden is defeated, not until the well reward. A craft with too few materials does not happen. A finished piece replaces the previous weapon or armor.

| Piece | Kind | Bonus | Sockets | Cost | Note |
| --- | --- | --- | --- | --- | --- |
| Ironbound Blade | Weapon | +8 attack | 2 | 3 Iron Ore | A dependable forged blade. |
| Wardenbreaker | Weapon | +13 attack | 3 | 5 Iron Ore, 1 Beast Hide, 1 Ancient Root | A weapon shaped around a memory-sigil fragment. Needs the warden defeated. |
| Trailguard Mail | Armor | +6 defense | 2 | 2 Iron Ore, 2 Beast Hide | Layered hide reinforced with iron. |
| Sanctuary Scale | Armor | +10 defense | 3 | 3 Iron Ore, 2 Beast Hide, 1 Ancient Root | Armor threaded with ancient root fiber. Needs the warden defeated. |

The workshop tracks Iron Ore, Beast Hide, and Ancient Root. `Materials are earned through exploration and major encounters.` Pearl Shards are stored and never shown. Nothing crafts with them, and they are not sold as supplies.

Items are shared by the party. They are for between encounters, and they cannot revive a fallen character.

| Item | Field effect | Buy |
| --- | --- | --- |
| Potion | 25 HP to the chosen living ally | 35 crowns |
| Herb | 12 HP to the chosen living ally | 15 crowns |
| Ether | 12 MP to the chosen living ally | 55 crowns |

Field use refuses a character at 0 HP, and it refuses a full HP bar or a full MP bar. A successful use spends one item and restores only the points that were missing. A purchase is refused when the crowns are short.

## Campfire and bonds

`Friendships deepen through individual conversations and moments shared between companions. Romance routes remain reserved for the post-timeskip era, when the characters are adults.`

Each companion other than Kael was meant to have one individual conversation. `Each companion’s first conversation can be shared once. These establish the foundations of their bonds.` The game never defines the step that would record it, so that conversation cannot be completed, and the record of it stays empty.

`These scenes focus on relationships between party members. Their trust also strengthens their coordinated Team Arts.` Four pair scenes are written. Each needs both people recruited and both of their individual conversations recorded first. Kael is exempt from the individual-conversation requirement. Because those individual conversations cannot be recorded, every pair stays locked.

If a pair could be played, each of the two bonds would rise by 1. The Chronicle would record `{title}: {name} and {name} grew closer.` The longer text is the scene. The shorter text is what would be said about it. Then: `Their bond deepens. Coordinated Team Arts grow stronger as friendship develops.`

| Key | Pair | Title | Card text | Log text |
| --- | --- | --- | --- | --- |
| lyra_nyx | Lyra, Nyx | The Space Between Orders | Lyra catches Nyx practicing the same movement over and over. Instead of correcting her, Lyra asks what Nyx would choose to do if nobody were watching. Nyx cannot answer immediately. Lyra stays anyway. | Lyra asks Nyx what she would choose if nobody were watching. Nyx cannot answer immediately. Lyra stays anyway. |
| mira_seris | Mira, Seris | A Name Kept Warm | Seris hears a voice in the fire and instinctively steps away. Mira does not tell her the voice is real or imagined. She asks what name Seris wants to remember tonight. Seris chooses one, and Mira repeats it until the fear passes. | Mira helps Seris choose a name to keep from the voices she remembers. She repeats it until Seris feels steady. |
| bram_theron | Bram, Theron | The Unreasonable Machine | Theron finds Bram trying to build a device that can translate an ancient inscription. Their argument over the design becomes an argument over whether knowledge should be preserved when it can hurt people. They finish the translation together, then agree to keep its most dangerous section sealed. | Bram and Theron translate a dangerous inscription together, then agree to seal its most dangerous section. |
| kael_rhydan | Kael, Rhydan | Two Ways to Carry Ashes | Rhydan tells Kael that surviving does not make either of them responsible for every person they could not save. Kael does not accept the thought at first. Rhydan admits he still struggles with it too. They sit without pretending the answer is simple. | Rhydan tells Kael that surviving does not make them responsible for everyone they could not save. Neither pretends the thought is easy. |

Bonds that play can actually raise:

| Moment | Change |
| --- | --- |
| Song kept by the keepers | Lyra +2 |
| Song taught to the village | +1 for each active character |
| Children and elders sent through the sanctuary | Mira +2 |
| River path held | Lyra +2 |
| Refuge told the truth | Theron +2 |
| Refuge allowed to rebuild first | Mira +2 |
| Kael carries the key | Kael +2 |
| The refuge keeps the key | Mira +2 |
| Thal’Veyr testimony published | Theron +2 |
| Thal’Veyr testimony sheltered | Mira +2 |
| Ilyan’s testimony shared | Theron +2 |
| Ilyan’s testimony protected | Mira +2 |

Team Art damage adds 3 for each point of the two participants’ bonds added together.

Shared campfire scenes strengthen character bonds. Team Arts become more powerful as the partners trust one another. Some paired scenes require both individual conversations first.
