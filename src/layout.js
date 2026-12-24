// What differs from game to game: which crates there are and what is in
// them, which doors are locked, and which streets are blocked. The map lists
// what is possible, the town state what was chosen.
import { FINDS, LAYOUT } from './config.js';
import { applyDoors } from './doors.js';
import { gapTo } from './map.js';
import { random } from './random.js';

const pick = (town, list) => list.splice(Math.floor(random(town) * list.length), 1)[0];
const pickSome = (town, list, count) => {
  const left = [...list];
  return Array.from({ length: Math.min(count, left.length) }, () => pick(town, left));
};

export function chooseLayout(town, map) {
  for (const place of map.places) {
    if (place.spots.length === 0) continue;
    const name = (i) => `${place.id}-${i}`;
    const amid = (place.horde ?? []).map(name);
    const all = place.spots.map((_, i) => name(i)).filter((spot) => !amid.includes(spot));
    const one = pickSome(town, amid, 1);
    town.spots.push(...[...one, ...pickSome(town, all, LAYOUT.crates - one.length)].sort());
  }

  const lock = (id) => { town.doors.find((d) => d.id === id).state = 'locked'; };
  // A locked room doesn't have to hold a crate.
  const rooms = Object.entries(map.rooms);
  const [full, empty] = [true, false].map((has) => rooms.filter(([spot]) => town.spots.includes(spot) === has).map(([, id]) => id));
  for (const id of [...pickSome(town, full, LAYOUT.fullLocked), ...pickSome(town, empty, LAYOUT.emptyLocked)]) lock(id);
  // Never both doors of the hall
  if (random(town) < LAYOUT.hallLocked) lock(pick(town, ['hall-south', 'hall-west']));
  if (random(town) < LAYOUT.gasLocked) lock('gas');
  if (random(town) < LAYOUT.pharmacyLocked) lock('pharmacy');
  for (const id of pickSome(town, ['cell-1', 'cell-2', 'cell-3'], LAYOUT.cellsLocked)) lock(id);

  town.blocks = pickSome(town, map.blocks.map((b) => b.id), LAYOUT.blocks);
}

// The crate the horde stands around, as { spot, place, x, y } in tiles
export function hordeCrate(town, map) {
  const { id, horde, spots } = map.places.find((p) => p.horde);
  const i = horde.find((n) => town.spots.includes(`${id}-${n}`));
  return i === undefined ? null : { spot: `${id}-${i}`, place: id, x: spots[i][0], y: spots[i][1] };
}

// Fills the crates that hold no part.
export function fillCrates(town, map) {
  const amid = hordeCrate(town, map).spot;
  const things = [...FINDS.crates];
  if (!town.parts.some((p) => p.spot === amid)) {
    town.finds[amid] = FINDS.horde;
    things.splice(things.indexOf(null), 1); // no other crate is empty then
  }
  for (const spot of town.spots) {
    if (town.finds[spot] || town.parts.some((p) => p.spot === spot) || things.length === 0) continue;
    const thing = pick(town, things);
    if (thing) town.finds[spot] = thing;
  }
}

// What used to be Viktor knocks a hole in a roadblock, for good.
export function clearBarrier(town, map, events) {
  const { x, y } = town.player;
  let best = null;
  let least = LAYOUT.clearReach;
  for (const block of map.blocks) {
    if (!town.blocks.includes(block.id)) continue;
    for (let i = 0; i < block.w * block.h; i++) {
      const [tx, ty] = [block.x + (block.w > 1 ? i : 0), block.y + (block.w > 1 ? 0 : i)];
      const gap = gapTo({ x: tx, y: ty, w: 1, h: 1 }, x, y);
      if (gap >= least || town.gaps.includes(ty * map.width + tx)) continue;
      least = gap;
      best = ty * map.width + tx;
    }
  }
  if (best === null) return;
  town.gaps.push(best);
  applyLayout(town, map);
  events.push({ type: 'cleared' });
}

// Puts crates, roadblocks and doors on the map.
export function applyLayout(town, map) {
  const tiles = ({ x, y, w, h }) => Array.from({ length: w * h }, (_, i) => (y + Math.floor(i / w)) * map.width + x + (i % w));
  const crates = map.places.flatMap((p) => p.spots.map(([x, y], i) => ({ id: `${p.id}-${i}`, x, y, w: 1, h: 1 })));
  for (const thing of [...crates, ...map.blocks]) {
    const there = town.spots.includes(thing.id) || town.blocks.includes(thing.id);
    for (const tile of tiles(thing)) map.things[tile] = there && !town.gaps.includes(tile) ? 'low' : map.bare[tile];
  }
  applyDoors(town, map);
}
