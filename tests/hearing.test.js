import test from 'node:test';
import assert from 'node:assert/strict';
import { TILE } from '../src/config.js';
import { hear } from '../src/hearing.js';
import { createMap } from '../src/map.js';

const map = createMap();
const at = (x, y) => ({ x: x * TILE, y: y * TILE });
const hearAt = (me, x, y, range = 900) => hear(map, at(...me), x * TILE, y * TILE, range);

test('a sound comes from the side it is on', () => {
  assert.ok(hearAt([50, 42], 55, 42).pan > 0.2);
  assert.ok(hearAt([50, 42], 45, 42).pan < -0.2);
  assert.equal(hearAt([50, 42], 50, 41).pan, 0);
});

test('closer is louder, and too far is silent', () => {
  assert.ok(hearAt([50, 42], 52, 42).volume > hearAt([50, 42], 58, 42).volume);
  assert.equal(hearAt([50, 42], 58, 42, 200).volume, 0);
});

test('a wall between muffles a sound without hiding it', () => {
  const behind = hearAt([54, 27], 54, 22); // into the market hall
  const open = hearAt([54, 27], 54, 32);
  assert.ok(behind.muffled && !open.muffled);
  assert.ok(behind.volume > 0 && behind.volume < open.volume);
});
