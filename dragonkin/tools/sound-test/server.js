// Development-only routes. Only the project's own song/sample names can
// reach the compiler. Nothing from the request becomes MML or a file path.
const fs = require("node:fs");
const path = require("node:path");
const os = require("node:os");
const { promisify } = require("node:util");
const run = promisify(require("node:child_process").execFile);
const game = path.resolve(__dirname, "../..");
const audio = path.join(game, "audio");
const project = path.join(audio, "dragonkin.terrificaudio");
const local = path.resolve(game, "../.tools/tad/bin", process.platform === "win32" ? "tad-compiler.exe" : "tad-compiler");
const compiler = process.env.TAD_COMPILER || (fs.existsSync(local) ? local : "tad-compiler");
const options = { windowsHide: true, timeout: 15000 };
const labels = { encounter:"Entrance + battle loop", boot:"Title & field", alert:"Battle entrance", battle:"Battle loop", fanfare:"Victory" };
const voices = { kick:"Kick", snare:"Snare", hat:"Hi-hat", crash:"Crash", rush:"Air sweep",
  guitar:"Overdriven fifths", growl:"Bass", horn:"Brass", bow:"Strings", chime:"Chime", drum:"Synth drum" };

function catalog() {
  const bank = JSON.parse(fs.readFileSync(project, "utf8"));
  const entries = bank.songs.map(({name,source}) => {
    const score = fs.readFileSync(path.join(audio,source), "utf8");
    const channels = {};
    for (const [,ch,id] of score.matchAll(/^([A-H])[ \t]+.*?@(\w+)/gm)) {
      const sample = score.match(new RegExp("^@"+id+"\\s+(\\w+)", "m"))?.[1] || id;
      channels[ch] ||= id==="mute" ? "Muted guitar" : voices[sample] || sample;
    }
    return { id:name, title:score.match(/^#Title\s+(.+)/m)?.[1] || name, subtitle:labels[name] || source,
      group:"Music", bpm:Number(score.match(/^#Tempo\s+(\d+)/m)?.[1]), channels, score };
  });
  const combined = entries.find(item => item.id==="encounter");
  if (combined) {
    // Use the current source edits even before the next ROM build.
    const intro = entries.find(item=>item.id==="alert");
    const loop = entries.find(item=>item.id==="battle");
    combined.score = intro.score + "\n" + loop.score.replace(/^#.*$/gm,"");
    combined.channels = loop.channels;
    entries.unshift(entries.splice(entries.indexOf(combined),1)[0]);
  }
  const effects = fs.readFileSync(path.join(audio,bank.sound_effect_file),"utf8");
  const names = {down:"Enemy defeated",strike:"Enemy hit",hurt:"Party hit",swipe:"Sword swing",
    claw:"Claw swipe",select:"Confirm",back:"Back",step:"Left step",step2:"Right step"};
  // SFX run at 125 ticks/s. Tempo 156 selects the same 64-unit timer in a song.
  const blocks = effects.split(/^=== (\w+) === mml\s*$/gm);
  for(let i=1;i<blocks.length;i+=2) {
    const name=blocks[i];
    entries.push({id:"sfx-"+name,title:names[name] || name,group:"Effects",
      subtitle:"In-game effect",score:"#Tempo 156\n#MainVolume 96\n"+blocks[i+1]});
  }
  for (const {name,pitches} of bank.brr_samples) {
    const rates = pitches.sample_rates;
    const octave = Math.max(pitches.first_octave, Math.min(3,pitches.last_octave-1));
    const note = rates ? "s0,1" : "o"+octave+" d8 f8 a8 >d4";
    entries.push({id:"sample-"+name, title:voices[name] || name[0].toUpperCase()+name.slice(1),
      group:"Instruments", subtitle:rates ? rates[0]/1000+" kHz" : "Pitched voice",
      score:"#Tempo 120\n#ZenLen 192\n#MainVolume 96\n@voice "+name+"\nA @voice v13 p64 "+note+"\n" });
  }
  return entries;
}

async function render(item, solo, spcOnly) {
  const dir = await fs.promises.mkdtemp(path.join(os.tmpdir(),"dragonkin-sound-"));
  try {
    const mml = path.join(dir,"cue.mml");
    const spc = path.join(dir,"cue.spc");
    const wav = path.join(dir,"cue.wav");
    const score = solo ? item.score.split("\n").filter(line=> !/^[A-H]\s/.test(line) || line[0]===solo).join("\n") : item.score;
    await fs.promises.writeFile(mml,score);
    const {stdout} = await run(compiler, ["song2spc","-t","-o",spc,project,mml], options);
    if (spcOnly) return {bytes:await fs.promises.readFile(spc)};
    const ticks = stdout.match(/^MML\s*\|(.+)$/m)?.[1].match(/\d+/g);
    if (!ticks) throw Error("Could not read the song duration from tad-compiler.");
    // TAD uses a rounded 8 kHz timer and 48 ticks per quarter. Include
    // the release for finite cues, but keep full bars for looping songs.
    const tick = Math.round(10000/(item.bpm || 120))/8000;
    const seconds = Math.max(...ticks)*tick;
    const loop = stdout.match(/^Loop Point\s*\|\s*(\d+)/m);
    const duration = item.group==="Effects" ? Math.max(...ticks)*.008+.10 : seconds + (stdout.includes("Loop Point") ? 0 : .25);
    await run(process.env.FFMPEG || "ffmpeg", ["-v","error","-f","libgme","-i",spc,
      "-t",String(duration),"-ar","32000","-ac","2",wav], options);
    return { bytes:await fs.promises.readFile(wav), loop:loop ? Number(loop[1])*tick : null };
  } finally {
    await fs.promises.rm(dir,{recursive:true,force:true});
  }
}

// Serialize compilation to keep repeated auditions from flooding the machine.
let queue = Promise.resolve();
module.exports = async function soundTest(req,res,route,send,stream) {
  try {
    if (["audio-harness.sfc", "rom-playlist.json", "sfx-playlist.json"].includes(route)) {
      await run("cmake", ["--build", path.join(game,"build"), "--target", "audio-harness"]);
      res.setHeader("Cache-Control", "no-store");
      const file = route === "rom-playlist.json" ? "playlist.json" : route;
      return stream(req,res,path.join(game,"build",file));
    }
    if (["","index.html","player.js","style.css"].includes(route))
      return stream(req,res,path.join(__dirname,route || "index.html"));
    const items = catalog();
    if (route==="library.json")
      return send(res,200,JSON.stringify(items.map(({score,...info})=>info)),"application/json");
    const match = /^([\w-]+)(?:\.([A-H]))?\.(wav|spc)$/.exec(route);
    const item = match && items.find(x=>x.id===match[1]);
    if (!item || (match[2] && !Object.hasOwn(item.channels || {},match[2]))) return send(res,404,"Unknown cue");
    const spc = match[3]==="spc";
    const job = queue.then(()=>res.destroyed ? null : render(item,match[2],spc));
    queue = job.catch(()=>{});
    const result = await job;
    if (result?.loop != null) res.setHeader("X-Loop-Start", String(result.loop));
    if (result) send(res,200,result.bytes,spc ? "application/octet-stream" : "audio/wav");
  } catch (err) {
    const message = err.code==="ENOENT" ? "Build Dragonkin first. Sound test needs tad-compiler and FFmpeg with libgme." :
      (err.stderr || err.message);
    send(res,500,message);
  }
};

