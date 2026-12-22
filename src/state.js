// The whole town as one plain object. It must survive JSON.stringify, so it
// holds no functions, classes or links to the map.
import { DOOR, SURVIVORS } from './config.js';
import { applyDoors } from './doors.js';
import { placeZombies } from './zombies.js';

export function createTown(seed, map) {
  const survivors = {};
  for (const id of Object.keys(SURVIVORS)) survivors[id] = { status: 'home' };
  const town = {
    version: 1,
    seed,
    random: seed, // moves on with every random choice
    night: 1,
    survivors,
    doors: map.doors.map(({ id, start }) => ({ id, state: start, strength: DOOR.strength })),
    items: [],
    zombies: [],
    player: createPlayer('dani', map.start),
  };
  applyDoors(town, map);
  placeZombies(town, map);
  return town;
}

export function createPlayer(survivor, { x, y }) {
  return {
    survivor,
    x,
    y,
    angle: -Math.PI / 2,
    mode: 'walk',
    moving: false,
    walked: 0,
    nextStep: 0, // seconds until the next footstep can be heard
    shoveWait: 0,
    safe: 0, // seconds during which nothing can grab them
    grab: null, // { by: [zombie ids], left, shoves }
    work: null, // { door, time, hits } while picking or smashing
    bites: 0,
  };
}
