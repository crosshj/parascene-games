# Canonical story path

This is the story order for the SNES version of Dragonkin. Implement the story from this list. The prototype documents describe the browser prototype, and where they differ from this list, this list is the SNES path.

Every quest listed here is part of the path through its region. The quests fill out the region, and completing the quests of a region opens the way onward. The prototype’s quests are adapted and distributed across the regions so that each region has a share of the quest load, and the additions to the roster are spread through the journey.

## Status marks

| Mark | Meaning |
| --- | --- |
| `[IN]` | This story part is in the game. |
| `[PART]` | Part of it is in the game. The entry says what is still missing. |
| `[TODO]` | This story part is not in the game yet. |

Update the mark when a story part reaches the game.

## Chapter 1 - Before The Ashes

### Veyrwood and the festival

1. `[IN]` **Prologue.** On a new game, before Kael wakes, show the chapter title on a black screen: “Chapter 1 - Before The Ashes”. Then show: “Raiders from the north prepare to attack Veyrwood.” Then show: “Meanwhile, the people of the village busy themselves for the annual Lantern Festival...” Fade to Kael waking. The prologue cards are in [cards.json](../data/story/cards.json).

2. `[IN]` **Kael wakes.** Kael wakes alone in his house. “KAEL: *yawn*” “KAEL: Today is the festival!!” “KAEL: Guess I better check out the square...”

3. `[IN]` **A Festival Mended.** Bram asks Kael to find the three lantern parts in the forest outside town: the wick in Lantern Grove, the glass at the east lookout, and the frame on the south trail. Kael searches alone.

4. `[IN]` **The lanterns are lit.** Kael returns the parts to Bram. The lanterns are lit, and Theron joins: “Hear that tune? Let's find Lio together.”

5. `[IN]` **The Song Before Dawn.** Lio sings in the square and has forgotten two verses. He sends Kael to ask Lyra, then the elder.

6. `[IN]` **Lyra and the wolf.** Lyra is on the north plateau with a wolf that came down from the ridge. She joins before the fight. After the victory she gives her sister’s verse and says, “The old well knows the rest. We should go.” The wolf is part of this story step, the quest A Thorn in the Trail. It bursts from the undergrowth, driven toward the village by something deeper in the forest, and the fight introduces the danger gathering beyond the festival paths. It does not unlock Gale Drake. The way to Briarwild stays closed before the raid. The party first enters Briarwild when the raid forces them there for refuge.

7. `[IN]` **The elder and Mira.** At the old well, the elder gives his verse: “Child or stranger, there is room for you beside our fire.” He also says that the Vael’Thar were entrusted with a memory older than the kingdoms, and that silence must never be mistaken for ignorance. This visit introduces the Seven Houses of the dragonkin: Vael’Thar, ancestral memory; Ashkara, fire and guardianship; Thal’Veyr, water and healing; Korvath, earth and craftsmanship; Zephyra, wind and exploration; Noctyra, shadows and secrets; and Elyndor, celestial knowledge. Their disagreements helped shape the ancient rebellion. Mira says the note names the old watchtower, and she joins. The party returns to Lio.

8. `[IN]` **Who carries the song.** In Lio’s conversation, the player chooses “The keepers” or “The whole village”.

9. `[IN]` **An Answer in the Hills.** After the song, a melody answers from the north. Mira names the watchtower. Kael asks, “Who up there would know this song?” The party sets out northeast. The journal objective is to investigate the old watchtower in the northeast forest.

### The Old Watchtower

10. `[IN]` **The Watchtower Warden.** The party climbs the Old Watchtower. The armored Warden guards the arch into the upper third. This climb is The Well That Remembers. Walking north into row 12 brings Kael face to face with the Warden at (8, 10) and starts combat. Victory clears the arch permanently.

11. `[IN]` **The memory sigil and the Ember Wyrm.** Past the Warden, at the top of the tower, Kael sees the memory sigil. Press A near the teal star to awaken the Ember Wyrm. From then on, Kael can use Ember Wyrm in battle. Examine the sigil at (9, 4).

12. `[IN]` **A second song from the south.** After the awakening, the party hears a second song coming from the south, from the well. This sends them back to the well.

### The old well and Kael’s mother

13. `[IN]` **The elder gives Kael his mother’s message.** The second song calls the party to the old well. The old well answers with a melody Kael remembers from childhood. That melody leads the elder to give Kael his mother’s message. The message tells Kael that there are pieces of a key scattered across the continent. The passage beneath the well stays shut until Kael returns with all of the pieces. The search for the pieces begins after the raid, once the party has taken refuge in Briarwild.

