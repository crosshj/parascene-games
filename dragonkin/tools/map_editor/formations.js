"use strict";
const $ = id => document.getElementById(id);
const SCREEN_W = 256, SCREEN_H = 224, PIC_H = 160;
const SIZE_ORDER = ["tiny", "small", "medium", "large", "huge", "giant", "titan", "colossus"];
const SIZE_RANK = Object.fromEntries(SIZE_ORDER.map((s, i) => [s, i]));
const SIZE_COLOR = {
  tiny: "#6fd6ff",
  small: "#7ce5a2",
  medium: "#ffd166",
  large: "#ff9f68",
  huge: "#ff7aa2",
  giant: "#c792ea",
  titan: "#f78c6c",
  colossus: "#ff5370",
};

let enemies = [], enemyById = new Map();
let images = new Map();
let backdrop = null;
let doc = null, revision = null, saved = "";
let activeIdx = 0;
let pickedSize = "small";
let selectedSlot = -1;
let drag = null;
let hover = null;

const dirty = () => doc && JSON.stringify(doc) !== saved;
const setStatus = msg => { $("status").textContent = msg; };
const cap = s => s.charAt(0).toUpperCase() + s.slice(1);

async function request(url, options) {
  const res = await fetch(url, options);
  if (!res.ok) throw new Error((await res.text()) || res.statusText);
  return res;
}

async function loadImage(rel) {
  if (!images.has(rel)) {
    const res = await request("image/" + rel);
    images.set(rel, await createImageBitmap(await res.blob()));
  }
  return images.get(rel);
}

function sizeClasses() {
  return doc.size_classes;
}

function enemyRank(e) {
  return SIZE_RANK[String(e.size_class || "").toLowerCase()] ?? 0;
}

function gridMax() {
  const bf = doc.battlefield;
  return {
    x: Math.floor((bf.x + bf.w) / 8) - 1,
    y: Math.floor((bf.y + bf.h) / 8) - 1,
  };
}

function boxRect(gx, gy, spec) {
  const ax = Math.floor(spec.foot_anchor[0] / 8) * 8;
  const ay = Math.floor(spec.foot_anchor[1] / 8) * 8;
  return { x: gx * 8 - ax, y: gy * 8 - ay, w: spec.width, h: spec.height };
}

function slotRect(slot) {
  const spec = sizeClasses()[slot.size];
  return spec ? boxRect(slot.x, slot.y, spec) : null;
}

function rectsOverlap(a, b) {
  return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
}

function inField(r, bf) {
  return r.x >= bf.x && r.y >= bf.y && r.x + r.w <= bf.x + bf.w && r.y + r.h <= bf.y + bf.h;
}

function layoutUsers(id) {
  return doc.encounters.filter(e => e.layout === id);
}

function layoutSignature(layout) {
  return [...layout.slots]
    .sort((a, b) => (SIZE_RANK[b.size] - SIZE_RANK[a.size]) || (a.x - b.x))
    .map(s => s.size)
    .join(" + ");
}

function uniqueId(prefix, existing) {
  const used = new Set(existing);
  if (!used.has(prefix)) return prefix;
  for (let n = 2; ; n++) {
    const candidate = `${prefix}-${n}`;
    if (!used.has(candidate)) return candidate;
  }
}

// Mirror pack_rules.py: match largest enemies into largest, backmost (leftmost) slots.
function matchEncounter(enc, layout) {
  const members = [];
  for (const g of enc.types) {
    for (let i = 0; i < g.count; i++) members.push(g.enemy);
  }
  if (members.length !== layout.slots.length) return { ok: false, reason: `has ${members.length} enemies, layout has ${layout.slots.length} slots` };
  const sortedMembers = [...members].sort((a, b) => (enemyRank(enemyById.get(b)) - enemyRank(enemyById.get(a))) || a.localeCompare(b));
  const sortedSlots = layout.slots.map((_, i) => i).sort((a, b) => {
    const sa = layout.slots[a], sb = layout.slots[b];
    return (SIZE_RANK[sb.size] - SIZE_RANK[sa.size]) || (sa.x - sb.x) || (sa.y - sb.y);
  });
  const assigned = new Array(layout.slots.length).fill(null);
  for (let i = 0; i < sortedMembers.length; i++) {
    const eid = sortedMembers[i];
    const si = sortedSlots[i];
    const slot = layout.slots[si];
    const e = enemyById.get(eid);
    if (enemyRank(e) > SIZE_RANK[slot.size]) {
      return { ok: false, reason: `${eid} (${e.size_class}) doesn't fit ${slot.size} slot ${si + 1}` };
    }
    assigned[si] = eid;
  }
  return { ok: true, assigned };
}

