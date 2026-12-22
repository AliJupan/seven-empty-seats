import test from 'node:test';
import assert from 'node:assert/strict';
import { MOVE, SURVIVORS, TILE } from '../src/config.js';
import { createMap } from '../src/map.js';
import { footstepRange } from '../src/noise.js';
import { createPlayer, updatePlayer } from '../src/player.js';
import { castRay } from '../src/sight.js';
import { createTown } from '../src/state.js';

const map = createMap();
const at = (who, tx, ty) => createPlayer(who, { x: tx * TILE, y: ty * TILE });
const go = (dx, dy, more = {}) => ({ dx, dy, angle: 0, run: false, sneak: false, ...more });

function walk(player, intent, seconds, fps = 60) {
  for (let i = 0; i < seconds * fps; i++) updatePlayer(player, intent, 1 / fps, map);
  return player;
}

test('speed does not depend on frame rate, or on walking diagonally', () => {
  const slow = walk(at('dani', 45, 42), go(1, 0), 2, 15);
  const fast = walk(at('dani', 45, 42), go(1, 0), 2, 144);
  assert.ok(Math.abs(slow.x - fast.x) < 0.01);
  const diagonal = walk(at('dani', 45, 41), go(1, 1), 0.5);
  assert.ok(Math.abs(diagonal.walked - MOVE.walk.speed * SURVIVORS.dani.speed * 0.5) < 0.01);
});

test('nobody can run through the school gate', () => {
  for (const who of Object.keys(SURVIVORS)) {
    const player = walk(at(who, 21, 48), go(0, 1, { run: true }), 3, 10);
    assert.ok(player.y <= 50 * TILE - SURVIVORS[who].radius + 0.01);
    assert.equal(player.moving, false);
    assert.equal(footstepRange(player), 0);
  }
});

test('Dani and Teo climb through a shop window, but Boris does not fit', () => {
  const inside = (who) => walk(at(who, 56.5, 57), go(0, 1), 5).y > 59 * TILE;
  assert.ok(inside('dani'));
  assert.ok(inside('teo'));
  assert.ok(!inside('boris'));
});

test('Boris fits through the narrow apartment stairs', () => {
  const player = walk(at('boris', 99.5, 24), go(0, -1), 6);
  assert.ok(player.y < 18 * TILE);
});

test('running is loudest, sneaking quietest, standing silent', () => {
  const range = (who, more) => footstepRange(walk(at(who, 45, 42), go(1, 0, more), 0.1));
  assert.ok(range('dani', { run: true }) > range('dani'));
  assert.ok(range('dani') > range('dani', { sneak: true }));
  assert.ok(range('dani') > range('boris') && range('boris') > range('teo'));
  assert.equal(footstepRange(at('dani', 45, 42)), 0);
});

test('light stops at walls and passes through windows', () => {
  const wall = castRay(map, 53.5 * TILE, 57 * TILE, Math.PI / 2, 300);
  const window = castRay(map, 56.5 * TILE, 57 * TILE, Math.PI / 2, 300);
  assert.ok(Math.abs(wall - TILE) < 0.01);
  assert.ok(window > 3 * TILE);
});

test('the town survives being saved and loaded', () => {
  const town = createTown(7, map);
  assert.deepEqual(JSON.parse(JSON.stringify(town)), town);
});
