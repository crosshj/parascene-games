# SNES story engine needs

The [campaign engine and scene director](campaign.md) support the [canonical path](CANONICAL_path.md) through the Celestial Dragon awakening. The assessment below predates this first pass. Remaining work includes distinct regional staging, selectable reserves beyond Bram, dragon loadouts and the Memory Warden phase change.

The regional path uses [named field sprites](field-actors.md). Track replacements in the [art checklist](field-art-backlog.md).

## Assumptions

- **Story progress.** Most branches rejoin. Diary v6 stores a 16-bit position, 32 decision bits and 16 reusable objective bits. Derive mandatory rewards, key pieces and puzzle stages from progress. Track independent objectives separately if they can span milestones.
- **World changes.** Ruined Veyrwood is a separate map. The return route stays closed after the raid until all eight key pieces are acquired, then leads to the ruins.
- **Companions.** Recruitment determines who can appear in story scenes. The roster screen selects active fighters. Companion conversations fit into the main story without a separate campfire system.
- **Loadouts.** Campaign progress unlocks Kael’s dragon forms as skills. Players choose a form, skills, magic and equipment outside combat. Battle receives the prepared loadout.
- **Boss phases.** Combat handles health thresholds and phase changes. The scene director only needs an event when a phase calls for a story moment.

## Opening story checks

- **Steps 4 and 14.** Only Theron joins at the lanterns. Bram joins the reserve after Kael asks him about the bridge.
- **Step 6.** Keep Briarwild closed until the raid forces the escape.
- **Step 7.** Reconcile the elder’s dialogue with the Seven Houses account.

---

## Implementation assessment

**Much easier now.** I think we're approaching the point where building out the story becomes primarily a content production exercise, with occasional additions to the engine.

I've compared the [canonical path](CANONICAL_path.md) against what we've implemented.

## What we can already do

| Story requirement | Readiness |
|---|---|
| Gate regions by story progression | ✅ Ready |
| Trigger events by location | ✅ Ready |
| Show and remove story actors | 🟡 Needs generalization |
| Companion dialogue and party pop-outs | ✅ Ready |
| Scripted movement | ✅ Basic support |
| Branching dialogue and lasting decisions | ✅ Ready |
| Multi-step quest objectives | ✅ Ready |
| Scripted boss encounters and victory scenes | ✅ Ready |
| Chapter titles and narrative interludes | ✅ Ready |
| Journal progression | ✅ Ready |
| Regional objective markers | 🟡 Needs expansion |
| Recruitment and dragon unlocks | 🟡 Needs generalization |
| Mid-battle story events | 🔴 Needs implementation |
| Coordinated movement of multiple actors | 🔴 Needs implementation |
| Persistent campaign saves | ✅ Ready |

## Difficulty by region

Assuming we're discussing story implementation separately from creating new maps, artwork and battle balancing.

| Region | Difficulty | Main challenge |
|---|---|---|
| Veyrwood raid | High | Coordinated actors, destruction, forced escape |
| Briarwild | Medium | Refuge, recruitment, first key piece |
| Ashen Coast | Low–Medium | Lighthouse quest and Vesper |
| Hollow Marches | Medium | Interconnected quests |
| Elarion and Undercity | Medium | Multiple locations and progression |
| Nivareth | Medium | Investigation and recruitment |
| Khar’Duum | Low–Medium | Dragon unlock and quest |
| Sahr Vey | Medium | Memory sequences |
| Thalassar | Low–Medium | Testimonies and player choice |
| Ruined Veyrwood | Medium | Alternate map and returning story state |
| Memory Vault | High | Ordered puzzle and mid-battle events |
| Aetherion | Medium | Late-game progression |
| Architect’s Dominion | High | Story culmination and bespoke encounters |

## What I'd finish before mass-producing quests

There are three improvements I'd prioritize.

**1. Data-driven world actors**

The Warden and sigil demonstrated what we need visually. I want future actors to be defined entirely in data, something conceptually like this:

```json
{
  "id": "briarwild_seris",
  "map": "briarwild",
  "sprite": "seris",
  "position": [18, 12],
  "visibleFrom": "refugeReached",
  "visibleUntil": "serisRecruited",
  "interaction": "meetSeris"
}
```

The engine handles visibility, animation, collision, rendering and interaction consistently.

**2. Expand the scene director**

Support instructions such as:

- Walk Bram toward the bridge.
- Turn Kael toward Bram.
- Bring Lyra out of the party.
- Move three raiders into the square.
- Shake the screen.
- Transition to another map.
- Recruit a character.
- Unlock a skill.

These should all be reusable scene commands.

**3. Automated campaign playthrough testing**

I'd establish a permanent library of saves at every significant milestone and automatically verify:

- Previous areas remain accessible or inaccessible as intended.
- Future areas remain locked.
- Completed events cannot repeat.
- Actors appear and disappear correctly.
- Choices survive saving and loading.
- Every quest has a reachable next objective.

That will become increasingly valuable as the campaign grows.

## My recommendation

Build **The Night the Lanterns Fell and Briarwild** next, treating them as the proving ground for the remaining engine capabilities.

The raid is probably one of the most demanding story sequences in the entire game. If we can author that cleanly, subsequent regions should become considerably more routine.

I'd also address ROM bank allocation before scaling up. Some existing code banks are nearly full, and we need a deliberate expansion strategy for the remaining dialogue, scripts and graphics.

**My assessment is that we have roughly 75–80% of the shared story infrastructure we need.** That's an engineering estimate, separate from the amount of game content remaining.

I wouldn't redesign the campaign system again. I'd build on it, fill the remaining gaps as the raid demands them, and establish a repeatable process for delivering each subsequent region.

Done.
