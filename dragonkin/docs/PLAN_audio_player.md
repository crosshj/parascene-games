# Dragonkin browser music player

Ship a player at `/dragonkin/sound-test/` that plays every song in the current
ROM through the game's TAD driver and mix. Reuse the existing page, server and
browser emulator. Get one song working end to end before polishing the UI.

The browser sends commands through the harness cartridge's SRAM. The ROM
returns a protocol version, command sequence, song ID, and playback state
through the same mailbox. A song selection sends its ID directly, and the
page waits for matching ROM status before updating its controls.

## Delivery order

1. **Play Boot in the browser.** Follow the CMake `battle-harness` pattern to
   build a minimal `audio-harness.sfc`. Share the game's packed audio, song IDs,
   TAD initialization, volume settings and per-frame processing. Serve the ROM
   through `tools/sound-test/server.js` and start it on a user gesture using
   the threaded EmulatorJS 4.2.3 setup from `web/index.html`.
2. **Prove control.** Pause and resume Boot, then switch to Battle through
   the SRAM mailbox. Confirm each result through the ROM reply.
3. **Include every song.** Have `tools/pack_music.py` emit a playlist from the
   same compiler IDs as `songid.inc`, excluding silence and sound effects.
   Build and serve the playlist and harness together. Track all song sources,
   including `samples/encounter.mml`, and invalidate cached builds on change.
4. **Finish the page.** Show the song title, Previous, Play/Pause and Next,
   then the playlist. Selecting a song starts it immediately. Highlight the
   track confirmed by the ROM. Keep the emulator screen and controls hidden.
   Retire the WAV playback path once ROM playback passes the checks below.

## Ready to ship

From a fresh build, open the page and listen to Boot, Alert, Battle, Fanfare
and Encounter. Check pause resumes at the same point, rapid selections settle
on the last choice, and Previous/Next wrap correctly. Compare Boot and Battle
with the game at the same output volume. Rebuild after an MML change and
confirm the page plays the new version without manual cache clearing.

## Channel controls

The version 4 SRAM mailbox carries the TAD music-channel mask and sound-effect
play requests. The harness accepts
channel-mask commands through the driver's override API and reports
the selected mask with its normal status reply. The browser catalog reads
channel letters and instrument names from each track's MML source. The player
uses those names to offer per-channel mute, solo and reset controls, and keeps
the chosen mask when switching between songs. The effects list comes from the
same ROM export IDs and triggers `tad_queueSoundEffect`, so previews use the
game's actual effect data. The songs currently set different shared S-DSP
master levels, so effect loudness can vary with the selected song. Keep this
in mind when evaluating the in-game mix; the browser doesn't modify the shared
master level. The mailbox can be extended with richer per-channel state later
without changing the SRAM transport.

Live SRAM was also tested with the pinned EmulatorJS 4.2.3 SNES core. A separate
8 KiB SRAM probe ROM echoed two values written by the browser while running,
using `saveSaveFiles()`, the emulator's virtual save file, and
`loadSaveFiles()`. The normal-browser test passed without a reset. Headless
Chrome intermittently stopped advancing frames during the initial probe.

The follow-up [SRAM audio test](/sram-audio-probe.html) ran the game's Boot track
through TAD while exchanging SRAM messages. In the user's browser, all 24
messages received replies without a ROM reset, with a 17 ms median and 18 ms
maximum response time. The user heard no audio cutouts. This validates SRAM
for richer control at the tested message rate.