function validateLayout(layout) {
  const bf = doc.battlefield;
  const max = gridMax();
  const errors = [];
  const warnings = [];
  const badSlots = new Set();
  const warnSlots = new Set();
  if (!layout.id.trim()) errors.push("Formation ID cannot be blank.");
  if (doc.layouts.filter(l => l.id === layout.id).length > 1) errors.push(`Duplicate formation ID "${layout.id}".`);
  if (layout.slots.length < 1) errors.push("Add at least 1 slot.");
  if (layout.slots.length > 8) errors.push(`Too many slots (${layout.slots.length}/8).`);
  const rects = [];
  for (let i = 0; i < layout.slots.length; i++) {
    const s = layout.slots[i];
    if (s.x < 0 || s.x > max.x || s.y < 0 || s.y > max.y) {
      errors.push(`Slot ${i + 1} (${s.x},${s.y}) outside grid 0..${max.x}, 0..${max.y}.`);
      badSlots.add(i);
    }
    const r = slotRect(s);
    if (r && !inField(r, bf)) {
      errors.push(`Slot ${i + 1} (${s.size}) extends outside battlefield.`);
      badSlots.add(i);
    }
    for (let j = 0; j < rects.length; j++) {
      if (r && rects[j] && rectsOverlap(r, rects[j])) {
        errors.push(`Slot ${i + 1} overlaps slot ${j + 1}.`);
        badSlots.add(i);
        badSlots.add(j);
      }
      // Back-to-front hint: larger slot should stay further left (smaller x) than smaller slot.
      const prev = layout.slots[j];
      const ri = SIZE_RANK[s.size], rj = SIZE_RANK[prev.size];
      if ((ri > rj && s.x > prev.x) || (rj > ri && prev.x > s.x)) {
        warnSlots.add(i);
        warnSlots.add(j);
      }
    }
    rects.push(r);
  }
  if (warnSlots.size > 0) {
    warnings.push("A larger slot sits in front of (right of) a smaller slot. Bigger enemies usually belong further left.");
  }
  for (const enc of layoutUsers(layout.id)) {
    const m = matchEncounter(enc, layout);
    if (!m.ok) errors.push(`Encounter "${enc.id}" breaks: ${m.reason}.`);
  }
  return { errors, warnings, badSlots, warnSlots };
}

function validateAll() {
  return doc.layouts.reduce((sum, l) => sum + validateLayout(l).errors.length, 0);
}

function findOpenCell(size, existingSlots) {
  const bf = doc.battlefield;
  const max = gridMax();
  const spec = sizeClasses()[size];
  const rects = existingSlots.map(slotRect).filter(Boolean);
  const rank = SIZE_RANK[size];
  // Prefer further left (back) for larger classes, further right (front) for smaller classes.
  const xs = Array.from({ length: max.x + 1 }, (_, i) => i);
  if (rank <= 1) xs.reverse();
  for (const gx of xs) {
    for (let gy = max.y; gy >= 3; gy--) {
      const r = boxRect(gx, gy, spec);
      if (inField(r, bf) && !rects.some(o => rectsOverlap(r, o))) return [gx, gy];
    }
  }
  return [8, 12];
}

function addSlotAt(pos) {
  const layout = doc.layouts[activeIdx];
  if (layout.slots.length >= 8) return setStatus("Maximum 8 slots per formation.");
  const [x, y] = pos || findOpenCell(pickedSize, layout.slots);
  layout.slots.push({ x, y, size: pickedSize });
  selectedSlot = layout.slots.length - 1;
  renderAll();
}

