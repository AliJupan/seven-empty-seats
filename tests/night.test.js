import test from 'node:test';
import assert from 'node:assert/strict';
import { NIGHT, PARTS, SEARCH, SURVIVORS, TILE } from '../src/config.js';
import { createMap } from '../src/map.js';
import { canGo, nextNight, startNight, stayIn, timeLeft } from '../src/night.js';
import { carriedPart } from '../src/parts.js';
import { updateTown } from '../src/rules.js';
import { createTown } from '../src/state.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false };

function begin(who = 'dani', seed = 4) {
  const map = createMap();
  const town = createTown(seed, map);
  assert.ok(startNight(town, map, who));
  return { map, town };
}

function run({ map, town }, intent, seconds) {
  const events = [];
  for (let i = 0; i < seconds * 60 && town.phase === 'night'; i++) {
    events.push(...updateTown(town, map, { ...STAND, ...(typeof intent === 'function' ? intent(i) : intent) }, 1 / 60));
  }
  return events;
}
const press = (key) => (i) => ({ [key]: i === 0 });

function goTo(game, x, y) {
  Object.assign(game.town.player, { x, y, moving: false });
}
function hush(game) {
  game.town.zombies = game.town.zombies.filter((z) => z.was);
}
// Stands next to a part's hiding spot and searches it.
function fetchPart(game, part) {
  const { map, town } = game;
  const [tx, ty] = [Math.floor(part.x / TILE), Math.floor(part.y / TILE)];
  const [sx, sy] = [[0, 1], [0, -1], [1, 0], [-1, 0]].map(([dx, dy]) => [tx + dx, ty + dy])
    .find(([x, y]) => map.things[y * map.width + x] === 'none');
  goTo(game, (sx + 0.5) * TILE, (sy + 0.5) * TILE);
  run(game, { use: true }, SEARCH.time + 0.1);
  assert.equal(carriedPart(town), part);
}
const goHome = (game) => {
  goTo(game, game.map.start.x, 49.4 * TILE);
  run(game, { use: true }, NIGHT.gateTime + 0.1);
};

test('the five parts are hidden in five different places, one of them heavy', () => {
  const layouts = new Set();
  const place = (p) => p.spot.split('-')[0];
  for (let seed = 1; seed < 60; seed++) {
    const { parts } = createTown(seed, createMap());
    assert.equal(new Set(parts.map(place)).size, 5);
    assert.equal(parts.filter((p) => PARTS[p.id].heavy).length, 1);
    layouts.add(place(parts.find((p) => PARTS[p.id].heavy)));
  }
  assert.equal(layouts.size, 5);
});

test('once every part is home, the last night begins', () => {
  const game = begin('boris');
  const { town, map } = game;
  hush(game);
  for (const part of town.parts.slice(2)) part.where = 'home';
  fetchPart(game, town.parts[0]);
  goHome(game);
  assert.equal(town.phase, 'report');
  assert.deepEqual(town.report, { survivor: 'boris', outcome: 'home', part: town.parts[0].id, delivered: null, scenes: [] });
  nextNight(town);
  assert.equal(town.night, 2);
  assert.ok(!canGo(town, 'boris') && canGo(town, 'teo'));
  assert.equal(startNight(town, map, 'boris'), false);
  startNight(town, map, 'teo');
  fetchPart(game, town.parts[1]);
  goHome(game);
  nextNight(town);
  assert.equal(town.result, null);
  assert.equal(town.phase, 'choose');
  assert.ok(town.escape && canGo(town, 'boris') && canGo(town, 'dani'), 'anyone alive can start the bus');
});

test('the game is lost once the parts can no longer all come home', () => {
  const game = begin('boris');
  hush(game);
  game.town.bonds.peace = 'made'; // no scene in the morning
  goHome(game);
  nextNight(game.town);
  for (let night = 2; night <= NIGHT.count - 5; night++) {
    assert.deepEqual([game.town.phase, game.town.night], ['choose', night]);
    stayIn(game.town);
  }
  assert.equal(game.town.phase, 'choose');
  stayIn(game.town);
  assert.deepEqual([game.town.phase, game.town.result], ['over', 'lost']);
});

test('after a trip someone rests for three nights, or four without Mr. Petrov', () => {
  const ready = (lost) => {
    const game = begin('dani');
    game.town.bonds.peace = 'made';
    for (const id of lost) game.town.survivors[id].status = 'turned';
    for (const part of game.town.parts.slice(1)) part.where = 'home';
    goHome(game);
    nextNight(game.town);
    for (let nights = 0; ; nights++) {
      if (canGo(game.town, 'dani')) return nights;
      assert.ok(nights < 9);
      stayIn(game.town);
    }
  };
  assert.equal(ready([]), 3);
  assert.equal(ready(['petrov']), 4);
});

