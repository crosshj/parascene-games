import { captureTown } from '../fixtures/battle/town.mjs';
import assert from 'node:assert/strict';
import test from 'node:test';
import { buildRom } from '../fixtures/battle/snes-runner.mjs';
import { address, seed, value, text } from '../fixtures/battle/game-state.mjs';

const tap = (when, ...keys) => keys.map((key, i) => `hold ${when + i*45} 3 ${key}`);
const screen = s => text(s).join('\n');
function run(actions, frames, save = false, sram) {
  const end = Math.max(...Object.values(frames)) + 20;
  return captureTown(buildRom('dragonkin'), [
    `frames ${end}`, `pause ${end}`, ...actions,
    ...Object.entries(frames).map(([k, f]) => `dump ${f} wram 0 131072 ${k}`),
    ...(save ? ['save-sram'] : []),
  ], [...Object.keys(frames), ...(save ? ['output.srm'] : [])], sram);
}

// Player position is 16.8 fixed point. Set the two integer bytes.
const position = (frame,x,y) => ['player_x','player_y'].map((name,i) =>
  `seed ${frame} ${(address(name)+1).toString(16)} u16 ${i ? 16*y+1 : 16*x}`);
const enter = x => [...position(730,x,8),'hold 750 4 up',...position(850,8,7),...tap(875,'a','a','a')];
test('Sword sign opens a counter and the purchased blade can be worn and removed',()=>{
 const r=run([seed(730,'btl_gold',60,2),...enter(8),
  ...tap(1020,'b','start','a','a','down','a','down','a','a','b')],
  {shop:910,ask:955,bought:1000,menu:1280,preview:1325,worn:1370,off:1415,back:1460});
 assert.match(screen(r.shop),/Weapon shop/);
 assert.match(screen(r.shop),/Spare +0 +Bonus +8/);
 assert.match(screen(r.shop),/Price +60 +Crowns +60/);
 assert.match(screen(r.bought),/Spare +1 +Bonus +8/);
 assert.match(screen(r.ask),/Buy one/);
 assert.equal(value(r.ask,'btl_gold',2),60);
 assert.equal(value(r.bought,'btl_gold',2),0);
 assert.equal(value(r.bought,'gear_stock',1,3),1);
 assert.match(screen(r.menu),/Equip +Kael/);
 assert.match(screen(r.preview),/Ironbound Blade/i);
 assert.equal(value(r.worn,'btl_weapon'),3);
 assert.equal(value(r.worn,'gear_stock',1,3),0);
 assert.equal(value(r.off,'btl_weapon'),0);
 assert.equal(value(r.off,'gear_stock',1,3),1);
 assert.equal(value(r.back,'field_ui'),6);
});
test('Shield sign offers mail and rejects an unaffordable sale',()=>{
 const r=run(enter(25),{shop:910,poor:1000});
 assert.match(screen(r.shop),/Armor shop/);
 assert.match(screen(r.shop),/Trailguard Mail/i);
 assert.match(screen(r.poor),/NOT ENOUGH GOLD/);
 assert.equal(value(r.poor,'gear_stock',1,10),0);
});

test('Equip rejects another hero’s bow and exchanges armor from shared stock',()=>{
 const r=run([seed(730,'gear_stock',1,1,1),seed(730,'gear_stock',1,1,10),
   ...tap(750,'start','a','a','down','a','down','a','r','left','right','down','a')],
   {denied:1055,armorTab:1100,mail:1280});
 assert.match(screen(r.denied),/>Weapon +Armor/);
 assert.match(screen(r.denied),/Cannot wear/);
 assert.equal(value(r.denied,'gear_stock',1,1),1);
 assert.equal(value(r.denied,'btl_weapon'),2);
 assert.match(screen(r.armorTab),/Weapon +>Armor/);
 assert.equal(value(r.mail,'btl_armor'),10);
 assert.equal(value(r.mail,'gear_stock',1,10),0);
 assert.equal(value(r.mail,'gear_stock',1,12),1);
});
