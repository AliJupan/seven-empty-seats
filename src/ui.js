// Text and meters on top of the game.
import { ESCAPE, MOVE, NIGHT, PARTS, SURVIVORS, TILE, TRAP, ZOMBIE } from './config.js';
import { clockSpeed } from './bite.js';
import { gateDoor, gateStrength } from './escape.js';
import { grabTime, shovesNeeded } from './combat.js';
import { findTarget } from './interact.js';
import { timeLeft } from './night.js';
import { carriedPart } from './parts.js';
import { inSight } from './draw-zombies.js';
import { skyName } from './sky.js';
import { KEEPSAKES } from './story.js';
import { placeAt } from './map.js';
import { footstepRange } from './noise.js';
import { carriedTraps, trapsInTown } from './traps.js';
import { STILL, capital, partName, whereText } from './words.js';

const $ = (id) => document.getElementById(id);
const minutes = (seconds) => {
  const left = Math.max(0, Math.ceil(seconds));
  return `${Math.floor(left / 60)}:${String(left % 60).padStart(2, '0')}`;
};
const KEYS = {
  alive: 'WASD move · Mouse look · Shift run · Space sneak · Click shove · R or right click throw · F light · E use · Q drop part · M sound · Esc pause',
  turned: ({ sprint, silent, clears }) => `WASD move${sprint ? ' · Shift sprint (uses up control)' : ''} · Click strike doors${clears ? ' and roadblocks' : ''}${silent ? ' without a sound' : ', and the noise draws the others'} · E gate or pick up · Q put part down · Enter give in · Esc pause`,
};
const LOUDEST = MOVE.run.noise * Math.max(...Object.values(SURVIVORS).map((s) => s.noise));

let messageLeft = 0;
let met = ''; // which old self was pointed out, and on which night

export function showMessage(event) {
  const part = event.part && partName(event.part);
  const text = {
    'cant-throw': 'Stop running to throw',
    unlocked: 'The lock clicks open',
    nothing: 'Nothing useful here',
    find: { bandage: 'A bandage. It buys time after a bite', flare: 'A flare. Throw it, and they all go to it',
      bottles: 'Two bottles to throw', medicine: 'Medicine. It slows a bite down',
      supplies: 'Army supplies: a bandage, a flare and medicine' }[event.thing],
    bandaged: `That gives you ${event.time} more seconds`,
    'bell-tied': 'The rope is tied. It rings by itself in a moment: go!',
    'alarm-on': 'The alarm! The whole area heard it',
    'alarm-off': event.type === 'alarm-off' && 'The alarm is off',
    'machines-off': 'The machines stand still',
    keepsake: event.type === 'keepsake' && `You find ${KEEPSAKES[event.id]}. Take it home`,
    hesitate: event.type === 'hesitate' && `${SURVIVORS[event.was].name} stops, as if remembering you. Go!`,
    cleared: 'The roadblock breaks. The way stays open',
    took: `You have the ${part}. Now get back to the school gate`,
    found: `You find the ${part}, but your hands are full`,
    dropped: `You put the ${part} down`,
    'trap-set': 'The trap is set. Step back, and make a noise behind it',
    'trap-taken': 'You take the trap along',
    'no-room': 'There is no room for a trap here',
    caught: event.type === 'caught' && `${event.was ? SURVIVORS[event.was].name : 'One of them'} is caught${event.part ? ` and drops the ${part}` : ''}. It won't hold for long`,
    time: event.left < 60 ? 'The sun is almost up!' : `${event.left / 60} ${event.left === 60 ? 'minute' : 'minutes'} to sunrise`,
    bite: event.escape ? 'Bitten. Get the bus going before you turn, for the others' : 'Bitten. Get the part to the gate before you turn',
    fitted: `The ${part} ${PARTS[event.part]?.plural ? 'are' : 'is'} in place`,
    engine: { start: 'It runs! The whole town heard it. Hold the gate', restart: 'It runs again. Back to the gate',
      stalled: 'The engine died! Get back to the bus', ready: 'The engine is warm. Get in and drive!' }[event.state],
    'gate-broken': 'They are through the gate!',
    clock: `${event.left} seconds until you turn`,
    turned: event.killed ? 'You died, and got up again' : 'You have turned',
    met: event.type === 'met' && `That used to be ${SURVIVORS[event.was].name}. ${STILL[event.was]}`,
    delivered: `You push the ${part} through the gate. They will never know it was you`,
  }[event.type];
  if (!text) return;
  setText($('message'), text);
  messageLeft = 3.5;
}

