import test from 'node:test';
import assert from 'node:assert/strict';
import { FINDS, LAYOUT, SURVIVORS, TILE, ZOMBIE } from '../src/config.js';
import { hordeCrate } from '../src/layout.js';
import { createMap } from '../src/map.js';
import { startNight } from '../src/night.js';
import { updateTown } from '../src/rules.js';
import { createTown } from '../src/state.js';

const STEP = 1 / 30;
const around = (town, { x, y }, range) => town.zombies.filter((z) => Math.hypot(z.x - x, z.y - y) < range);

// Someone standing right at the crate, with the horde around them
function begin(who, seed) {
  const map = createMap();
  const town = createTown(seed, map);
  startNight(town, map, who);
  const { x, y, spot } = hordeCrate(town, map);
  const crate = { x: (x + 0.5) * TILE, y: (y + 0.5) * TILE };
  const [dx, dy] = [[1, 0], [-1, 0], [0, 1], [0, -1]][seed % 4];
  Object.assign(town.player, { x: crate.x + dx * TILE, y: crate.y + dy * TILE, light: false });
  return { map, town, crate, spot };
}

// Shoves whenever it is possible, and searches. True if it opens unhurt.
function byForce(who, seed) {
  const { map, town, spot } = begin(who, seed);
  for (let t = 0; t < 8; t += STEP) {
    updateTown(town, map, { dx: 0, dy: 0, angle: 0, use: true, shove: town.player.shoveWait === 0 }, STEP);
    if (town.player.grab) return false;
    if (town.searched.includes(spot)) return true;
  }
  return false;
}

test('the horde stands close around one crate in the open, in every game', () => {
  const places = new Set();
  for (let seed = 1; seed <= 30; seed++) {
    const map = createMap();
    const town = createTown(seed, map);
    const { x, y, spot } = hordeCrate(town, map);
    places.add(spot);
    assert.ok(around(town, { x: (x + 0.5) * TILE, y: (y + 0.5) * TILE }, ZOMBIE.hordeRange + 1).length >= ZOMBIE.horde);
  }
  assert.equal(places.size, 3);
});

test('the market\'s part is there about half of the time', () => {
  let there = 0;
  for (let seed = 1; seed <= 60; seed++) {
    const map = createMap();
    const town = createTown(seed, map);
    there += town.parts.some((p) => p.spot === hordeCrate(town, map).spot) ? 1 / 60 : 0;
  }
  assert.ok(Math.abs(there - LAYOUT.hordePart) < 0.2, `${there}`);
});

test('Boris can shove them all over and search it. Nobody else can', () => {
  const opened = (who) => Array.from({ length: 24 }, (_, i) => byForce(who, i + 1)).filter(Boolean).length;
  assert.ok(opened('boris') >= 20, `boris ${opened('boris')}`);
  for (const who of Object.keys(SURVIVORS)) if (who !== 'boris') assert.ok(opened(who) <= 8, `${who} ${opened(who)}`);
});

test('a noise sends the horde away for a while, and then it comes back', () => {
  const { map, town, crate } = begin('ana', 3);
  Object.assign(town.player, { x: map.start.x, y: map.start.y });
  const wait = (seconds) => { for (let t = 0; t < seconds; t += STEP) updateTown(town, map, { dx: 0, dy: 0, angle: 0 }, STEP); };
  const horde = around(town, crate, ZOMBIE.hordeRange + 1);
  const there = () => horde.filter((z) => Math.hypot(z.x - crate.x, z.y - crate.y) < 120).length;
  wait(10);
  assert.equal(there(), horde.length, 'they don\'t wander off');
  for (const z of horde) Object.assign(z, { state: 'hunt', targetX: crate.x, targetY: crate.y + 260 });
  wait(4);
  assert.ok(there() <= 1, `${there()} still there`);
  wait(25);
  assert.ok(there() >= horde.length - 1, `${there()} came back`);
});

test('the next night the horde is back at its crate, wherever it was led', () => {
  const { map, town, crate } = begin('ana', 3);
  const horde = around(town, crate, ZOMBIE.hordeRange + 1);
  for (const z of horde) Object.assign(z, { x: z.x + 300, y: z.y + 200 });
  Object.assign(town, { phase: 'choose', night: 2 });
  startNight(town, map, 'dani');
  assert.equal(around(town, crate, ZOMBIE.hordeRange + 1).filter((z) => horde.includes(z)).length, horde.length);
});

test('what it holds besides the part is worth the trouble', () => {
  const seed = Array.from({ length: 20 }, (_, i) => i + 1).find((n) => {
    const map = createMap();
    const town = createTown(n, map);
    return town.finds[hordeCrate(town, map).spot] === FINDS.horde;
  });
  const { map, town, spot } = begin('boris', seed);
  town.zombies = [];
  for (let t = 0; t < 3; t += STEP) updateTown(town, map, { dx: 0, dy: 0, angle: 0, use: true }, STEP);
  assert.ok(town.searched.includes(spot));
  assert.deepEqual([town.player.bandages, town.player.flares, town.player.medicine], [1, 1, 1]);
});