test('caught by sunrise: they turn and keep the part, and two shoves get it back', () => {
  const game = begin('dani');
  const { town, map } = game;
  hush(game);
  const [part] = town.parts;
  fetchPart(game, part);
  town.time = NIGHT.length - 0.5;
  run(game, {}, 1);
  assert.equal(town.report.outcome, 'sunrise');
  assert.equal(town.survivors.dani.status, 'turned');
  const old = town.zombies.find((z) => z.was === 'dani');
  assert.deepEqual([part.where, part.by], ['zombie', old.id]);
  nextNight(town);
  startNight(town, map, 'boris');
  goTo(game, old.x - 40, old.y);
  run(game, press('shove'), 0.95);
  assert.equal(part.where, 'zombie');
  goTo(game, old.x - 40, old.y);
  run(game, press('shove'), 0.1);
  assert.equal(part.where, 'ground');
  goTo(game, part.x, part.y);
  run(game, press('usePressed'), 0.05);
  assert.equal(carriedPart(town), part);
});

test('a dropped part stays where it is, also the next night', () => {
  const game = begin('teo');
  const { town, map } = game;
  hush(game);
  const [part] = town.parts;
  fetchPart(game, part);
  goTo(game, 45 * TILE, 42 * TILE);
  run(game, press('drop'), 0.1);
  goHome(game);
  assert.equal(town.report.part, null);
  nextNight(town);
  startNight(town, map, 'boris');
  assert.deepEqual([part.where, part.x, part.y], ['ground', 45 * TILE, 42 * TILE]);
});

test('only one part is carried at a time', () => {
  const game = begin('teo');
  hush(game);
  const [one, two] = game.town.parts;
  fetchPart(game, one);
  Object.assign(two, { where: 'ground', x: 45 * TILE, y: 42 * TILE });
  goTo(game, two.x, two.y);
  run(game, press('usePressed'), 0.1);
  assert.equal(carriedPart(game.town), one);
  assert.equal(two.where, 'ground');
});

test('an empty spot is only searched once, and stays searched', () => {
  const game = begin('teo');
  const { town, map } = game;
  hush(game);
  const place = map.places.find((p) => p.id === 'market');
  const spot = town.spots.find((id) => id.startsWith(place.id) && !town.parts.some((p) => p.spot === id));
  town.finds = {};
  const [x, y] = place.spots[Number(spot.split('-')[1])];
  const [sx, sy] = [[0, 1], [0, -1], [1, 0], [-1, 0]].map(([dx, dy]) => [x + dx, y + dy])
    .find(([tx, ty]) => map.things[ty * map.width + tx] === 'none');
  goTo(game, (sx + 0.5) * TILE, (sy + 0.5) * TILE);
  const events = run(game, { use: true }, 8);
  assert.equal(events.filter((e) => e.type === 'nothing').length, 1);
  assert.deepEqual(town.searched, [spot]);
});

test('the heavy part slows Dani far more than Boris', () => {
  const distance = (who, loaded) => {
    const game = begin(who);
    hush(game);
    if (loaded) game.town.parts.find((p) => PARTS[p.id].heavy).where = 'carried';
    goTo(game, 45 * TILE, 42 * TILE);
    run(game, { dx: 1 }, 1);
    return game.town.player.x - 45 * TILE;
  };
  const share = (who) => distance(who, true) / distance(who, false);
  assert.ok(share('dani') < share('teo') && share('teo') < share('boris'));
});

test('every night starts calm, with nothing waiting at the gate', () => {
  const game = begin('boris');
  const { town, map } = game;
  goHome(game);
  town.zombies.forEach((z, i) => Object.assign(z, { x: map.start.x + (i % 8) * 30, y: (43 + Math.floor(i / 8)) * TILE, state: 'hunt' }));
  nextNight(town);
  startNight(town, map, 'ana');
  for (const z of town.zombies) {
    assert.equal(z.state, 'idle');
    assert.ok(!(z.x > 8 * TILE && z.x < 35 * TILE && z.y > 50 * TILE), 'not in the school yard');
    assert.ok(Math.hypot(z.x - map.start.x, z.y - map.start.y) >= NIGHT.clearGate);
  }
  assert.equal(timeLeft(town), NIGHT.length);
});

test('there is time to walk to the farthest place and back', () => {
  const tiles = 2 * (Math.abs(122 - 21) + Math.abs(49 - 12));
  for (const who of Object.values(SURVIVORS)) {
    assert.ok((tiles * TILE) / (85 * who.speed) < NIGHT.length * 0.6);
  }
});

test('the town can be saved in every phase', () => {
  const game = begin('dani');
  const check = () => assert.deepEqual(JSON.parse(JSON.stringify(game.town)), game.town);
  hush(game);
  fetchPart(game, game.town.parts[0]);
  check();
  goHome(game);
  check();
  nextNight(game.town);
  check();
});