// What the player can do right now: { text, share }, or null.
function findPrompt(town, map) {
  const { player } = town;
  const who = SURVIVORS[player.survivor];
  if (player.grab) {
    const needed = shovesNeeded(town);
    if (needed === Infinity) return { text: `${who.name} is too weak to break free`, share: player.grab.left / grabTime(player) };
    return { text: `Click fast to shove free: ${needed - player.grab.shoves}`, share: player.grab.left / grabTime(player) };
  }
  if (player.work?.job === 'trap') return { text: 'Hold 5: set the trap', share: player.work.time / player.work.total };
  const target = findTarget(town, map);
  if (!target) return null;
  const share = player.work ? player.work.time / player.work.total : undefined;
  if (target.kind === 'bus') return { text: `Hold E: ${busText(town, target.job)}`, share };
  if (target.kind === 'brace') {
    const gate = gateDoor(town);
    return { text: `Hold E: hold the gate shut (${Math.ceil((100 * gate.strength) / gateStrength(town))}%)`, share: gate.strength / gateStrength(town) };
  }
  if (target.kind === 'part') return { text: `E: pick up the ${partName(target.part.id)}` };
  if (target.kind === 'trap') return { text: 'E: pick up the trap' };
  if (target.kind === 'steal') return { text: `Hold E: steal the ${partName(target.part.id)}`, share };
  if (target.kind === 'spot') return { text: 'Hold E: search', share };
  if (target.kind === 'gate') {
    const part = carriedPart(town);
    if (player.turned) return part ? { text: `Hold E: push the ${partName(part.id)} through the gate`, share } : null;
    if (player.bitten) {
      return part ? { text: `Hold E: hand over the ${partName(part.id)} and walk away`, share }
        : { text: 'You are bitten. They can\'t let you in' };
    }
    return { text: part ? `Hold E: go home with the ${partName(part.id)}` : 'Hold E: go home with nothing', share };
  }
  if (target.kind === 'keepsake') return { text: town.keepsakes[target.id].where === 'ground' ? `Hold E: pick up ${KEEPSAKES[target.id]}` : 'Hold E: look inside', share };
  if (target.kind === 'device') return { text: deviceText(town, target), share: target.time ? share : undefined };
  const { door } = target;
  if (door.state === 'open') return { text: 'E: close the door' };
  const { code } = map.doors.find((d) => d.id === door.id);
  if (code === player.survivor && door.state === 'locked') return { text: 'Hold E: enter the code', share };
  if (code && door.state === 'locked' && town.devices.alarm.state === 'armed') return { text: `Hold E: ${who.locks ? 'open the lock' : 'smash the door'}. It has an alarm`, share };
  const creaks = map.doors.find((d) => d.id === door.id).creak;
  if (door.state === 'closed') return { text: creaks ? 'E: open the rusty door (loud)' : 'E: open the door' };
  return { text: `Hold E: ${who.locks ? (who.locks.noise ? 'take the lock apart' : 'pick the lock (silent)') : 'smash the locked door (very loud)'}`, share };
}

function deviceText({ player, devices }, { id, time }) {
  return {
    bell: player.survivor === 'petrov' ? 'Hold E: tie the bell, so it rings once you are gone' : 'Hold E: ring the bell. The whole town will come here',
    alarm: 'Hold E: tear out the wires',
    machines: time ? 'Hold E: switch the machines off' : 'Only Viktor knows how to stop these machines',
    medicine: `Hold E: look for medicine (${devices.medicine} left)`,
  }[id];
}

function busText(town, job) {
  if (job.startsWith('fit')) return `fit the ${partName(town.parts[town.escape.fitted].id)}`;
  if (job === 'drive') return town.player.bitten ? 'let the others drive out' : 'drive out of town';
  return job === 'start' ? 'start the engine (very loud)' : 'start the engine again';
}

