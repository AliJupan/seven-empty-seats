import test from 'node:test';
import assert from 'node:assert/strict';
import { OLD_SELF, SEARCH, SURVIVORS, THROW, TILE, TRAP } from '../src/config.js';
import { bite } from '../src/bite.js';
import { findTarget } from '../src/interact.js';
import { canPass, createMap } from '../src/map.js';
import { nextNight, startNight } from '../src/night.js';
import { carriedPart } from '../src/parts.js';
import { updateTown } from '../src/rules.js';
import { fromText, toText } from '../src/save.js';
import { createTown } from '../src/state.js';
import { carriedTraps, trapsAtHome, trapsInTown } from '../src/traps.js';
import { createZombie } from '../src/zombies.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false, trap: false };

// Someone alone on the main street
function begin(who = 'dani') {
  const map = createMap();
  const town = createTown(4, map);
  startNight(town, map, who);
  Object.assign(town.player, { x: 42.5 * TILE, y: 42.5 * TILE, light: false });
  town.zombies = [];
  return { map, town };
}
function add({ town }, x, was = null) {
  const zombie = createZombie(town, town.player.x + x, town.player.y, was);
  Object.assign(zombie, { angle: 0, turn: 99, pace: 1 });
  town.zombies.push(zombie);
  return zombie;
}
function run({ map, town }, intent, seconds, until = () => false) {
  const events = [];
  for (let i = 0; i < seconds * 60 && town.phase === 'night' && !until(); i++) {
    events.push(...updateTown(town, map, { ...STAND, ...(typeof intent === 'function' ? intent(i) : intent) }, 1 / 60));
  }
  return events;
}
// Running off behind the trap: it goes to where the last step was heard.
const lure = (game, zombie) => run(game, (i) => ({ dx: i < 50 ? -1 : 0, run: true }), 9, () => zombie.state === 'caught');
const types = (events) => events.map((e) => e.type);
const lay = (game) => run(game, { trap: true }, TRAP.setTime + 0.1);

test('a trap is set by holding the key and standing still, one at a time', () => {
  const game = begin();
  const { town } = game;
  assert.equal(carriedTraps(town).length, TRAP.each);
  town.traps[1].where = 'carried'; // as if picked up on the way
  run(game, { trap: true }, TRAP.setTime - 0.2);
  run(game, { trap: true, dx: 1 }, 0.3);
  assert.equal(trapsInTown(town).length, 0, 'moving starts it over');
  const events = run(game, { trap: true }, TRAP.setTime * 3);
  assert.equal(trapsInTown(town).length, 1, 'the key has to be let go first');
  assert.ok(!types(events).includes('no-room'));
  assert.ok(!events.some((e) => e.type === 'noise' && e.source !== 'machine'), 'it is quiet work');
  run(game, {}, 0.1);
  assert.ok(types(lay(game)).includes('no-room'), 'not on top of the other');
  run(game, { dx: 1 }, 1);
  lay(game);
  assert.equal(trapsInTown(town).length, 2);
  assert.equal(carriedTraps(town).length, 0);
});

test('every old self can be led over a trap, and drops its part there', () => {
  for (const was of Object.keys(OLD_SELF)) {
    const game = begin('mira');
    const { town } = game;
    lay(game);
    const [trap] = trapsInTown(town);
    const old = add(game, 170, was);
    const [part] = town.parts;
    Object.assign(part, { where: 'zombie', by: old.id });
    const events = lure(game, old);
    assert.equal(old.state, 'caught', was);
    assert.ok(!types(events).includes('grab'), was);
    assert.ok(events.some((e) => e.type === 'noise' && e.source === 'snap'));
    assert.equal(part.where, 'ground');
    assert.ok(part.x < trap.x - 15, 'on their side, not under it');

    // It holds while they fetch the part, and a shove doesn't free it.
    run(game, { dx: 1 }, 4, () => Math.abs(old.x - town.player.x) < 32);
    run(game, (i) => ({ shove: i === 0, usePressed: i === 20, use: i === 20 }), 1);
    assert.equal(carriedPart(town), part, was);
    assert.equal(old.state, 'caught');
    assert.equal(town.player.grab, null);
    assert.equal(old.x, trap.x);
    run(game, { dx: -1 }, TRAP.holdsOldSelf);
    assert.notEqual(old.state, 'caught', 'it gets loose in the end');
    assert.equal(trap.holds, null);
    assert.equal(trap.where, 'ground', 'and the trap has to be set again');
  }
});

