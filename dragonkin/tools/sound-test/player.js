const $ = id => document.getElementById(id);
let songs = [];
let library = [];
let soundEffects = [];
let selected = -1;
let playing = false;
let musicSelected = false;
let started = false;
let loaded = false;
let ready = false;
let pending = Promise.resolve();
const SRAM = { request: 0, reply: 1, state: 4, version: 5, song: 6, command: 7, value: 8, channels: 9, lastSfx: 10 };
const SELECT = 1;
const PAUSE = 2;
const RESUME = 3;
const CHANNEL_MASK = 4;
const PLAY_SFX = 5;
const PAUSE_MUSIC_SFX = 6;
const PROTOCOL_VERSION = 4;
const PLAYING = 0x82;
const PAUSED = 0x80;
const PLAYING_SFX = 0x81;
const audioContexts = new Set();
for (const name of ["AudioContext", "webkitAudioContext"]) {
  const Original = window[name];
  if (!Original) continue;
  window[name] = class extends Original {
    constructor(...args) { super(...args); audioContexts.add(this); }
  };
}
function unlockAudio() {
  for (const context of audioContexts) if (context.state === "suspended") context.resume().catch(() => {});
}
addEventListener("pointerdown", unlockAudio, true);
addEventListener("keydown", unlockAudio, true);

function show() {
  const song = songs[selected];
  $("title").textContent = song?.title || "Select a song or sound effect";
  $("state").textContent = !loaded ? "Loading" : !started ? "Ready" : !ready ? "Starting" : !musicSelected ? "Ready" : playing ? "Playing" : "Paused";
  $("play").textContent = musicSelected ? (playing ? "Pause" : "Play") : "Play music";
  [...$("list").children].forEach((button, i) => button.setAttribute("aria-current", i === selected));
  renderChannels();
}

function delay(ms) { return new Promise(resolve => setTimeout(resolve, ms)); }

function readMailbox(manager) {
  manager.saveSaveFiles();
  const bytes = manager.getSaveFile(false);
  return bytes?.length === 8192 && bytes[SRAM.version] === PROTOCOL_VERSION ? bytes : null;
}

function showStatus(bytes) {
  const index = songs.findIndex(song => song.number === bytes[SRAM.song]);
  if (index >= 0) {
    selected = index;
    if (!channelMasks.has(songs[selected].number)) channelMasks.set(songs[selected].number, bytes[SRAM.channels]);
  }
  playing = bytes[SRAM.state] === PLAYING;
  show();
}

const channelMasks = new Map();
function channelInfo() { return library.find(song => song.id === songs[selected]?.id)?.channels || {}; }
function renderChannels() {
  const channels = channelInfo();
  const panel = $("channel-panel");
  panel.hidden = !started || !musicSelected || !Object.keys(channels).length;
  if (panel.hidden) return;
  const mask = channelMasks.get(songs[selected].number) ?? 255;
  $("channels").replaceChildren(...Object.entries(channels).sort(([a],[b])=>a.localeCompare(b)).map(([letter,name]) => {
    const bit = 1 << (letter.charCodeAt(0)-65);
    const row = document.createElement("div"); row.className = "channel-row";
    const label = document.createElement("label");
    const checkbox = document.createElement("input"); checkbox.type = "checkbox"; checkbox.checked = !!(mask & bit);
    checkbox.setAttribute("aria-label", `${name} (${letter})`);
    checkbox.addEventListener("change", () => enqueue(() => setChannelEnabled(bit, checkbox.checked)));
    const text = document.createElement("span"); text.textContent = `${name} · ${letter}`;
    label.append(checkbox,text);
    const mute = document.createElement("button"); mute.type="button"; mute.textContent=mask & bit ? "Mute" : "Unmute";
    mute.setAttribute("aria-label", `${mask & bit ? "Mute" : "Unmute"} ${name}`);
    mute.addEventListener("click", () => enqueue(() => toggleChannel(bit)));
    const solo = document.createElement("button"); solo.type="button"; solo.textContent="Solo";
    solo.setAttribute("aria-label", `Solo ${name}`);
    solo.addEventListener("click", () => enqueue(() => setChannelMask(bit)));
    row.append(label,mute,solo); return row;
  }));
}

