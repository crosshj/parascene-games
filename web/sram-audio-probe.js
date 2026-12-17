const start = document.getElementById("start");
const run = document.getElementById("run");
const result = document.getElementById("result");
const delay = ms => new Promise(resolve => setTimeout(resolve, ms));
const playing = 0x82; // TAD_State__PLAYING
const frame = bytes => bytes[2] | (bytes[3] << 8);

function readSRAM(manager) {
  manager.saveSaveFiles();
  const bytes = manager.getSaveFile(false);
  if (bytes?.length !== 8192) throw new Error("Expected an 8 KiB probe save.");
  return bytes;
}

window.EJS_player = "#game";
window.EJS_core = "snes";
window.EJS_gameName = "Dragonkin SRAM Audio Probe";
window.EJS_gameUrl = new URL("sram-audio-probe.sfc", location.href).href;
window.EJS_pathtodata = "https://cdn.emulatorjs.org/4.2.3/data/";
window.EJS_startOnLoaded = false;
window.EJS_threads = true;
window.EJS_cacheLimit = 0;
window.EJS_noAutoFocus = true;
window.EJS_defaultOptions = {"virtual-gamepad": "disabled"};
window.EJS_ready = () => {
  const storage = window.EJS_emulator?.storage;
  if (storage && window.EJS_DUMMYSTORAGE) storage.rom = new window.EJS_DUMMYSTORAGE();
  start.disabled = false;
  result.textContent = "Ready to start music.";
};
window.EJS_onGameStart = async () => {
  const manager = window.EJS_emulator.gameManager;
  try {
    // The boot track takes several frames to load into the audio driver.
    const deadline = performance.now() + 8000;
    while (performance.now() < deadline) {
      await delay(150);
      if (readSRAM(manager)[4] === playing) {
        run.disabled = false;
        result.textContent = "Music is playing. Run the test when ready.";
        return;
      }
    }
    throw new Error("The ROM did not report that music was playing.");
  } catch (error) {
    result.textContent = error.message;
  }
};

start.addEventListener("click", () => {
  start.disabled = true;
  result.textContent = "Starting music…";
  const button = document.querySelector("#game .ejs_start_button");
  if (button) button.click();
  else result.textContent = "The emulator start control is unavailable. Reload to try again.";
});

run.addEventListener("click", async () => {
  run.disabled = true;
  const manager = window.EJS_emulator.gameManager;
  const samples = [];
  const count = 24;
  try {
    const path = manager.getSaveFilePath();
    for (let i = 0; i < count; i++) {
      result.textContent = `Testing SRAM message ${i + 1} of ${count}…`;
      const bytes = readSRAM(manager);
      if (bytes[4] !== playing) throw new Error("The ROM stopped reporting playback.");
      const initialFrame = frame(bytes);
      const token = (bytes[1] + 1) & 255;
      bytes[0] = token;
      const sentAt = performance.now();
      manager.FS.writeFile(path, bytes);
      manager.loadSaveFiles();
      let sample;
      while (performance.now() - sentAt < 2000) {
        await delay(16);
        const reply = readSRAM(manager);
        const elapsedFrames = (frame(reply) - initialFrame) & 65535;
        if (reply[1] === token && reply[4] === playing && elapsedFrames > 0 && elapsedFrames < 240) {
          sample = performance.now() - sentAt;
          break;
        }
      }
      if (sample === undefined) throw new Error(`No live reply to message ${i + 1} within 2 seconds.`);
      samples.push(sample);
      await delay(100);
    }
    const sorted = [...samples].sort((a, b) => a - b);
    const median = (sorted[11] + sorted[12]) / 2;
    result.textContent = `PASS · ${count}/${count} replies · median ${Math.round(median)} ms · slowest ${Math.round(sorted.at(-1))} ms`;
  } catch (error) {
    result.textContent = `FAIL · ${samples.length}/${count} replies · ${error.message}`;
  } finally {
    run.disabled = false;
  }
});

const loader = document.createElement("script");
loader.src = window.EJS_pathtodata + "loader.js";
loader.onerror = () => { result.textContent = "The emulator could not load. Reload to try again."; };
document.body.append(loader);
