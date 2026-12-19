# The Last Dragonkin — enemies in the original prototype

This list comes from the browser prototype in `dragonkin/browser-prototype/index.html` (build 0.24). It covers every hostile creature, guardian, soldier, and named antagonist the prototype mentions. Stats are the prototype’s combat numbers. Region labels such as `Lv. 1–4` do not change those numbers. Later SNES-only woodland foes such as Dew Moth, Nut Imp, Briar Pup, and Oak Shell are outside this list.

Fightable encounters are always a single full-health enemy. Wild fights start from the World tab’s `Explore for an encounter` button. Story fights start from talk, the Story tab, or a quest site.

Battle canvas titles keep the pixel size, then name it with `S`, `M`, `L`, `XL`, `XXL`, or `XXXL`. A wider canvas adds `-WIDE`; a taller canvas adds `-TALL`.

## Wild encounters

These appear while exploring a region. Briarwild and the Ashen Coast each pick one of three names at random; the three names share one stat line and one drop.

### Mossback Stag 64×48 L-WIDE [ sprite, not added ]

Veyrwood’s only random encounter. HP 66, attack 9, defense 3. A win drops 2 Beast Hide. The prototype gives no further description beyond the name and the forest fight.

### Briarbound Stalker 56×40 L-WIDE [ sprite, not added ]

One of three Briarwild random encounters. HP 92, attack 13, defense 5, shared with Thornback Boar and Rootling Pack. A win drops 2 Ancient Root. After Kael has awakened, beating a Briarbound Stalker can leave a wind-carved scale and add Gale Drake to his discovered forms.

### Thornback Boar 56×40 L-WIDE [ sprite, not added ]

One of three Briarwild random encounters, on the same 92 / 13 / 5 line as Briarbound Stalker and Rootling Pack. A win drops 2 Ancient Root. The prototype names it and otherwise treats it as a Briarwild field fight.

### Rootling Pack 48×48 M [ sprite, not added ]

One of three Briarwild random encounters, on the same 92 / 13 / 5 line as Briarbound Stalker and Thornback Boar. A win drops 2 Ancient Root. The name is the only extra detail: the fight is presented as a pack.

### Archive Sentinel 48×64 L-TALL [ sprite, not added ]

The Old Watchtower’s random encounter, once that region opens after the Watchtower Warden falls. HP 118, attack 16, defense 7. A win drops 2 Iron Ore. After Kael has awakened, beating an Archive Sentinel can make the sentinel’s core resonate with him and add Stone Colossus to his discovered forms.

### Saltworn Wisp 32×32 S [ sprite, not added ]

One of three Ashen Coast random encounters. HP 158, attack 20, defense 8, shared with Reefback Crab and Tidebound Shade. A win drops 2 Pearl Shards. The prototype gives the name and the coast fight, with no further lore.

### Reefback Crab 48×32 M-WIDE [ sprite, not added ]

One of three Ashen Coast random encounters, on the same 158 / 20 / 8 line as Saltworn Wisp and Tidebound Shade. A win drops 2 Pearl Shards. The prototype names it and otherwise treats it as a coast field fight.

### Tidebound Shade 32×48 M-TALL [ sprite, not added ]

One of three Ashen Coast random encounters, on the same 158 / 20 / 8 line as Saltworn Wisp and Reefback Crab. A win drops 2 Pearl Shards. The name is the only extra detail.

### Echo Warden 48×64 L-TALL [ sprite, not added ]

The First Ember Memory Vault’s random encounter. HP 174, attack 23, defense 9. A win drops 2 Ancient Root. It is distinct from the vault’s story boss, the Aethernal Memory Warden.

## Story and quest fights

### Wild Briarwolf 56×40 L-WIDE [ added ]

