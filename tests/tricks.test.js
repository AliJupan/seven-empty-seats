import test from 'node:test';
import assert from 'node:assert/strict';
import { NOTICE, POST, THROW, TILE } from '../src/config.js';
import { createMap } from '../src/map.js';
import { nextNight, startNight } from '../src/night.js';
import { updateTown } from '../src/rules.js';
import { fromText, toText } from '../src/save.js';
import { createTown } from '../src/state.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false };

// On the main street, with calm zombies at tile positions
function begin(who, zombies = [], seed = 4) {
  const map = createMap();
  const town = createTown(seed, map);
  startNight(town, map, who);
  Object.assign(town.player, { x: 48 * TILE, y: 42 * TILE });
  town.bottles = [];
  town.zombies = town.zombies.slice(0, zombies.length);
  town.zombies.forEach((z, i) => Object.assign(z, { x: zombies[i][0] * TILE, y: zombies[i][1] * TILE,
    angle: zombies[i][2] ?? Math.PI, turn: 99, walking: false }));
  return { map, town };
}
function run({ map, town }, intent, seconds) {
  const events = [];
  for (let i = 0; i < seconds * 60 && town.phase === 'night'; i++) {
    events.push(...updateTown(town, map, { ...STAND, ...(typeof intent === 'function' ? intent(i) : intent) }, 1 / 60));
  }
  return events;
}
const once = (more) => (i) => (i === 0 ? { throwing: true, ...more } : {});

test('a thrown bottle draws zombies to where it breaks', () => {
  const game = begin('teo', [[62, 40.6]]);
  game.town.player.light = false;
  const events = run(game, once({ angle: 0, reach: 250 }), 1);
  assert.ok(events.some((e) => e.type === 'noise' && e.source === 'glass'));
  const [zombie] = game.town.zombies;
  assert.equal(zombie.state, 'hunt');
  assert.ok(Math.abs(zombie.targetX - (48 * TILE + 250)) < 2);
  assert.equal(game.town.player.bottles, THROW.atStart - 1);
  assert.ok(!run(game, once({ reach: 250 }), 0.5).some((e) => e.type === 'throw'), 'none left');
});

test('a bottle leads a hunting zombie away', () => {
  const game = begin('teo', [[54, 42]]);
  const [zombie] = game.town.zombies;
  game.town.player.light = false;
  Object.assign(zombie, { state: 'hunt', targetX: 48 * TILE, targetY: 42 * TILE });
  run(game, once({ angle: Math.PI, reach: 200 }), 0.8);
  assert.ok(zombie.targetX < 43 * TILE);
});

test('a bottle breaks against a wall, and only Dani throws while running', () => {
  const wall = begin('boris');
  Object.assign(wall.town.player, { x: 44 * TILE, y: 21 * TILE });
  wall.town.doors.forEach((d) => { d.state = 'closed'; });
  const glass = run(wall, once({ angle: 0.25, reach: 460 }), 2).find((e) => e.source === 'glass');
  assert.ok(glass.x < 49.1 * TILE);
  const threw = (who) => run(begin(who), (i) => ({ dx: 1, run: true, throwing: i === 5 }), 0.3).some((e) => e.type === 'throw');
  assert.ok(threw('dani'));
  assert.ok(!threw('boris') && !threw('teo'));
});

test('bottles are picked up in passing, up to a limit', () => {
  const game = begin('boris');
  game.town.bottles = [0, 1, 2, 3].map((i) => ({ x: (49 + i) * TILE, y: 42 * TILE }));
  run(game, { dx: 1 }, 3);
  assert.equal(game.town.player.bottles, THROW.most);
  assert.equal(game.town.bottles.length, 4 - (THROW.most - THROW.atStart));
});

test('a light in the face brings a zombie, after a warning', () => {
  const game = begin('teo', [[52, 42]]);
  const events = run(game, {}, NOTICE.time + 0.1).map((e) => e.type);
  assert.ok(events.indexOf('stir') >= 0 && events.indexOf('stir') < events.indexOf('alert'));
  assert.equal(game.town.zombies[0].state, 'hunt');
});

test('it does not notice with the light off, from behind, from afar or through a wall', () => {
  const calm = (zombie, change = () => {}) => {
    const game = begin('teo', [zombie]);
    change(game.town);
    run(game, {}, 2);
    return game.town.zombies[0].state === 'idle';
  };
  assert.ok(calm([52, 42], (town) => { town.player.light = false; }));
  assert.ok(calm([52, 42, 0]));
  assert.ok(calm([54.5, 42]));
  assert.ok(calm([50.5, 19], (town) => Object.assign(town.player, { x: 47.5 * TILE, y: 19 * TILE })));
});

test('F switches the light on and off', () => {
  const game = begin('dani');
  run(game, (i) => ({ light: i === 0 }), 0.2);
  assert.equal(game.town.player.light, false);
  run(game, (i) => ({ light: i === 0 }), 0.2);
  assert.equal(game.town.player.light, true);
});

test('an old self with empty hands waits near a part that is still out there', () => {
  for (let seed = 1; seed < 25; seed++) {
    const game = begin('boris', [], seed);
    game.town.time = 1e6; // sunrise
    run(game, {}, 0.1);
    nextNight(game.town);
    startNight(game.town, game.map, 'teo');
    const old = game.town.zombies.find((z) => z.was === 'boris');
    const near = Math.min(...game.town.parts.map((p) => Math.hypot(p.x - old.x, p.y - old.y)));
    assert.ok(near <= POST.far, `seed ${seed}: ${near}`);
  }
});

test('a save from before bottles and light still works', () => {
  const { town, map } = begin('dani', [[60, 42]]);
  const old = JSON.parse(toText(town));
  delete old.bottles;
  delete old.thrown;
  delete old.player.light;
  delete old.player.bottles;
  for (const key of ['spots', 'finds', 'blocks', 'flares', 'stash']) delete old[key];
  for (const z of old.zombies) {
    delete z.lit;
    delete z.post;
  }
  const loaded = fromText(JSON.stringify(old), map);
  assert.equal(loaded.bottles.length, THROW.inTown);
  run({ town: loaded, map }, { dx: 1 }, 1);
  assert.ok(Number.isFinite(loaded.zombies[0].lit));
});
