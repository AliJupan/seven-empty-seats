import test from 'node:test';
import assert from 'node:assert/strict';
import { BITE, DEVICES, NIGHT, SURVIVORS, TILE } from '../src/config.js';
import { bite } from '../src/bite.js';
import { createMap } from '../src/map.js';
import { comeHome, nextNight, startNight } from '../src/night.js';
import { updateTown } from '../src/rules.js';
import { createTown } from '../src/state.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false };

function begin(who, x, y, keep = () => false) {
  const map = createMap();
  const town = createTown(4, map);
  startNight(town, map, who);
  Object.assign(town.player, { x: x * TILE, y: y * TILE, light: false, safe: 1e6 });
  town.zombies = town.zombies.filter(keep);
  return { map, town };
}
function run({ map, town }, intent, seconds) {
  const events = [];
  for (let i = 0; i < seconds * 60 && town.phase === 'night'; i++) events.push(...updateTown(town, map, { ...STAND, ...intent }, 1 / 60));
  return events;
}
const from = (events, source) => events.filter((e) => e.type === 'noise' && e.source === source);
const BELL = [18.5, 10.5];
const POLICE = [102, 63.4];

test('the bell calls the whole town to the church, once a night', () => {
  const game = begin('dani', ...BELL, () => true);
  const far = game.town.zombies.filter((z) => z.x > 60 * TILE);
  run(game, { use: true }, DEVICES.bell.time + 0.2);
  assert.ok(far.every((z) => z.state !== 'idle'));
  const events = run(game, { use: true }, DEVICES.bell.lasts + 10);
  assert.ok(from(events, 'bell').length >= 8 && from(events, 'bell').length <= 11);
});

test('for Mr. Petrov the bell waits until he is gone', () => {
  const game = begin('petrov', ...BELL);
  assert.equal(from(run(game, { use: true }, DEVICES.bell.time + DEVICES.bell.delay - 1), 'bell').length, 0);
  assert.ok(from(run(game, {}, 4), 'bell').length > 0);
});

test('only Elena gets into the police station without the alarm', () => {
  const enter = (who) => {
    const game = begin(who, ...POLICE);
    const events = run(game, { use: true }, 6);
    assert.notEqual(game.town.doors.find((d) => d.id === 'police').state, 'locked', who);
    return from(events, 'alarm').length;
  };
  for (const who of Object.keys(SURVIVORS)) assert.equal(enter(who) === 0, who === 'elena', who);
});

test('the alarm can be torn out, and never rings again', () => {
  const game = begin('teo', ...POLICE);
  run(game, { use: true }, 4);
  assert.equal(game.town.devices.alarm.state, 'ringing');
  Object.assign(game.town.player, { x: 96.6 * TILE, y: 65.5 * TILE });
  run(game, { use: true }, DEVICES.alarm.time + 0.1);
  assert.equal(game.town.devices.alarm.state, 'off');
  assert.equal(from(run(game, {}, 5), 'alarm').length, 0);
});

test('the machines keep the factory restless until Viktor stops them', () => {
  const at = [124.5, 31.3];
  const boris = begin('boris', ...at);
  run(boris, { use: true }, 8);
  assert.ok(boris.town.devices.machines.on);
  assert.ok(from(run(boris, {}, 13), 'machine').length >= 2);
  const viktor = begin('viktor', ...at);
  run(viktor, { use: true }, DEVICES.machines.time + 0.1);
  assert.ok(!viktor.town.devices.machines.on);
  assert.equal(from(run(viktor, {}, 13), 'machine').length, 0);
});

test('Mira finds medicine faster, it helps once, and the rest is kept', () => {
  const time = (who) => {
    const game = begin(who, 83.4, 51.5);
    let seconds = 0;
    while (game.town.player.medicine === 0 && seconds < 20) {
      run(game, { use: true }, 0.5);
      seconds += 0.5;
    }
    return seconds;
  };
  assert.ok(time('mira') < time('ana') / 2);
  const game = begin('ana', 45, 42);
  const { player } = game.town;
  player.medicine = 3;
  bite(game.town, []);
  run(game, { medicine: true }, 0.1);
  assert.ok(player.bitten.left > BITE.time + DEVICES.medicine.adds - 1);
  assert.equal(player.medicine, 2);
  player.bitten = null;
  comeHome(game.town, []);
  assert.equal(game.town.stash.medicine, 2);
});

test('by day zombies drift back to their own part of town', () => {
  const game = begin('dani', 45, 42, () => true);
  for (const z of game.town.zombies) Object.assign(z, { x: 14 * TILE, y: 21 * TILE });
  comeHome(game.town, []);
  nextNight(game.town);
  startNight(game.town, game.map, 'ana');
  for (const z of game.town.zombies) assert.ok(Math.hypot(z.x - z.home.x, z.y - z.home.y) < NIGHT.roam + 300);
});