function removeSlot(idx) {
  const layout = doc.layouts[activeIdx];
  if (layout.slots.length <= 1) return setStatus("A formation needs at least 1 slot.");
  layout.slots.splice(idx, 1);
  if (selectedSlot >= layout.slots.length) selectedSlot = layout.slots.length - 1;
  renderAll();
}

function swapSelectedSlot() {
  const layout = doc.layouts[activeIdx];
  if (selectedSlot < 0 || !layout.slots[selectedSlot]) return;
  layout.slots[selectedSlot].size = pickedSize;
  renderAll();
}

function previewAssignment(layout) {
  const mode = $("preview").value;
  if (mode === "none") return null;
  if (mode === "sample") {
    return layout.slots.map(s => {
      const maxR = SIZE_RANK[s.size];
      const fit = enemies.filter(e => enemyRank(e) <= maxR).sort((a, b) => enemyRank(b) - enemyRank(a));
      return fit[0]?.id || null;
    });
  }
  const enc = doc.encounters.find(e => e.id === mode);
  if (!enc) return null;
  const m = matchEncounter(enc, layout);
  return m.ok ? m.assigned : null;
}

function renderPicker() {
  const root = $("picker");
  root.innerHTML = "";
  const classes = sizeClasses();
  for (const name of SIZE_ORDER) {
    const spec = classes[name];
    const color = SIZE_COLOR[name];
    const exact = enemies.filter(e => String(e.size_class || "").toLowerCase() === name).map(e => e.name);
    const sub = exact.length ? exact.join(", ") : `fits ≤ ${SIZE_ORDER[Math.max(0, SIZE_RANK[name] - 1)]}`;
    const sw = Math.max(8, Math.round(spec.width * 24 / 64));
    const sh = Math.max(8, Math.round(spec.height * 24 / 64));
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "fmt-card";
    btn.setAttribute("aria-pressed", String(name === pickedSize));
    btn.title = `${cap(name)} (${spec.width}×${spec.height}) — accepts any enemy up to ${spec.width}×${spec.height}`;
    btn.innerHTML = `<span class="fmt-swatch"><i style="width:${sw}px;height:${sh}px;border-color:${color};background:${color}33"></i></span><div><b>${cap(name)} · ${spec.width}×${spec.height}</b><span>${sub}</span></div>`;
    btn.addEventListener("click", () => {
      pickedSize = name;
      renderPicker();
      updateButtons();
      renderStage();
    });
    root.appendChild(btn);
  }
}

function renderLayoutSelect() {
  const sel = $("layout");
  sel.innerHTML = "";
  doc.layouts.forEach((l, i) => {
    const opt = document.createElement("option");
    opt.value = String(i);
    opt.textContent = `${l.id} (${layoutSignature(l)})`;
    sel.appendChild(opt);
  });
  sel.value = String(activeIdx);
}

function renderPreviewSelect(layout) {
  const sel = $("preview");
  const prev = sel.value || "none";
  sel.innerHTML = "";
  const add = (val, label) => {
    const opt = document.createElement("option");
    opt.value = val;
    opt.textContent = label;
    sel.appendChild(opt);
  };
  add("none", "Boxes only (agnostic)");
  add("sample", "Sample max-fit sprites");
  const compatible = doc.encounters.filter(e => matchEncounter(e, layout).ok);
  for (const enc of compatible) {
    const used = enc.layout === layout.id ? " ★" : "";
    add(enc.id, `${enc.id}${used}`);
  }
  sel.value = [...sel.options].some(o => o.value === prev) ? prev : "none";
}

