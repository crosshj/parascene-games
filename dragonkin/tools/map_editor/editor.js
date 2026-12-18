"use strict";
const $ = id => document.getElementById(id);
const atlas = $("atlas"), map = $("map"), detail = $("detail");
const images = new Map(), revisions = new Map();
let festivalArt, catalog, scene, doc, revision, saved, brush, tool = "paint";
let objects = [], objectRevision, activeObject = null;
let undo = [], redo = [], stroke = null, start = null, loading = false;
const town = () => scene === "town";
const sheet = () => catalog[$("sheet").value];
const source = () => images.get(sheet().path);
const terrainSheet = () => doc?.sheet || (scene === "farm" ? "Farm" : "Overworld");
const cellSize = () => Number($("cellSize").value);
const objectSize = obj => obj.tileSize || catalog[obj.sheet].size;
const tileMode = () => $("mode").value === "tile";
let mapSelection = null;
function metrics(name,size) {
  const entry = catalog[name], image = images.get(entry.path), native = entry.size, space = entry.spacing;
  const length = n => Math.floor((n+space)/(native+space))*native;
  const cols = Math.floor(length(image.width)/size), rows = Math.floor(length(image.height)/size);
  const src = n => n+Math.floor(n/native)*space;
  const logical = n => Math.floor(n/(native+space))*native+Math.min(native-1,n%(native+space));
  return {size,cols,rows,src,logical,image};
}
function sourceBox(obj,id) {
  const m = metrics(obj.sheet,objectSize(obj));
  return [m.src(id%m.cols*m.size),m.src(Math.floor(id/m.cols)*m.size),m.size,m.size];
}
function atlasTiles() {
  const name=$("sheet").value, size=cellSize(), m=metrics(name,size);
  const x=Math.floor(m.logical(brush.sx)/size), y=Math.floor(m.logical(brush.sy)/size);
  const right=Math.floor(m.logical(brush.sx+brush.w-1)/size), bottom=Math.floor(m.logical(brush.sy+brush.h-1)/size);
  return {sheet:name,tileSize:size,cells:Array.from({length:bottom-y+1},(_,dy)=>
    Array.from({length:right-x+1},(_,dx)=>(y+dy)*m.cols+x+dx))};
}

const changes = () => town() ? {stamps:doc.stamps, festival:doc.festival} : {tiles:doc.tiles, stamps:doc.stamps};
const snapshot = () => JSON.stringify(changes());
const dirty = () => doc && saved !== snapshot();
const message = value => { $("status").textContent = value; };

