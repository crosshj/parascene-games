# SNES story engine needs

The [canonical story path](CANONICAL_path.md) needs two shared systems.

## 1. Campaign engine

Define milestones, branching paths, objectives and rewards in story data. Save the current position, lasting decisions and progress within the current milestone. Migrate existing diaries.

Use the same conditions for dialogue, journal entries, map markers, actor visibility, collision, interactions, bosses and travel routes. When branches rejoin, retain choices that affect later scenes.

## 2. Scene director

Play authored sequences of dialogue, choices, movement, camera cues, music, effects, fades and title cards. Let any recruited companion step out beside Kael, act and return without changing the active party.

Start scripted battles, respond to battle events and resume the scene according to the outcome. Report choices and completed milestones to the campaign engine.

## Assumptions

- **Story progress.** Most branches rejoin. A 16-bit position, 32 decision bits and 16 reusable objective bits are a starting point. Derive mandatory rewards, key pieces and puzzle stages from progress. Track independent objectives separately if they can span milestones.
- **World changes.** Ruined Veyrwood is a separate map. The return route stays closed after the raid until all eight key pieces are acquired, then leads to the ruins.
- **Companions.** Recruitment determines who can appear in story scenes. The roster screen selects active fighters. Companion conversations fit into the main story without a separate campfire system.
- **Loadouts.** Campaign progress unlocks Kael’s dragon forms as skills. Players choose a form, skills, magic and equipment outside combat. Battle receives the prepared loadout.
- **Boss phases.** Combat handles health thresholds and phase changes. The scene director only needs an event when a phase calls for a story moment.

## Opening story checks

- **Step 4.** Confirm Bram joins the reserve when the lanterns are lit.
- **Step 6.** Keep Briarwild closed until the raid forces the escape.
- **Step 7.** Reconcile the elder’s dialogue with the Seven Houses account.