function renderParts(layout, v) {
  const root = $("parts");
  root.innerHTML = "";
  const classes = sizeClasses();
  const max = gridMax();
  layout.slots.forEach((s, i) => {
    const spec = classes[s.size];
    const color = SIZE_COLOR[s.size];
    const row = document.createElement("div");
    row.className = "fmt-part fmt-part-slot" +
      (i === selectedSlot ? " selected" : "") +
      (v.badSlots.has(i) ? " bad" : v.warnSlots.has(i) ? " warn" : "");
    row.innerHTML = `
      <span class="fmt-dot" style="background:${color}"></span>
      <div class="fmt-part-name"><b>${i + 1}. ${cap(s.size)}</b><span>${spec.width}×${spec.height}</span></div>
      <input type="number" min="0" max="${max.x}" value="${s.x}" aria-label="Slot ${i + 1} X">
      <input type="number" min="0" max="${max.y}" value="${s.y}" aria-label="Slot ${i + 1} Y">
      <button type="button" title="Remove slot" aria-label="Remove slot ${i + 1}">×</button>
    `;
    row.addEventListener("click", ev => {
      if (ev.target.tagName === "INPUT" || ev.target.tagName === "BUTTON") return;
      selectedSlot = i;
      renderParts(layout, v);
      updateButtons();
      renderStage();
    });
    const [ix, iy] = row.querySelectorAll("input");
    const updateCoord = () => {
      s.x = Math.max(0, Math.min(max.x, Number(ix.value) || 0));
      s.y = Math.max(0, Math.min(max.y, Number(iy.value) || 0));
      selectedSlot = i;
      renderAll();
    };
    ix.addEventListener("change", updateCoord);
    iy.addEventListener("change", updateCoord);
    row.querySelector("button").addEventListener("click", () => removeSlot(i));
    root.appendChild(row);
  });
}

function updateButtons() {
  const layout = doc.layouts[activeIdx];
  const users = layoutUsers(layout.id);
  $("save").disabled = !dirty() || validateAll() > 0;
  $("delFmt").disabled = doc.layouts.length <= 1 || users.length > 0;
  $("swapSlot").disabled = selectedSlot < 0 || !layout.slots[selectedSlot] ||
    layout.slots[selectedSlot].size === pickedSize;
}