async function setChannelMask(mask) {
  await start();
  const song = songs[selected].number;
  await command(CHANNEL_MASK, mask & 255, null);
  channelMasks.set(song, mask & 255);
  show();
}

function setChannelEnabled(bit, enabled) {
  const current = channelMasks.get(songs[selected].number) ?? 255;
  return setChannelMask(enabled ? current | bit : current & ~bit);
}

function toggleChannel(bit) {
  const current = channelMasks.get(songs[selected].number) ?? 255;
  return setChannelMask(current ^ bit);
}

async function waitStatus(manager, matches, timeout = 2000) {
  const deadline = performance.now() + timeout;
  while (performance.now() < deadline) {
    const bytes = readMailbox(manager);
    if (bytes && matches(bytes)) return bytes;
    await delay(16);
  }
  throw Error("The music ROM did not confirm playback.");
}

async function command(operation, value, state) {
  const manager = window.EJS_emulator.gameManager;
  const bytes = readMailbox(manager);
  if (!bytes) throw Error("The music ROM did not provide an SRAM mailbox.");
  // A request may have timed out while the emulator was throttled. Avoid
  // reusing either its sequence or the last confirmed sequence.
  let sequence = (bytes[SRAM.request] + 1) & 255;
  if (sequence === bytes[SRAM.reply]) sequence = (sequence + 1) & 255;
  bytes[SRAM.command] = operation;
  bytes[SRAM.value] = value;
  bytes[SRAM.request] = sequence;
  manager.FS.writeFile(manager.getSaveFilePath(), bytes);
  manager.loadSaveFiles();
  const reply = await waitStatus(manager, status =>
    status[SRAM.reply] === sequence &&
    ([CHANNEL_MASK, PLAY_SFX].includes(operation) || status[SRAM.song] === value) &&
    (operation !== PLAY_SFX || status[SRAM.lastSfx] === value) &&
    (state == null || status[SRAM.state] === state) &&
    (operation !== CHANNEL_MASK || status[SRAM.channels] === value));
  showStatus(reply);
}

function enqueue(action) {
  pending = pending.then(async () => {
    $("error").textContent = "";
    try {
      await action();
    } catch (error) {
      $("error").textContent = error.message;
    }
  });
  return pending;
}

function preload() {
  window.EJS_player = "#game";
  window.EJS_core = "snes";
  window.EJS_gameName = "Dragonkin Music Player";
  window.EJS_gameUrl = new URL("audio-harness.sfc?mailbox=1", location.href).href;
  window.EJS_pathtodata = "https://cdn.emulatorjs.org/4.2.3/data/";
  window.EJS_startOnLoaded = false;
  window.EJS_threads = true;
  window.EJS_noAutoFocus = true;
  window.EJS_cacheLimit = 0;
  window.EJS_volume = 1;
  window.EJS_defaultOptions = {"virtual-gamepad":"disabled"};
  window.EJS_ready = () => {
    const Dummy = window.EJS_DUMMYSTORAGE;
    const storage = window.EJS_emulator?.storage;
    if (Dummy && storage) storage.rom = new Dummy();
    loaded = true;
    for (const button of [$("prev"), $("play"), $("next"), ...$("list").children, ...$("sfx-list").querySelectorAll("button")]) button.disabled = false;
    show();
  };
  window.EJS_onGameStart = () => { ready = true; unlockAudio(); show(); };
  for (const url of [
    window.EJS_gameUrl,
    window.EJS_pathtodata + "cores/snes9x-thread-wasm.data",
    window.EJS_pathtodata + "emulator.min.js"
  ]) fetch(url).catch(() => {});
  const script = document.createElement("script");
  script.src = window.EJS_pathtodata + "loader.js";
  script.onerror = () => { $("error").textContent = "Could not load the SNES emulator."; };
  document.body.append(script);
}

async function start() {
  if (started) return;
  if (!loaded) throw Error("The SNES player is still loading.");
  const button = document.querySelector("#game .ejs_start_button");
  if (!button) throw Error("The SNES player is not ready.");
  started = true;
  $("error").textContent = "";
  const Audio = window.AudioContext || window.webkitAudioContext;
  if (Audio) {
    const context = new Audio();
    context.resume().catch(() => {});
  }
  button.click();
  show();
  const deadline = Date.now() + 15000;
  while (!ready && Date.now() < deadline) await delay(100);
  if (!ready) {
    started = false;
    show();
    throw Error("The SNES player did not start.");
  }
  const manager = window.EJS_emulator.gameManager;
  const status = await waitStatus(manager, bytes => bytes[SRAM.state] === PLAYING, 10000);
  showStatus(status);
}

