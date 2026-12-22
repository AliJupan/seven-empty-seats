// The whole town as one plain object. It must survive JSON.stringify, so it
// holds no functions, classes or links to the map.
import { DOOR, SURVIVORS } from './config.js';
import { applyDoors } from './doors.js';
import { createGuard } from './guard.js';
import { hideParts } from './parts.js';
import { createPlayer } from './player.js';
import { placeBottles } from './throw.js';
import { placeZombies } from './zombies.js';

// Raise this when a change makes old saves unreadable.
export const TOWN_VERSION = 1;

export function createTown(seed, map) {
  const survivors = {};
  for (const id of Object.keys(SURVIVORS)) survivors[id] = { status: 'home', wentOut: null };
  const town = {
    version: TOWN_VERSION,
    seed,
    random: seed, // moves on with every random choice
    night: 1,
    phase: 'choose',
    time: 0, // seconds into this night
    report: null, // how the last night went
    result: null, // won or lost, at the end
    survivors,
    doors: map.doors.map(({ id, start }) => ({ id, state: start, strength: DOOR.strength })),
    parts: [],
    searched: [], // spots already searched
    zombies: [],
    bottles: [], // lying around
    thrown: [], // in the air
    guard: createGuard(),
    player: createPlayer('dani', map.start),
  };
  applyDoors(town, map);
  hideParts(town, map);
  placeZombies(town, map);
  placeBottles(town, map);
  return town;
}
