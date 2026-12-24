import test from 'node:test';
import assert from 'node:assert/strict';
import { SURVIVORS } from '../src/config.js';
import { inYard } from '../src/draw-menu.js';
import { createMap } from '../src/map.js';
import { progress, underway } from '../src/menu.js';
import { startNight, stayIn } from '../src/night.js';
import { createTown } from '../src/state.js';

test('there is a game to go back to once someone has gone out', () => {
  const map = createMap();
  const town = createTown(4, map);
  assert.ok(!underway(town));
  startNight(town, map, 'dani');
  assert.ok(underway(town), 'also in the middle of the first night');
  const waiting = createTown(4, map);
  stayIn(waiting);
  assert.ok(underway(waiting));
});

test('the menu says where the game stands', () => {
  const map = createMap();
  const town = createTown(4, map);
  assert.equal(progress(town), 'Night 1 of 8 · 0 of 5 parts home · everyone alive');
  town.night = 4;
  town.parts[0].where = 'home';
  town.survivors.boris.status = 'turned';
  startNight(town, map, 'dani');
  assert.equal(progress(town), 'Night 4 of 8, with Dani out there · 1 of 5 parts home · 7 alive');
  town.phase = 'choose';
  town.escape = {};
  assert.match(progress(town), /^The last night · /);
  Object.assign(town, { phase: 'over', result: 'won' });
  assert.equal(progress(town), 'The bus got out');
});

test('the yard behind the menu holds everyone who is alive and not out in town', () => {
  const map = createMap();
  const town = createTown(4, map);
  assert.deepEqual(inYard(town), Object.keys(SURVIVORS));
  town.survivors.teo.status = 'turned';
  startNight(town, map, 'dani');
  assert.deepEqual(inYard(town), Object.keys(SURVIVORS).filter((id) => id !== 'teo' && id !== 'dani'));
});