The first story fight, started from the Story tab’s `Defend the village trail` until Veyrwood falls. HP 58, attack 8, defense 2. A briarwolf bursts from the undergrowth, driven toward the village by something deeper in the forest. Lyra steps between it and the road so it stays away from the children. The quest `A Thorn in the Trail` asks the party to defeat the briarwolf threatening the forest path. A first win completes that quest and says the forest path is safer. Later wins still pay a standard victory plus 2 Beast Hide and 1 Iron Ore. Completing the wolf quest is one way Briarwild opens, and it is also listed as the Gale Drake unlock.

### Watchtower Warden 64×64 L [ sprite, not added ]

Fought at Veyrwood tile 40 while `The Well That Remembers` is active. HP 82, attack 11, defense 4. The watchtower stones match the elder’s field note, and a buried guardian awakens with a body formed from roots and old armor. A win drops 2 Ancient Root and 2 Iron Ore, opens the Old Watchtower region, and leaves a memory sigil in the tower wall. Claiming the well reward afterward is Kael’s first dragon awakening. The warden can be fought again after a loss, because progress advances only on the win.

### Hollowroot Guardian 64×64 L [ sprite, not added ]

Fought at the Fallen Shrine in Briarwild once `The Forest That Whispers` is ready. HP 154, attack 18, defense 7. A guardian rises from the roots, not to attack the party, but to keep a buried memory in place. Seris says it is afraid of being forgotten. The voices it guards belong to a family erased from the old records; the shrine kept their names when the kingdoms would not. A win pays 140 crowns and an Ancestral Memory Core. After a loss the quest stays ready, so the fight can be started again.

### Rootbound Colossus 80×64 XL-WIDE [ sprite, not added ]

Fought at the Root-Crowned Gate in Briarwild once `The Bell Beneath Roots` is ready, and only before the village falls. HP 236, attack 19, defense 8. The bell-fragments awaken the gate, and an ancient guardian unfolds from the earth. Theron reads the markings as a passage ward, not a prison. The bell itself preserves the names of people erased from the record; its fragments were scattered to keep this sealed guardian from being disturbed. At half HP the Colossus sheds its outer stone shell, attack rises by 5, and defense falls by 2 to a minimum of 3. Every third round it sends a rootquake through the rest of the party. A win pays 220 crowns, 3 Ancient Root, and an Ancestral Memory Core, and the Chronicle records that the Architects did not create the dragonkin; they feared what the dragonkin remembered.

### Drowned Memory 64×64 L [ sprite, not added ]

Fought at the Drowned Shrine on the Ashen Coast once `The Lighthouse That Remembers` is ready. HP 268, attack 22, defense 9. A figure made of seawater and broken light rises from the shrine. Mira recognizes it as a memory given a guardian’s duty. At half HP the tide pulls back, a constellation of names appears beneath the shrine, and the guardian fractures into three flowing shapes while Mira hears a child asking not to be forgotten. Attack rises by 6 and defense falls by 3 to a minimum of 3. Every third round a high tide strikes every living ally. A win pays 260 crowns, 3 Pearl Shards, and a Tide Gem. The restored lens opens the coast road toward the old observatory, and the sea still remembers the erased dragonkin refuge Thal’Veyr.

### Astral Tidekeeper 64×64 L [ sprite, not added ]

Fought at the Tide Observatory once `The Observatory’s Last Lesson` is ready. HP 342, attack 25, defense 11. A guardian of salt, starlight, and forgotten names descends from the ceiling. Theron realizes the observatory mapped a sky that no longer exists. At half HP the Tidekeeper turns the star-map upside down, the battlefield bends beneath another world’s sky, attack rises by 7, and defense falls by 3 to a minimum of 4. Every third round a false constellation drops starlight on the whole party. A win pays 340 crowns, 4 Pearl Shards, and a Storm Gem. The Chronicle records that the Architects replaced the heavens when they began Aetheryn.

### Sanctuary Sentinel 64×64 L [ sprite, not added ]

