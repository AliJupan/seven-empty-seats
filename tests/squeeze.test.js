import test from 'node:test';
import assert from 'node:assert/strict';
import { TILE } from '../src/config.js';
import { canPass, createMap } from '../src/map.js';
import { pushOut } from '../src/player.js';

test('someone pressed past the edge of a wall comes back out on the same side', () => {
  const map = createMap();
  const [tx, ty] = [49, 24]; // the wall of the market hall, with open ground on both sides
  assert.ok(!canPass(map, tx, ty) && canPass(map, tx - 1, ty) && canPass(map, tx + 1, ty));
  const west = { x: tx * TILE, y: (ty + 0.3) * TILE };
  const east = { x: (tx + 1) * TILE - 0.5, y: (ty + 0.3) * TILE };
  pushOut(west, 11, false, map);
  pushOut(east, 11, false, map);
  assert.ok(west.x <= tx * TILE - 11 + 0.01, `${west.x}`);
  assert.ok(east.x >= (tx + 1) * TILE + 11 - 0.01, `${east.x}`);
});
