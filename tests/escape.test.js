import test from 'node:test';
import assert from 'node:assert/strict';
import { ESCAPE, NIGHT, SURVIVORS, TILE } from '../src/config.js';
import { bite, turn } from '../src/bite.js';
import { bashDoor } from '../src/doors.js';
import { alive, gateDoor } from '../src/escape.js';
import { findTarget } from '../src/interact.js';
import { createMap } from '../src/map.js';
import { canGo, nextNight, startNight } from '../src/night.js';
import { updateTown } from '../src/rules.js';
import { fromText, toText } from '../src/save.js';
import { createTown } from '../src/state.js';
import { createZombie } from '../src/zombies.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false };
const AT_BUS = { x: 29.4 * TILE, y: 57 * TILE };
const AT_GATE = { x: 21 * TILE, y: 51.5 * TILE };

function begin(who = 'boris', { lost = [], zombies = false, seed = 4 } = {}) {
  const map = createMap();
  const town = createTown(seed, map);
  for (const part of town.parts) part.where = 'home';
  for (const id of lost) town.survivors[id].status = 'turned';
  town.phase = 'report';
  nextNight(town);
  assert.equal(town.phase, 'choose');
  assert.ok(startNight(town, map, who));
  if (!zombies) town.zombies = [];
  return { map, town };
}
function run({ map, town }, intent, seconds) {
  const events = [];
  for (let i = 0; i < seconds * 60 && town.phase === 'night'; i++) events.push(...updateTown(town, map, { ...STAND, ...intent }, 1 / 60));
  return events;
}
const go = (game, place) => Object.assign(game.town.player, place, { moving: false });
// Does everything at the bus until it can leave.
function warmUp(game) {
  go(game, AT_BUS);
  return run(game, { use: true }, ESCAPE.warmTime + 45);
}

test('fitting, starting, three stalls, then everyone drives out', () => {
  const game = begin();
  game.town.bonds.peace = 'made';
  const events = warmUp(game);
  assert.deepEqual(events.filter((e) => e.type === 'fitted').length, 5);
  assert.deepEqual(events.filter((e) => e.type === 'engine').map((e) => e.state),
    ['start', ...ESCAPE.stallsAt.flatMap(() => ['stalled', 'restart']), 'ready']);
  assert.equal(game.town.phase, 'over');
  assert.equal(game.town.result, 'won');
  assert.equal(alive(game.town).length, Object.keys(SURVIVORS).length);
});

test('a stalled engine stays cold until someone starts it again', () => {
  const game = begin();
  Object.assign(game.town.escape, { fitted: 5, engine: 'running', warm: ESCAPE.stallsAt[0] - 0.1 });
  run(game, {}, 5);
  assert.equal(game.town.escape.engine, 'stalled');
  assert.ok(game.town.escape.warm < ESCAPE.stallsAt[0] + 0.1);
});

test('the engine is at the front of the bus only', () => {
  const game = begin();
  go(game, { x: 29.4 * TILE, y: 62 * TILE });
  run(game, { use: true }, 10);
  assert.equal(game.town.escape.fitted, 0);
});

test('nothing is in reach on the screens before and after the last night', () => {
  const game = begin('teo');
  for (const phase of ['choose', 'report', 'over']) {
    const town = { ...game.town, phase, doors: [] };
    for (const place of [AT_BUS, AT_GATE]) {
      Object.assign(town.player, place);
      assert.equal(findTarget(town, game.map), null);
    }
  }
});

test('there is no sunrise on the last night', () => {
  const game = begin();
  game.town.time = NIGHT.length - 1;
  run(game, {}, 3);
  assert.equal(game.town.phase, 'night');
});

test('the engine brings zombies through the gate, and only through it', () => {
  const game = begin('dani', { zombies: true });
  Object.assign(game.town.escape, { fitted: 5, engine: 'running' });
  game.town.player.safe = 1e6;
  // How soon depends on the town: in most of them within 70 seconds
  const events = run(game, {}, 100);
  assert.ok(events.some((e) => e.type === 'gate-broken'));
  const inYard = game.town.zombies.filter((z) => z.x > 9 * TILE && z.x < 34 * TILE && z.y > 51 * TILE && z.y < 76 * TILE);
  assert.ok(inYard.length > 10, `${inYard.length}`);
});

test('until the gate breaks, nothing gets through it and nobody is grabbed behind it', () => {
  for (const seed of [1, 2, 3, 5]) {
    const game = begin('elena', { zombies: true, seed });
    const { town, map } = game;
    assert.ok(town.zombies.every((z) => !z.post), 'nothing calls them back from the gate');
    Object.assign(town.escape, { fitted: 5, engine: 'running', stalls: ESCAPE.stallsAt.length });
    go(game, AT_GATE);
    for (let t = 0; t < 60 && gateDoor(town).state === 'closed'; t += 0.1) {
      assert.ok(!run(game, { use: true, angle: -Math.PI / 2 }, 0.1).some((e) => e.type === 'grab'), `seed ${seed}, ${t.toFixed(1)} s`);
      const inside = town.zombies.filter((z) => z.y > map.gate.y * TILE && z.y < 76 * TILE && z.x > 9 * TILE && z.x < 34 * TILE);
      assert.equal(inside.length, 0, `seed ${seed}, ${t.toFixed(1)} s`);
    }
    assert.ok(town.zombies.filter((z) => Math.hypot(z.x - AT_GATE.x, z.y - AT_GATE.y) < 200).length > 5, 'they do come');
  }
});