async function choose(index) {
  await start();
  musicSelected = true;
  const manager = window.EJS_emulator.gameManager;
  const bytes = readMailbox(manager);
  const song = songs[index].number;
  if (bytes?.[SRAM.song] !== song) await command(SELECT, song, PLAYING);
  else if (bytes[SRAM.state] !== PLAYING) await command(RESUME, song, PLAYING);
  else showStatus(bytes);
  const wanted = channelMasks.get(song) ?? 255;
  const actual = readMailbox(manager)?.[SRAM.channels] ?? 255;
  if (wanted !== actual) await command(CHANNEL_MASK, wanted, null);
}

async function toggle() {
  if (!started || !ready || !musicSelected) { await choose(selected >= 0 ? selected : 0); return; }
  musicSelected = true;
  const bytes = readMailbox(window.EJS_emulator.gameManager);
  if (!bytes) throw Error("The music ROM did not provide an SRAM mailbox.");
  const isPlaying = bytes[SRAM.state] === PLAYING;
  await command(isPlaying ? PAUSE : RESUME, bytes[SRAM.song], isPlaying ? PAUSED : PLAYING);
}

async function playSoundEffect(effect) {
  await start();
  const status = readMailbox(window.EJS_emulator.gameManager);
  if (status && (status[SRAM.state] === PAUSED ||
      (status[SRAM.state] === PLAYING && !musicSelected && status[SRAM.song] !== 0)))
    await command(PAUSE_MUSIC_SFX, status[SRAM.song], PLAYING_SFX);
  await command(PLAY_SFX, effect.number, null);
}

function renderSoundEffects() {
  const filter = $("sfx-search").value.trim().toLocaleLowerCase();
  const matches = soundEffects.filter(effect => `${effect.title} ${effect.id} ${effect.category}`.toLocaleLowerCase().includes(filter));
  $("sfx-list").replaceChildren(...matches.map(effect => {
    const row = document.createElement("button"); row.className = "sfx-tile"; row.type = "button";
    const title = document.createElement("b"); title.textContent = effect.title;
    const category = document.createElement("small"); category.textContent = effect.category;
    const icon = document.createElement("span"); icon.className = "sfx-play"; icon.textContent = "▶";
    row.disabled = !loaded;
    row.setAttribute("aria-label", `Play ${effect.title}`);
    row.addEventListener("click", () => enqueue(() => playSoundEffect(effect)));
    row.append(title,category,icon); return row;
  }));
}

async function init() {
  const response = await fetch("rom-playlist.json", {cache:"no-store"});
  if (!response.ok) throw Error("Could not build the music ROM.");
  songs = await response.json();
  songs.sort((a,b) => a.number - b.number);
  const libraryResponse = await fetch("library.json", {cache:"no-store"});
  if (!libraryResponse.ok) throw Error("Could not load music channel information.");
  library = await libraryResponse.json();
  const effectsResponse = await fetch("sfx-playlist.json", {cache:"no-store"});
  if (!effectsResponse.ok) throw Error("Could not load sound effects.");
  soundEffects = await effectsResponse.json();
  $("sfx-count").textContent = `(${soundEffects.length})`;
  preload();
  for (const [index,song] of songs.entries()) {
    const button = document.createElement("button");
    button.textContent = song.title;
    button.disabled = true;
    button.addEventListener("click", () => enqueue(() => choose(index)));
    $("list").append(button);
  }
  show();
  $("play").addEventListener("click", () => enqueue(toggle));
  $("prev").addEventListener("click", () => enqueue(() => choose(((selected < 0 ? 0 : selected) - 1 + songs.length) % songs.length)));
  $("next").addEventListener("click", () => enqueue(() => choose(((selected < 0 ? -1 : selected) + 1) % songs.length)));
  $("solo-all").addEventListener("click", () => enqueue(() => setChannelMask(255)));
  $("sfx-search").addEventListener("input", renderSoundEffects);
  renderSoundEffects();
}
init().catch(error => { $("error").textContent = error.message; });