function renderStage() {
  const zoom = Number($("zoom").value) || 3;
  const canvas = $("stage");
  canvas.width = SCREEN_W * zoom;
  canvas.height = SCREEN_H * zoom;
  const ctx = canvas.getContext("2d");
  ctx.imageSmoothingEnabled = false;
  ctx.scale(zoom, zoom);

  ctx.fillStyle = "#0e1312";
  ctx.fillRect(0, 0, SCREEN_W, SCREEN_H);
  if (backdrop) ctx.drawImage(backdrop, 0, 0, SCREEN_W, PIC_H);

  // Reserved victory banner (rows 0-2, y=0..23)
  ctx.fillStyle = "rgba(15, 22, 20, 0.58)";
  ctx.fillRect(0, 0, SCREEN_W, 24);

  const bf = doc.battlefield;
  const marginY = bf.y + bf.h;
  const marginH = PIC_H - marginY;
  if (marginH > 0) {
    ctx.fillStyle = "rgba(240, 180, 90, 0.18)";
    ctx.fillRect(bf.x, marginY, bf.w, marginH);
  }

  // Bottom battle menu (rows 20-27, y=160..223)
  ctx.fillStyle = "#182238";
  ctx.fillRect(0, PIC_H, SCREEN_W, SCREEN_H - PIC_H);
  ctx.strokeStyle = "#4d6799";
  ctx.lineWidth = 1 / zoom;
  ctx.strokeRect(1, PIC_H + 1, SCREEN_W - 2, SCREEN_H - PIC_H - 2);

  ctx.fillStyle = "rgba(210, 225, 215, 0.5)";
  ctx.font = "6px ui-monospace, monospace";
  ctx.fillText("VICTORY BANNER (RESERVED)", 6, 14);
  ctx.fillText("BATTLE MENU (ROWS 20-27)", 6, PIC_H + 14);
  if (marginH >= 6) {
    ctx.fillStyle = "rgba(255, 210, 130, 0.7)";
    ctx.fillText("MENU MARGIN (ROW 19)", 6, marginY + 6);
  }
  ctx.fillStyle = "rgba(210, 225, 215, 0.4)";
  ctx.fillText("BACK ←", bf.x + 4, bf.y + 8);
  ctx.fillText("→ FRONT", bf.x + bf.w - 30, bf.y + 8);
  ctx.fillText("PARTY", 184, 34);

  if ($("showGrid").checked) {
    ctx.strokeStyle = "rgba(255, 255, 255, 0.12)";
    ctx.lineWidth = 1 / zoom;
    for (let x = bf.x; x <= bf.x + bf.w; x += 8) {
      ctx.beginPath(); ctx.moveTo(x, bf.y); ctx.lineTo(x, bf.y + bf.h); ctx.stroke();
    }
    for (let y = bf.y; y <= bf.y + bf.h; y += 8) {
      ctx.beginPath(); ctx.moveTo(bf.x, y); ctx.lineTo(bf.x + bf.w, y); ctx.stroke();
    }
  }

  ctx.strokeStyle = "rgba(196, 230, 159, 0.7)";
  ctx.lineWidth = 1 / zoom;
  ctx.strokeRect(bf.x + 0.25, bf.y + 0.25, bf.w - 0.5, bf.h - 0.5);

  const layout = doc.layouts[activeIdx];
  const v = validateLayout(layout);
  const assigned = previewAssignment(layout);
  const showBoxes = $("showBoxes").checked;

  // Hover ghost for adding a new slot of the picked size class
  if (hover && !drag && hover.overSlot === -1 && layout.slots.length < 8) {
    const gr = boxRect(hover.gx, hover.gy, sizeClasses()[pickedSize]);
    const ok = inField(gr, bf) && !layout.slots.some(s => rectsOverlap(gr, slotRect(s)));
    const color = ok ? SIZE_COLOR[pickedSize] : "#f07178";
    ctx.save();
    ctx.fillStyle = color + "26";
    ctx.fillRect(gr.x, gr.y, gr.w, gr.h);
    ctx.strokeStyle = color;
    ctx.setLineDash([2, 2]);
    ctx.lineWidth = 1 / zoom;
    ctx.strokeRect(gr.x + 0.25, gr.y + 0.25, gr.w - 0.5, gr.h - 0.5);
    ctx.restore();
  }

  layout.slots.forEach((s, i) => {
    const r = slotRect(s);
    if (!r) return;
    const isSel = i === selectedSlot;
    const isBad = v.badSlots.has(i);
    const isWarn = v.warnSlots.has(i);
    const baseColor = SIZE_COLOR[s.size];
    const stroke = isBad ? "#f07178" : isSel ? "#c4e69f" : isWarn ? "#ffb86c" : baseColor;

    if (showBoxes || isSel || isBad || !assigned) {
      ctx.fillStyle = (isBad ? "#f07178" : baseColor) + (assigned ? "1c" : "30");
      ctx.fillRect(r.x, r.y, r.w, r.h);
    }

    if (assigned && assigned[i]) {
      const e = enemyById.get(assigned[i]);
      const img = images.get(e.image);
      const er = boxRect(s.x, s.y, e);
      if (img) ctx.drawImage(img, er.x, er.y);
    }

    if (showBoxes || isSel || isBad || !assigned) {
      ctx.strokeStyle = stroke;
      ctx.lineWidth = (isSel ? 1.8 : 1) / zoom;
      ctx.strokeRect(r.x + 0.25, r.y + 0.25, r.w - 0.5, r.h - 0.5);
      // Foot anchor dot
      const fx = s.x * 8 + 4, fy = s.y * 8 + 4;
      ctx.fillStyle = isBad ? "#f07178" : "#ffffff";
      ctx.fillRect(fx - 1, fy - 1, 2, 2);
      // Label
      const label = `${i + 1} ${s.size[0].toUpperCase()}`;
      ctx.fillStyle = "rgba(15, 22, 20, 0.82)";
      ctx.fillRect(r.x + 1, r.y + 1, 14, 7);
      ctx.fillStyle = stroke;
      ctx.font = "6px ui-monospace, monospace";
      ctx.fillText(label, r.x + 2, r.y + 6.5);
      if (!assigned && r.w >= 32) {
        ctx.fillStyle = "rgba(255, 255, 255, 0.78)";
        ctx.fillText(s.size, r.x + 3, r.y + r.h - 3);
      }
    }
  });
}

