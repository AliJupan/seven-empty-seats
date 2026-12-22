import test from 'node:test';
import assert from 'node:assert/strict';
import { BITE, GUARD, NIGHT, TILE, TURNED } from '../src/config.js';
import { bite, turn } from '../src/bite.js';
import { pathField } from '../src/paths.js';
import { createMap } from '../src/map.js';
import { nextNight, startNight } from '../src/night.js';
import { updateTown } from '../src/rules.js';
import { createTown } from '../src/state.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false };

function begin(who = 'dani', { x = 45, y = 42, zombies = 0 } = {}) {
  const map = createMap();
  const town = createTown(4, map);
  startNight(town, map, who);
  Object.assign(town.player, { x: x * TILE, y: y * TILE });
  town.zombies = town.zombies.slice(0, zombies);
  return { map, town };
}
function run({ map, town }, intent, seconds) {
  const events = [];
  for (let i = 0; i < seconds * 60 && town.phase === 'night'; i++) {
    events.push(...updateTown(town, map, { ...STAND, ...(typeof intent === 'function' ? intent(i) : intent) }, 1 / 60));
  }
  return events;
}
const carry = (game) => Object.assign(game.town.parts[1], { where: 'carried' });
const become = (game, killed = false) => {
  turn(game.town, [], killed);
  game.town.player.turned.waking = 0;
};
const count = (events, type) => events.filter((e) => e.type === type).length;

test('a bitten survivor turns after three minutes, sooner if they run', () => {
  const calm = begin();
  bite(calm.town, []);
  run(calm, {}, BITE.time - 1);
  assert.equal(calm.town.player.turned, null);
  run(calm, {}, 1.2);
  assert.ok(calm.town.player.turned.left > TURNED.time - 1);
  const panicked = begin();
  bite(panicked.town, []);
  run(panicked, (i) => ({ dx: i % 240 < 120 ? 1 : -1, run: true }), BITE.time / BITE.runSpeed + 1);
  assert.ok(panicked.town.player.turned);
});

test('sunrise does not end the night for someone bitten', () => {
  const game = begin();
  bite(game.town, []);
  game.town.time = NIGHT.length - 1;
  run(game, {}, 5);
  assert.equal(game.town.phase, 'night');
});

test('one failed grab is a bite, the second kills and gives less time', () => {
  const game = begin('teo', { zombies: 1 });
  const { player, zombies: [zombie] } = game.town;
  const grabbed = () => {
    Object.assign(zombie, { x: player.x + 24, y: player.y, state: 'look', timer: 9 });
    player.safe = 0;
    return run(game, {}, 3);
  };
  assert.equal(count(grabbed(), 'bite'), 1);
  assert.ok(player.bitten && !player.turned);
  const events = grabbed();
  assert.ok(events.some((e) => e.type === 'turned' && e.killed));
  assert.ok(player.turned.left <= TURNED.timeIfKilled);
});

test('a bitten survivor hands over the part, but turns and stays in town without it', () => {
  const game = begin('dani', { x: 21, y: 49.4 });
  const part = carry(game);
  bite(game.town, []);
  run(game, { use: true }, NIGHT.gateTime + 0.1);
  assert.equal(game.town.report.outcome, 'handed');
  assert.equal(part.where, 'home');
  assert.equal(game.town.survivors.dani.status, 'turned');
  assert.equal(game.town.zombies.filter((z) => z.was === 'dani').length, 1);
});

test('a bitten survivor with nothing to hand over is not let in', () => {
  const game = begin('dani', { x: 21, y: 49.4 });
  bite(game.town, []);
  run(game, { use: true }, 3);
  assert.equal(game.town.phase, 'night');
});

test('other zombies ignore you once you have turned', () => {
  const game = begin('boris', { zombies: 1 });
  Object.assign(game.town.zombies[0], { x: 45 * TILE + 26, y: 42 * TILE });
  become(game);
  const events = run(game, {}, 4);
  assert.equal(count(events, 'lunge'), 0);
});

test('when control runs out, the zombie stays with its part', () => {
  const game = begin();
  const part = carry(game);
  become(game);
  run(game, {}, TURNED.time + 0.5);
  const old = game.town.zombies.find((z) => z.was === 'dani');
  assert.equal(game.town.report.outcome, 'lost-control');
  assert.deepEqual([part.where, part.by], ['zombie', old.id]);
  assert.ok(Math.hypot(old.x - 45 * TILE, old.y - 42 * TILE) < 5);
});

