"use strict";
const $ = id => document.getElementById(id);
const canvas = document.querySelector("canvas"), ctx = canvas.getContext("2d");
const groups = ["Music","Effects","Instruments"];
let items = [], item, group = "Music", ac, gain, source, buffer, position = 0, start = 0;
let looping = true, loopStart = 0, request, pendingPlay = false, animation;

function time(t) {
  return Math.floor(t/60) + ":" + String(Math.floor(t%60)).padStart(2,"0");
}
function progress() {
  if (!source) return position;
  const t = ac.currentTime-start;
  if (looping && t>=buffer.duration)
    return loopStart + (t-loopStart)%(buffer.duration-loopStart);
  return Math.min(t,buffer.duration);
}
let peaks = [];
function draw() {
  const t = progress(), frac = buffer ? t/buffer.duration : 0;
  $("elapsed").textContent = time(t);
  $("seek").value = frac;
  ctx.clearRect(0,0,768,168);
  peaks.forEach((height,i)=>{
    ctx.fillStyle = i/peaks.length < frac ? "#fa71e6" : "#ad8bed";
    ctx.fillRect(i*6,84-height,4,2*height);
  });
  ctx.fillStyle="#fff";
  ctx.fillRect(frac*766,0,2,168);
}
function animate() {
  draw();
  if(source) animation=requestAnimationFrame(animate);
}
function halt(reset=false) {
  pendingPlay=false;
  position=reset ? 0 : progress();
  if(source) {
    source.onended=null;
    source.stop();
    source.disconnect();
    source=null;
  }
  cancelAnimationFrame(animation);
  $("play").textContent="Play";
  $("state").textContent=buffer ? (position ? "Paused" : "Ready") : "Loading";
  draw();
}
function unlock() {
  if(!ac) {
    ac=new AudioContext({sampleRate:32000});
    gain=ac.createGain();
    gain.gain.value=$("volume").value/100;
    gain.connect(ac.destination);
  }
  ac.resume().catch(fail);
}
function play() {
  unlock();
  if(!buffer) { pendingPlay=true; return; }
  if(source) halt();
  if(position>=buffer.duration) position=0;
  source=ac.createBufferSource();
  source.buffer=buffer;
  source.loopStart=loopStart;
  source.loopEnd=buffer.duration;
  source.loop=looping;
  source.connect(gain);
  start=ac.currentTime-position;
  source.onended=()=>halt(true);
  source.start(0,position);
  $("play").textContent="Pause";
  $("state").textContent="Playing";
  animate();
}
function fail(err) {
  if(err.name==="AbortError") return;
  halt(true);
  $("error").textContent=err.message;
  $("state").textContent="Unavailable";
}
function list() {
  const nav=document.querySelector("nav");
  nav.replaceChildren();
  groups.forEach(name=>{
    const b=document.createElement("button");
    b.textContent=name;
    b.setAttribute("aria-pressed",group===name);
    b.onclick=()=>{group=name;list()};
    nav.append(b);
  });
  $("list").replaceChildren();
  items.filter(x=>x.group===group).forEach((entry,i)=>{
    const b=document.createElement("button");
    b.innerHTML="<em></em><div><b></b><span></span></div><i></i>";
    b.querySelector("em").textContent=String(i+1).padStart(2,"0");
    b.querySelector("b").textContent=entry.title;
    b.querySelector("span").textContent=entry.subtitle;
    b.querySelector("i").textContent=entry===item ? "♪" : "›";
    b.setAttribute("aria-current",entry===item);
    b.onclick=()=>select(entry,true);
    $("list").append(b);
  });
}
function setLoop(enabled) {
  const progressBeforeToggle=progress();
  looping=enabled;
  $("loop").setAttribute("aria-pressed",enabled);
  if(source) {
    start=ac.currentTime-progressBeforeToggle;
    source.loop=enabled;
  }
}
async function select(entry,autoplay,solo="") {
  if(autoplay) unlock();
  request?.abort();
  const signal=(request=new AbortController()).signal;
  halt(true);
  buffer=null;
  peaks=[];
  pendingPlay=autoplay;
  const changed=entry!==item;
  item=entry;
  group=item.group;
  list();
  $("state").textContent="Rendering";
  $("title").textContent=item.title;
  $("detail").textContent=item.subtitle;
  $("meta").textContent=item.bpm ? item.bpm+" BPM" : item.group;
  $("error").textContent=$("loopInfo").textContent="";
  $("marker").hidden=true;
  $("duration").textContent="–:––";
  $("seek").disabled=true;
  $("voiceLabel").hidden=!item.channels;
  $("voice").replaceChildren(new Option("Full mix",""));
  for(const [ch,label] of Object.entries(item.channels || {}))
    $("voice").add(new Option(ch+" · "+label,ch));
  $("voice").value=solo;
  const key=item.id+(solo ? "."+solo : "");
  $("spc").href=key+".spc";
  draw();
  try {
    const res=await fetch(key+".wav",{signal,cache:"no-store"});
    if(!res.ok) throw Error(await res.text());
    const wav=await res.arrayBuffer();
    const decoder=ac || new OfflineAudioContext(2,1,32000);
    const data=await decoder.decodeAudioData(wav);
    if(signal.aborted) return;
    buffer=data;
    const marker=res.headers.get("X-Loop-Start");
    loopStart=Number(marker)||0;
    if(changed) setLoop(marker!==null);
    if(loopStart>0) {
      $("marker").style.left=100*loopStart/data.duration+"%";
      $("marker").hidden=false;
      $("loopInfo").textContent="Loop at "+loopStart.toFixed(2)+"s";
    }
    $("duration").textContent=data.duration<10 ? data.duration.toFixed(2)+"s" : time(data.duration);
    const samples=data.getChannelData(0);
    for(let i=0;i<128;i++) {
      let peak=0;
      for(let j=Math.floor(i*samples.length/128);j<(i+1)*samples.length/128;j++)
        peak=Math.max(peak,Math.abs(samples[j]));
      peaks.push(2+Math.round(78*Math.sqrt(peak)));
    }
    $("seek").disabled=false;
    $("state").textContent="Ready";
    draw();
    if(pendingPlay) play();
  } catch(err) { if(!signal.aborted) fail(err); }
}
function step(delta) {
  const subset=items.filter(x=>x.group===group);
  const index=subset.indexOf(item);
  if(subset.length) select(subset[index<0 ? 0 : (index+delta+subset.length)%subset.length],true);
}
$("prev").onclick=()=>step(-1);
$("next").onclick=()=>step(1);
$("play").onclick=()=>source ? halt() : play();
$("stop").onclick=()=>halt(true);
$("loop").onclick=()=>setLoop(!looping);
$("voice").onchange=()=>select(item,true,$("voice").value);
$("volume").oninput=()=>{if(gain) gain.gain.setTargetAtTime($("volume").value/100,ac.currentTime,.01)};
$("seek").oninput=()=>{
  if(!buffer) return;
  const resume=!!source, t=Number($("seek").value)*buffer.duration;
  halt();
  position=t;
  if(resume) play(); else draw();
};
async function load() {
  const resume=!!source;
  halt(true);
  try {
    const res=await fetch("library.json",{cache:"no-store"});
    if(!res.ok) throw Error(await res.text());
    items=await res.json();
    await select(items.find(x=>x.id===item?.id)||items[0],resume,$("voice").value);
  } catch(err) { fail(err) }
}
$("reload").onclick=load;
load();