function renderAll() {
  const layout = doc.layouts[activeIdx];
  const v = validateLayout(layout);
  const users = layoutUsers(layout.id);
  renderLayoutSelect();
  $("layoutId").value = layout.id;
  $("usageNote").textContent = users.length
    ? `Used by ${users.length} encounter${users.length > 1 ? "s" : ""}: ${users.map(u => u.id).join(", ")}`
    : "Unused formation (ready for any compatible encounter)";
  $("slotCount").textContent = `${layout.slots.length}/8 · click canvas to add`;
  renderPreviewSelect(layout);
  renderParts(layout, v);

  const badge = $("validBadge");
  if (v.errors.length) {
    badge.textContent = `${v.errors.length} error${v.errors.length > 1 ? "s" : ""}`;
    badge.className = "fmt-errors";
  } else if (v.warnings.length) {
    badge.textContent = "Valid (with note)";
    badge.className = "fmt-warn";
  } else {
    badge.textContent = "Valid";
    badge.className = "fmt-ok";
  }
  $("errors").hidden = v.errors.length === 0;
  $("errors").textContent = v.errors.join(" ");
  $("warnings").hidden = v.warnings.length === 0;
  $("warnings").textContent = v.warnings.join(" ");

  updateButtons();
  renderStage();
}

function pointerGrid(ev) {
  const canvas = $("stage");
  const rect = canvas.getBoundingClientRect();
  const px = (ev.clientX - rect.left) * SCREEN_W / rect.width;
  const py = (ev.clientY - rect.top) * SCREEN_H / rect.height;
  const max = gridMax();
  const gx = Math.max(0, Math.min(max.x, Math.floor(px / 8)));
  const gy = Math.max(0, Math.min(max.y, Math.floor(py / 8)));
  const layout = doc.layouts[activeIdx];
  let overSlot = -1;
  for (let i = layout.slots.length - 1; i >= 0; i--) {
    const r = slotRect(layout.slots[i]);
    if (r && px >= r.x && px < r.x + r.w && py >= r.y && py < r.y + r.h) {
      overSlot = i;
      break;
    }
  }
  return { px, py, gx, gy, overSlot };
}

async function saveFormations() {
  if ($("save").disabled) return;
  $("save").disabled = true;
  setStatus("Validating & saving…");
  try {
    const res = await request("map/formations", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ revision, changes: doc }),
    });
    revision = (await res.text()).trim();
    saved = JSON.stringify(doc);
    setStatus("Saved to data/battle-formations.json. Rebuild ROM to update in-game.");
  } catch (err) {
    setStatus(err.message);
  } finally {
    updateButtons();
  }
}

