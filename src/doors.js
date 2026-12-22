// Opening, closing, picking and smashing doors.
// A door is open, closed, locked or broken. Broken ones stay that way.
import { DOOR, SURVIVORS, TILE, ZOMBIE } from './config.js';
import { makeNoise } from './noise.js';

export const isShut = (door) => door.state === 'closed' || door.state === 'locked';

// Copies door conditions from the town state onto the map.
export function applyDoors(town, map) {
  for (const door of town.doors) setDoor(map, door, door.state);
}

export function setDoor(map, door, state) {
  door.state = state;
  const { x, y, w, h } = map.doors.find((d) => d.id === door.id);
  for (let ty = y; ty < y + h; ty++) {
    for (let tx = x; tx < x + w; tx++) map.things[ty * map.width + tx] = isShut(door) ? 'door' : 'none';
  }
  map.version++;
}

function gapTo(place, x, y) {
  const nearX = Math.max(place.x * TILE, Math.min(x, (place.x + place.w) * TILE));
  const nearY = Math.max(place.y * TILE, Math.min(y, (place.y + place.h) * TILE));
  return Math.hypot(x - nearX, y - nearY);
}

// The door the player can use from here, or null.
export function doorInReach(town, map) {
  const { player } = town;
  const reach = DOOR.reach + SURVIVORS[player.survivor].radius;
  let best = null;
  let bestGap = reach;
  for (const door of town.doors) {
    if (door.state === 'broken') continue;
    const gap = gapTo(map.doors.find((d) => d.id === door.id), player.x, player.y);
    if (gap < bestGap) {
      best = door;
      bestGap = gap;
    }
  }
  return best;
}

export function doorAtTile(town, map, tx, ty) {
  const place = map.doors.find((d) => tx >= d.x && ty >= d.y && tx < d.x + d.w && ty < d.y + d.h);
  return town.doors.find((d) => d.id === place?.id) ?? null;
}

// intent.usePressed: the key went down now. intent.use: it is being held.
export function updateDoorUse(town, map, events, intent, dt) {
  const { player } = town;
  const door = player.grab ? null : doorInReach(town, map);
  const middle = door && centre(map, door);

  if (door && intent.usePressed && door.state === 'closed') {
    setDoor(map, door, 'open');
    makeNoise(town, events, middle.x, middle.y, DOOR.useNoise, 'door');
  } else if (door && intent.usePressed && door.state === 'open' && !inDoorway(town, map, door)) {
    setDoor(map, door, 'closed');
    makeNoise(town, events, middle.x, middle.y, DOOR.useNoise, 'door');
  }

  // Moving away or letting go starts the work over.
  if (door?.state !== 'locked' || !intent.use || player.moving) {
    player.work = null;
    return;
  }
  if (player.work?.door !== door.id) player.work = { door: door.id, time: 0, hits: 0 };
  player.work.time += dt;
  if (SURVIVORS[player.survivor].picksLocks) {
    if (player.work.time < DOOR.pickTime) return;
    setDoor(map, door, 'closed');
    events.push({ type: 'unlocked' });
    player.work = null;
  } else if (player.work.time >= DOOR.smashEvery * (player.work.hits + 1)) {
    player.work.hits++;
    makeNoise(town, events, middle.x, middle.y, DOOR.smashNoise, 'smash');
    if (player.work.hits < DOOR.smashHits) return;
    setDoor(map, door, 'broken');
    player.work = null;
  }
}

// How far the player is with a lock, from 0 to 1.
export function workDone(player) {
  if (!player.work) return 0;
  const total = SURVIVORS[player.survivor].picksLocks ? DOOR.pickTime : DOOR.smashEvery * DOOR.smashHits;
  return Math.min(1, player.work.time / total);
}

export function bashDoor(town, map, events, door) {
  const { x, y } = centre(map, door);
  door.strength--;
  if (door.strength <= 0) setDoor(map, door, 'broken');
  makeNoise(town, events, x, y, DOOR.bashNoise, 'bash');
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
