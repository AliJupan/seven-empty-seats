// The last night: fit the parts, start the bus, and hold the gate until the
// engine is warm. Its noise brings the whole town.
//
// town.escape: { fitted, engine, warm, stalls, next }
// engine: off, running, stalled or ready
import { fitFactor } from './bonds.js';
import { ESCAPE, SURVIVORS, TILE } from './config.js';
import { setDoor } from './doors.js';
import { helps } from './jobs.js';
import { makeNoise } from './noise.js';

export const alive = (town) => Object.keys(town.survivors).filter((id) => town.survivors[id].status === 'home');
export const gateDoor = (town) => town.doors.find((d) => d.id === 'gate') ?? null;

// Fitted parts stay fitted if someone has to try again.
export function planEscape(town) {
  town.escape = { fitted: town.escape?.fitted ?? 0, engine: 'off', warm: 0, stalls: 0, next: 0 };
}

export const gateStrength = (town) => (helps(town, 'boris') ? ESCAPE.gate : ESCAPE.gateWithoutBoris);

// From now on the gate can be broken, like a door.
export function openYard(town, map) {
  const gate = { id: 'gate', state: 'closed', strength: gateStrength(town) };
  town.doors.push(gate);
  setDoor(map, gate, 'closed');
  Object.assign(town.player, { x: map.yard.x, y: map.yard.y });
}

// What E does at the bus now: { job, time }, or null.
export function busJob(town) {
  const { engine, fitted } = town.escape;
  const quick = SURVIVORS[town.player.survivor].engine;
  if (engine === 'off' && fitted < town.parts.length) return { job: `fit-${fitted}`, time: ESCAPE.fitTime * quick * fitFactor(town) };
  if (engine === 'off') return { job: 'start', time: ESCAPE.startTime * quick };
  if (engine === 'stalled') return { job: 'restart', time: ESCAPE.restartTime * quick };
  return engine === 'ready' ? { job: 'drive', time: ESCAPE.driveTime } : null;
}

// Returns true once the bus drives off.
export function finishBusJob(town, events, job) {
  const { escape } = town;
  if (job === 'drive') return true;
  if (job.startsWith('fit')) {
    events.push({ type: 'fitted', part: town.parts[escape.fitted].id });
    escape.fitted++;
  } else {
    escape.engine = 'running';
    escape.next = 0;
    events.push({ type: 'engine', state: job });
  }
  return false;
}

// Leaning on the gate takes most of the force out of the blows.
export function brace(town, dt) {
  const gate = gateDoor(town);
  const { repair } = SURVIVORS[town.player.survivor].brace;
  gate.strength = Math.min(gateStrength(town), gate.strength + repair * dt);
  town.player.work = { job: 'brace', time: gate.strength, total: gateStrength(town), hits: 0 };
}

export function updateEscape(town, map, events, dt) {
  const { escape } = town;
  if (!escape || !['running', 'ready'].includes(escape.engine)) return;
  escape.next -= dt;
  if (escape.next <= 0) {
    escape.next += ESCAPE.noiseEvery;
    makeNoise(town, events, (map.busFront.x + map.busFront.w / 2) * TILE, (map.busFront.y - 0.6) * TILE, ESCAPE.noise, 'engine');
  }
  if (escape.engine === 'ready') return;
  escape.warm += dt;
  if (escape.warm >= ESCAPE.warmTime) {
    escape.engine = 'ready';
    events.push({ type: 'engine', state: 'ready' });
  } else if (escape.warm >= ESCAPE.stallsAt[escape.stalls]) {
    escape.stalls++;
    escape.engine = 'stalled';
    events.push({ type: 'engine', state: 'stalled' });
  }
}