test('without the engine nothing comes to the yard', () => {
  const game = begin('dani', { zombies: true });
  run(game, {}, 30);
  assert.equal(gateDoor(game.town).strength, ESCAPE.gate);
});

test('leaning on the gate saves it, Boris best', () => {
  const left = (who, use) => {
    const game = begin(who);
    go(game, AT_GATE);
    run(game, { use }, 0.1);
    for (let i = 0; i < 20; i++) bashDoor(game.town, game.map, [], gateDoor(game.town));
    return gateDoor(game.town).strength;
  };
  assert.ok(left('boris', true) > left('dani', true) && left('dani', true) > left('teo', true));
  assert.ok(left('teo', true) > left('teo', false));
});

test('someone who turns is lost, and the next one tries again with the parts fitted', () => {
  const game = begin('teo', { lost: Object.keys(SURVIVORS).filter((id) => !['teo', 'boris'].includes(id)) });
  const { town, map } = game;
  Object.assign(town.escape, { fitted: 5, engine: 'running', warm: 30, stalls: 1 });
  bashDoor(town, map, [], gateDoor(town), 999);
  town.zombies.push({ ...createZombie(town, 25 * TILE, 75 * TILE) });
  turn(town, [], true);
  assert.equal(town.phase, 'report');
  assert.equal(town.report.outcome, 'lost-escape');
  nextNight(town);
  assert.deepEqual([town.phase, canGo(town, 'teo'), canGo(town, 'boris')], ['choose', false, true]);
  startNight(town, map, 'boris');
  assert.deepEqual([town.escape.fitted, town.escape.engine, town.escape.warm], [5, 'off', 0]);
  assert.equal(gateDoor(town).strength, ESCAPE.gate);
  assert.equal(town.doors.filter((d) => d.id === 'gate').length, 1);
  for (const z of town.zombies) assert.ok(z.y < 50 * TILE || z.y > 77 * TILE || z.x < 8 * TILE || z.x > 35 * TILE, 'out of the yard');
  for (const z of town.zombies) assert.ok(Math.hypot(z.x - map.start.x, z.y - map.start.y) >= NIGHT.scatter, 'back in town');
  turn(town, [], true);
  nextNight(town);
  assert.deepEqual([town.phase, town.result], ['over', 'lost']);
});

test('a bitten driver stays behind, but the others get out', () => {
  const drive = (lost) => {
    const game = begin('boris', { lost });
    Object.assign(game.town.escape, { fitted: 5, engine: 'ready' });
    bite(game.town, []);
    go(game, AT_BUS);
    run(game, { use: true }, 2);
    return [game.town.result, alive(game.town).join()];
  };
  const others = Object.keys(SURVIVORS).filter((id) => id !== 'boris');
  assert.deepEqual(drive([]), ['won', others.join()]);
  assert.deepEqual(drive(others), ['lost', '']);
});

test('the snow closes the pass, however many are left', () => {
  const { town, map } = begin('ana');
  const people = Object.keys(SURVIVORS).filter((id) => id !== 'ana');
  town.night = NIGHT.count;
  for (let tries = 1; town.phase !== 'over'; tries++) {
    assert.ok(tries < 9);
    turn(town, [], true);
    nextNight(town);
    if (town.phase === 'choose') startNight(town, map, people.pop());
  }
  assert.equal(town.result, 'lost');
  assert.equal(town.night, NIGHT.pass);
  assert.ok(alive(town).length > 0);
});

test('parts at home with nobody left is lost', () => {
  const map = createMap();
  const town = createTown(4, map);
  for (const part of town.parts) part.where = 'home';
  for (const who of Object.values(town.survivors)) who.status = 'turned';
  town.phase = 'report';
  nextNight(town);
  assert.deepEqual([town.phase, town.result], ['over', 'lost']);
});

test('the last night survives saving, broken gate and all', () => {
  const game = begin();
  Object.assign(game.town.escape, { fitted: 5, engine: 'running', warm: 12 });
  bashDoor(game.town, game.map, [], gateDoor(game.town), 999);
  const map = createMap();
  const town = fromText(toText(game.town), map);
  assert.deepEqual(town, JSON.parse(toText(game.town)));
  assert.equal(map.things[50 * map.width + 20], 'none');
  createTown(5, map);
  assert.equal(map.things[50 * map.width + 20], 'gate', 'a new game has a whole gate');
});
