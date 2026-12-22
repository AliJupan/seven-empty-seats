import test from 'node:test';
import assert from 'node:assert/strict';
import { NIGHT, TILE, TRACKS, WEATHER } from '../src/config.js';
import { GROUND, canPass, createMap } from '../src/map.js';
import { startNight } from '../src/night.js';
import { makeNoise } from '../src/noise.js';
import { updateTown } from '../src/rules.js';
import { fromText, toText } from '../src/save.js';
import { skyName, SKY_TEXT } from '../src/sky.js';
import { createTown } from '../src/state.js';
import { freshPrint } from '../src/tracks.js';
import { createZombie } from '../src/zombies.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false };

// A night with the weather we want
function begin(kind, who = 'dani', change = () => {}) {
  const map = createMap();
  let seed = 1;
  while (skyName({ seed, night: 2 }) !== kind) seed++;
  const town = createTown(seed, map);
  town.night = 2;
  change(town);
  startNight(town, map, who);
  return { map, town };
}
function run({ map, town }, intent, seconds) {
  const events = [];
  for (let i = 0; i < seconds * 60 && town.phase === 'night'; i++) events.push(...updateTown(town, map, { ...STAND, ...intent }, 1 / 60));
  return events;
}
// The left end of a long open strip of one kind of ground
function strip(map, kind, length = 12) {
  for (let y = 3; y < map.height - 3; y++) {
    for (let x = 3; x < map.width - length - 3; x++) {
      let free = true;
      for (let i = 0; free && i < length; i++) {
        for (const dy of [-1, 0, 1]) free &&= map.ground[(y + dy) * map.width + x + i] === kind && canPass(map, x + i, y + dy);
      }
      if (free) return { x: (x + 0.5) * TILE, y: (y + 0.5) * TILE };
    }
  }
  throw new Error('no open ground');
}

test('the weather is fixed for each night, and gets worse', () => {
  const count = (night, kind) => Array.from({ length: 2000 }, (_, seed) => skyName({ seed, night })).filter((k) => k === kind).length / 2000;
  assert.equal(count(1, 'snow'), 1);
  assert.ok(Math.abs(count(2, 'blizzard') - 0.2) < 0.05 && Math.abs(count(8, 'blizzard') - 0.5) < 0.05);
  assert.ok(count(8, 'clear') < count(2, 'clear') && count(NIGHT.pass, 'clear') > 0);
  for (const kind of Object.keys(SKY_TEXT)) assert.ok(WEATHER[kind]);
});

test('a blizzard muffles noise and a clear night carries it, but not the bell', () => {
  const range = (kind, source) => {
    const events = [];
    makeNoise(begin(kind).town, events, 100, 100, 100, source);
    return Math.round(events[0].range);
  };
  assert.deepEqual([range('blizzard', 'step'), range('snow', 'step'), range('clear', 'step')], [70, 100, 115]);
  assert.equal(range('blizzard', 'bell'), 100);
});

test('footprints: outdoors only, and gone fast in a blizzard', () => {
  const walked = (kind, wait) => {
    const game = begin(kind);
    game.town.zombies = [];
    game.town.prints = [];
    Object.assign(game.town.player, strip(game.map, GROUND.SNOW));
    run(game, { dx: 1 }, 3);
    const made = game.town.prints.length;
    run(game, {}, wait);
    return [made, game.town.prints.length];
  };
  const [made, left] = walked('snow', 20);
  assert.ok(made > 8 && left === made);
  assert.equal(walked('blizzard', 20)[1], 0);
  const game = begin('snow');
  game.town.zombies = [];
  game.town.prints = [];
  Object.assign(game.town.player, strip(game.map, GROUND.FLOOR, 4));
  run(game, { dx: 1 }, 1);
  assert.equal(game.town.prints.length, 0);
});

test('a searching zombie follows prints through deep snow, but not along a street', () => {
  const follow = (ground, state) => {
    const game = begin('snow');
    const { town, map } = game;
    town.zombies = [];
    town.prints = [];
    const at = strip(map, ground);
    Object.assign(town.player, at);
    run(game, { dx: 1, sneak: true }, 7);
    town.zombies = [{ ...createZombie(town, at.x, at.y), state, timer: 5 }];
    const events = run(game, {}, 5);
    return [events.some((e) => e.type === 'track'), town.zombies[0].x - at.x];
  };
  const [tracked, moved] = follow(GROUND.SNOW, 'look');
  assert.ok(tracked && moved > 120, `moved ${moved}`);
  assert.equal(follow(GROUND.ROAD, 'look')[0], false);
  assert.equal(follow(GROUND.SNOW, 'idle')[0], false, 'a calm one doesn\'t care');
});

test('sneaking keeps ahead of a zombie on your trail, and prints go cold', () => {
  assert.ok(TRACKS.speed < 45 && TRACKS.fresh < WEATHER.snow.tracks);
  const { town } = begin('snow');
  town.time = 100;
  town.prints = [{ x: 0, y: 0, at: 100 - TRACKS.fresh - 1, deep: true, who: null }];
  assert.equal(freshPrint(town, 0, 0, 0), null);
  town.prints[0].at = 90;
  assert.ok(freshPrint(town, 0, 0, 0) && !freshPrint(town, 0, 0, 90));
});

test('an old self leaves a trail to where it is, except in a blizzard', () => {
  const trail = (kind) => {
    const game = begin(kind, 'dani', (town) => {
      town.survivors.boris.status = 'turned';
      town.zombies.push({ ...createZombie(town, 80 * TILE, 42 * TILE, 'boris'), id: 999 });
    });
    return game.town.prints.filter((p) => p.who === 'boris').length;
  };
  assert.ok(trail('snow') > 5);
  assert.equal(trail('blizzard'), 0);
});

test('footprints survive saving, and older saves have none', () => {
  const game = begin('snow');
  Object.assign(game.town.player, strip(game.map, GROUND.SNOW));
  run(game, { dx: 1, sneak: true }, 2);
  assert.ok(game.town.prints.length > 0);
  assert.deepEqual(fromText(toText(game.town), createMap()).prints, game.town.prints);
  const old = JSON.parse(toText(game.town));
  delete old.prints;
  assert.deepEqual(fromText(JSON.stringify(old), createMap()).prints, []);
});