async function request(url, options) {
  const response = await fetch(url, options);
  if (!response.ok) throw Error(await response.text());
  return response;
}
async function loadImage(path) {
  if (!images.has(path)) {
    const response = await request("image/" + path);
    images.set(path, await createImageBitmap(await response.blob()));
    revisions.set(path, response.headers.get("ETag"));
  }
}
function context(canvas, w, h, scale) {
  canvas.width = w * scale;
  canvas.height = h * scale;
  const ctx = canvas.getContext("2d");
  ctx.imageSmoothingEnabled = false;
  ctx.scale(scale, scale);
  return ctx;
}
function refreshButtons() {
  $("save").disabled = loading || !dirty();
  $("undo").disabled = !undo.length;
  $("redo").disabled = !redo.length;
}
function selectSheet(name) {
  $("sheet").value = name;
  const size = cellSize();
  brush = {sx:0, sy:0, w:size, h:size};
  activeObject = null; mapSelection=null; $("pixels").disabled=!!sheet().packed;
  refreshObjects();
  renderAtlas();
}
// A sign belongs to a placed building. Moving, cloning and undoing the
// house therefore move its service as well as its visible FF1 tile.
function signCell(item) {
  if (!item.object) return null;
  const obj = definition(item);
  if (!obj.buildingStyle || obj.sheet !== "FF1") return null;
  return [item.x + (obj.buildingStyle.startsWith("ff1-inn") ? 48 : 16),
          item.y + obj.cells.length * objectSize(obj) - 32];
}
function signHit(x, y) {
  return doc.stamps.findLast(item => {
    const cell = signCell(item);
    return cell && x >= cell[0] && x < cell[0]+16 && y >= cell[1] && y < cell[1]+16;
  });
}
function signBrush() {
  if (!town() || !tileMode() || $("sheet").value !== "FF1" || cellSize() !== 16 ||
      brush.w !== 16 || brush.h !== 16) return null;
  const id = atlasTiles().cells[0][0];
  return catalog.FF1.signs[id] ? id : null;
}
function renderSigns() {
  $("shopTools").hidden = !town();
  if (!town()) return;
  $("shopBrushes").replaceChildren();
  const labels = {inn:"Inn","general store":"Items","weapon shop":"Arms","armor shop":"Armor",apothecary:"Potion"};
  for (const id of [67,66,68,56,53]) {
    const role = catalog.FF1.signs[id], btn=document.createElement("button");
    const icon=document.createElement("canvas");
    const sx=id%16*16, sy=Math.floor(id/16)*16;
    context(icon,16,16,1.5).drawImage(images.get(catalog.FF1.path),sx,sy,16,16,0,0,16,16);
    btn.type="button"; btn.dataset.sign=id; btn.title=role+" · FF1 "+id;
    btn.append(icon,labels[role]);
    btn.onclick=()=>{
      $("cellSize").value="16"; $("mode").value="tile"; selectSheet("FF1");
      brush={sx,sy,w:16,h:16}; setTool("paint"); renderAtlas();
      message("Place the "+role+" sign one tile above a door.");
    };
    $("shopBrushes").append(btn);
  }
}
function renderAtlas() {
  $("ghost").hidden = true;
  const img = source(), z = Number($("atlasZoom").value) || 1;
  atlas.style.maxWidth = $("atlasZoom").value === "fit" ? "100%" : "";
  const ctx = context(atlas, img.width, img.height, z);
  ctx.drawImage(img, 0, 0);
  if ($("grid").checked) {
    const m=metrics($("sheet").value,cellSize());
    ctx.beginPath(); ctx.lineWidth=1/z; ctx.strokeStyle="#ffffff55";
    for(let col=1;col<m.cols;col++){const x=m.src(col*m.size);ctx.moveTo(x,0);ctx.lineTo(x,img.height);}
    for(let row=1;row<m.rows;row++){const y=m.src(row*m.size);ctx.moveTo(0,y);ctx.lineTo(img.width,y);}
    ctx.stroke();
  }
  ctx.lineWidth = 2/z;
  ctx.strokeStyle = "#ecff8e";
  ctx.strokeRect(brush.sx+1/z, brush.sy+1/z, brush.w-2/z, brush.h-2/z);
  const selected=atlasTiles();
  const id=signBrush();
  for(const b of $("shopBrushes").children)b.setAttribute("aria-pressed",String(Number(b.dataset.sign)===id));
  const m=metrics($("sheet").value,cellSize());
  $("selection").textContent = (id ? catalog.FF1.signs[id]+" · " : "")+"Tile "+selected.cells[0][0]+
    " · "+selected.cells[0].length+" × "+selected.cells.length+" · "+m.cols+" × "+m.rows+" sheet";

}
function definition(stamp) {
  if (!stamp.object) return stamp;
  const obj = objects.find(item => item.id === stamp.object);
  if (!obj) throw Error("Missing object definition: " + stamp.object);
  return obj;
}
// Linked objects and FF1 building details share the foreground in paint order.
function mapLayers() {
  if (!town()) return doc.stamps;
  const terrain = [], foreground = [];
  for (const s of doc.stamps) {
    if (s.object || (s.sheet === "FF1" && s.cells)) foreground.push(s);
    else terrain.push(s);
  }
  return terrain.concat(foreground);
}
function renderMap() {
  $("ghost").hidden = true;
  const w = doc.width*16, h = doc.height*16, z = Number($("zoom").value);
  const ctx = context(map, w, h, z);
  if (town()) {
    ctx.drawImage(images.get(doc.ground), 0, 0, w, h);
    for (const s of mapLayers()) {
      const obj = definition(s);
      const img = images.get(catalog[obj.sheet].path);
      if (obj.cells) drawObject(ctx, obj, s.x, s.y);
      else if (s.sheet === "FF1") {
        const cols = img.width / 8;
        s.tiles.forEach((row, y) => row.forEach((id, x) => {
          if (id >= 0) ctx.drawImage(img, id % cols * 8, Math.floor(id / cols) * 8, 8, 8, x * 8, y * 8, 8, 8);
        }));
      } else {
        ctx.drawImage(img, s.sx,s.sy,s.w,s.h,s.x,s.y,s.w,s.h);
      }
    }
    const ff1 = images.get(catalog.FF1.path);
    for (const item of doc.stamps) if (item.sign != null) {
      const [x,y]=signCell(item);
      ctx.drawImage(ff1,item.sign%16*16,Math.floor(item.sign/16)*16,16,16,x,y,16,16);
    }
    for (const [name, [x, y]] of Object.entries(doc.festival)) {
      const icon = festivalArt.actors[name] ?? festivalArt.crate;
      icon.forEach((line, row) => [...line].forEach((pixel, col) => {
        if (pixel === ".") return;
        ctx.fillStyle = `rgb(${festivalArt.colors[pixel].join(",")})`;
        ctx.fillRect(16*x + col, 16*y + row, 1, 1);
      }));
    }
  } else {
    const img = images.get(catalog[terrainSheet()].path);
    const terrain = doc.tiles, base = doc.baseSize || 16, baseCols=img.width/base;
    terrain.forEach((row,y) => row.forEach(([id,hflip,vflip],x) => {
      if(scene==="field") ctx.drawImage(img,0,0,16,16,x*16,y*16,16,16);
      ctx.save();
      ctx.translate((x+Number(hflip))*base,(y+Number(vflip))*base);
      ctx.scale(hflip?-1:1,vflip?-1:1);
      ctx.drawImage(img,id%baseCols*base,Math.floor(id/baseCols)*base,base,base,0,0,base,base);
      ctx.restore();
    }));
    for(const item of doc.stamps) {
      const obj=definition(item), size=objectSize(obj);
      if(scene==="field" && size===16 && item.x%16===0 && item.y%16===0) {
        obj.cells.forEach((row,y)=>row.forEach((id,x)=>{if(id>=0)ctx.drawImage(img,0,0,16,16,item.x+x*16,item.y+y*16,16,16);}));
      }
      drawObject(ctx,obj,item.x,item.y,item);
    }
  }
  if ($("grid").checked) {
    ctx.beginPath(); ctx.strokeStyle = "#ffffff55"; ctx.lineWidth = 1/z;
    const step = cellSize();
    for (let x=0;x<w;x+=step) { ctx.moveTo(x,0); ctx.lineTo(x,h); }
    for (let y=0;y<h;y+=step) { ctx.moveTo(0,y); ctx.lineTo(w,y); }
    ctx.stroke();
  }
  if (mapSelection) {
    const r=mapSelection; ctx.strokeStyle="#ecff8e";ctx.lineWidth=2/z;
    ctx.strokeRect(r.x+1/z,r.y+1/z,r.w-2/z,r.h-2/z);
  }
}
async function openScene(key) {
  const response = await (await request("map/"+key)).json();
  const sheets = Object.entries(catalog).filter(([,s]) => s.group === key);
  const paths = sheets.map(([,s]) => s.path);
  if (key === "town") paths.push(...response.map.stamps.filter(s => s.object || s.cells).map(s => catalog[definition(s).sheet].path));
  if (response.map.sheet) paths.push(catalog[response.map.sheet].path);
  if (response.map.ground) paths.push(response.map.ground);
  await Promise.all([...new Set(paths)].map(loadImage));
  scene = key; doc = response.map; revision = response.revision;
  doc.stamps ??= [];
  undo = []; redo = []; saved = snapshot();
  $("flips").hidden = town();
  $("sheet").replaceChildren();
  const groups = new Map();
  const titles = {puny:"Puny World · town variant",Overworld:"Puny World · overworld",FF1:"FF1 · buildings and signs"};
  for (const [name,s] of Object.entries(catalog)) {
    const group = s.group===key || name===doc.sheet ? "Current map" :
      s.packed ? "Generated ROM sheets" : s.group==="library" ? "Object sources" : "Terrain and buildings";
    if(!groups.has(group))groups.set(group,[]);
    groups.get(group).push(new Option((titles[name] || name)+(canPlaceSheet(name)?"":" · browse"),name));
  }
  for(const label of ["Current map","Terrain and buildings","Object sources","Generated ROM sheets"]){
    if(!groups.has(label))continue;
    const group=document.createElement("optgroup");group.label=label;
    group.append(...groups.get(label));$("sheet").append(group);
  }
  renderSigns();
  $("cellSize").value=String(doc.baseSize || 16);
  selectSheet(town() ? "FF1" : terrainSheet());
  $("mode").value="object";
  setTool("move");
  renderMap(); refreshButtons(); message(doc.title || (town() ? "veyrwood-town.json" : scene === "farm" ? "veyrwood-farm.json" : "g1-map.json"));
}
function point(canvas,event,z) {
  const box = canvas.getBoundingClientRect();
  return [Math.floor((event.clientX-box.left)/z),Math.floor((event.clientY-box.top)/z)];
}
function atlasCell(event) {
  const pos = point(atlas,event,atlas.getBoundingClientRect().width/source().width);
  const m=metrics($("sheet").value,cellSize());
  return pos.map((n,i)=>Math.max(0,Math.min((i?m.rows:m.cols)-1,Math.floor(m.logical(Math.max(0,n))/m.size))));
}
function choose(event) {
  activeObject=null; mapSelection=null; $("mode").value="tile"; refreshObjects();setTool("paint");
  const [x,y]=atlasCell(event), m=metrics($("sheet").value,cellSize());
  const left=Math.min(x,start[0]),top=Math.min(y,start[1]);
  brush={sx:m.src(left*m.size),sy:m.src(top*m.size),
    w:m.src((Math.max(x,start[0])+1)*m.size-1)+1-m.src(left*m.size),
    h:m.src((Math.max(y,start[1])+1)*m.size-1)+1-m.src(top*m.size)};
  renderMap();
  renderAtlas();
}
atlas.onpointerdown = e => { if (loading || e.button) return; start=atlasCell(e); atlas.setPointerCapture(e.pointerId); choose(e); };
atlas.onpointermove = e => { if(start) choose(e); };
atlas.onlostpointercapture = () => {start=null;};
function setTool(value) {
  tool = value;
  for(const btn of document.querySelectorAll("[data-tool]")) {
    btn.hidden = tileMode() ? btn.dataset.tool==="move" : btn.dataset.tool==="select";
    if(btn.dataset.tool==="paint") {
      const label=tileMode()?"Paint tiles":"Place object";
      btn.title=label; btn.setAttribute("aria-label",label);
      btn.querySelector("use").setAttribute("href",tileMode()?"#i-paint":"#i-place");
    }
    btn.setAttribute("aria-pressed",String(btn.dataset.tool===value));
  }
  $("makeObject").hidden=!tileMode();
  map.style.cursor = value === "move" ? "grab" : "crosshair";
  document.querySelectorAll("[data-tool]").forEach(b => b.classList.toggle("active",b.dataset.tool===value));
}
$("tools").onclick = e => {const button=e.target.closest("[data-tool]");if(button)setTool(button.dataset.tool);};
function paint(x,y) {
  if (x<0 || y<0 || x>=doc.width*16 || y>=doc.height*16) return;
  if (town() && tileMode()) {
    const id = signBrush(), house = signHit(x,y);
    if (tool==="paint" && id) {
      if (!house || (house.x===32 && house.y===8)) { message("Choose a door sign position outside Kael’s home."); return; }
      house.sign=id; renderMap(); message(catalog.FF1.signs[id]+" · sign attached"); return;
    }
    if (house?.sign != null && tool==="erase") {
      delete house.sign; renderMap(); message("Door sign removed"); return;
    }
  }
  if (!tileMode()) {
    if(tool==="paint") {
      if(activeObject) placeObject(activeObject,x,y);
      else message("Choose an object from the object list.");
      return;
    }
    const i=doc.stamps.findLastIndex(s=>s.object && objectHit(s,x,y));
    if(i<0)return;
    if(tool==="pick"){const obj=definition(doc.stamps[i]);selectSheet(obj.sheet);activateObject(obj);return;}
    doc.stamps.splice(i,1);
  } else if(tool==="paint") {
    if(!canPlaceSheet($("sheet").value)) {message("Choose a tilesheet used by this map.");return;}
    const obj=atlasTiles(), size=obj.tileSize;
    if(x+obj.cells[0].length*size>doc.width*16 || y+obj.cells.length*size>doc.height*16)return;
    if(!town() && !doc.baseSize && size===16 && obj.cells.length===1 && obj.cells[0].length===1 && x%16===0 && y%16===0) {
      doc.tiles[y/16][x/16]=[obj.cells[0][0],Number($("flipX").checked),Number($("flipY").checked)];
    } else {
      if($("flipX").checked || $("flipY").checked) {
        obj.flips={};obj.cells.forEach((r,cy)=>r.forEach((_,cx)=>obj.flips[cx+","+cy]=Number($("flipX").checked)+2*Number($("flipY").checked)));
      }
      doc.stamps.push({...obj,x,y});
    }
  } else if(tool==="pick") {
    const hit=sampleMap(x,y);
    if(!hit)return;
    selectSheet(hit.sheet);
    const m=metrics(hit.sheet,cellSize());
    brush={sx:m.src(Math.floor(hit.u/m.size)*m.size),sy:m.src(Math.floor(hit.v/m.size)*m.size),w:m.size,h:m.size};
    renderAtlas();setTool("paint");return;
  } else if(tool==="erase") {
    const i=doc.stamps.findLastIndex(s=>!s.object && (s.cells?objectHit(s,x,y):s.tiles?s.tiles[y/8]?.[x/8]>=0:x>=s.x && y>=s.y && x<s.x+s.w && y<s.y+s.h));
    if(i>=0){
      const s=doc.stamps[i];
      if(s.tiles)s.tiles[y/8][x/8]=-1;
      else if(s.cells){
        const size=objectSize(s);s.cells[Math.floor((y-s.y)/size)][Math.floor((x-s.x)/size)]=-1;
        if(!s.cells.some(row=>row.some(id=>id>=0)))doc.stamps.splice(i,1);
      }else doc.stamps.splice(i,1);
    }
    else if(!town()) {
      const base=doc.baseSize||16;
      if(cellSize()>=base && !doc.baseSize)doc.tiles[Math.floor(y/base)][Math.floor(x/base)]=[0,0,0];
      else doc.stamps.push({sheet:terrainSheet(),tileSize:cellSize(),cells:[[0]],x,y});
    }
  }
  renderMap();
}
function mapPointer(e) {
  const snap=cellSize();
  const pixel=point(map,e,Number($("zoom").value));
  const cell=pixel.map(n=>Math.floor(n/snap));
  if(town() && tileMode() && (signBrush() || tool==="erase" || tool==="pick")){
    const house=signHit(...pixel);
    if(house && (signBrush() || house.sign!=null)) {
      const [x,y]=signCell(house);
      $("coords").textContent=house.sign!=null ? catalog.FF1.signs[house.sign] : "Door sign";
      if(stroke && !stroke.single) {paint(x,y);stroke.single=true;}
      if(!stroke && tool==="paint"){
        const ghost=$("ghost"),z=Number($("zoom").value);
        ghost.hidden=false;ghost.style.left=x*z+"px";ghost.style.top=y*z+"px";
        context(ghost,16,16,z).drawImage(source(),brush.sx,brush.sy,16,16,0,0,16,16);
      }
      return;
    }
  }
  $("coords").textContent=cell[0]*snap+", "+cell[1]*snap+" px";
  if(tool==="select"){
    if(stroke){const [ax,ay]=stroke.anchor;
      const cx=Math.min(doc.width*16/snap-1,Math.max(0,cell[0])),cy=Math.min(doc.height*16/snap-1,Math.max(0,cell[1]));
      mapSelection={x:Math.min(ax,cx)*snap,y:Math.min(ay,cy)*snap,w:(Math.abs(ax-cx)+1)*snap,h:(Math.abs(ay-cy)+1)*snap};
      renderMap();}
    return;
  }
  if (!stroke) {
    const ghost = $("ghost"), zoom = Number($("zoom").value);
    ghost.hidden = tool !== "paint" || !canPlaceSheet(activeObject?.sheet ?? $("sheet").value);
    if (!ghost.hidden) {
      if (activeObject) {
        const size = objectSize(activeObject);
        const ctx = context(ghost, activeObject.cells[0].length*size, activeObject.cells.length*size, zoom);
        drawObject(ctx, activeObject, 0, 0);
      } else {
      const ctx = context(ghost, brush.w, brush.h, zoom);
      const fx = !town() && $("flipX").checked, fy = !town() && $("flipY").checked;
      ctx.translate(fx ? brush.w : 0, fy ? brush.h : 0);
      ctx.scale(fx ? -1 : 1, fy ? -1 : 1);
      ctx.drawImage(source(),brush.sx,brush.sy,brush.w,brush.h,0,0,brush.w,brush.h);
      }
      ghost.style.left = cell[0]*snap*zoom+"px";
      ghost.style.top = cell[1]*snap*zoom+"px";
    }
    return;
  }
  if (tool === "move") {
    if (stroke.festival) {
      doc.festival[stroke.festival] = cell.map((n, i) =>
        Math.max(0, Math.min(i ? doc.height-2 : doc.width-1, Math.floor(n*snap/16))));
      renderMap();
      return;
    }
    if (!stroke.item) return;
    const x = Math.min(stroke.maxX, Math.max(0, stroke.x + cell[0]*snap - stroke.anchorX));
    const y = Math.min(stroke.maxY, Math.max(0, stroke.y + cell[1]*snap - stroke.anchorY));
    if (x !== stroke.item.x || y !== stroke.item.y) {
      if (stroke.clone) {
        stroke.item = {...stroke.item};
        doc.stamps.push(stroke.item);
        stroke.clone = false;
      }
      stroke.item.x = x; stroke.item.y = y;
      renderMap();
    }
    return;
  }
  if (stroke.single) return;
  // Interpolate pointer samples so quick strokes stay connected.
  const from=stroke.last || cell, steps=Math.max(Math.abs(cell[0]-from[0]),Math.abs(cell[1]-from[1]),1);
  for(let i=1;i<=steps;i++){
    const x=Math.round(from[0]+(cell[0]-from[0])*i/steps)*snap;
    const y=Math.round(from[1]+(cell[1]-from[1])*i/steps)*snap;
    const key=x+","+y;
    if(!stroke.seen.has(key)){stroke.seen.add(key);paint(x,y);}
  }
  stroke.last=cell;
}
map.onpointerdown=e=>{
  if(loading || e.button) return;
  stroke={before:snapshot(),seen:new Set()}; map.setPointerCapture(e.pointerId);
  if(tool==="select") stroke.anchor=point(map,e,Number($("zoom").value)).map(n=>Math.floor(n/cellSize()));
  if (tool === "move") {
    const [px,py] = point(map,e,Number($("zoom").value));
    if (town()) {
      stroke.festival = Object.keys(doc.festival).find(name => {
        const [x,y] = doc.festival[name];
        return x === Math.floor(px/16) && y === Math.floor(py/16);
      });
      if (stroke.festival) {
        message("Festival · " + stroke.festival + " · Drag to move");
        return;
      }
    }
    const item = doc.stamps.findLast(s => s.object && objectHit(s,px,py));
    if (item) {
      const obj = definition(item), size = objectSize(obj);
      const snap = cellSize();
      Object.assign(stroke,{item,x:item.x,y:item.y,anchorX:Math.floor(px/snap)*snap,anchorY:Math.floor(py/snap)*snap,
        maxX:doc.width*16-obj.cells[0].length*size,maxY:doc.height*16-obj.cells.length*size,clone:e.altKey});
      message(obj.name + " · Drag to move, Alt-drag to clone");
    }
    return;
  }
  const picking=tool==="pick"; mapPointer(e); if(picking) stroke=null;
  else if(activeObject && tool==="paint") stroke.single=true;
};
map.onpointermove=mapPointer;
map.onpointerleave=()=>{$("ghost").hidden=true;};
map.onlostpointercapture=()=>{
  if(stroke && snapshot()!==stroke.before){
    undo.push(stroke.before); if(undo.length>60) undo.shift(); redo=[]; message("Unsaved map edits");
  }
  stroke=null; refreshButtons();
};
function historyStep(from,to) {
  if(!from.length || loading) return;
  to.push(snapshot()); const previous = JSON.parse(from.pop());
  Object.assign(doc,previous);
  renderMap(); refreshButtons(); message(dirty()?"Unsaved map edits":"Saved version");
}
$("undo").onclick=()=>historyStep(undo,redo);
$("redo").onclick=()=>historyStep(redo,undo);
async function busy(action) {
  if(loading) return;
  loading=true; document.querySelector("main").inert=true; document.querySelector("header").inert=true;
  try {await action();} catch(error){message(error.message);}
  finally {loading=false;document.querySelector("main").inert=false;document.querySelector("header").inert=false;if(doc) refreshButtons();}
}
$("save").onclick=()=>busy(async()=>{
  message("Checking and saving…");
  const response=await request("map/"+scene,{method:"POST",body:JSON.stringify({revision,changes:changes()})});
  revision=await response.text(); saved=snapshot(); message("Saved to build source");
});
$("scene").onchange=()=>busy(async()=>{
  const next=$("scene").value; $("scene").value=scene;
  if(dirty() && !confirm("Discard unsaved map edits?")) return;
  await openScene(next); $("scene").value=next;
});
$("sheet").onchange=()=>busy(async()=>{await loadImage(sheet().path);selectSheet($("sheet").value);});
$("zoom").onchange=renderMap;
$("grid").onchange=()=>{renderMap();renderAtlas();};
$("atlasZoom").onchange=renderAtlas;
window.onbeforeunload=e=>{if(dirty()){e.preventDefault();e.returnValue="";}};
document.onkeydown=e=>{
  if($("pixelDialog").open || $("objectDialog").open || loading || !(e.ctrlKey || e.metaKey)) return;
  if(e.key.toLowerCase()==="z"){e.preventDefault();if(e.shiftKey) $("redo").click();else $("undo").click();}
  if(e.key.toLowerCase()==="s"){e.preventDefault();$("save").click();}
};