### Back to the village for Bram

14. `[IN]` **Enlist Bram to open the way to Briarwild.** After the well, the party returns to Veyrwood village to ask Bram for help. Bram joins the reserve only after Kael asks him about the bridge. The way to Briarwild has an engineering problem at the bridge, and Bram is the one who can solve it. While the party is in Veyrwood town, before Bram can open the way to Briarwild, the raid happens. Speak to Bram again when ready. He braces the span during the evacuation.

Briarwild and the Ashen Coast are visited after the raid.

## The Night the Lanterns Fell

15. `[IN]` **Chapter title.** A black-screen chapter title introduces “The Night the Lanterns Fell”. The raiders are searching for what lies beneath the sanctuary. The raid begins while the party is in Veyrwood town to enlist Bram. Signals appear beyond the tree line.

16. `[IN]` **The square.** An alarm from the northern trail interrupts the festival. The party holds the square against the Ashen Vanguard while families gather under the lantern arch.

17. `[IN]` **The evacuation.** Kael cannot cover both escapes. The player chooses to have Mira guide the children and elders through the sanctuary, or to have Lyra hold the river path so families can leave the square. Both routes save people, and the companion remembers the choice.

18. `[IN]` **The bridge.** The Ashen Commander blocks the old bridge. The party holds the crossing long enough for the last villagers to reach the forest road. Winning does not save the village.

19. `[IN]` **Across the ridge.** Lyra finds Kael at the boundary stone. The survivors cross the ridge before dawn. Kael promises to remember every name. The party arrives at Thornpath in the Briarwild. The raid forces the party into Briarwild for refuge. After the escape, the way back to Veyrwood is closed. The gate requires all eight pieces. On return, the village gate leads to the ruins.

## The Refuge Beyond the Ridge

The current [regional path](../data/story/regions.json) uses one visible objective at a time. Short dialogue scenes and field markers stand in for much of the staging. Steps marked `[PART]` have playable story events with these remaining gaps.

- Later companions join the saved roster. Combat selection and individual field sprites still cover the opening five.
- New dragon forms unlock in campaign state. Only Ember Wyrm currently has a battle action.
- Several named landmarks share the same regional field. They still need distinct scenery.
- The vault presents the three memories during the sigil sequence. The Warden still needs a mid-battle phase change.

20. `[IN]` **Chapter title.** A black-screen chapter title introduces “The Refuge Beyond the Ridge”.

21. `[PART]` **Rhydan.** At the refuge after the fall of Veyrwood, the party meets Rhydan, a scarred, exiled dragonkin who distrusts the stories told about his people. After a tense exchange about the Vael’Thar, he decides to learn the truth beside Kael and joins the reserve. His campfire scene with Kael, “Two Ways to Carry Ashes,” is about surviving when others could not be saved, so he joins once the survivors have reached the refuge.

22. `[IN]` **The Names Beyond Ridge.** At Thornpath, an older guard recognizes Kael as his mother’s son and says she prepared this road before anyone knew there would be an evacuation. The party gathers three survivor testimonies: a child’s drawing of the lantern arch, a guard’s account of the river crossing, and a sanctuary keeper’s note. At Hunter’s Rest, the player chooses to tell the survivors that Kael’s mother prepared the refuge, or to let them rebuild first. From the refuge, the party begins the quest across the continent for the pieces of the key described in his mother’s message.

23. `[PART]` **The Forest That Whispers.** Briarwild, after the raid. At the Fallen Shrine, Seris hears three voices trapped in the Briarwild. The party finds their fragments at Briar Hollow, Whispering Stones, and Murmur Glade, then defeats the Hollowroot Guardian beneath the shrine. The voices belong to a family erased from the old records. Seris joins the reserve when she is met. Completing this quest gives Kael the first piece of the key and opens the coast road from the Root-Crowned Gate to the Ashen Coast.

### The Ashen Coast, after the raid

24. `[IN]` **The Lighthouse That Remembers.** Ashen Coast. The keeper at Saltmarket shows Kael a cracked tideglass lens. The party recovers three lens fragments and defeats the Drowned Memory at the Drowned Shrine. The sea remembers Thal’Veyr, a dragonkin refuge older than the coastal kingdoms. Completing this quest gives Kael the second piece of the key.

