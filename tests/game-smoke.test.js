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
const sandbox = {
  document, window,
  addEventListener: (name, fn) => { listeners[name] = fn; },
  requestAnimationFrame: fn => queue.push(fn),
  performance: { now: () => 0 },
  innerWidth: 1280, innerHeight: 720, devicePixelRatio: 1
};
vm.runInNewContext(script, sandbox);
element('start').onclick();
listeners.keydown({ key: 'ArrowUp', preventDefault: noop });
listeners.keydown({ key: 'Shift', preventDefault: noop });
let now = 0, frames = 0;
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
console.log('PASS: JavaScript syntax');
console.log('PASS: race starts and reaches the finish screen in ' + frames + ' frames');
console.log('PASS: ECHO LINE awards ' + window.__echoRewardCount + ' boost refills during the simulated race');