async function init() {
  try {
    const [enemyList, fmtData] = await Promise.all([
      request("enemies").then(r => r.json()),
      request("map/formations").then(r => r.json()),
    ]);
    enemies = enemyList;
    enemyById = new Map(enemies.map(e => [e.id, e]));
    doc = fmtData.map;
    revision = fmtData.revision;
    saved = JSON.stringify(doc);
    backdrop = await loadImage("screens/battle/forest.png");
    await Promise.all(enemies.map(e => loadImage(e.image)));
    renderPicker();
    renderAll();
    setStatus(`Loaded ${doc.layouts.length} formations.`);
  } catch (err) {
    setStatus("Failed to load formations: " + err.message);
    return;
  }

  $("layout").addEventListener("change", () => {
    activeIdx = Number($("layout").value);
    selectedSlot = -1;
    renderAll();
  });

  $("layoutId").addEventListener("change", () => {
    const layout = doc.layouts[activeIdx];
    const next = $("layoutId").value.trim().toLowerCase().replace(/[^a-z0-9-]+/g, "-").replace(/^-|-$/g, "");
    if (!next || next === layout.id) { $("layoutId").value = layout.id; return; }
    const old = layout.id;
    layout.id = next;
    for (const enc of doc.encounters) {
      if (enc.layout === old) enc.layout = next;
    }
    renderAll();
  });

  $("newFmt").addEventListener("click", () => {
    const id = uniqueId("formation", doc.layouts.map(l => l.id));
    doc.layouts.push({ id, slots: [{ x: 8, y: 15, size: pickedSize }] });
    activeIdx = doc.layouts.length - 1;
    selectedSlot = 0;
    renderAll();
    setStatus(`Added ${id}. Click the battlefield to add more size-class slots.`);
  });

  $("copyFmt").addEventListener("click", () => {
    const src = doc.layouts[activeIdx];
    const id = uniqueId(src.id + "-copy", doc.layouts.map(l => l.id));
    doc.layouts.splice(activeIdx + 1, 0, { id, slots: src.slots.map(s => ({ ...s })) });
    activeIdx++;
    selectedSlot = -1;
    renderAll();
    setStatus(`Duplicated as ${id}.`);
  });

  $("delFmt").addEventListener("click", () => {
    const layout = doc.layouts[activeIdx];
    if (doc.layouts.length <= 1 || layoutUsers(layout.id).length > 0) return;
    doc.layouts.splice(activeIdx, 1);
    activeIdx = Math.max(0, Math.min(activeIdx, doc.layouts.length - 1));
    selectedSlot = -1;
    renderAll();
  });

  $("addSlot").addEventListener("click", () => addSlotAt(null));
  $("swapSlot").addEventListener("click", swapSelectedSlot);
  $("preview").addEventListener("change", renderStage);
  $("showGrid").addEventListener("change", renderStage);
  $("showBoxes").addEventListener("change", renderStage);
  $("zoom").addEventListener("change", renderStage);
  $("save").addEventListener("click", saveFormations);

  const stage = $("stage");
  stage.addEventListener("pointermove", ev => {
    const g = pointerGrid(ev);
    hover = g;
    $("coords").textContent = `grid (${g.gx}, ${g.gy}) · px (${Math.floor(g.px)}, ${Math.floor(g.py)})`;
    if (drag) {
      const slot = doc.layouts[activeIdx].slots[drag.slot];
      const max = gridMax();
      const nx = Math.max(0, Math.min(max.x, g.gx + drag.dx));
      const ny = Math.max(0, Math.min(max.y, g.gy + drag.dy));
      if (slot && (slot.x !== nx || slot.y !== ny)) {
        slot.x = nx;
        slot.y = ny;
        renderAll();
      }
      return;
    }
    stage.style.cursor = g.overSlot >= 0 ? "grab" : "crosshair";
    renderStage();
  });

  stage.addEventListener("pointerleave", () => {
    hover = null;
    if (!drag) renderStage();
  });

  stage.addEventListener("pointerdown", ev => {
    if (ev.button !== 0) return;
    const g = pointerGrid(ev);
    if (g.overSlot >= 0) {
      selectedSlot = g.overSlot;
      const s = doc.layouts[activeIdx].slots[g.overSlot];
      drag = { slot: g.overSlot, dx: s.x - g.gx, dy: s.y - g.gy };
      stage.setPointerCapture(ev.pointerId);
      stage.style.cursor = "grabbing";
      renderAll();
    } else {
      const bf = doc.battlefield;
      if (g.px >= bf.x && g.px < bf.x + bf.w && g.py >= bf.y && g.py < bf.y + bf.h) {
        addSlotAt([g.gx, g.gy]);
      }
    }
  });

  const endDrag = () => {
    if (!drag) return;
    drag = null;
    stage.style.cursor = "grab";
  };
  stage.addEventListener("pointerup", endDrag);
  stage.addEventListener("pointercancel", endDrag);

  window.addEventListener("keydown", ev => {
    if ((ev.metaKey || ev.ctrlKey) && ev.key.toLowerCase() === "s") {
      ev.preventDefault();
      saveFormations();
    } else if ((ev.key === "Delete" || ev.key === "Backspace") && selectedSlot >= 0 &&
        !["INPUT", "SELECT", "TEXTAREA"].includes(document.activeElement.tagName)) {
      ev.preventDefault();
      removeSlot(selectedSlot);
    }
  });

  window.addEventListener("beforeunload", ev => {
    if (dirty()) { ev.preventDefault(); ev.returnValue = ""; }
  });
}

init();