25. `[PART]` **Vesper.** Ashen Coast. Vesper studies a weathered sea chart, recognizes Kael’s relic, and offers to guide the party through forbidden coastal routes. Her family was erased after uncovering the Architects’ purpose. She joins the reserve. Completing the Ashen Coast quest opens the first road west from Briarwild, near Hunter’s Rest, to Lantern Settlement in the Hollow Marches. Pearl Jetty on the Ashen Coast is also the departure point for the later sea trip to Thalassar.

## The First Road

The first road leads west from Briarwild to Lantern Settlement in the Hollow Marches. From there, the later regions connect along the routes in [aetheryn-fields.md](aetheryn-fields.md). The prototype gives the later regions names and places, and writes no quests for them. The SNES path adapts prototype quests into these regions. Completing a region’s quests opens its route to the next part of this path.

26. `[IN]` **Chapter 2 - Embers of the Past.** This is the prototype’s title for the chapter that includes the seven-year timeskip. The prototype never starts it.

### The Hollow Marches

27. `[PART]` **The Hollow Marches.** The road from Lantern Settlement runs west through Gravenhold. The City Without Names is a south spur. The Hollow Marches are Forsaken settlements and forgotten battlefields.

28. `[IN]` **The Lost Sylvan.** Hollow Marches, adapted from Briarwild. A wounded Sylvan scout at Lantern Settlement asks for moon-moss medicine. The party gathers three bundles of it in the Hollow Marches and returns them to the scout. The scout gives Kael the copper memory-disc, the third piece of the key.

29. `[IN]` **A Trail of Cinders.** Hollow Marches, adapted from Briarwild. Among the forgotten battlefields, the party confronts an Ashen Tracker carrying a field order with Vaelor’s seal. The raid was deliberate. The order’s second objective, something beneath the sanctuary, is blacked out. The order confirms that Vaelor directed the operation. His next destination remains unknown.

30. `[PART]` **Pella.** Hollow Marches. Pella, a beast tamer, joins the reserve. Completing the Hollow Marches quests opens the capital road from Gravenhold to Elarion. The field order points toward something beneath the sanctuary, and that return waits until Kael has all the pieces of the key.

### Elarion and the Undercity

31. `[PART]` **Elarion and the Undercity.** Gravenhold’s west gate leads to the Gilded Market in Elarion, the human capital. A stair in the market leads to the Undercity.

32. `[IN]` **The Courier’s Last Mile.** Elarion, adapted from Veyrwood. A courier’s satchel of medicine, meant for the elderly baker, is recovered in Elarion and delivered to the people who need it.

33. `[IN]` **The Witness Who Stayed.** The Undercity, adapted from Briarwild. Ilyan Vey, a dragonkin who deserted the Severance faction, asks the party to find his three records. The party defends him from a Severance Pursuer. Ilyan explains that some Severance members wanted to destroy the Genesis Engine, while others wanted to end the Architects’ control and preserve its memories. Vaelor leads the destruction faction. Ilyan also explains the older split among the dragonkin factions: the Preservationists sought a way to free the world without destroying it, the Severance faction wanted the Genesis Engine destroyed, and the Ascendants wanted dragonkin to control it. The Architects exploited those divisions. The player chooses to share Ilyan’s testimony or keep it protected. Ilyan remains with the survivors and helps them understand the faction conflict without asking them to join it. Completing this quest gives Kael the fourth piece of the key.

34. `[PART]` **Oren.** Elarion. Oren, a former royal guard whose family legacy was built on a political lie, joins the reserve. Completing the Elarion quests opens the ice road from Gravenhold to Nivareth.

### Nivareth

35. `[PART]` **Nivareth.** The ice road from Gravenhold leads to Frosthold, then Wintermere and the Shattered Glacier. Nivareth is a frozen frontier with ancient observatories.

36. `[IN]` **The Hunter’s Mark.** Nivareth, adapted from Veyrwood. A hunter asks for a lost map. The party recovers the map in Nivareth, and its notes reveal a safer route onward.

37. `[IN]` **The Observatory’s Last Lesson.** Nivareth, adapted from the Ashen Coast. At one of Nivareth’s ancient observatories, the party aligns three star-plates and defeats the Astral Tidekeeper. The observatory mapped the sky of a previous world, which the Architects replaced when they began Aetheryn. Completing this quest gives Kael the fifth piece of the key.

