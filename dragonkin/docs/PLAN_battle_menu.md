# Battle menu

The battle menu is a four-command window in the manner of Final Fantasy IV–VI. It covers the browser prototype’s fight actions: a basic attack, one personal skill, socketed spell gems, a paired Team Art, Kael’s Dragon Convergence, Defend, and Potion, Herb, and Ether. The party acts in party order, then the enemy acts.

`PLAN_battle.md` is the first fight. Finish its open boxes before the boxes in this file. This file is the menu those boxes grow into.

## Where the ROM is

- Touching the peon plays the Mode 7 swirl, fades in, and starts the battle song.
- The picture is the forest, 256×160, on BG1. Other grounds already select that same picture.
- The bottom 64 pixels are two BG2 windows that meet at the edges. The left window is 12 tiles wide. The right window is 20. Each row of a window has its own blue palette, and the fill steps down inside the row.
- The windows are empty. `PutLine` can draw a string, and the strings `ATTACK`, `MAGIC`, `ITEM`, `DEFEND`, `QUIT`, and `STAY` exist, but nothing calls them.
- Up or Left selects Quit. Down or Right selects Stay. A confirms. Quit fades out, moves the peon a short walk away, and restores the field. Stay waits for another button.
- Combatant HP and MP are not in memory. The on-screen numbers in those unused strings are fixed.
- Four actor sprites can stand on the picture. They do not take turns.
- Field signs draw their frame and their letters as sprites. Battle text cannot do that. A full menu row would pass the sprites-per-scanline limit, and the actor sprites already occupy OAM. The letter tiles already sit in the CHR block BG2 uses, and `StoryGlyph` maps characters onto those tiles. Battle text is a BG2 tilemap write.

## Screen

Keep the two windows.

The left window is the root command list. Its interior is 10 tiles wide and 6 tiles tall, so each entry is one short word with a cursor:

```text
>Fight
 Magic
 Skill
 Item
```

The right window is 18 tiles wide. While the root list is up, the top row is the message line and the next four rows are the party. Current HP and MP are enough. Maximums stay on the field status screen.

```text
Briarwolf      58
 Kael     48  18
 Lyra     43  12
>Theron   35  28
 Mira     38  30
```

The active actor’s row carries the marker. Empty party slots stay blank.

A submenu replaces the right window until B. Skill names, gem names, and item counts fit in 18 tiles. The left window keeps the parent command marked.

```text
>Healing Art     5
 Tidal Comet     4
 Defend
```

Targeting an ally puts the party rows back and moves the cursor onto them. Targeting the enemy puts the cursor on the message line, which already names that enemy. A later group lists its members in the right window the same way.

A result uses the message line for one sentence, then the next actor’s commands appear. “Lyra attacks for 14.” HP on the party rows updates with that line.

A is confirm. B backs up one level and restores that level’s cursor. From the root list, B does nothing. Start does nothing during a command. A disabled row stays visible. Confirming it leaves the menu where it is and prints one reason on the message line.

## Commands

Every character opens on the same four words, in this order: Fight, Magic, Skill, Item.

Fight asks for the enemy, then resolves the weapon swing. A socketed Might gem adds to that swing. A socketed Guardian gem adds to defense when a hit lands. Those two gems have no Magic row.

Magic lists the spell gems socketed on that character’s weapon and armor. Ember, Tide, Gale, and Storm target the enemy. Mend targets an ally. Each cast costs 4 MP. An empty socket list says “Nothing socketed.” and stays open. The prototype casts whichever gem is first. This menu lets the player pick, because a Magic list that hides the other sockets is the same gem with no way to reach it.

Skill lists that character’s technique, Defend, and any Team Art or dragon form that is legal this turn.

Item lists Potion, Herb, and Ether with their counts. A count of zero stays on the list and cannot be spent. Potions restore 25 HP. Herbs restore 12 HP. Ethers restore 12 MP. None of them revive a fallen ally.

Defend costs nothing. It reduces the next hit on that actor. A party brace, from a Team Art or from Stone Colossus, reduces the next hit on everyone. Both clear after the enemy acts.

## Who has which skill

The opening party is Kael, Lyra, Theron, and Mira. Each of them has one named technique. Bram’s Gadget is a row in the same table for when he joins. Later characters get one row each. The browser’s full technique list stays in the prototype.

| Actor | Skill | MP | Target |
| Kael | Hearth Strike | 0 | Enemy |
| Lyra | Cross Cut | 0 | Enemy |
| Theron | Arcane Shot | 4 | Enemy |
| Mira | Healing Art | 5 | One living ally |
| Bram | Gadget | 0 | Enemy |

Costs and targets match the prototype. Damage amounts and heal amounts get tuned with the chapter. A short MP pool prints the reason and does not spend the turn.

## Team Arts

A Team Art is a Skill row. It appears when the partner is in the active party and still standing, both have at least 4 MP, and that art has not been used in this battle. Both pay 4 MP. The partner still takes their own turn afterward.

The first table has the two pairs in the opening party. Further pairs from the prototype are later rows in that same table.