let tile, magnification, pixelUndo;
function drawDetail() {
  context(detail,tile.width,tile.height,magnification).drawImage(tile,0,0);
}
$("pixels").onclick=()=>{
  pixelUndo=[]; $("undoPixel").disabled=true;
  tile=document.createElement("canvas");tile.width=brush.w;tile.height=brush.h;
  tile.getContext("2d").drawImage(source(),brush.sx,brush.sy,brush.w,brush.h,0,0,brush.w,brush.h);
  magnification=Math.max(2,Math.min(20,Math.floor(480/Math.max(brush.w,brush.h))));
  drawDetail();$("pixelStatus").textContent=sheet().path;$("pixelDialog").showModal();
};
function drawPixel(e) {
  const [x,y]=point(detail,e,magnification),ctx=tile.getContext("2d");
  if(e.altKey){
    const rgb=ctx.getImageData(x,y,1,1).data;
    $("ink").value="#"+Array.from(rgb.slice(0,3),c=>c.toString(16).padStart(2,"0")).join("");
    $("clearPixel").checked=rgb[3]===0;return;
  }
  if($("clearPixel").checked) ctx.clearRect(x,y,1,1);
  else {ctx.fillStyle=$("ink").value;ctx.fillRect(x,y,1,1);}
  drawDetail();
}
detail.onpointerdown=e=>{
  if(!e.altKey) {
    pixelUndo.push(tile.getContext("2d").getImageData(0,0,tile.width,tile.height));
    if(pixelUndo.length>32) pixelUndo.shift();
    $("undoPixel").disabled=false;
  }
  detail.setPointerCapture(e.pointerId);drawPixel(e);
};
$("undoPixel").onclick=()=>{
  tile.getContext("2d").putImageData(pixelUndo.pop(),0,0);
  $("undoPixel").disabled=!pixelUndo.length;drawDetail();
};
detail.onpointermove=e=>{if(detail.hasPointerCapture(e.pointerId)) drawPixel(e);};
$("cancelPixels").onclick=()=>$("pixelDialog").close();
$("savePixels").onclick=async()=>{
  const dialog=$("pixelDialog");dialog.inert=true;
  try{
    const full=document.createElement("canvas"),img=source(),path=sheet().path;
    full.width=img.width;full.height=img.height;
    const ctx=full.getContext("2d");ctx.drawImage(img,0,0);
    ctx.clearRect(brush.sx,brush.sy,brush.w,brush.h);ctx.drawImage(tile,brush.sx,brush.sy);
    const response=await request("sheet/"+encodeURIComponent($("sheet").value),{method:"POST",
      body:JSON.stringify({revision:revisions.get(path),png:full.toDataURL().split(",")[1]})});
    revisions.set(path,await response.text());images.set(path,full);renderAtlas();renderMap();
    dialog.close();message("Saved "+path);
  }catch(error){$("pixelStatus").textContent=error.message;}
  finally{dialog.inert=false;}
};
busy(async()=>{festivalArt=await(await request("festival")).json();
  catalog=await(await request("catalog")).json();const scenes=await(await request("scenes")).json();
  for(const group of ["Story sections","Interiors"]){
    const options=document.createElement("optgroup");options.label=group;
    for(const [key,info] of Object.entries(scenes))if(info.group===group)options.append(new Option(info.title+" · "+key.slice(6),key));
    $("scene").append(options);
  }
  const library=await(await request("map/objects")).json();objects=library.map;objectRevision=library.revision;setTool("paint");await openScene("town");});

