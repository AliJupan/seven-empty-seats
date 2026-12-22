// Keeps the town between visits. The town is one plain object, so a save is
// just its text, which can later be shared for multiplayer.
import { DOOR, SURVIVORS, THROW } from './config.js';
import { applyLayout } from './layout.js';
import { TOWN_VERSION } from './state.js';
import { placeBottles } from './throw.js';

const KEY = 'seven-empty-seats';

export const toText = (town) => JSON.stringify(town);

// Adds what older saves of the same version don't have yet.
function upgrade(town, map) {
  town.player.light ??= true;
  town.player.bottles ??= THROW.atStart;
  town.thrown ??= [];
  for (const zombie of town.zombies) {
    zombie.lit ??= 0;
    zombie.post ??= null;
  }
  for (const { id, start } of map.doors) {
    if (start && !town.doors.some((d) => d.id === id)) town.doors.push({ id, state: start, strength: DOOR.strength });
  }
  town.player.bandages ??= 0;
  town.player.flares ??= 0;
  town.player.bandaged ??= false;
  town.escape ??= null;
  town.finds ??= {};
  town.blocks ??= [];
  town.gaps ??= [];
  town.player.bullets ??= 0;
  for (const id of Object.keys(SURVIVORS)) town.survivors[id] ??= { status: 'home', wentOut: null };
  town.flares ??= [];
  town.stash ??= { bandages: 0, flares: 0 };
  // Until then, every place had its first three crates.
  town.spots ??= map.places.flatMap((p) => p.spots.slice(0, 3).map((_, i) => `${p.id}-${i}`));
  if (town.bottles) return;
  town.bottles = [];
  placeBottles(town, map);
}

// The saved town, or null if there is none that this version can read.
export function fromText(text, map) {
  try {
    const town = JSON.parse(text);
    if (town?.version !== TOWN_VERSION) return null;
    upgrade(town, map);
    applyLayout(town, map);
    return town;
  } catch {
    return null;
  }
}

// Storage can be full or switched off. The game must go on without it.
export function save(town) {
  try {
    localStorage.setItem(KEY, toText(town));
    return true;
  } catch {
    return false;
  }
}

export function load(map) {
  try {
    return fromText(localStorage.getItem(KEY), map);
  } catch {
    return null;
  }
}