Fought beneath the Old Well once `A Mother’s Last Promise` is ready. HP 286, attack 23, defense 10. The mother’s signet opens a seam under the well, and a guardian rises from the sanctuary stair. It speaks with the memory of Kael’s mother: if he comes here, let him choose what he becomes. The Sentinel tests whether Kael seeks only vengeance or can protect what remains. At half HP it lowers its weapon and keeps speaking in her voice, asking whether he can protect people without becoming the thing he hates. Attack rises by 6 and defense falls by 3 to a minimum of 4. Every third round the well releases a pulse of ancestral memory against the whole party. A win pays 320 crowns and an Ancestral Memory Core. Her last message asks Kael to decide what kind of future deserved protecting.

### Ashen Vanguard 32×48 M-TALL [ sprite, not added ]

The first raid fight, in the lantern square on the night Veyrwood falls. HP 214, attack 19, defense 8. The Vanguard advances through the lantern smoke while villagers hurry toward the square. A win pays 60 extra crowns and moves the raid to the evacuation choice. The Story tab then says the first attackers withdraw. The Vanguard can be fought again after a loss, because the raid stage advances only on the win.

### Ashen Commander 40×56 L-TALL [ sprite, not added ]

The second raid fight, at the old bridge. HP 326, attack 25, defense 11. The commander blocks the crossing so the last villagers can reach the forest road, and raises a signal blade as the party takes its stand. At half HP the commander abandons formation and fights with desperate force. Attack rises by 7 and defense falls by 3 to a minimum of 4. Every third round the commander signals a coordinated volley against every living ally. A win pays 90 extra crowns. The commander falls back, the bridge is clear, and the village still cannot be held.

### Ashen Tracker 32×48 M-TALL [ sprite, not added ]

Fought at Briarwild tile 40, the Warden’s Steps, after the refuge choice in `The Names Beyond Ridge`. HP 292, attack 24, defense 10. A masked scout steps from the trail. The Ashen insignia on his cloak matches the attackers at Veyrwood. He carries a field order bearing Vaelor’s seal and raises his weapon rather than surrender the document. A win pays 210 crowns and 2 Iron Ore. The order confirms the Veyrwood operation was deliberate and names Vaelor; its second objective, something beneath the sanctuary, stays redacted. After a loss this fight cannot be started again, because the quest was already set to `boss`.

### Severance Envoy 40×56 L-TALL [ sprite, not added ]

Fought at the Old Well once `The Second Objective` is ready. HP 368, attack 27, defense 12. A masked envoy steps from a chamber that was never part of the sanctuary plans, carrying a blade etched with the Severance faction’s mark. He says the First Ember Key must not survive, and that no one should be allowed to choose what comes after the Engine. At half HP he reveals a fractured memory-blade. The chamber projects two futures, one where the Engine is destroyed and one where a new faction controls it, and the Envoy attacks to prevent a third possibility. Attack rises by 8 and defense falls by 4 to a minimum of 4. Every third round a severance pulse strikes every living ally. A win pays 280 crowns and 2 Ancient Root. The key emerges intact, and the vault record says the Genesis Engine was built to preserve a memory, not to rule the living. After a loss this fight cannot be started again.

### Aethernal Memory Warden 80×80 XL [ sprite, not added ]

The vault’s story boss, fought at the Genesis Record Chamber once Memory, Mercy, and Freedom have been aligned. HP 426, attack 29, defense 13. A guardian assembled from preserved memories rises and speaks with thousands of voices: the party may remember the world, and may not mistake memory for ownership. At half HP the Warden separates into three overlapping memories: a world ending, a child being carried to safety, and a sunrise that never happened in Aetheryn. Theron realizes the Engine preserved the chance that its people could begin again. Attack rises by 9 and defense falls by 4 to a minimum of 4. Every third round a memory pulse makes each ally briefly live someone else’s life. A win pays 460 crowns, an Ancestral Memory Core, and a Mending Gem. The last record’s directive is: “Remember us, but do not repeat us.” After a loss this fight cannot be started again.

### Severance Pursuer 32×48 M-TALL [ sprite, not added ]