function escapeGoal({ escape, parts }) {
  if (escape.engine === 'off') {
    return escape.fitted < parts.length ? `Front of the bus: fit the ${partName(parts[escape.fitted].id)}` : 'Front of the bus: start the engine';
  }
  return { running: 'Keep them out until the engine is warm', stalled: 'Front of the bus: start the engine again',
    ready: 'Front of the bus: drive!' }[escape.engine];
}

// Where the parts are, so it needn't be remembered.
function goalText(town, map) {
  if (town.escape) return escapeGoal(town);
  return town.parts.map((part) => {
    const name = capital(partName(part.id));
    if (part.where === 'carried') return `${name}: with you${PARTS[part.id].heavy ? ', heavy' : ''}`;
    return `${name}: ${whereText(town, map, part).split('. ')[0]}`;
  }).join('\n');
}

function gearText({ bottles, light, bandages, flares, bandaged, bullets, survivor, medicine, medicated }, traps) {
  return [bottles ? `Bottles: ${bottles}` : 'No bottles', ...(light ? [] : ['Light off']),
    ...(bandages && !bandaged ? [`Bandage${bandages > 1 ? `s: ${bandages}` : ''} (1)`] : []),
    ...(flares ? [`Flare${flares > 1 ? `s: ${flares}` : ''} (2)`] : []),
    ...(medicine && !medicated ? [`Medicine${medicine > 1 ? `: ${medicine}` : ''} (4)`] : []),
    ...(SURVIVORS[survivor].bullets ? [`Bullets: ${bullets} (3)`] : []),
    ...(traps ? [`Trap${traps > 1 ? `s: ${traps}` : ''} (hold 5)`] : [])].join(' · ');
}

// Says who it is the first time each night an old self comes into view.
function pointOut(town, map) {
  const { player } = town;
  if (player.turned || town.phase !== 'night') return;
  const old = town.zombies.find((z) => z.was && !met.includes(`${town.seed}-${town.night}-${z.was}`)
    && Math.hypot(z.x - player.x, z.y - player.y) < 330 && inSight(map, player, z));
  if (!old) return;
  met += ` ${town.seed}-${town.night}-${old.was}`;
  showMessage({ type: 'met', was: old.was });
}

export function updateUI(town, map, { paused, debug, fps, dt }) {
  const { player } = town;
  const who = SURVIVORS[player.survivor];
  const range = footstepRange(player);

  setText($('name'), player.turned ? `What used to be ${who.name}` : `${who.name}, ${who.job}`);
  setText($('place'), (placeAt(map, player.x, player.y)?.name ?? 'Streets') + ({ blizzard: ' · Blizzard', clear: ' · Clear sky' }[skyName(town)] ?? ''));
  const { bitten, turned } = player;
  setText($('clock'), town.escape ? 'The last night' : `Night ${town.night} of ${NIGHT.count}${bitten || turned ? '' : ` · ${minutes(timeLeft(town))} to sunrise`}`);
  const warming = town.escape && ['running', 'stalled'].includes(town.escape.engine);
  $('countdown').hidden = !bitten && !turned && !warming;
  $('countdown').classList.toggle('turned', Boolean(turned) || warming && !bitten);
  if (bitten || turned) {
    setText($('countdown').firstElementChild, minutes((turned ?? bitten).left));
    setText($('countdown').lastElementChild, turned ? 'until you lose control'
      : clockSpeed(player) > 1 ? 'until you turn. Panic makes it faster' : 'until you turn');
  }
  if (warming && !bitten) {
    setText($('countdown').firstElementChild, minutes(ESCAPE.warmTime - town.escape.warm));
    setText($('countdown').lastElementChild, town.escape.engine === 'stalled' ? 'The engine died' : 'until the bus can leave');
  }
  $('noise').hidden = Boolean(turned);
  setText($('keys'), turned ? KEYS.turned(who.turned) : KEYS.alive);
  setText($('goal'), goalText(town, map));
  setText($('gear'), turned ? '' : gearText(player, carriedTraps(town).length));
  setText($('noise-word'), range === 0 ? 'Silent' : range < 60 ? 'Quiet' : range < 200 ? 'Heard nearby' : 'Loud');
  $('noise-bar').firstElementChild.style.width = `${(range / LOUDEST) * 100}%`;
  pointOut(town, map);
  const prompt = findPrompt(town, map);
  $('prompt').hidden = !prompt;
  if (prompt) {
    setText($('prompt-text'), prompt.text);
    $('prompt-bar').hidden = prompt.share === undefined;
    $('prompt-bar').firstElementChild.style.width = `${(prompt.share ?? 0) * 100}%`;
  }
  messageLeft = town.phase === 'night' ? Math.max(0, messageLeft - dt) : 0;
  $('message').hidden = messageLeft === 0;

  document.body.classList.toggle('between', town.phase !== 'night');
  $('pause').hidden = !paused;
  $('debug').hidden = !debug;
  if (debug) {
    const states = {};
    for (const { state } of town.zombies) states[state] = (states[state] ?? 0) + 1;
    setText($('debug'), [
      `fps      ${fps.toFixed(0)}`,
      `tile     ${Math.floor(player.x / TILE)}, ${Math.floor(player.y / TILE)}`,
      `mode     ${player.moving ? player.mode : 'still'}`,
      `noise    ${range.toFixed(0)} px`,
      `zombies  ${Object.entries(states).map(([state, n]) => `${n} ${state}`).join(', ')}`,
      `sunrise  ${timeLeft(town).toFixed(1)} s (T skips ahead)`,
      `shove    ${player.shoveWait.toFixed(1)} s`,
      `grab     ${player.grab ? `${player.grab.left.toFixed(1)} s` : '-'}`,
      `safe     ${player.safe.toFixed(1)} s`,
      `bitten   ${bitten ? `${bitten.left.toFixed(1)} s, x${clockSpeed(player)}` : '- (B bites you)'}`,
      `control  ${turned ? `${turned.left.toFixed(1)} s` : '-'}`,
      `guard    ${town.guard.aiming ? 'aiming' : 'reloading'} ${town.guard.timer.toFixed(1)}`,
      `seed     ${town.seed}`,
      ...(town.escape ? [`engine   ${town.escape.engine} ${town.escape.warm.toFixed(1)} s`, `gate     ${gateDoor(town)?.strength.toFixed(1)}`] : []),
    ].join('\n'));
  }
}

