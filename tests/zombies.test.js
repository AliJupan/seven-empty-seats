import test from 'node:test';
import assert from 'node:assert/strict';
import { DOOR, GRAB, MOVE, SURVIVORS, TILE, ZOMBIE } from '../src/config.js';
import { setDoor } from '../src/doors.js';
import { applyLayout } from '../src/layout.js';
import { createMap } from '../src/map.js';
import { createPlayer } from '../src/player.js';
import { updateTown } from '../src/rules.js';
import { createTown } from '../src/state.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false };

// A town with only the zombies a test asks for, at tile positions.
function setup(who, [px, py], zombies = [], seed = 5) {
  const map = createMap();
  const town = createTown(seed, map);
  setDoor(map, town.doors.find((d) => d.id === 'gas'), 'closed');
  const [model] = town.zombies;
  town.player = createPlayer(who, { x: px * TILE, y: py * TILE });
  town.zombies = zombies.map(([x, y], i) => ({ ...model, id: i + 1, x: x * TILE, y: y * TILE, turn: 99, pace: 1 }));
  return { map, town };
}

function run({ map, town }, intent, seconds, each = () => {}) {
  const events = [];
  for (let i = 0; i < seconds * 60; i++) {
    const now = typeof intent === 'function' ? intent(i) : intent;
    events.push(...updateTown(town, map, { ...STAND, ...now }, 1 / 60));
    each();
  }
  return events;
}
const door = (game, id) => game.town.doors.find((d) => d.id === id);

test('every area gets its zombies, none near the school gate', () => {
  for (let seed = 1; seed < 20; seed++) {
    const map = createMap();
    const { zombies } = createTown(seed, map);
    assert.equal(zombies.length, Object.values(ZOMBIE.counts).reduce((a, b) => a + b));
    for (const z of zombies) assert.ok(Math.hypot(z.x - map.start.x, z.y - map.start.y) >= ZOMBIE.safeStart);
  }
});

test('the same seed and moves always give the same night, also after loading', () => {
  const a = { map: createMap() };
  a.town = createTown(9, a.map);
  run(a, { dx: 1, run: true }, 3);
  const b = { map: createMap(), town: JSON.parse(JSON.stringify(a.town)) };
  assert.deepEqual(b.town, a.town);
  applyLayout(b.town, b.map);
  run(a, { dy: -1 }, 3);
  run(b, { dy: -1 }, 3);
  assert.deepEqual(a.town, b.town);
});

test('zombies come to a run but not to sneaking', () => {
  const loud = setup('dani', [45, 42], [[53, 42]]);
  run(loud, { dx: 1, run: true }, 0.2);
  assert.equal(loud.town.zombies[0].state, 'hunt');
  const quiet = setup('dani', [45, 42], [[53, 42]]);
  run(quiet, { dx: 1, sneak: true }, 1);
  assert.equal(quiet.town.zombies[0].state, 'idle');
});

test('a loud run past the market pulls four or five zombies', () => {
  let pulled = 0;
  const seeds = 30;
  for (let seed = 1; seed <= seeds; seed++) {
    const game = { map: createMap() };
    game.town = createTown(seed, game.map);
    game.town.zombies = game.town.zombies.filter((z) => z.y < 40 * TILE && z.x < 75 * TILE && z.x > 38 * TILE);
    game.town.player = createPlayer('dani', { x: 38 * TILE, y: 41.5 * TILE });
    const seen = new Set();
    run(game, { dx: 1, run: true }, 6, () => {
      for (const z of game.town.zombies) if (z.state !== 'idle') seen.add(z.id);
    });
    pulled += seen.size / seeds;
  }
  assert.ok(pulled > 3.5 && pulled < 6.5, `pulled ${pulled}`);
});

test('a zombie finds its way around walls to a sound', () => {
  const game = setup('dani', [46, 21], [[66, 21]]); // the market hall is between
  Object.assign(game.town.zombies[0], { state: 'hunt', targetX: 46 * TILE, targetY: 21 * TILE });
  let closest = Infinity;
  run(game, {}, 14, () => { closest = Math.min(closest, game.town.zombies[0].x); });
  assert.ok(closest < 48 * TILE, `${closest / TILE}`);
});

test('walking does not shake off a hunting zombie, but everyone can outrun one', () => {
  const fastest = ZOMBIE.huntSpeed * (1 + ZOMBIE.speedSpread);
  for (const [id, who] of Object.entries(SURVIVORS)) {
    assert.ok(MOVE.walk.speed * who.speed <= ZOMBIE.huntSpeed * 1.01, `${id} walking`);
    assert.ok(MOVE.run.speed * who.speed > fastest, `${id} running`);
    if (id !== 'dani') assert.ok(MOVE.run.speed * who.speed * who.heavySpeed > fastest, `${id} running with the fuel can`);
  }
});