| Art | Pair | Extra effect |
| Dawnbreakers | Kael, Lyra | Damage |
| Tidal Comet | Theron, Mira | Damage, then a small heal to each living ally |

## Dragon Convergence

Dragon is a Skill heading on Kael’s turn after the story flag is set. The unlocked forms are the rows under it. The first form is Ember Wyrm. Gale Drake, Stone Colossus, and Tide Serpent are further rows behind their own flags.

One form can be called once per battle. The call costs no MP. Ember Wyrm and Gale Drake hit the enemy. Stone Colossus hits lightly and braces the party. Tide Serpent hits and restores every living ally.

## Run, loss, and victory

L and R together run from a fight that allows it. The leave is the same as Quit is today: no reward, and the peon is still there. Bosses and the scripted briarwolf ignore the chord. When that chord works, `PLAN_battle.md` should say Run where it now says Quit.

A field wipe is a loss. The party returns to the map with no reward, and the enemy is still there. A story battle can script a different continue later. The prototype’s retreat, which heals the party and deletes the fight, is not the rule.

A win replaces the right window with the result: a crown amount, an experience amount, and one drop. A steps through it, then the field restore runs. A level threshold gets its own page after the result. Winning does not raise the whole party by a level.

A boss at half HP prints one message and applies its authored stat change, then the command window returns. A party-wide hit on a later round is data on that enemy. It resolves before the next command list, on the message line.

## Field menu

Gear, formation, gem fusion, crafting, and saving belong to the field menu. Battle spends HP, MP, item counts, the once-per-battle flags, and the reward.

## Data

Keep the tables separate from the drawing. One table each for actors, enemies, skills, items, gems, team arts, dragon forms, and encounters. A battle record holds the enemy, each actor’s HP and MP, whose turn it is, who is defending, whether the party is braced, which team arts and which dragon call are spent, and the menu depth and cursor.

The menu code reads those tables. It does not grow a new screen for each command.

## Order of work

A box is done when it is true in the ROM. Do them in order. `PLAN_battle.md` is the block in front of this list.

### Words on the windows

- [ ] The left window shows Fight, Magic, Skill, and Item. The cursor moves among them and wraps.
- [ ] The right window’s top row shows the enemy name. The next rows show the party names with HP and MP from memory.
- [ ] Those letters are BG2 tiles through `StoryGlyph`. The actor sprites are unchanged.
- [ ] B on the root list stays in the fight.

### Fight through the new list

- [ ] Fight confirms the enemy, applies the damage from `PLAN_battle.md`, prints one result line, and updates both HP values.
- [ ] Magic, Skill, and Item open in the right window. B returns to the four commands and restores the cursor.
- [ ] L+R on this peon fight leaves with no reward, and the peon is still there.

### Defend and items

- [ ] Defend sets that actor’s stance, prints one line, and the enemy’s next hit is smaller. The stance clears after that hit.
- [ ] The item list shows Potion, Herb, and Ether with counts.
- [ ] Confirming one moves the cursor onto the party. A Potion or Herb starts on the lowest HP. An Ether starts on the lowest MP.
- [ ] A fallen ally, a full ally, and a count of zero each print a reason and leave the menu open.
- [ ] A legal use spends one item and the turn, and the HP or MP changes on screen.

### The party’s turns

- [ ] Up to four living actors act in party order. A fallen actor is skipped.
- [ ] After the party, the enemy hits one living actor for its amount.
- [ ] When every actor is at 0 HP, the loss restore runs. The peon is still there.

### Skills

- [ ] Mira can cast Healing Art for 5 MP on a chosen living ally.
- [ ] Theron can cast Arcane Shot for 4 MP on the enemy.
- [ ] Kael and Lyra each have their named technique on the enemy.
- [ ] A short MP pool prints the reason and does not spend the turn.
- [ ] The cost is visible on the skill row.

### Magic

- [ ] Magic lists each socketed spell gem on the acting character.
- [ ] A damage gem hits the confirmed enemy for 4 MP.
- [ ] Mend heals the confirmed ally for 4 MP.
- [ ] Might changes the Fight result. Guardian changes the hit taken. Neither gem has a Magic row.

### Team Arts

- [ ] Dawnbreakers appears for Kael or Lyra when the other is alive, both have 4 MP, and it is unused.
- [ ] Tidal Comet appears for Theron or Mira on the same terms, and it also heals the living allies.
- [ ] Both partners pay 4 MP. The partner still acts on their own turn.
- [ ] The row is gone for the rest of that battle after one use.

### Dragon

- [ ] Before the awakening flag, Kael’s skill list has no Dragon row.
- [ ] After the flag, Ember Wyrm can be called once per battle, costs no MP, and hits the enemy.
- [ ] A second call in the same battle prints the reason and does not spend the turn.

### Bosses and rewards

- [ ] A boss at half HP prints its phase line and uses its new attack and defense.
- [ ] An enemy marked for a party hit can strike every living actor on its round, on one message line.
- [ ] A win shows crowns, experience, and one drop, then returns to the field. The peon is gone for this visit.
- [ ] A crossed level threshold gets its own page. Other wins do not.
- [ ] L+R on a boss or on the scripted briarwolf does not leave the fight.