function canPlaceSheet(name) {
  return town() ? !catalog[name].packed : name === terrainSheet();
}
function refreshObjects() {
  const list = $("objectList");
  list.replaceChildren(new Option("Individual tiles", ""));
  for (const obj of objects.filter(o => o.sheet === $("sheet").value)) {
    list.add(new Option(obj.name, obj.name));
  }
  if (activeObject) list.value = activeObject.name;
  $("editObject").disabled = !activeObject;
  $("flips").hidden = town() || !!activeObject;
}
function activateObject(obj) {
  $("mode").value="object"; mapSelection=null; activeObject = obj;
  refreshObjects();
  setTool("paint");
  message(canPlaceSheet(obj.sheet) ? "Click the map to place " + obj.name : "Choose a map using this tilesheet.");
}
$("objectList").onchange = () => {
  const obj = objects.find(o => o.sheet === $("sheet").value && o.name === $("objectList").value);
  if (obj) activateObject(obj);
  else { activeObject = null; refreshObjects(); }
};

function drawObject(ctx,obj,x,y,instance={}) {
  const size=objectSize(obj), img=images.get(catalog[obj.sheet].path);
  obj.cells.forEach((row,cy)=>row.forEach((id,cx)=>{
    if(id<0)return;
    const f=obj.flips?.[cx+","+cy]||0;
    const dx=instance.flipX?row.length-1-cx:cx, dy=instance.flipY?obj.cells.length-1-cy:cy;
    const fx=!!(f&1)!==!!instance.flipX, fy=!!(f&2)!==!!instance.flipY;
    ctx.save();ctx.translate(x+(dx+Number(fx))*size,y+(dy+Number(fy))*size);ctx.scale(fx?-1:1,fy?-1:1);
    ctx.drawImage(img,...sourceBox(obj,id),0,0,size,size);ctx.restore();
  }));
}
function objectHit(stamp,x,y) {
  const obj=definition(stamp),size=objectSize(obj);
  let cx=Math.floor((x-stamp.x)/size),cy=Math.floor((y-stamp.y)/size);
  if(stamp.flipX)cx=obj.cells[0].length-1-cx;
  if(stamp.flipY)cy=obj.cells.length-1-cy;
  return obj.cells[cy]?.[cx]>=0;
}
function placeObject(obj,x,y) {
  if (!canPlaceSheet(obj.sheet)) { message("Choose an object made from the " + terrainSheet() + " sheet."); return; }
  const size = objectSize(obj);
  if (x + obj.cells[0].length*size > doc.width*16 || y + obj.cells.length*size > doc.height*16) {
    message("Object extends beyond the map."); return;
  }
  const master = obj.id ? obj : objects.find(item => item.sheet === obj.sheet && item.name === obj.name);
  if (!master?.id) { message("Save this object in the library before placing it."); return; }
  doc.stamps.push({object:master.id,x,y});
  renderMap();
}