38. `[PART]` **Tavi.** Nivareth. Tavi, a martial artist, joins the reserve. Completing the Nivareth quests opens the stair at Wintermere to Khar’Duum.

### Khar’Duum

39. `[PART]` **Khar’Duum.** A stair at Wintermere leads to Ironhold in the underground Dwarrow kingdom, then the Grand Foundry and the Crystal Galleries.

40. `[IN]` **A Better Practice Dummy.** Khar’Duum, adapted from Veyrwood. Bram, a Dwarrow engineer, asks for straight timber and rebuilds a practice dummy at the Grand Foundry. When the dummy is rebuilt, Bram gives Kael the ribbon sealed with the Vael’Thar crest, the sixth piece of the key.

41. `[PART]` **Stone Colossus.** Khar’Duum. Stone Colossus becomes available to Kael in the Crystal Galleries. Completing the practice-dummy quest opens the desert road from Elarion to Sahr Vey.

### Sahr Vey and the Buried Empire

42. `[PART]` **Sahr Vey and the Buried Empire.** The desert road from Elarion leads to the Glass Oasis. A stair there leads to the Buried Empire.

43. `[IN]` **Echoes of Yesterday.** The Buried Empire, adapted from Veyrwood. The party finds three ancestral echoes: the Festival Bell, a Child’s Promise, and the First Flame. They reveal that the dragonkin were memory-keepers across more than one world. Completing this quest gives Kael the seventh piece of the key.

44. `[PART]` **Gale Drake.** Sahr Vey. Gale Drake becomes available to Kael here. It is not tied to the briarwolf. Completing Echoes of Yesterday opens the sea trip from Pearl Jetty on the Ashen Coast to Thalassar.

### Thalassar

45. `[PART]` **Thalassar.** The sea trip from Pearl Jetty on the Ashen Coast leads to Pelagion, then Coralspire and the Abyssal Crossing.

46. `[IN]` **The Names Beneath the Stars.** Thalassar, adapted from the Ashen Coast. The party gathers three testimonies: a lullaby, a harbor registry, and a farewell under an unfamiliar moon. The player chooses to read them aloud or leave them with the diver families. The diver families give Kael the fragment of the sanctuary’s blue glass, the eighth piece of the key.

47. `[PART]` **Tide Serpent.** Thalassar. Completing The Names Beneath the Stars makes Tide Serpent available to Kael.

### Return to Veyrwood with the pieces of the key

With all eight pieces, the way back to Veyrwood opens. Veyrwood is shown in its aftermath, with ruins, abandoned homes, and surviving landmarks, so the loss caused by the raid is visible on the way back.

48. `[IN]` **A Mother’s Last Promise is completed.** Kael brings the eight pieces of the key to the old well. Together they open the seam beneath the well, and Kael faces the Sanctuary Sentinel. The Sentinel speaks with the memory of Kael’s mother: “If he comes here, let him choose what he becomes.” It tests whether Kael seeks only vengeance or can protect what remains. On this return visit, Kael receives the rest of his mother’s message. She belonged to the Preservationists, refused to hand the sanctuary to any faction, and did not ask him to avenge her. She asked him to decide what kind of future deserved protecting.

49. `[IN]` **The Second Objective.** The old well answers Vaelor’s field order. An inscription beneath the rim reads: “The First Ember Key opens the memory vault, not the Genesis Engine.” The party recovers three records: an Ashen field map, a coded order naming the sanctuary seal as the target, and a note naming the First Ember Key. Beneath the well, the party defeats the Severance Envoy, who wants the key destroyed. The record says the Genesis Engine was built to preserve a memory, not to rule the living. The player chooses whether Kael carries the key or entrusts it to the refuge keepers under Mira’s care.

### The First Ember Memory Vault

50. `[PART]` **The First Ember Memory Vault.** The First Ember Key opens the vault beyond the well chamber. The party restores three memory sigils, Memory, Mercy, and Freedom, aligns them in that order, and defeats the Aethernal Memory Warden. At half health, the Aethernal Memory Warden splits into three pictures: a world ending, a child carried to safety, and a sunrise that never happened in Aetheryn. Theron understands that the Engine did not save the old world. It saved the chance that its people could begin again. The final record gives the Engine’s directive: “Remember us, but do not repeat us.” Completing the vault opens the sky route from the Crown District in Elarion to Aetherion.

### Aetherion

51. `[PART]` **Aetherion.** The sky route from the Crown District in Elarion leads to Celestara, the Floating Gardens, and the Starfall Archive.

