# Battle menu

The battle menu is a four-command window in the manner of Final Fantasy IV–VI. It covers the browser prototype’s fight actions: a basic attack, one personal skill, socketed spell gems, a paired Team Art, Kael’s Dragon Convergence, Defend, and Potion, Herb, and Ether. Each combatant has an Active Time Battle gauge. It fills from that combatant's speed. A full party gauge opens the command window. A full enemy gauge queues an attack. There is no round order.

`PLAN_battle.md` is the first fight. Finish its open boxes before the boxes in this file. This file is the menu those boxes grow into.

## Where the ROM is

- Touching the peon plays the Mode 7 whirlpool, fades in, and starts the battle song.
- The picture is the forest, 256×160, on BG1. Other grounds already select that same picture.
- The bottom 64 pixels are two BG2 windows that meet at the edges. The left window is 12 tiles wide. The right window is 20. Each row of a window has its own blue palette, and the fill steps down inside the row.
- The windows are empty. `PutLine` can draw a string, and the strings `ATTACK`, `MAGIC`, `ITEM`, `DEFEND`, `QUIT`, and `STAY` exist, but nothing calls them.
- Up or Left selects Quit. Down or Right selects Stay. A confirms. Quit fades out, moves the peon a short walk away, and restores the field. Stay waits for another button.
- Combatant HP and MP are not in memory. The on-screen numbers in those unused strings are fixed.
- Four actor sprites can stand on the picture. They do not take turns.
- Field signs draw their frame and their letters as sprites. Battle text cannot do that. A full menu row would pass the sprites-per-scanline limit, and the actor sprites already occupy OAM. The letter tiles already sit in the CHR block BG2 uses, and `MenuGlyph` maps characters onto those tiles. Battle text is a BG2 tilemap write.

## Screen

Keep the two windows.

The left window names the enemy and does not list HP. Both windows are 64 pixels tall. While a command is open, a second window of that same height is drawn with its left edge one tile in from the enemy window and its right edge one tile short of the enemy window's right border. Fight, Magic, Skill, and Item sit in it. The command window goes away while a target is being chosen, for the swing, and for the result, and the name shows again. The downward triangle sits on the enemy or ally being chosen. A killing blow clears the enemy's name. The sprite then dissolves with the same stipple as a closing sign, each step held a little longer. The reward opens in a window flush with the top edge of the battlefield. Its interior is a deep blue, and its rounder corners face down. The party panel stays.

```text
Briarwolf
```

```text
>Fight
 Magic
 Skill
 Item
```

The right window is 18 tiles wide. Its first four rows are the party. Each row is the name, current HP, and a horizontal ATB gauge one tile to the right of the HP. MP stays in memory and on the field status screen. It is not drawn here. The gauge is a 40-pixel silver frame with chamfered ends and a hollow center. A partial gauge fills that center with a thin white strip. A full gauge turns the strip yellow and leaves the frame as it was. The character whose command is open has a yellow name. Other ready characters keep white names and yellow gauges. Confirming a command queues it, and the window and the arrow move to the next ready character without clearing anyone's gauge. The gauge clears when that action finishes. The enemy's gauge is not drawn. The note stays on the last interior row.

```text
Kael      48  [gauge]
Lyra      43  [gauge]
Theron    35  [gauge]
Mira      38  [gauge]
```

The party faces the enemy. The enemy faces the party. A downward triangle marks the character who can take a command. While nobody is ready the command window and the triangle are hidden. Left and Right move among ready characters. While a target is being chosen, that triangle moves onto the enemy or the chosen ally and bobs. The menu cursor only marks a command, a skill, a gem, or an item. Empty party slots stay blank.

A submenu replaces the right window until B. Skill names, gem names, and item counts fit in 18 tiles. The command list stays popped over the enemy name, with the parent command marked.

```text
>Healing Art     5
 Tidal Comet     4
 Defend
```