The last fight the prototype will play, at Briarwild tile 34 once Ilyan Vey’s records are recovered. HP 352, attack 26, defense 11. A signal flare cuts through the canopy. Ilyan recognizes the response, and a Severance Pursuer arrives to silence the witness and reclaim the records. A win pays 220 crowns and 2 Ancient Root. Ilyan then explains the faction split: some wanted the Engine destroyed, others wanted the Architects’ control ended without erasing the memories it protects. He confirms Vaelor now leads the destruction faction. After a loss this fight cannot be started again.

## Hostile forces and named antagonists

These are referenced as enemies of the party or of Veyrwood. None of them has a separate encounter beyond the fights above.

### Armed force / Ashen attackers

The Story tab opens with an armed force approaching through the forest on festival morning. After the sanctuary seal is restored, unfamiliar signals appear beyond the tree line on the next festival night. The raid is that force arriving: an alarm from the northern trail, the village guard holding the northern lane, the Ashen Vanguard in the square, and the Ashen Commander at the bridge. Later records call them the attackers at Veyrwood and the Ashen operation. Recovered papers show they were searching for an object under the sanctuary, not only burning the village. Their cloaks carry an Ashen insignia, and their field orders bear Vaelor’s seal.

### Vaelor

Named as the director of the Veyrwood attack and as the leader of Severance’s destruction faction. Ilyan Vey says Vaelor believes destroying the Genesis Engine will free everyone, and that Vaelor’s commanders have begun treating every disagreement as betrayal. The Ashen Tracker’s order names Vaelor; his next destination remains unknown. Vaelor never appears in person, and the prototype never gives him another name.

### Severance faction

One of the three dragonkin factions from the rebellion. Severance demanded that the Genesis Engine be destroyed. In the prototype they also hunt the First Ember Key, because the memory vault proves that freedom and destruction are not the same choice. Ilyan Vey deserted after learning what Vaelor was seeking. The faction later split: some still want the Engine destroyed, while others want the Architects’ control ended without erasing the Engine’s memory archive. The Severance Envoy and the Severance Pursuer are the faction’s two fightable agents.

### Ascendants

Named only in the world history. During the dragonkin rebellion, the Ascendants wanted dragonkin to control the Genesis Engine. No Ascendant appears in person, and none is fought.

### The Architects / the Seven Architects

The Chronicle says the Architects exploited the split among Preservationists, Severance, and Ascendants. Later records say they did not create the dragonkin; they feared what the dragonkin remembered. They replaced the heavens when they began Aetheryn, and the Genesis Engine was not designed to grant them ownership over the future. Vesper’s family was erased after uncovering the Architects’ purpose. Their territories, the Architect’s Dominion, stay sealed as Era III. No Architect appears in person, and none is fought.

### Vaelor’s commanders / Severance pursuers as a group

Ilyan says Vaelor’s commanders have begun treating every disagreement as betrayal. The Severance Pursuer is the one such agent the party actually fights. Other commanders are mentioned and never shown.

## Named creatures that are not enemies

These appear in prototype text and are not hostile fights.

- **Stubborn woodland beast.** At Veyrwood’s North Clearing, Tavi is calming this beast. After a brief misunderstanding, it decides Kael smells trustworthy. Tavi then joins the roster.
- **Pella’s companion creature.** Named only in the Pella and Tavi Team Art Wild Spiral, where it creates an opening for Tavi’s rushing strike. It is never shown as its own character or encounter.
- **Practice dummy / training dummy.** Bram’s Training Yard prop. The timber quest rebuilds it. Villagers spar there with wooden swords; that spar is never a fight.
- **Village guard.** During the raid they hold the northern lane. They are allies of Veyrwood, not enemies.
- **Ilyan Vey.** A cloaked Dragonkin deserter from Severance. He is a witness the party protects, not an enemy.
- **Kael’s dragon forms.** Ember Wyrm, Tide Serpent, Stone Colossus, Gale Drake, Void Wyrm, and Celestial Dragon are Kael’s bloodline manifestations. Void Wyrm and Celestial Dragon are named and never unlock.