test('a zombie can put its part down, and it stays there', () => {
  const game = begin();
  const part = carry(game);
  become(game);
  run(game, (i) => ({ drop: i === 0 }), 0.1);
  run(game, { giveIn: true }, 0.1);
  assert.equal(part.where, 'ground');
  assert.equal(game.town.report.part, null);
});

test('a zombie can deliver its part under fire and go on', () => {
  const game = begin('boris', { x: 21, y: 49.3 });
  const part = carry(game);
  become(game);
  const events = run(game, { use: true }, 6);
  assert.equal(part.where, 'home');
  assert.equal(game.town.phase, 'night');
  assert.ok(events.some((e) => e.type === 'shot' && e.hit));
  assert.ok(game.town.player.turned.left < TURNED.time - 6 - GUARD.cost + 1);
  run(game, { giveIn: true }, 0.1);
  assert.equal(game.town.report.delivered, part.id);
});

test('the guard leaves the living alone, warns before a shot, and can be dodged', () => {
  const alive = begin('dani', { x: 21, y: 46 });
  bite(alive.town, []);
  assert.equal(count(run(alive, {}, 6), 'shot'), 0);
  const game = begin('dani', { x: 21, y: 46 });
  become(game);
  const types = run(game, {}, 5).map((e) => e.type);
  assert.ok(types.includes('aim') && types.indexOf('aim') < types.indexOf('shot'));
  const quick = begin('dani', { x: 21, y: 44 });
  become(quick);
  const events = run(quick, () => {
    const { guard } = quick.town;
    return { dx: guard.aiming && guard.timer < GUARD.steady ? 1 : 0, run: true };
  }, NIGHT.gateTime + 3);
  assert.equal(count(events, 'shot'), 1);
  assert.ok(!events.some((e) => e.type === 'shot' && e.hit));
});

test('each zombie keeps its trait: Boris breaks doors at once, Teo without a sound, Dani sprints', () => {
  const swings = (who, n) => {
    const game = begin(who, { x: 99, y: 35.6 });
    become(game);
    const events = run(game, (i) => ({ shove: i % 60 === 0 }), n - 0.5);
    return { state: game.town.doors.find((d) => d.id === 'flats').state, loud: events.some((e) => e.type === 'noise' && e.source !== 'machine') };
  };
  assert.deepEqual(swings('boris', 1), { state: 'broken', loud: true });
  assert.deepEqual(swings('dani', 3), { state: 'locked', loud: true });
  assert.deepEqual(swings('dani', 4), { state: 'broken', loud: true });
  assert.deepEqual(swings('teo', 4), { state: 'broken', loud: false });
  const distance = (who) => {
    const game = begin(who);
    become(game);
    run(game, { dx: 1, run: true }, 1);
    return game.town.player.walked;
  };
  assert.ok(distance('dani') > distance('boris') * 1.8);
});

test('a loud blow draws other zombies, so they can be led away', () => {
  const game = begin('boris', { zombies: 1 });
  Object.assign(game.town.zombies[0], { x: 50 * TILE, y: 42 * TILE });
  become(game);
  run(game, (i) => ({ shove: i === 0 }), 0.1);
  assert.equal(game.town.zombies[0].state, 'hunt');
});

test('nothing can be done while turning, and the town can still be saved', () => {
  const game = begin();
  carry(game);
  bite(game.town, []);
  turn(game.town, [], false);
  run(game, { dx: 1, shove: true, drop: true }, 1);
  assert.equal(game.town.player.x, 45 * TILE);
  assert.equal(game.town.parts[1].where, 'carried');
  assert.deepEqual(JSON.parse(JSON.stringify(game.town)), game.town);
});

test('the next survivor starts unbitten', () => {
  const game = begin();
  become(game);
  run(game, { giveIn: true }, 0.1);
  nextNight(game.town);
  startNight(game.town, game.map, 'teo');
  assert.equal(game.town.player.bitten, null);
  assert.equal(game.town.player.turned, null);
});

test('a zombie from the far apartments barely makes it home, and one shot can stop it', () => {
  const open = createMap(); // every door open
  const field = pathField(open, 21, 49);
  const steps = field[14 * open.width + 98];
  const seconds = (steps * TILE) / 50;
  assert.ok(seconds < TURNED.time - TURNED.gateTime, `${seconds}`);
  assert.ok(seconds > TURNED.time - TURNED.gateTime - 2 * GUARD.cost, `${seconds}`);
  assert.ok(seconds > TURNED.timeIfKilled);
});