let draftObject, originalName, selectedTile, grouping;
const builderScale = 2;
function drawDraft() {
  const img=source(),size=objectSize(draftObject);
  const src = context($("objectSource"),img.width,img.height,builderScale);
  src.drawImage(img,0,0);
  src.strokeStyle = "#ecff8e";
  src.strokeRect(...sourceBox(draftObject,selectedTile));
  const w = draftObject.cells[0].length*size, h = draftObject.cells.length*size;
  const ctx = context($("objectCanvas"),w,h,builderScale);
  drawObject(ctx,draftObject,0,0);
  ctx.strokeStyle = "#87978f"; ctx.lineWidth = .5;
  for (let y=0;y<h;y+=size) for (let x=0;x<w;x+=size) ctx.strokeRect(x,y,size,size);
}
function openBuilder(existing, selection=null, group=null) {
  grouping=group;
  const name = $("sheet").value;
  originalName = existing?.name;
  draftObject = existing ? structuredClone(existing) :
    {id:crypto.randomUUID(),sheet:name,tileSize:cellSize(),name:"",cells:Array.from({length:4},()=>Array(4).fill(-1))};
  if(selection) Object.assign(draftObject,selection);
  draftObject.id ??= crypto.randomUUID();
  $("objectName").value = draftObject.name;
  $("objectWidth").value = draftObject.cells[0].length;
  $("objectHeight").value = draftObject.cells.length;
  const m=metrics(name,objectSize(draftObject));
  selectedTile=Math.floor(m.logical(brush.sy)/m.size)*m.cols+Math.floor(m.logical(brush.sx)/m.size);
  $("objectErase").checked = false;
  $("objectStatus").textContent = "Pick a source tile, then paint the object layout.";
  drawDraft();
  $("objectDialog").showModal();
}
$("newObject").onclick = () => openBuilder(null);
$("editObject").onclick = () => openBuilder(activeObject);
$("cancelObject").onclick = () => $("objectDialog").close();
$("resizeObject").onclick = () => {
  const w = Number($("objectWidth").value), h = Number($("objectHeight").value);
  const max = Math.floor(512/objectSize(draftObject));
  if (![w,h].every(n=>Number.isInteger(n) && n>=1 && n<=max)) {
    $("objectStatus").textContent = "Choose dimensions between 1 and " + max + " cells."; return;
  }
  draftObject.cells = Array.from({length:h},(_,y)=>Array.from({length:w},(_,x)=>draftObject.cells[y]?.[x] ?? -1));
  drawDraft();
};
$("objectSource").onpointerdown = e => {
  const [x,y] = point($("objectSource"),e,builderScale);
  const m=metrics(draftObject.sheet,objectSize(draftObject));
  selectedTile=Math.floor(m.logical(y)/m.size)*m.cols+Math.floor(m.logical(x)/m.size);
  $("objectErase").checked = false; drawDraft();
};
function paintDraft(e) {
  const [x,y] = point($("objectCanvas"),e,builderScale).map(n=>Math.floor(n/objectSize(draftObject)));
  if (draftObject.cells[y]?.[x] === undefined) return;
  draftObject.cells[y][x] = $("objectErase").checked ? -1 : selectedTile;
  if(draftObject.flips)delete draftObject.flips[x+","+y];
  drawDraft();
}
$("objectCanvas").onpointerdown = e => { $("objectCanvas").setPointerCapture(e.pointerId); paintDraft(e); };
$("objectCanvas").onpointermove = e => { if ($("objectCanvas").hasPointerCapture(e.pointerId)) paintDraft(e); };
$("saveObject").onclick = async () => {
  const dialog = $("objectDialog"); dialog.inert = true;
  try {
    draftObject.name = $("objectName").value.trim();
    if (!draftObject.name) throw Error("Give the object a name.");
    const next = objects.filter(o=>o.sheet!==draftObject.sheet || o.name!==originalName);
    if (next.some(o=>o.sheet===draftObject.sheet && o.name===draftObject.name)) throw Error("That object name is already in use.");
    next.push(draftObject);
    const res = await request("map/objects",{method:"POST",body:JSON.stringify({revision:objectRevision,changes:next})});
    objectRevision = await res.text();
    objects = next; dialog.close();
    if(grouping){
      const before=snapshot();
      doc.stamps=grouping.remaining;
      if(grouping.tiles)doc.tiles=grouping.tiles;
      doc.stamps.push({object:draftObject.id,x:grouping.x,y:grouping.y});
      undo.push(before); redo=[]; refreshButtons();
    }
    activateObject(draftObject); renderMap();
    if(grouping){setTool("move");message("Selection grouped. Save map to keep the placement.");}
    grouping=null;
  } catch(error) { $("objectStatus").textContent = error.message; }
  finally { dialog.inert = false; }
};

