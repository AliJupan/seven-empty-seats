import test from 'node:test';
import assert from 'node:assert/strict';
import { TILE } from '../src/config.js';
import { canPass, createMap } from '../src/map.js';

const map = createMap();

function reachable(climbs, closed = []) {
  const shut = new Set(closed.map(([x, y]) => `${x},${y}`));
  const queue = [[Math.floor(map.start.x / TILE), Math.floor(map.start.y / TILE)]];
  const seen = new Set([queue[0].join()]);
  while (queue.length) {
    const [x, y] = queue.shift();
    for (const [nx, ny] of [[x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]]) {
      const key = `${nx},${ny}`;
      if (seen.has(key) || shut.has(key) || !canPass(map, nx, ny, climbs)) continue;
      seen.add(key);
      queue.push([nx, ny]);
    }
  }
  return seen;
}

const beside = (seen, [x, y]) => [[x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]].some((t) => seen.has(t.join()));

test('every hiding spot can be reached without climbing, so Boris can go anywhere', () => {
  const seen = reachable(false);
  for (const place of map.places) {
    for (const spot of place.spots) assert.ok(beside(seen, spot), `${place.name} ${spot}`);
  }
});

test('the school yard is closed to everyone outside', () => {
  const seen = reachable(true);
  for (let y = 51; y < 76; y++) {
    for (let x = 9; x < 34; x++) assert.ok(!seen.has(`${x},${y}`), `${x},${y}`);
  }
});

test('the apartment block has a front and a back door, and no other way in', () => {
  const spot = map.places.find((p) => p.id === 'apartments').spots[0];
  assert.ok(beside(reachable(false, [[98, 34], [99, 34]]), spot));
  assert.ok(beside(reachable(false, [[98, 11], [99, 11]]), spot));
  const seen = reachable(true, [[98, 34], [99, 34], [98, 11], [99, 11]]);
  const apartments = map.places.find((p) => p.id === 'apartments');
  for (const spot of apartments.spots) assert.ok(!beside(seen, spot));
});

test('nobody can walk out of town', () => {
  for (const key of reachable(true)) {
    const [x, y] = key.split(',').map(Number);
    assert.ok(x > 2 && y > 2 && x < map.width - 3 && y < map.height - 3);
  }
});