export function drawDebug(ctx, view, town, map) {
  const { player } = town;
  view.apply(ctx);
  ctx.lineWidth = 1.5;
  ctx.fillStyle = '#ffd24a';
  for (const part of town.parts) {
    if (part.where === 'hidden') ctx.fillRect(part.x - 5, part.y - 5, 10, 10);
  }
  ctx.strokeStyle = '#6ef0a8';
  for (const trap of trapsInTown(town)) {
    ctx.beginPath();
    ctx.arc(trap.x, trap.y, trap.where === 'set' ? TRAP.reach : 4, 0, Math.PI * 2);
    ctx.stroke();
  }
  const range = footstepRange(player);
  if (range > 0) {
    ctx.strokeStyle = '#ff9d5c';
    ctx.beginPath();
    ctx.arc(player.x, player.y, range, 0, Math.PI * 2);
    ctx.stroke();
  }
  ctx.font = '11px Consolas, monospace';
  ctx.textAlign = 'center';
  for (const zombie of town.zombies) {
    const calm = zombie.state === 'idle';
    ctx.strokeStyle = calm ? '#7f93b3' : '#ffd24a';
    ctx.fillStyle = ctx.strokeStyle;
    ctx.beginPath();
    ctx.arc(zombie.x, zombie.y, ZOMBIE.radius, 0, Math.PI * 2);
    ctx.stroke();
    const timer = zombie.timer > 0 ? ` ${zombie.timer.toFixed(1)}` : '';
    ctx.fillText((zombie.was ? `${zombie.was} ` : '') + zombie.state + timer, zombie.x, zombie.y - 18);
    if (zombie.state !== 'hunt') continue;
    ctx.beginPath();
    ctx.moveTo(zombie.x, zombie.y);
    ctx.lineTo(zombie.targetX, zombie.targetY);
    ctx.stroke();
  }
  ctx.textAlign = 'left';
  ctx.strokeStyle = '#6ef0a8';
  ctx.beginPath();
  ctx.arc(player.x, player.y, SURVIVORS[player.survivor].radius, 0, Math.PI * 2);
  ctx.stroke();
}

function setText(element, text) {
  if (element.textContent !== text) element.textContent = text;
}
