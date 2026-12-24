import test from 'node:test';
import assert from 'node:assert/strict';
import { BITE, FINDS, LAYOUT, THROW, TILE } from '../src/config.js';
import { applyLayout, hordeCrate } from '../src/layout.js';
import { createMap } from '../src/map.js';
import { comeHome, nextNight, startNight } from '../src/night.js';
import { pathField } from '../src/paths.js';
import { searchSpot } from '../src/parts.js';
import { updateTown } from '../src/rules.js';
import { createTown } from '../src/state.js';
import { bite } from '../src/bite.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false };
const field = (map) => pathField(map, Math.floor(map.start.x / TILE), Math.floor(map.start.y / TILE));
const beside = (map, ways, [x, y]) => Math.min(...[[x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]].map(([a, b]) => ways[b * map.width + a]));

test('whatever is blocked, every place can be reached without a huge detour, and nothing is walled in', () => {
  const map = createMap();
  const town = createTown(1, map);
  town.spots = map.places.flatMap((p) => p.spots.map((_, i) => `${p.id}-${i}`)); // all crates at once
  town.blocks = [];
  applyLayout(town, map);
  const open = Array.from(field(map));
  for (const one of map.blocks) {
    for (const [two, three] of map.blocks.flatMap((a, i) => map.blocks.slice(i).map((b) => [a, b]))) {
      town.blocks = [one.id, two.id, three.id];
      applyLayout(town, map);
      const ways = field(map);
      const name = town.blocks.join(' + ');
      for (const place of map.places) {
        for (const spot of place.spots) {
          const [before, now] = [beside(map, open, spot), beside(map, ways, spot)];
          assert.ok(now < before + 45, `${name}: ${place.name} ${spot} ${before} to ${now}`);
        }
      }
      map.things.forEach((thing, tile) => {
        if (thing === 'none' && open[tile] < Infinity) assert.ok(ways[tile] < Infinity, `${name}: tile ${tile % map.width},${Math.floor(tile / map.width)}`);
      });
    }
  }
});

test('games differ in crates, locks and blocked streets, within limits', () => {
  const seen = new Set();
  const map = createMap();
  for (let seed = 1; seed <= 40; seed++) {
    const town = createTown(seed, map);
    const locked = town.doors.filter((d) => d.state === 'locked').map((d) => d.id);
    seen.add([town.spots, locked, town.blocks].join('|'));
    assert.equal(town.spots.length, LAYOUT.crates * 5);
    assert.equal(town.blocks.length, LAYOUT.blocks);
    assert.ok(!(locked.includes('hall-south') && locked.includes('hall-west')));
    assert.ok(locked.includes('flats'));
    assert.equal(locked.filter((id) => id.startsWith('flat-')).length, LAYOUT.fullLocked + LAYOUT.emptyLocked);
    for (const part of town.parts) assert.ok(town.spots.includes(part.spot) && !town.finds[part.spot]);
    // The crate the horde stands around always holds something worth it.
    const { spot } = hordeCrate(town, map);
    const usual = Object.values(town.finds).filter((thing) => thing !== FINDS.horde);
    assert.deepEqual(usual.sort(), FINDS.crates.filter(Boolean).sort());
    assert.ok(town.finds[spot] === FINDS.horde || town.parts.some((p) => p.spot === spot));
  }
  assert.ok(seen.size >= 39);
});

test('a new game leaves nothing of the old layout on the map', () => {
  const map = createMap();
  createTown(3, map);
  const again = [createTown(9, map), [...map.things]][1];
  const fresh = createMap();
  createTown(9, fresh);
  assert.deepEqual(again, fresh.things);
});

function begin(who = 'dani') {
  const map = createMap();
  const town = createTown(4, map);
  startNight(town, map, who);
  town.zombies = town.zombies.slice(0, 1);
  town.bottles = [];
  Object.assign(town.player, { x: 48 * TILE, y: 42 * TILE });
  Object.assign(town.zombies[0], { x: 62 * TILE, y: 40.6 * TILE, turn: 99, walking: false });
  return { map, town };
}
const step = ({ map, town }, intent, seconds) => {
  const events = [];
  for (let i = 0; i < seconds * 60; i++) events.push(...updateTown(town, map, { ...STAND, ...(i === 0 ? intent : {}) }, 1 / 60));
  return events;
};

test('a crate gives what is in it, once', () => {
  const { town } = begin();
  for (const [spot, thing] of Object.entries(town.finds)) {
    const events = [];
    searchSpot(town, events, spot);
    assert.deepEqual(events, [{ type: 'find', thing }]);
  }
  const { bandages, flares, bottles } = town.player;
  assert.deepEqual([bandages, flares, bottles], [3, 3, THROW.atStart + 3 * FINDS.bottles]);
});

test('a bandage adds time after a bite, once for each person', () => {
  const game = begin();
  const { player } = game.town;
  player.bandages = 2;
  step(game, { bandage: true }, 0.1);
  assert.equal(player.bandages, 2, 'nothing to bandage yet');
  bite(game.town, []);
  step(game, { bandage: true }, 0.1);
  assert.ok(player.bitten.left > BITE.time + FINDS.bandageTime - 1);
  step(game, { bandage: true }, 0.1);
  assert.equal(player.bandages, 1);
});

test('a flare draws zombies and keeps them, then burns out', () => {
  const game = begin();
  game.town.player.flares = 1;
  game.town.player.light = false;
  step(game, { flare: true, angle: 0, reach: 250 }, 4);
  const [zombie] = game.town.zombies;
  const [flare] = game.town.flares;
  assert.ok(Math.hypot(zombie.x - flare.x, zombie.y - flare.y) < 60);
  step(game, {}, FINDS.flareTime);
  assert.equal(game.town.flares.length, 0);
});

test('what is brought home unused goes to the next person', () => {
  const game = begin();
  Object.assign(game.town.player, { bandages: 1, flares: 2 });
  comeHome(game.town, []);
  nextNight(game.town);
  startNight(game.town, game.map, 'teo');
  assert.deepEqual([game.town.player.bandages, game.town.player.flares], [1, 2]);
  assert.deepEqual(game.town.stash, { bandages: 0, flares: 0, medicine: 0 });
});
