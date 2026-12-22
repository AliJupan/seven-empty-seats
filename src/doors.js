// Opening, closing, picking and smashing doors.
// A door is open, closed, locked or broken. Broken ones stay that way.
import { DEVICES, DOOR, SURVIVORS, TILE, ZOMBIE } from './config.js';
import { gapTo } from './map.js';
import { makeNoise } from './noise.js';

export const isShut = (door) => door.state === 'closed' || door.state === 'locked';

// Copies door conditions from the town state onto the map.
export function applyDoors(town, map) {
  const { x, y, w } = map.gate;
  for (let tx = x; tx < x + w; tx++) map.things[y * map.width + tx] = 'gate';
  for (const door of town.doors) setDoor(map, door, door.state);
}

export function setDoor(map, door, state) {
  door.state = state;
  const { x, y, w, h } = map.doors.find((d) => d.id === door.id);
  const shut = door.id === 'gate' ? 'barred' : 'door';
  for (let ty = y; ty < y + h; ty++) {
    for (let tx = x; tx < x + w; tx++) map.things[ty * map.width + tx] = isShut(door) ? shut : 'none';
  }
  map.version++;
}

// The nearest usable door as { door, gap }, or null.
export function doorInReach(town, map) {
  const { player } = town;
  const reach = DOOR.reach + SURVIVORS[player.survivor].radius;
  let best = null;
  let bestGap = reach;
  for (const door of town.doors) {
    if (door.state === 'broken' || door.id === 'gate') continue;
    const gap = gapTo(map.doors.find((d) => d.id === door.id), player.x, player.y);
    if (gap < bestGap) {
      best = door;
      bestGap = gap;
    }
  }
  return best && { door: best, gap: bestGap };
}

export function doorAtTile(town, map, tx, ty) {
  const place = map.doors.find((d) => tx >= d.x && ty >= d.y && tx < d.x + d.w && ty < d.y + d.h);
  return town.doors.find((d) => d.id === place?.id) ?? null;
}

// intent.usePressed: the key went down now. intent.use: it is being held.
export function updateDoorUse(town, map, events, intent, dt, door) {
  const { player } = town;
  const middle = centre(map, door);
  const { creak = DOOR.useNoise, thin, code } = map.doors.find((d) => d.id === door.id);
  const smash = thin ? DOOR.thin : DOOR;

  if (intent.usePressed && door.state === 'closed') {
    setDoor(map, door, 'open');
    makeNoise(town, events, middle.x, middle.y, creak, creak > DOOR.useNoise ? 'smash' : 'door');
  } else if (intent.usePressed && door.state === 'open' && !inDoorway(town, map, door)) {
    setDoor(map, door, 'closed');
    makeNoise(town, events, middle.x, middle.y, DOOR.useNoise, 'door');
  }

  // Moving away or letting go starts the work over.
  if (door.state !== 'locked' || !intent.use || player.moving) {
    player.work = null;
    return;
  }
  const { locks } = code === player.survivor ? { locks: { time: DEVICES.codeTime, noise: 0 } } : SURVIVORS[player.survivor];
  const total = locks ? locks.time : DOOR.smashEvery * smash.smashHits;
  if (player.work?.job !== door.id) player.work = { job: door.id, time: 0, total, hits: 0 };
  player.work.time += dt;
  if (locks) {
    if (player.work.time < total) return;
    setDoor(map, door, 'closed');
    if (locks.noise > 0) makeNoise(town, events, middle.x, middle.y, locks.noise, 'smash');
    events.push({ type: 'unlocked' });
    player.work = null;
  } else if (player.work.time >= DOOR.smashEvery * (player.work.hits + 1)) {
    player.work.hits++;
    makeNoise(town, events, middle.x, middle.y, smash.smashNoise, 'smash');
    if (player.work.hits < smash.smashHits) return;
    setDoor(map, door, 'broken');
    player.work = null;
  }
}

export function bashDoor(town, map, events, door, force = 1, noise = DOOR.bashNoise) {
  const { x, y } = centre(map, door);
  const braced = door.id === 'gate' && town.player.work?.job === 'brace';
  door.strength -= force * (braced ? SURVIVORS[town.player.survivor].brace.force : 1);
  if (door.strength <= 0) {
    setDoor(map, door, 'broken');
    if (door.id === 'gate') events.push({ type: 'gate-broken' });
  }
  if (noise > 0) makeNoise(town, events, x, y, noise, 'bash');
}

function inDoorway(town, map, door) {
  const place = map.doors.find((d) => d.id === door.id);
  if (gapTo(place, town.player.x, town.player.y) < SURVIVORS[town.player.survivor].radius) return true;
  return town.zombies.some((z) => gapTo(place, z.x, z.y) < ZOMBIE.radius);
}

function centre(map, door) {
  const place = map.doors.find((d) => d.id === door.id);
  return { x: (place.x + place.w / 2) * TILE, y: (place.y + place.h / 2) * TILE };
}
