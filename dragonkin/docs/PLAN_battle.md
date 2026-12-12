# Battle

Touching the peon plays a 36-step Mode 7 swirl, two frames on each step, starts the alert, then opens a screen whose only real choice is Quit or Stay. HP and MP on that screen are fixed text. Do these in order. A box is done when it is true in the ROM.

## Fight

- [x] One hero and one enemy. Both HP values live in memory and change on screen.
- [x] Attack deals a fixed amount. The enemy then hits for a fixed amount.
- [ ] Hero HP at 0 is a loss. Return to the field. The peon is still there.
- [ ] Enemy HP at 0 is a win. One result line names a gold amount and an XP amount, then the field. The peon stands a short walk away.
- [ ] Quit still leaves with no reward. The peon is still there.

## Screen

- [x] Command shows Fight, Magic, Skill, and Item.
- [x] Resolution shows one line and both HP values.
- [ ] Result shows the win or the loss, then the field restore that already exists.
- [x] Party block, enemy name, command window, and the message line are readable. Placeholder tiles are enough.

## Entry

- [x] The swirl lasts long enough to read. Each of the 36 steps is held for two frames.
- [ ] If it still reads as broken after that, enter on the fade already used on the way out.

## Music

- [ ] The alert lasts about as long as the entry. The battle song starts on the command screen.
- [ ] Win and loss play a short cadence, or silence, before the field song.

If the loop gets in the way of playing the fight, drop the alert or drop the battle song. Leave the rewrite until the entry has a duration and the fight has a win.

## Later

- [ ] Check Mode 7 origin, center, and M7A–M7D against the real battle screen.
- [ ] Replace the placeholder battle tiles.
- [ ] Grow this fight into the battle menu in PLAN_battle_menu.md.
- [ ] Rewrite the battle track.
