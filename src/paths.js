// Finding the way through town. One search from a sound serves every zombie
// that heard it, so a whole horde costs no more than one.
import { DOOR, TILE } from './config.js';
import { THINGS, canPass, thingAt } from './map.js';

const KEEP = 40; // searches remembered
const remembered = new WeakMap();

// Steps from every tile to the goal. Shut doors can be crossed, at a price.
export function pathField(map, goalX, goalY) {
  let cache = remembered.get(map);
  if (!cache || cache.version !== map.version) {
    cache = { version: map.version, fields: new Map() };
    remembered.set(map, cache);
  }
  const goal = goalY * map.width + goalX;
  let field = cache.fields.get(goal);
  if (!field) {
    field = search(map, goal);
    cache.fields.set(goal, field);
    if (cache.fields.size > KEEP) cache.fields.delete(cache.fields.keys().next().value);
  }
  return field;
}

function search(map, goal) {
  const field = new Float32Array(map.width * map.height).fill(Infinity);
  field[goal] = 0;
  const buckets = [[goal]]; // tiles grouped by distance
  for (let d = 0; d < buckets.length; d++) {
    for (const tile of buckets[d] ?? []) {
      if (field[tile] !== d) continue;
      for (const next of [tile + 1, tile - 1, tile + map.width, tile - map.width]) {
        const cost = THINGS[map.things[next]]?.breakable ? DOOR.detour : 1;
        if (cost === 1 && !canPass(map, next % map.width, Math.floor(next / map.width))) continue;
        if (d + cost >= field[next]) continue;
        field[next] = d + cost;
        (buckets[d + cost] ??= []).push(next);
      }
    }
  }
  return field;
}

// The next tile on the way to a point, or null if there is no way.
export function nextTile(map, x, y, goalX, goalY) {
  const field = pathField(map, Math.floor(goalX / TILE), Math.floor(goalY / TILE));
  const tx = Math.floor(x / TILE);
  const ty = Math.floor(y / TILE);
  let best = null;
  let bestDistance = field[ty * map.width + tx];
  if (bestDistance === Infinity) return null;
  for (let dy = -1; dy <= 1; dy++) {
    for (let dx = -1; dx <= 1; dx++) {
      const distance = field[(ty + dy) * map.width + tx + dx];
      if (!(distance < bestDistance)) continue;
      if (dx && dy) {
        // No cutting corners, and doors are entered straight on.
        if (thingAt(map, tx + dx, ty).blocks || thingAt(map, tx, ty + dy).blocks) continue;
        if (thingAt(map, tx + dx, ty + dy).blocks) continue;
      }
      best = { tx: tx + dx, ty: ty + dy };
      bestDistance = distance;
    }
  }
  return best;
}

// Whether a body can walk there in a straight line.
export function clearWalk(map, x0, y0, x1, y1, radius) {
  const length = Math.hypot(x1 - x0, y1 - y0);
  if (length < 1) return true;
  const sideX = (-(y1 - y0) / length) * radius;
  const sideY = ((x1 - x0) / length) * radius;
  for (let d = 0; d <= length; d += 8) {
    const x = x0 + ((x1 - x0) * d) / length;
    const y = y0 + ((y1 - y0) * d) / length;
    for (const side of [-1, 1]) {
      if (thingAt(map, Math.floor((x + sideX * side) / TILE), Math.floor((y + sideY * side) / TILE)).blocks) return false;
    }
  }
  return true;
}
