import test from 'node:test';
import assert from 'node:assert/strict';
import { GRAB, NIGHT, OLD_SELF, STEAL, SURVIVORS, TILE, TRAP, ZOMBIE } from '../src/config.js';
import { shovesNeeded } from '../src/combat.js';
import { createMap } from '../src/map.js';
import { canGo, nextNight, startNight } from '../src/night.js';
import { pathField } from '../src/paths.js';
import { carriedPart } from '../src/parts.js';
import { updateTown } from '../src/rules.js';
import { fromText, toText } from '../src/save.js';
import { createTown } from '../src/state.js';
import { createZombie } from '../src/zombies.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false };

// Someone on the main street, with an old self beside them holding a part.
function meet(who, was, gapInPixels, facing = 0) {
  const map = createMap();
  const town = createTown(4, map);
  startNight(town, map, who);
  Object.assign(town.player, { x: 55 * TILE, y: 43 * TILE });
  town.zombies = [];
  const x = town.player.x + SURVIVORS[who].radius + ZOMBIE.radius + gapInPixels;
  const old = createZombie(town, x, town.player.y, was);
  Object.assign(old, { angle: facing, turn: 99, pace: 1 });
  town.zombies.push(old);
  const [part] = town.parts;
  Object.assign(part, { where: 'zombie', by: old.id });
  return { map, town, old, part };
}
function run({ map, town }, intent, seconds) {
  const events = [];
  for (let i = 0; i < seconds * 60 && town.phase === 'night'; i++) {
    events.push(...updateTown(town, map, { ...STAND, ...(typeof intent === 'function' ? intent(i) : intent) }, 1 / 60));
  }
  return events;
}

test('a part can be stolen from behind without a sound', () => {
  const game = meet('teo', 'boris', 10);
  const events = run(game, { use: true }, STEAL.time + 0.1);
  assert.equal(carriedPart(game.town), game.part);
  assert.ok(!events.some((e) => e.type === 'noise' && e.source !== 'machine'));
  assert.equal(game.old.state, 'idle');
});

test('stealing does not work from the front, or while it hunts', () => {
  const front = meet('teo', 'dani', 10, Math.PI);
  run(front, { use: true }, 3);
  assert.equal(front.part.where, 'zombie');
  const hunting = meet('teo', 'dani', 10);
  Object.assign(hunting.old, { state: 'hunt', targetX: hunting.town.player.x, targetY: hunting.town.player.y });
  run(hunting, { use: true }, 0.4);
  assert.equal(hunting.part.where, 'zombie');
});

test('an old self only falls to a second shove', () => {
  const game = meet('boris', 'dani', 10);
  run(game, (i) => ({ shove: i === 0 }), 0.1);
  assert.equal(game.old.state, 'stagger');
  assert.equal(game.part.where, 'zombie');
  run(game, {}, 0.85);
  game.old.x = game.town.player.x + 40;
  run(game, (i) => ({ shove: i === 0 }), 0.1);
  assert.equal(game.old.state, 'down');
  assert.equal(game.part.where, 'ground');
});

test('every old self holds on tighter, Boris most', () => {
  const needed = (was) => {
    const game = meet('dani', was, 5);
    game.town.player.grab = { by: [game.old.id], left: GRAB.time, shoves: 0 };
    return shovesNeeded(game.town);
  };
  assert.ok(needed('boris') > needed('teo') && needed('teo') > SURVIVORS.dani.breakFree);
});

test('Boris reaches further than the others', () => {
  const lunges = (was) => {
    const game = meet('dani', was, 20);
    Object.assign(game.old, { state: 'look', timer: 9 });
    return run(game, {}, 0.1).some((e) => e.type === 'lunge');
  };
  assert.ok(lunges('boris'));
  assert.ok(!lunges('teo'));
});

test('Dani outruns a walk but not a run', () => {
  const caught = (running) => {
    const game = meet('teo', 'dani', 90);
    run(game, () => {
      Object.assign(game.old, game.old.state === 'look' ? { state: 'hunt' } : {},
        { targetX: game.town.player.x, targetY: game.town.player.y });
      if (game.old.state === 'idle') game.old.state = 'hunt';
      return { dx: -1, run: running };
    }, 3);
    return Math.hypot(game.old.x - game.town.player.x, game.old.y - game.town.player.y) < 60;
  };
  assert.ok(caught(false));
  assert.ok(!caught(true));
  assert.ok(OLD_SELF.dani.huntSpeed * (1 + ZOMBIE.speedSpread) < 160 * SURVIVORS.boris.speed, 'even Boris can run from it');
});

