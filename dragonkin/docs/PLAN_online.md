# Online Aetheryn

Presence for the Dragonkin web page: other people on the same field, carried by a small shared record. Each browser keeps its own copy. The network copies that record between browsers. The ROM reads a mailbox. It does not open a socket.

## Current State

- `/dragonkin/` boots `build/dragonkin.sfc` in EmulatorJS with the threaded snes9x core. `web/sw.js` sends `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: require-corp`, then reloads once so the core can use a `SharedArrayBuffer`. That buffer is the emulator heap for one tab.
- The page is already cross-origin isolated, so it may allocate a second `SharedArrayBuffer` of its own.
- `web/server.js` serves files on port 8643. It has no room relay.
- The PlayStation page already reads a command row out of the picture for music and the memory card. Dragonkin’s boot path does not poll the frame.
- The browser prototype in `dragonkin/browser-prototype/index.html` is the world: one JavaScript `state` object, regions, party, quests, and a local save. The ROM is a separate program. Its field loop already uses work RAM from `$7E0000` through `$7E007F` (`frame`, `phase`, `player_x`, `player_y`, `map_id`, and the rest of the movement block in `dragonkin/src/main.asm`).
- Two machines never share one `SharedArrayBuffer`. Shared memory here is threads inside one browser. The wire is a copy.

## Direction

- Treat “online” as presence on a field: another browser shows up as a named sprite on a tile. Positions are last-write-wins. A public chronicle line can be append-only later.
- Keep the shared record in a page-owned buffer with a fixed layout. A network worker is the only writer of remote slots. The game is the only writer of the local slot. `Atomics` cover the sequence numbers so those two sides do not tear a slot.
- Publish a slot. Leave party HP, inventory, quest flags, bonds, and the prototype save in the local save.
- Give the ROM a fixed work-RAM window past the `$7E0000`–`$7E007F` block. Once per frame, after input is known, the game copies the inbox into sprites and writes its own position to an outbox. The page moves bytes between that window and the shared buffer.
- Put the first playable version in the browser prototype, which already has regions and tiles. Add the ROM mailbox after the field loop can draw one extra sprite.
- Run the relay on this origin. A cross-origin socket is a later choice. The threaded snes9x heap stays the console RAM of that tab.

## Record

One room, one field at a time. Bytes are little-endian and the layout is versioned.

| Offset | Bytes | Contents |
| --- | --- | --- |
| 0 | 4 | Magic and layout version |
| 4 | 4 | Room sequence, bumped when the relay accepts a write |
| 8 | 16 | Local player: id, region, tile x, tile y, facing, sequence |
| 24 | 16 × 8 | Remote slots, same shape. An empty slot has id 0 |
| 152 | 32 | Inbox: short texts or chronicle cursors the page has accepted |

Sixteen bytes is enough for presence. Names live beside the slot table in a fixed string block, capped so a slot cannot grow. Region ids match the prototype’s field ids. Tile coordinates match that field’s metatile grid. A slot whose sequence stops advancing is dropped.

The local slot goes out. Remote slots come back into the same buffer. The game reads remote slots. It does not write them.

## Authority

- The relay assigns the room and the player id. A client publishes its own slot. The relay rejects a write for any other id.
- The relay keeps the newest sequence for each id and sends the slot table. A stale sequence is ignored.
- An unknown region id is dropped. A tile outside that field’s width and height is dropped.
- Closing the tab, leaving the field, or failing to refresh the slot removes that sprite.
- Chronicle lines, when added, are an append-only log on the relay. Clients send a line. They do not edit the log in place.
- Battle state, shop transactions, and quest flags have no slot. A shared battle or a shared save is a later plan with its own authority.

## Page

- Allocate the buffer after the page is isolated. Share it with a worker. The worker owns the socket.
- The prototype reads remote slots when it draws the field and writes the local slot when the party changes tile, facing, or region.
- Same-field rule: draw a remote sprite only when its region equals the party’s current region.
- The ROM side, when it exists, reads the outbox from the core once a frame and writes the inbox before the next field update. The transfer is the page’s job. The 65816 never sees a socket, a URL, or the relay.
- The PlayStation command row is the precedent for a console that publishes a few bytes through the page. Dragonkin uses a work-RAM window because the field state is already bytes, and the picture stays a picture.

## Relay

- One same-origin WebSocket on the site server. Rooms are small and ephemeral. Eight presence slots is the cap in the record.
- The file server does not grow a second product surface. The socket accepts a join, a slot write, a leave, and later a chronicle append.
- Two tabs on one machine are the first room. Two browsers are the same protocol.
- The local dev server stays the user’s process. This plan does not start it.

## Order

1. Freeze the record: magic, version, local slot, eight remote slots, inbox, and the name block. Document region ids against the prototype fields.
2. Draw presence in the prototype with two tabs and no socket, copying the buffer by hand, so the slot rules are visible before the relay exists.
3. Add the same-origin relay. Publish and expire slots. Confirm a second browser on the same field sees the sprite move, and that leaving the field clears it.
4. Confirm a reload of one browser leaves the other browser’s quest progress and inventory untouched.
5. After the ROM field loop can draw one extra sprite, name a work-RAM mailbox past `$7E007F`, copy it once per frame, and show the same slot as a sprite. The page is the only thing that talks to the relay.

## Acceptance

- Two browsers in one room, standing in the same prototype field, each see the other’s name and tile update as they walk.
- A player in another region is absent from that field.
- A departed player disappears without a manual refresh.
- One browser’s party, inventory, and quest flags stay on that browser.
- The ROM build, until the mailbox step, stays a single-player disc. When the mailbox exists, a second sprite follows the inbox, and the ROM image still contains no network code.
