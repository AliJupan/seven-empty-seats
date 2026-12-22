import test from 'node:test';
import assert from 'node:assert/strict';
import { BITE, FINDS, GRAB, GUARD, GUN, SENSE, SURVIVORS, TILE, TURNED } from '../src/config.js';
import { bite, clockSpeed, turn } from '../src/bite.js';
import { createMap } from '../src/map.js';
import { startNight } from '../src/night.js';
import { givePartToZombie } from '../src/parts.js';
import { updateTown } from '../src/rules.js';
import { fromText, toText } from '../src/save.js';
import { createTown } from '../src/state.js';
import { createZombie } from '../src/zombies.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false };

// On the main street. zombies: [gap in pixels to the right, who it was]
function begin(who, zombies = []) {
  const map = createMap();
  const town = createTown(4, map);
  startNight(town, map, who);
  Object.assign(town.player, { x: 48 * TILE, y: 42 * TILE, light: false });
  town.bottles = [];
  town.zombies = [];
  for (const [right, was = null] of zombies) {
    town.zombies.push({ ...createZombie(town, town.player.x + right, town.player.y, was), turn: 99, walking: false, angle: 0 });
  }
  return { map, town };
}
function run({ map, town }, intent, seconds) {
  const events = [];
  for (let i = 0; i < Math.round(seconds * 60) && town.phase === 'night'; i++) {
    events.push(...updateTown(town, map, { ...STAND, ...(typeof intent === 'function' ? intent(i) : intent) }, 1 / 60));
  }
  return events;
}
const once = (key) => (i) => ({ [key]: i === 0 });

test('Elena shoots the nearest zombie in line, loudly, three times', () => {
  const game = begin('elena', [[200], [120]]);
  const events = run(game, once('shoot'), 0.1);
  assert.deepEqual(game.town.zombies.map((z) => z.state === 'down'), [false, true]);
  assert.equal(events.find((e) => e.source === 'gun').range, GUN.noise);
  for (let i = 0; i < 5; i++) run(game, once('shoot'), 1);
  assert.equal(game.town.player.bullets, 0);
  const dani = begin('dani', [[120]]);
  run(dani, once('shoot'), 0.1);
  assert.equal(dani.town.zombies[0].state, 'idle', 'nobody else has a gun');
});

test('a bullet frees Elena from a grab, and makes an old self drop its part', () => {
  const game = begin('elena', [[24, 'boris']]);
  const [old] = game.town.zombies;
  givePartToZombie(game.town.parts[0], old);
  for (let i = 0; i < 120 && !game.town.player.grab; i++) run(game, {}, 1 / 60);
  assert.ok(game.town.player.grab);
  run(game, once('shoot'), 0.05);
  assert.equal(game.town.player.grab, null);
  assert.equal(game.town.parts[0].where, 'ground');
  assert.equal(old.state, 'down');
});

test('Viktor takes a lock apart instead of smashing it', () => {
  const game = begin('viktor');
  Object.assign(game.town.player, { x: 99 * TILE, y: 35.6 * TILE });
  const events = run(game, { use: true }, SURVIVORS.viktor.locks.time + 0.1);
  assert.equal(game.town.doors.find((d) => d.id === 'flats').state, 'closed');
  assert.deepEqual(events.filter((e) => e.source === 'smash').map((e) => e.range), [SURVIVORS.viktor.locks.noise], 'heard once');
});

test('Mira has a bandage of her own, worth more', () => {
  const game = begin('mira');
  bite(game.town, []);
  run(game, once('bandage'), 0.05);
  assert.ok(game.town.player.bitten.left > BITE.time + FINDS.bandageTime + 40);
});

test('Mr. Petrov never panics, and has longer to break free', () => {
  const game = begin('petrov', [[24]]);
  Object.assign(game.town.player, { mode: 'run', moving: true });
  assert.equal(clockSpeed(game.town.player), 1);
  for (let i = 0; i < 120 && !game.town.player.grab; i++) run(game, {}, 1 / 60);
  assert.ok(game.town.player.grab.left > GRAB.time + 0.5);
  assert.equal(clockSpeed(game.town.player), 1);
});