test('Teo gives no groan when he hears you, but still a warning before a grab', () => {
  const heard = (was) => run(meet('dani', was, 60), { dx: -1, run: true }, 0.2).some((e) => e.type === 'alert');
  assert.ok(heard('boris'));
  assert.ok(!heard('teo'));
  const types = run(meet('dani', 'teo', 2), {}, 1.5).map((e) => e.type);
  assert.ok(types.includes('lunge') && types.indexOf('lunge') < types.indexOf('grab'));
});

test('a save brings back the same night, and a broken one is ignored', () => {
  const game = meet('dani', 'boris', 200);
  game.town.doors[0].state = 'broken';
  run(game, { dx: -1 }, 1);
  const map = createMap();
  const town = fromText(toText(game.town), map);
  assert.deepEqual(town, game.town);
  assert.equal(map.things[62 * map.width + 52], 'none');
  assert.equal(map.things[34 * map.width + 98], 'door');
  run(game, { dy: 1 }, 2);
  run({ map, town }, { dy: 1 }, 2);
  assert.deepEqual(town, game.town);
  for (const bad of [null, '', '{', 'null', '{"version":0}']) assert.equal(fromText(bad, map), null);
});

// Plays whole games with random keys, to look for anything that breaks.
test('in 25 random games no part is ever lost and every game ends', () => {
  let turned = 0;
  let fromZombies = 0;
  const caught = new Set();
  for (let seed = 1; seed <= 25; seed++) {
    let n = seed * 7919;
    const dice = () => {
      n = (Math.imul(n, 1103515245) + 12345) & 0x7fffffff;
      return n / 0x7fffffff;
    };
    const map = createMap();
    const town = createTown(seed, map);
    const ways = () => pathField(map, 21, 48);
    for (let steps = 0; town.phase !== 'over'; steps++) {
      assert.ok(steps < 4000, 'the game ends');
      if (town.phase === 'choose') {
        startNight(town, map, Object.keys(SURVIVORS).find((id) => canGo(town, id) && dice() < 0.6)
          ?? Object.keys(SURVIVORS).find((id) => canGo(town, id)));
        // Start in the middle of things, sometimes with a part in hand
        const part = town.parts.find((p) => p.where !== 'home');
        if (dice() < 0.7) {
          if (part.where === 'zombie') fromZombies++;
          Object.assign(part, { where: 'carried', by: null });
          Object.assign(town.player, { x: (42 + Math.floor(dice() * 28)) * TILE, y: 42 * TILE });
        }
        town.time = NIGHT.length * dice();
      } else if (town.phase === 'report') nextNight(town);
      else {
        const intent = { ...STAND, dx: Math.round(dice() * 2 - 1), dy: Math.round(dice() * 2 - 1), angle: dice() * 6,
          run: dice() < 0.6, shove: dice() < 0.3, use: dice() < 0.4, usePressed: dice() < 0.3, drop: dice() < 0.03 };
        // Now and then they stop to set a trap.
        if (steps % 30 < 6) Object.assign(intent, { dx: 0, dy: 0, trap: true });
        for (let i = 0; i < 6 && town.phase === 'night'; i++) {
          updateTown(town, map, { ...intent, ...(i ? { shove: false, usePressed: false, drop: false } : {}) }, 0.1);
        }
      }
      for (const part of town.parts) {
        assert.ok(['hidden', 'ground', 'carried', 'zombie', 'home'].includes(part.where));
        const holder = town.zombies.find((z) => z.id === part.by);
        assert.equal(part.where === 'zombie', Boolean(holder));
        if (part.where === 'carried') assert.equal(town.phase, 'night');
        const spot = holder ?? (part.where === 'ground' ? part : null);
        if (!spot) continue;
        const tile = Math.floor(spot.y / TILE) * map.width + Math.floor(spot.x / TILE);
        const near = [tile, tile + 1, tile - 1, tile + map.width, tile - map.width];
        assert.ok(near.some((t) => ways()[t] < Infinity), `seed ${seed}: ${part.id} can be reached`);
      }
      assert.equal(town.traps.length, TRAP.count);
      for (const trap of town.traps) {
        assert.ok(['home', 'carried', 'ground', 'set'].includes(trap.where));
        if (trap.where === 'carried') assert.equal(town.phase, 'night');
        if (trap.holds !== null) caught.add(`${seed}-${town.night}-${trap.holds}`);
      }
      assert.ok(town.parts.filter((p) => p.where === 'carried').length <= 1);
    }
    turned += Object.values(town.survivors).filter((s) => s.status === 'turned').length;
  }
  assert.ok(turned > 12, `${turned} turned`);
  assert.ok(fromZombies > 0);
  assert.ok(caught.size > 0, 'some step into traps');
});