52. `[IN]` **The Bell Beneath Roots.** Aetherion, adapted from Briarwild, after The Forest That Whispers. At the Starfall Archive, a hidden gate asks for three silver bell fragments. The party gathers the fragments and defeats the Rootbound Colossus, which guarded a passage and the names of the first memory-keepers. The bell preserves the names of people erased from the record. The victory reveals that the Architects did not create the dragonkin; they feared what the dragonkin remembered. Victory opens the hidden passage.

53. `[PART]` **Nyx.** Aetherion. Nyx, an Auralith shadow specialist, joins the reserve.

54. `[PART]` **Void Wyrm.** Aetherion. Void Wyrm becomes available to Kael at the Starfall Archive. Completing The Bell Beneath Roots opens the route from the Starfall Archive to the Architect’s Dominion.

### Architect’s Dominion

55. `[PART]` **Architect’s Dominion.** The route from the Starfall Archive leads to the Crucible, the Endless Archive, and the Silent Kingdom, the final campaign region.

56. `[IN]` **The Names We Carry.** The Silent Kingdom, adapted from Veyrwood. The party recovers three keepsakes that carry names from Veyrwood. The names are spoken aloud, and the names of Veyrwood’s lost are preserved.

57. `[PART]` **Celestial Dragon.** Architect’s Dominion. Celestial Dragon, tied to the truth of the Genesis Engine, becomes available to Kael in the final region.

## Chapter titles

Chapter titles appear on black screens that fade in and fade out at key moments in the game.

## Region load

| Region | Quests | Roster additions |
| --- | --- | --- |
| Veyrwood | A Festival Mended; The Song Before Dawn, with A Thorn in the Trail; the elder gives Kael his mother’s message; The Night the Lanterns Fell | Theron, Lyra, Mira, Bram |
| Veyrwood, the later return with the pieces of the key | A Mother’s Last Promise is completed; The Second Objective | None |
| Old Watchtower | The Well That Remembers | Ember Wyrm |
| Briarwild | The Forest That Whispers; The Names Beyond Ridge. The first piece of the key is here, from The Forest That Whispers. | Seris, Rhydan |
| Ashen Coast | The Lighthouse That Remembers. The second piece of the key is here. | Vesper |
| First Ember Memory Vault | The First Ember Memory Vault | None |
| Hollow Marches | The Lost Sylvan; A Trail of Cinders. The copper memory-disc, the third piece of the key, is here. | Pella |
| Elarion and the Undercity | The Courier’s Last Mile; The Witness Who Stayed. The fourth piece of the key is here. | Oren |
| Nivareth | The Hunter’s Mark; The Observatory’s Last Lesson. The fifth piece of the key is here. | Tavi |
| Khar’Duum | A Better Practice Dummy. The ribbon sealed with the Vael’Thar crest, the sixth piece of the key, is here. | Stone Colossus |
| Sahr Vey and the Buried Empire | Echoes of Yesterday. The seventh piece of the key is here. | Gale Drake |
| Thalassar | The Names Beneath the Stars. The fragment of the sanctuary’s blue glass, the eighth piece of the key, is here. | Tide Serpent |
| Aetherion | The Bell Beneath Roots | Nyx, Void Wyrm |
| Architect’s Dominion | The Names We Carry | Celestial Dragon |

Veyrwood holds the festival, the song, the mother’s message from the elder, and the raid. After the well, the party returns to the village to ask Bram, the engineer, to solve the problem at the bridge on the way to Briarwild. While they are in town, the raid happens, and it forces the party into Briarwild for refuge. From the refuge, the party searches across the continent for the eight pieces of the key described in the mother’s message. The way back to Veyrwood stays closed until Kael has all eight. He returns to the ruined village with them, and completes A Mother’s Last Promise and The Second Objective at the old well.

| Piece | Region | Received after |
| --- | --- | --- |
| First | Briarwild | The Forest That Whispers |
| Second | Ashen Coast | The Lighthouse That Remembers |
| Third, the copper memory-disc | Hollow Marches | The Lost Sylvan |
| Fourth | Elarion, Undercity | The Witness Who Stayed |
| Fifth | Nivareth | The Observatory’s Last Lesson |
| Sixth, the ribbon sealed with the Vael’Thar crest | Khar’Duum | A Better Practice Dummy |
| Seventh | Sahr Vey, Buried Empire | Echoes of Yesterday |
| Eighth, the fragment of the sanctuary’s blue glass | Thalassar | The Names Beneath the Stars |