$("mode").onchange=()=>{
  mapSelection=null; activeObject=null; refreshObjects();
  setTool(tileMode()?"paint":"move");renderMap();
};
$("cellSize").onchange=()=>{
  const name=$("sheet").value;selectSheet(name);mapSelection=null;
  setTool(tileMode()?"paint":"move");renderMap();
};

// Resolve the visible source tile while retaining its atlas coordinates and flips.
function sampleMap(x,y) {
  const house=town() && signHit(x,y);
  if(house?.sign!=null){
    const [sx,sy]=signCell(house);
    return {sheet:"FF1",u:house.sign%16*16+x-sx,v:Math.floor(house.sign/16)*16+y-sy,flip:0};
  }
  const layers=mapLayers();
  for(let i=layers.length-1;i>=0;i--){
    const item=layers[i],obj=definition(item);
    if(obj.cells){
      if(!objectHit(item,x,y))continue;
      const size=objectSize(obj),m=metrics(obj.sheet,size);
      let dx=x-item.x,dy=y-item.y;
      if(item.flipX)dx=obj.cells[0].length*size-1-dx;
      if(item.flipY)dy=obj.cells.length*size-1-dy;
      const cx=Math.floor(dx/size),cy=Math.floor(dy/size),id=obj.cells[cy][cx],f=obj.flips?.[cx+","+cy]||0;
      return {sheet:obj.sheet,u:id%m.cols*size+(f&1?size-1-dx%size:dx%size),
        v:Math.floor(id/m.cols)*size+(f&2?size-1-dy%size:dy%size),flip:f^(item.flipX?1:0)^(item.flipY?2:0)};
    }
    if(item.tiles){
      const id=item.tiles[Math.floor(y/8)][Math.floor(x/8)];
      if(id>=0){const m=metrics(item.sheet,8);return {sheet:item.sheet,u:id%m.cols*8+x%8,v:Math.floor(id/m.cols)*8+y%8,flip:0};}
    }else if(x>=item.x && y>=item.y && x<item.x+item.w && y<item.y+item.h){
      return {sheet:item.sheet,u:item.sx+x-item.x,v:item.sy+y-item.y,flip:0};
    }
  }
  if(town())return null;
  const size=doc.baseSize||16,name=terrainSheet(),m=metrics(name,size);
  const [id,fx,fy]=doc.tiles[Math.floor(y/size)][Math.floor(x/size)];
  return {sheet:name,u:id%m.cols*size+(fx?size-1-x%size:x%size),
    v:Math.floor(id/m.cols)*size+(fy?size-1-y%size:y%size),flip:Number(fx)+2*Number(fy)};
}
function captureMap(rect,size) {
  const cells=[], flips={};let name;
  for(let y=0;y<rect.h;y+=size){
    const row=[];cells.push(row);
    for(let x=0;x<rect.w;x+=size){
      const hits=[];
      for(let dy=0;dy<size;dy+=8)for(let dx=0;dx<size;dx+=8)hits.push(sampleMap(rect.x+x+dx,rect.y+y+dy));
      const hit=hits.find(Boolean);
      if(!hit){row.push(-1);continue;}
      name??=hit.sheet;
      if(hits.some(h=>h && h.sheet!==name))throw Error("Select tiles from one sheet to build an object.");
      const m=metrics(name,size), id=Math.floor(hit.v/size)*m.cols+Math.floor(hit.u/size);
      if(size===16){
        const matches=hits.every((h,i)=>h && h.flip===hit.flip && h.u===(id%m.cols)*16+(hit.flip&1?15-i%2*8:i%2*8)
          && h.v===Math.floor(id/m.cols)*16+(hit.flip&2?15-Math.floor(i/2)*8:Math.floor(i/2)*8));
        if(!matches)return captureMap(rect,8);
      }
      row.push(id);
      if(hit.flip)flips[x/size+","+y/size]=hit.flip;
    }
  }
  if(!name)throw Error("The selection contains no source tiles.");
  return {sheet:name,tileSize:size,cells,flips};
}
// A map capture can replace loose tiles immediately. Keep existing linked objects
// intact when the selection also covers an instance with its own gameplay role.
function groupSelection(rect) {
  const remaining=[],inside=(x,y,w,h)=>x>=rect.x && y>=rect.y && x+w<=rect.x+rect.w && y+h<=rect.y+rect.h;
  for(const stamp of doc.stamps){
    if(stamp.tiles){
      const copy=structuredClone(stamp);
      for(let y=rect.y;y<rect.y+rect.h;y+=8)for(let x=rect.x;x<rect.x+rect.w;x+=8)copy.tiles[y/8][x/8]=-1;
      remaining.push(copy);continue;
    }
    const obj=definition(stamp),size=obj.cells?objectSize(obj):0;
    const w=obj.cells?obj.cells[0].length*size:stamp.w,h=obj.cells?obj.cells.length*size:stamp.h;
    if(stamp.x+w<=rect.x || stamp.y+h<=rect.y || stamp.x>=rect.x+rect.w || stamp.y>=rect.y+rect.h){
      remaining.push(stamp);continue;
    }
    // A bounded selection can cut through the sparse town terrain layer.
    if(town() && !stamp.object && stamp.cells && stamp.sheet==="puny" && size===8 &&
       stamp.x===0 && stamp.y===0 && w===doc.width*16 && h===doc.height*16) {
      const copy=structuredClone(stamp);
      for(let y=rect.y;y<rect.y+rect.h;y+=8)
        for(let x=rect.x;x<rect.x+rect.w;x+=8)copy.cells[y/8][x/8]=-1;
      remaining.push(copy);
      continue;
    }
    if(stamp.object || !inside(stamp.x,stamp.y,w,h))return null;
  }
  let tiles;
  if(!town()){
    const base=doc.baseSize||16;
    if(!doc.baseSize && [rect.x,rect.y,rect.w,rect.h].every(n=>n%base===0)){
      tiles=structuredClone(doc.tiles);
      for(let y=rect.y;y<rect.y+rect.h;y+=base)for(let x=rect.x;x<rect.x+rect.w;x+=base)tiles[y/base][x/base]=[0,0,0];
    }else{
      remaining.push({sheet:terrainSheet(),tileSize:8,x:rect.x,y:rect.y,
        cells:Array.from({length:rect.h/8},()=>Array(rect.w/8).fill(0))});
    }
  }
  return {remaining,tiles,x:rect.x,y:rect.y};
}
$("makeObject").onclick=()=>{
  try{
    const selected=mapSelection?captureMap(mapSelection,cellSize()):atlasTiles();
    const rect=mapSelection, group=rect?groupSelection(rect):null;
    selectSheet(selected.sheet);
    openBuilder(null,selected,group);
    if(rect)$("objectStatus").textContent=group?"Save to group these tiles on the map.":"Selection includes part of a stamp or a linked object. Save to create a reusable template.";
  }catch(error){message(error.message);}
};