test('old Mira needs three shoves, the others two', () => {
  const shoves = (was) => {
    const game = begin('boris', [[40, was]]);
    const [old] = game.town.zombies;
    for (let i = 1; i < 6; i++) {
      Object.assign(old, { x: game.town.player.x + 40, y: game.town.player.y });
      run(game, once('shove'), 0.1);
      if (old.state === 'down') return i;
      game.town.player.shoveWait = 0;
    }
    return Infinity;
  };
  assert.equal(shoves('mira'), 3);
  for (const id of Object.keys(SURVIVORS)) if (id !== 'mira') assert.equal(shoves(id), 2, id);
});

test('old Petrov calls the others while he hunts', () => {
  const called = (was) => {
    const game = begin('dani', [[200, was], [-300]]);
    Object.assign(game.town.zombies[0], { state: 'hunt', targetX: 48 * TILE, targetY: 42 * TILE });
    run(game, {}, 0.1);
    assert.equal(game.town.zombies[0].targetX, 48 * TILE, 'keeps going after the player');
    return game.town.zombies[1].state === 'hunt';
  };
  assert.ok(called('petrov'));
  assert.ok(!called('viktor'));
});

test('old Ana feels someone sneak past, but not someone standing still', () => {
  const found = (was, moving) => {
    const game = begin('teo', [[160, was]]);
    const events = run(game, (i) => (moving ? { dy: i % 60 < 30 ? 1 : -1, sneak: true } : {}), SENSE.time + 0.5);
    if (was === 'ana' && moving) assert.ok(events.findIndex((e) => e.type === 'stir') < events.findIndex((e) => e.type === 'alert'));
    return game.town.zombies[0].state === 'hunt';
  };
  assert.ok(found('ana', true));
  assert.ok(!found('ana', false));
  assert.ok(!found('mira', true));
});

test('as a zombie, Viktor breaks a roadblock for good', () => {
  const strike = (who) => {
    const game = begin(who);
    const { town, map } = game;
    const block = map.blocks.find((b) => b.id === town.blocks[0]);
    Object.assign(town.player, { x: (block.x + 0.5) * TILE - (block.h > 1 ? 32 : 0), y: (block.y + 0.5) * TILE - (block.h > 1 ? 0 : 32) });
    turn(town, [], false);
    town.player.turned.waking = 0;
    run(game, once('shove'), 0.05);
    return [town.gaps.length, map.things[block.y * map.width + block.x]];
  };
  assert.equal(strike('viktor')[0], 1);
  assert.notEqual(strike('viktor')[1], 'low');
  assert.deepEqual(strike('boris'), [0, 'low']);
});

test('as zombies, Elena shrugs off bullets and Mira lasts longer', () => {
  const lost = (who) => {
    const game = begin(who);
    turn(game.town, [], false);
    game.town.player.turned.waking = 0;
    Object.assign(game.town.player, { x: 21 * TILE, y: 47 * TILE });
    const before = game.town.player.turned.left;
    const events = run(game, {}, GUARD.reload + GUARD.aim + 0.1);
    assert.ok(events.some((e) => e.type === 'shot' && e.hit), who);
    return before - game.town.player.turned.left;
  };
  assert.ok(lost('elena') < GUARD.cost / 2 && lost('ana') > GUARD.cost);
  const mira = begin('mira');
  turn(mira.town, [], false);
  assert.ok(mira.town.player.turned.left > TURNED.time);
});

test('a saved game from when there were three people gets the others', () => {
  const { map, town } = begin('teo');
  const old = JSON.parse(toText(town));
  for (const id of Object.keys(old.survivors)) if (!['boris', 'dani', 'teo'].includes(id)) delete old.survivors[id];
  delete old.gaps;
  delete old.player.bullets;
  delete old.guard.covered;
  const loaded = fromText(JSON.stringify(old), map);
  assert.deepEqual(Object.keys(loaded.survivors), Object.keys(SURVIVORS));
  assert.equal(loaded.survivors.ana.status, 'home');
  run({ map, town: loaded }, {}, 1);
  assert.equal(loaded.phase, 'night');
});
