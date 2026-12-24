import test from 'node:test';
import assert from 'node:assert/strict';
import { ROUTE, TILE } from '../src/config.js';
import { bite } from '../src/bite.js';
import { createMap } from '../src/map.js';
import { startNight, stayIn } from '../src/night.js';
import { routeKnown } from '../src/route.js';
import { updateTown } from '../src/rules.js';
import { fromText, toText } from '../src/save.js';
import { createTown } from '../src/state.js';

const STEP = 1 / 30;
function begin(who) {
  const map = createMap();
  const town = createTown(4, map);
  startNight(town, map, who);
  town.zombies = [];
  return { map, town };
}
const walk = ({ town, map }, move, seconds) => {
  for (let t = 0; t < seconds && town.phase === 'night'; t += STEP) updateTown(town, map, { dx: 0, dy: 0, angle: 0, ...move }, STEP);
};

test('the way someone goes is written down, with what happened on it', () => {
  const game = begin('dani');
  const { town } = game;
  walk(game, { dy: -1 }, 2);
  Object.assign(town.parts[0], { where: 'ground', x: town.player.x, y: town.player.y });
  walk(game, { use: true, usePressed: true }, 0.1);
  walk(game, { dx: 1 }, 2);
  town.player.bitten = null;
  const { x, y } = town.player;
  bite(town, []);
  town.player.bitten.left = 0.05;
  walk(game, { dx: 1 }, 1);
  assert.deepEqual(town.route.marks.map((m) => m.kind), ['took', 'turned']);
  assert.equal(town.route.marks[0].part, town.parts[0].id);
  assert.ok(Math.hypot(town.route.marks[1].x - x, town.route.marks[1].y - y) < TILE);
  const { points } = town.route;
  assert.deepEqual(points.slice(0, 2), [game.map.start.x, game.map.start.y].map(Math.round));
  for (let i = 2; i < points.length; i += 2) {
    assert.ok(Math.hypot(points[i] - points[i - 2], points[i + 1] - points[i - 1]) < ROUTE.every + 12, 'no gaps in it');
  }
});

test('it stays when the page is loaded again, and older saves do without', () => {
  const game = begin('dani');
  walk(game, { dy: -1 }, 2);
  assert.deepEqual(fromText(toText(game.town), createMap()).route, game.town.route);
  const old = JSON.parse(toText(game.town));
  delete old.route;
  const loaded = fromText(JSON.stringify(old), createMap());
  walk({ town: loaded, map: createMap() }, { dy: -1 }, 1);
  assert.equal(loaded.route, null);
});

test('without Ana nobody knows where the lost went, but whoever comes home can tell', () => {
  const town = createTown(4, createMap());
  town.route = { points: [0, 0, 50, 0, 90, 0], marks: [] };
  const known = (outcome) => {
    town.report = { outcome };
    return routeKnown(town);
  };
  assert.ok(known('home') && known('handed') && known('lost-control') && known('sunrise'));
  town.survivors.ana.status = 'turned';
  assert.ok(known('home') && known('handed'));
  assert.ok(!known('lost-control') && !known('sunrise'));
});

test('a night when nobody goes out has no map', () => {
  const map = createMap();
  const town = createTown(4, map);
  town.route = { points: [0, 0, 50, 0], marks: [] };
  stayIn(town);
  assert.equal(town.route, null);
});
