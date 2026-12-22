// The whole town as one plain object. It must survive JSON.stringify, so it
// holds no functions, classes or links to the map.
import { SURVIVORS } from './config.js';

export function createTown(seed, map) {
  const survivors = {};
  for (const id of Object.keys(SURVIVORS)) survivors[id] = { status: 'home' };
  return {
    version: 1,
    seed,
    night: 1,
    survivors,
    doors: [],
    items: [],
    zombies: [],
    player: createPlayer('dani', map.start),
  };
}

export function createPlayer(survivor, { x, y }) {
  return { survivor, x, y, angle: -Math.PI / 2, mode: 'walk', moving: false, walked: 0 };
}