test('a shut door holds a zombie for a while, then breaks for good', () => {
  const game = setup('dani', [58, 63], [[50, 63]]);
  Object.assign(game.town.zombies[0], { state: 'hunt', targetX: 58 * TILE, targetY: 63 * TILE });
  run(game, {}, 4);
  assert.equal(door(game, 'gas').state, 'closed');
  assert.ok(door(game, 'gas').strength < DOOR.strength);
  run(game, {}, 9);
  assert.equal(door(game, 'gas').state, 'broken');
});

test('a grab gives a warning first, and running away beats it', () => {
  const game = setup('dani', [45, 42], [[45.8, 42]]);
  const events = run(game, { dx: -1, run: true }, 2);
  assert.ok(!events.some((e) => e.type === 'grab'));
  const slow = setup('dani', [45, 42], [[45.7, 42]]);
  const types = run(slow, {}, 1).map((e) => e.type);
  assert.ok(types.indexOf('lunge') >= 0 && types.indexOf('lunge') < types.indexOf('grab'));
});

test('Boris and Dani can shove free, Teo cannot', () => {
  const clicks = (i) => ({ shove: i > 30 && i % 9 === 0 }); // under 7 a second
  for (const who of ['boris', 'dani', 'teo']) {
    const game = setup(who, [45, 42], [[45.7, 42]]);
    // Wait for the grab without shoving it away first
    while (!game.town.player.grab) run(game, {}, 0.05);
    run(game, clicks, GRAB.time + 0.1);
    assert.equal(Boolean(game.town.player.bitten), who === 'teo', who);
  }
});

test('failing to shove free counts as a bite', () => {
  const game = setup('dani', [45, 42], [[45.7, 42]]);
  const events = run(game, {}, 3.2);
  assert.equal(events.filter((e) => e.type === 'bite').length, 1);
  assert.ok(game.town.player.bitten);
});

test('Boris shoves a whole group, Teo only one', () => {
  const group = [[46, 41.3], [46.1, 42], [46, 42.7]];
  const downed = (who) => {
    const game = setup(who, [45, 42], group);
    run(game, (i) => ({ shove: i === 0 }), 0.1);
    return game.town.zombies.filter((z) => z.state === 'down').length;
  };
  assert.equal(downed('boris'), 3);
  assert.equal(downed('dani'), 2);
  assert.equal(downed('teo'), 1);
});

test('Teo picks a lock silently, the others smash it loudly', () => {
  const teo = setup('teo', [99, 35.6]);
  const quiet = run(teo, { use: true }, SURVIVORS.teo.locks.time + 0.1);
  assert.equal(door(teo, 'flats').state, 'closed');
  assert.ok(!quiet.some((e) => e.type === 'noise' && e.source !== 'machine'));
  for (const who of ['boris', 'dani']) {
    const game = setup(who, [99, 35.6]);
    const loud = run(game, { use: true }, 3);
    assert.equal(door(game, 'flats').state, 'broken');
    assert.ok(loud.some((e) => e.range === DOOR.smashNoise));
  }
});

test('doors open and close, but not on someone standing in them', () => {
  const press = (i) => ({ usePressed: i === 0 });
  const game = setup('dani', [51, 63]);
  run(game, press, 0.05);
  assert.equal(door(game, 'gas').state, 'open');
  run(game, press, 0.05);
  assert.equal(door(game, 'gas').state, 'closed');
  run(game, press, 0.05);
  game.town.player.x = 52.5 * TILE;
  run(game, press, 0.05);
  assert.equal(door(game, 'gas').state, 'open');
});

test('no body ever ends up inside a wall', () => {
  const game = { map: createMap() };
  game.town = createTown(3, game.map);
  game.town.player = createPlayer('boris', { x: 45 * TILE, y: 31.5 * TILE });
  run(game, (i) => ({ dx: Math.sign(Math.sin(i / 90)), dy: Math.sign(Math.cos(i / 130)), run: true, shove: i % 60 === 0 }), 60, () => {
    for (const body of [game.town.player, ...game.town.zombies]) {
      assert.ok(Number.isFinite(body.x + body.y));
      const thing = game.map.things[Math.floor(body.y / TILE) * game.map.width + Math.floor(body.x / TILE)];
      assert.ok(['none', 'door'].includes(thing), thing);
    }
  });
});