## Dragon forms

- `[IN]` **Ember Wyrm.** The memory sigil at the top of the Old Watchtower unlocks this command. It deals twice Kael’s attack including weapon and Might bonuses, capped at 255.
- `[PART]` **Stone Colossus.** Khar’Duum, step 41.
- `[PART]` **Gale Drake.** Sahr Vey, step 44.
- `[PART]` **Tide Serpent.** Thalassar, step 47.
- `[PART]` **Void Wyrm.** Aetherion, step 54.
- `[PART]` **Celestial Dragon.** Architect’s Dominion, step 57.

## Companions and campfire scenes

The active party begins with Kael and grows to Kael, Theron, Lyra, and Mira. Other companions join the reserve.

| Companion | Where they join |
| --- | --- |
| Bram | Veyrwood, after the bridge request, step 14 |
| Seris | Briarwild, Fallen Shrine, after the raid, step 23 |
| Vesper | Ashen Coast, after the raid, step 25 |
| Rhydan | Briarwild refuge, after the fall of Veyrwood, step 21 |
| Pella | Hollow Marches, step 30 |
| Oren | Elarion, step 34 |
| Tavi | Nivareth, step 38 |
| Nyx | Aetherion, step 53 |

`[TODO]` Campfire scenes deepen friendships and strengthen Team Arts. The prototype writes four pair scenes: Lyra and Nyx, “The Space Between Orders”; Mira and Seris, “A Name Kept Warm”; Bram and Theron, “The Unreasonable Machine”; and Kael and Rhydan, “Two Ways to Carry Ashes”. Each can play once both companions have joined. Romance is reserved for after the timeskip, when the characters are adults.

## Prototype coverage

| Prototype content | SNES placement |
| --- | --- |
| A Festival Mended | Steps 3–4, Veyrwood |
| The Song Before Dawn | Steps 5–8, Veyrwood |
| A Thorn in the Trail, the briarwolf | Step 6, Veyrwood |
| The Well That Remembers, the Watchtower Warden | Steps 9–11, Old Watchtower |
| Ember Wyrm awakening | Step 11, Old Watchtower |
| A Mother’s Last Promise | The elder gives Kael his mother’s message about the pieces at step 13, at the old well, before the raid. The search for the pieces begins at the refuge, at step 22. The eight pieces are found at steps 23, 24, 28, 33, 37, 40, 43, and 46. The quest is completed at step 48, on the later return to Veyrwood, where Kael receives the question of what kind of future deserved protecting. |
| Bram and the way to Briarwild | Step 14, Veyrwood village |
| The Night the Lanterns Fell | Steps 15–19, Veyrwood |
| The Names Beyond Ridge | Step 22, Briarwild |
| A Trail of Cinders | Step 29, Hollow Marches |
| The Second Objective | Step 49, Veyrwood on the later return |
| The First Ember Memory Vault | Step 50, First Ember Memory Vault |
| The Witness Who Stayed | Step 33, Undercity |
| Echoes of Yesterday | Step 43, Buried Empire |
| The Names We Carry | Step 56, Architect’s Dominion |
| The Courier’s Last Mile | Step 32, Elarion |
| A Better Practice Dummy | Step 40, Khar’Duum |
| The Hunter’s Mark | Step 36, Nivareth |
| The Forest That Whispers | Step 23, Briarwild, after the raid |
| The Lost Sylvan | Step 28, Hollow Marches |
| The Bell Beneath Roots | Step 52, Aetherion |
| The Lighthouse That Remembers | Step 24, Ashen Coast, after the raid |
| The Observatory’s Last Lesson | Step 37, Nivareth |
| The Names Beneath the Stars | Step 46, Thalassar |
| Companions | Companion table above |
| Dragon forms | Dragon forms above |
| Campfire pair scenes | Companions and campfire scenes above |
| Later regions | Steps 26–57 |

## Other references

- [STORY_dragonkin.md](STORY_dragonkin.md) and [PROTOTYPE_dragonkin.md](PROTOTYPE_dragonkin.md) describe the browser prototype.
- [_ROADMAP.md](_ROADMAP.md) describes development order.
- [STATUS.md](STATUS.md) describes what the SNES build currently does.
- [aetheryn-fields.md](aetheryn-fields.md) describes the fields and the routes between them.
