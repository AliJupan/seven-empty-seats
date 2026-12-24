// The whole town as one plain object. It must survive JSON.stringify, so it
// holds no functions, classes or links to the map.
import { DOOR, SURVIVORS } from './config.js';
import { createBonds, createKeepsakes } from './bonds.js';
import { createDevices } from './devices.js';
import { createGuard } from './guard.js';
import { applyLayout, chooseLayout, fillCrates } from './layout.js';
import { hideParts } from './parts.js';
import { createPlayer } from './player.js';
import { placeBottles } from './throw.js';
import { createTraps } from './traps.js';
import { placeZombies } from './zombies.js';

// Raise this when a change makes old saves unreadable.
export const TOWN_VERSION = 2;

export function createTown(seed, map) {
  const survivors = {};
  for (const id of Object.keys(SURVIVORS)) survivors[id] = { status: 'home', wentOut: null, stays: null };
  const town = {
    version: TOWN_VERSION,
    seed,
    random: seed, // moves on with every random choice
    night: 1,
    phase: 'choose',
    time: 0, // seconds into this night
    escape: null, // the last night, once all parts are home
    report: null, // how the last night went
    route: null, // the way they went, see route.js
    result: null, // won or lost, at the end
    survivors,
    doors: map.doors.filter((d) => d.start).map(({ id, start }) => ({ id, state: start, strength: DOOR.strength })),
    parts: [],
    spots: [], // crates there are in this game
    finds: {}, // what they hold besides the parts, by spot
    blocks: [], // streets that are closed
    gaps: [], // tiles where a roadblock was broken
    searched: [], // spots already searched
    stash: { bandages: 0, flares: 0, medicine: 0 }, // at the school, for whoever goes next
    flares: [], // burning
    prints: [], // in the snow, see tracks.js
    zombies: [],
    bottles: [], // lying around
    thrown: [], // in the air
    traps: createTraps(),
    devices: createDevices(),
    bonds: createBonds(),
    keepsakes: createKeepsakes(map),
    guard: createGuard(),
    player: createPlayer('dani', map.start),
  };
  chooseLayout(town, map);
  applyLayout(town, map);
  hideParts(town, map);
  fillCrates(town, map);
  placeZombies(town, map);
  placeBottles(town, map);
  return town;
}
