import test from 'node:test';
import assert from 'node:assert/strict';
import { TILE } from '../src/config.js';
import { bite } from '../src/bite.js';
import { nextHint } from '../src/hints.js';
import { createMap } from '../src/map.js';
import { startNight } from '../src/night.js';
import { createTown } from '../src/state.js';

test('hints come when they are needed, the urgent ones first, and only once', () => {
  const map = createMap();
  const town = createTown(4, map);
  const seen = new Set();
  const next = () => {
    const hint = nextHint(town, map, seen);
    if (hint) seen.add(hint.id);
    return hint?.id ?? null;
  };
  assert.equal(next(), null, 'none between nights');
  startNight(town, map, 'dani');
  town.zombies = town.zombies.slice(0, 1);
  const [zombie] = town.zombies;
  Object.assign(zombie, { x: 100 * TILE, y: 41 * TILE });
  assert.equal(next(), 'move');
  assert.equal(next(), null);
  Object.assign(zombie, { x: town.player.x - 250, y: town.player.y });
  assert.equal(next(), 'quiet');
  zombie.state = 'hunt';
  bite(town, []);
  assert.equal(next(), 'bitten');
  assert.equal(next(), 'hunted');
  assert.equal(next(), null);
});
