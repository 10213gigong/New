'use strict';
const fs = require('node:fs');
const vm = require('node:vm');
const html = fs.readFileSync('index.html', 'utf8');
const match = html.match(/<script>([\s\S]*?)<\/script>/);
if (!match) throw new Error('Inline game script not found');
let script = match[1];
new vm.Script(script);
const rewardHook = 'nitro=Math.min(100,nitro+24);echoFlash=1.25;beep(920,.16);';
if (!script.includes(rewardHook)) throw new Error('ECHO reward hook not found');
script = script.replace(rewardHook, 'nitro=Math.min(100,nitro+24);echoFlash=1.25;window.__echoRewardCount=(window.__echoRewardCount||0)+1;beep(920,.16);');
const driftHook = 'driftScore+=gain;driftCombo+=gain;';
if (!script.includes(driftHook)) throw new Error('Drift scoring hook not found');
script = script.replace(driftHook, 'driftScore+=gain;window.__driftScore=(window.__driftScore||0)+gain;driftCombo+=gain;');
const elements = Object.create(null);
const listeners = Object.create(null);
const queue = [];
const noop = () => {};
const gradient = { addColorStop: noop };
const context = new Proxy({ globalAlpha: 1 }, {
  get(target, key) {
    if (key === 'createLinearGradient' || key === 'createRadialGradient') return () => gradient;
    return key in target ? target[key] : noop;
  },
  set(target, key, value) { target[key] = value; return true; }
});
function element(id) {
  if (!elements[id]) elements[id] = {
    id, style: {}, textContent: '', onclick: null,
    classList: { add: noop, remove: noop },
    addEventListener: noop,
    getContext: () => context
  };
  return elements[id];
}
const document = { getElementById: element, querySelectorAll: () => [] };
const window = {};
const storage = new Map();
const localStorage = { getItem: key => storage.has(key) ? storage.get(key) : null, setItem: (key, value) => storage.set(key, String(value)) };
const sandbox = {
  document, window, localStorage,
  addEventListener: (name, fn) => { listeners[name] = fn; },
  requestAnimationFrame: fn => queue.push(fn),
  performance: { now: () => 0 },
  innerWidth: 1280, innerHeight: 720, devicePixelRatio: 1
};
vm.runInNewContext(script, sandbox);
element('vehicleSelect').value = 'apex';
element('trackSelect').value = 'coast';
element('difficultySelect').value = 'standard';
element('start').onclick();
listeners.keydown({ key: 'ArrowUp', preventDefault: noop });
listeners.keydown({ key: 'Shift', preventDefault: noop });
listeners.keydown({ key: 'ArrowRight', preventDefault: noop });
listeners.keydown({ key: 'x', preventDefault: noop });
let now = 0, frames = 0;
while (queue.length && frames < 45) { const frame = queue.shift(); now += 16.667; frame(now); frames++; }
listeners.keyup({ key: 'ArrowRight' });
listeners.keyup({ key: 'x' });
while (queue.length && frames < 3500) {
  const frame = queue.shift();
  now += 16.667;
  frame(now);
  frames++;
}
if (queue.length) throw new Error('Race did not reach its finish state');
if (!['CHAMPION.', 'RACE COMPLETE.'].includes(element('resultTitle').textContent)) {
  throw new Error('Finish screen was not reached');
}
if (!(window.__echoRewardCount > 0)) throw new Error('ECHO LINE did not award a boost during the simulated race');
if (!html.includes('id="echo"') || !html.includes('id="echoState"') || !html.includes('id="echoGap"')) throw new Error('ECHO HUD elements are missing');
if (!html.includes('ghostLapTimes') || !html.includes('elapsed-lapStartElapsed-ghostTime')) throw new Error('ECHO lap delta timing is missing');
for (const feature of ['VEHICLES=', 'TRACKS=', 'driftActive', 'navigator.getGamepads', 'checkpoints>=9', 'echoAccuracy']) if (!script.includes(feature)) throw new Error('Missing racing feature: ' + feature);
if (!html.includes('id="vehicleSelect"') || !html.includes('id="trackSelect"') || !html.includes('id="driftScore"')) throw new Error('Vehicle, track or drift HUD is missing');
if (!(window.__driftScore > 0)) throw new Error('Drift scoring did not activate during the simulated race');
if (!element('resultText').textContent.includes('L1 ') || !element('resultText').textContent.includes('L2 ') || !element('resultText').textContent.includes('L3 ')) throw new Error('Three lap split times were not recorded');
const record = JSON.parse(storage.get('apex-rush-record-v1:coast:apex') || 'null');
if (!record || !(record.bestTime > 0) || !(record.bestLap > 0)) throw new Error('Local best race/lap records were not saved');
if (!script.includes('difficultySelect') || !script.includes('DIFFICULTY=')) throw new Error('AI difficulty settings are missing');
if (!script.includes('apex-rush-settings-v1')) throw new Error('Persistent game settings are missing');
if (!script.includes('hitCooldown=1.1') || !script.includes('lateralVelocity+=(carX-c.x)*.65')) throw new Error('Collision cooldown or impact response is missing');
if (!script.includes("k==='escape'&&mode==='race'")) throw new Error('Escape pause control is missing');
console.log('PASS: JavaScript syntax');
console.log('PASS: race starts and reaches the finish screen in ' + frames + ' frames');
console.log('PASS: ECHO LINE awards ' + window.__echoRewardCount + ' boost refills during the simulated race');
console.log('PASS: vehicle classes, circuit themes, drift scoring, gamepad input and checkpoint gates are present');
console.log('PASS: three lap splits, local best records and persistent AI difficulty settings');