Targeting an ally puts the party rows back and moves the triangle onto the chosen head. Targeting the enemy moves the triangle onto the enemy. A later group lists its members in the right window the same way.

A basic attack, and the enemy’s hit, step the attacker forward along the way they face and play that facing’s swing. The target flashes white when the swing lands. The triangle stays off during the swing. Other results still use the message line for one sentence, then the next actor’s commands appear. HP updates with the swing.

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

A win stores 45 crowns and 32 experience per active character once, at the finishing hit. Only a crossed personal threshold grants a level. After the enemy dissolves, the command menu closes and the battlefield and party panel stay. The top window shows EXP, the right gauges animate and wrap with individual simultaneous level indicators, and the crowns line finishes the sequence. The crowns hold ends automatically, even if the player presses A throughout the sequence. The peon steps away and can be fought again. This slice has no item drop.

A boss at half HP prints one message and applies its authored stat change, then the command window returns. A party-wide hit on a later round is data on that enemy. It resolves before the next command list, on the message line.

## Field menu

Gear, formation, gem fusion, crafting, and saving belong to the field menu. Battle spends HP, MP, item counts, the once-per-battle flags, and the reward.

## Data

Keep the tables separate from the drawing. One table each for actors, enemies, skills, items, gems, team arts, dragon forms, and encounters. A battle record holds the enemy, each actor’s HP and MP, whose turn it is, who is defending, whether the party is braced, which team arts and which dragon call are spent, and the menu depth and cursor.

The menu code reads those tables. It does not grow a new screen for each command.

## Order of work

A box is done when it is true in the ROM. Do them in order. `PLAN_battle.md` is the block in front of this list.

### Words on the windows

- [ ] While a command is open, Fight, Magic, Skill, and Item pop over the enemy name. The cursor moves among them and wraps. The name returns, with no HP, when the swing or the result starts.
- [x] The right window’s first rows show the party names, HP, and an ATB gauge. MP is hidden. The enemy’s HP and gauge are not listed.
- [x] Those letters are BG2 tiles through `MenuGlyph`. The actor sprites are unchanged.
- [ ] B on the root list stays in the fight.

### Fight through the new list

- [x] Fight confirms the enemy, applies the damage from `PLAN_battle.md`, prints one result line, and updates both HP values.
- [ ] Magic, Skill, and Item open in the right window. B returns to the four commands and restores the cursor.
- [ ] L+R on this peon fight leaves with no reward, and the peon is still there.

### Defend and items

- [ ] Defend sets that actor’s stance, prints one line, and the enemy’s next hit is smaller. The stance clears after that hit.
- [ ] The item list shows Potion, Herb, and Ether with counts.
- [ ] Confirming one moves the cursor onto the party. A Potion or Herb starts on the lowest HP. An Ether starts on the lowest MP.
- [ ] A fallen ally, a full ally, and a count of zero each print a reason and leave the menu open.
- [ ] A legal use spends one item and the turn, and the HP or MP changes on screen.

### The party’s turns

- [x] Each living combatant fills an independent gauge from speed. Confirming a command queues it and moves the window to the next ready character. Queued actions run one at a time, and the gauge clears when that action finishes. The enemy uses the same queue. Gauges keep filling during commands and swings.
- [x] When every actor is at 0 HP, the loss restore runs without rewards or retained damage. The peon is still there.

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
- [x] A win stores 45 crowns and 32 personal experience once before the presentation. No item drop is granted in this slice.
- [x] The top window shows EXP, personal XP gauges advance, threshold flashes wrap into new levels, level icons appear together, and crowns finish the sequence before automatic field return. The peon stands a short walk away.
- [x] A crossed personal threshold gets a level message; a win below threshold does not. Multiple crossings in one win repeat the sequence.
- [x] The whole reward sequence plays through on held or repeated A presses.
- [ ] L+R on a boss or on the scripted briarwolf does not leave the fight.
