// Keeps the town between visits. The town is one plain object, so a save is
// just its text, which can later be shared for multiplayer.
import { applyLayout } from './layout.js';
import { TOWN_VERSION } from './state.js';

const KEY = 'seven-empty-seats';

export const toText = (town) => JSON.stringify(town);

// The saved town, or null if there is none that this version can read.
export function fromText(text, map) {
  try {
    const town = JSON.parse(text);
    if (town?.version !== TOWN_VERSION) return null;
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
