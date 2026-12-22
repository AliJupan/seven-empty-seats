import test from 'node:test';
import assert from 'node:assert/strict';
import { BITE, COVER, ESCAPE, NIGHT, TILE } from '../src/config.js';
import { bite, turn } from '../src/bite.js';
import { busJob, gateDoor } from '../src/escape.js';
import { createMap } from '../src/map.js';
import { nextNight, startNight } from '../src/night.js';
import { updateTown } from '../src/rules.js';
import { createTown } from '../src/state.js';

const STAND = { dx: 0, dy: 0, angle: 0, run: false, sneak: false, shove: false, use: false, usePressed: false, drop: false };

function begin(who, { lost = [], escape = false } = {}) {
  const map = createMap();
  const town = createTown(4, map);
  for (const id of lost) town.survivors[id].status = 'turned';
  if (escape) {
    for (const part of town.parts) part.where = 'home';
    town.phase = 'report';
    nextNight(town);
  }
  assert.ok(startNight(town, map, who));
  return { map, town };
}
function run({ map, town }, seconds) {
  const events = [];
  for (let i = 0; i < seconds * 60; i++) events.push(...updateTown(town, map, STAND, 1 / 60));
  return events;
}

test('without Mira a bite gives two minutes, but on her own trip she still helps', () => {
  const time = (who, lost) => {
    const { town } = begin(who, { lost });
    bite(town, []);
    return town.player.bitten.left;
  };
  assert.equal(time('dani', []), BITE.time);
  assert.equal(time('mira', []), BITE.time);
  assert.equal(time('dani', ['mira']), BITE.timeWithoutMira);
});

test('without Teo nobody starts with a bottle', () => {
  assert.ok(begin('dani').town.player.bottles > 0);
  assert.equal(begin('dani', { lost: ['teo'] }).town.player.bottles, 0);
});

test('Dani at the school keeps zombies further from the gate', () => {
  const closest = (who, lost) => {
    const { map, town } = begin(who, { lost });
    town.zombies.forEach((z, i) => Object.assign(z, { x: map.start.x + (i % 8) * 30, y: (43 + Math.floor(i / 8)) * TILE }));
    town.phase = 'choose';
    const next = who === 'dani' ? 'dani' : 'ana';
    town.survivors[next].wentOut = null;
    startNight(town, map, next);
    return Math.min(...town.zombies.map((z) => Math.hypot(z.x - map.start.x, z.y - map.start.y)));
  };
  assert.ok(closest('boris', []) >= NIGHT.clearGate);
  for (const gap of [closest('dani', []), closest('boris', ['dani'])]) {
    assert.ok(gap >= NIGHT.clearGateAlone && gap < NIGHT.clearGate, `${gap}`);
  }
});

test('Boris and Viktor make the last night easier', () => {
  const night = (lost) => {
    const { town } = begin('ana', { lost, escape: true });
    town.bonds.peace = 'made';
    return [gateDoor(town).strength, busJob(town).time];
  };
  const [gate, time] = night([]);
  assert.deepEqual([gate, ESCAPE.gate], [ESCAPE.gate, ESCAPE.gate]);
  assert.equal(night(['boris'])[0], ESCAPE.gateWithoutBoris);
  assert.equal(night(['viktor', 'boris'])[1], time * ESCAPE.notesTime);
});

test('Elena covers whoever comes home, a few times, and only from the school', () => {
  const shots = (who, lost = []) => {
    const game = begin(who, { lost });
    const { town, map } = game;
    town.player.safe = 1e6;
    town.zombies = town.zombies.slice(0, 5);
    town.zombies.forEach((z, i) => Object.assign(z, { x: map.start.x + 60 + i * 26, y: map.start.y - 60, state: 'hunt', targetX: map.start.x, targetY: map.start.y }));
    const events = run(game, 14);
    return events.filter((e) => e.type === 'shot').length;
  };
  assert.equal(shots('dani'), COVER.bullets);
  assert.equal(shots('elena'), 0);
  assert.equal(shots('dani', ['elena']), 0);
});

test('someone still shoots at your zombie without her', () => {
  const game = begin('dani', { lost: ['elena'] });
  turn(game.town, [], false);
  game.town.player.turned.waking = 0;
  Object.assign(game.town.player, { x: 21 * TILE, y: 47 * TILE });
  assert.ok(run(game, 4).some((e) => e.type === 'shot'));
});