test('a bottle leads one over a trap, and others hear it snap', () => {
  const game = begin('boris');
  const { town } = game;
  lay(game);
  const zombie = add(game, 200);
  const other = add(game, 300); // too far off for the bottle, but not for the snap
  run(game, { dx: -1, sneak: true }, 1.5);
  const events = run(game, (i) => ({ throwing: i === 0, angle: Math.PI, reach: 120 }), 9, () => zombie.state === 'caught');
  assert.equal(zombie.state, 'caught');
  assert.equal(zombie.timer, TRAP.holds);
  assert.ok(events.some((e) => e.source === 'glass' && e.range === THROW.noise));
  assert.deepEqual([other.state, other.targetX, other.targetY], ['hunt', zombie.x, zombie.y]);
});

test('the living never step into a trap, and can take it along again', () => {
  const game = begin();
  const { town } = game;
  lay(game);
  run(game, { dx: 1 }, 1);
  run(game, { dx: -1 }, 1);
  assert.equal(trapsInTown(town)[0].where, 'set');
  run(game, (i) => ({ usePressed: i === 0 }), 0.1);
  assert.equal(carriedTraps(town).length, TRAP.each);
});

test('unused traps come home, and the others stay where they are', () => {
  const game = begin();
  const { map, town } = game;
  lay(game);
  const { x, y } = trapsInTown(town)[0];
  Object.assign(town.player, { x: map.start.x, y: 49.4 * TILE });
  run(game, { use: true }, 2);
  assert.equal(town.report.outcome, 'home');
  assert.equal(trapsAtHome(town).length, 1);
  const unused = begin();
  Object.assign(unused.town.player, { x: map.start.x, y: 49.4 * TILE });
  run(unused, { use: true }, 2);
  assert.equal(trapsAtHome(unused.town).length, TRAP.count);
  nextNight(town);
  startNight(town, map, 'boris');
  assert.equal(carriedTraps(town).length, 1);
  const [trap] = trapsInTown(town);
  assert.deepEqual([trap.where, trap.x, trap.y], ['set', x, y]);
});

test('whoever turns leaves their trap where it happened, and the next one has another', () => {
  const game = begin();
  const { map, town } = game;
  bite(town, []);
  town.player.bitten.left = 0.05;
  run(game, {}, 0.2);
  const { x, y } = town.player;
  assert.ok(town.player.turned);
  assert.deepEqual(trapsInTown(town), [{ where: 'ground', x, y, holds: null }]);
  assert.equal(trapsAtHome(town).length, TRAP.count - 1);
  run(game, { giveIn: true }, 4);
  nextNight(town);
  startNight(town, map, 'teo');
  assert.equal(carriedTraps(town).length, TRAP.each);
  Object.assign(town.player, { x, y });
  town.zombies = [];
  run(game, (i) => ({ usePressed: i === 0 }), 0.1);
  assert.equal(carriedTraps(town).length, TRAP.count);
});

test('a trap beside the gate is never in the way of going home', () => {
  const game = begin();
  const { map, town } = game;
  Object.assign(town.player, { x: map.start.x, y: 49.4 * TILE });
  lay(game);
  run(game, { use: true, usePressed: true }, 2);
  assert.equal(town.report.outcome, 'home');
});

test('a trap beside a crate is never in the way of searching it', () => {
  const game = begin();
  const { map, town } = game;
  const place = map.places.find((p) => p.id === 'gas');
  const spot = town.spots.find((s) => s.startsWith('gas-'));
  const [tx, ty] = place.spots[Number(spot.split('-')[1])];
  const side = [[1, 0], [-1, 0], [0, 1], [0, -1]].find(([dx, dy]) => canPass(map, tx + dx, ty + dy));
  Object.assign(town.player, { x: (tx + 0.5 + side[0] * 0.95) * TILE, y: (ty + 0.5 + side[1] * 0.95) * TILE });
  lay(game);
  assert.equal(trapsInTown(town).length, 1);
  assert.equal(findTarget(town, map).kind, 'spot');
  run(game, { use: true }, SEARCH.time + 0.1);
  assert.ok(town.searched.includes(spot));
  assert.notEqual(findTarget(town, map).kind, 'spot');
});

test('games saved before there were traps get them too', () => {
  const { map, town } = begin();
  run({ map, town }, { trap: true }, 1);
  const { traps, ...old } = JSON.parse(toText(town));
  assert.deepEqual(fromText(toText(town), createMap()).traps, traps);
  assert.equal(trapsAtHome(fromText(JSON.stringify(old), createMap())).length, TRAP.count);
});

test('with a trap, nobody is too weak to face an old self', () => {
  assert.equal(SURVIVORS.teo.breakFree, null);
  const game = begin('teo');
  lay(game);
  const old = add(game, 170, 'boris');
  lure(game, old);
  assert.equal(old.state, 'caught');
  assert.equal(game.town.player.bitten, null);
});
