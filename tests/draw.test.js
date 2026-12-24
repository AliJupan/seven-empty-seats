import test from 'node:test';
import assert from 'node:assert/strict';
import { SURVIVORS } from '../src/config.js';
import { drawBlocks } from '../src/draw-blocks.js';
import { drawGuard } from '../src/draw-bite.js';
import { drawDevices, drawKeepsakes } from '../src/draw-devices.js';
import { drawDoors } from '../src/draw-doors.js';
import { drawBottles, drawFlares, drawGroundParts, drawPart, drawSpots, drawTraps } from '../src/draw-items.js';
import { drawSurvivor } from '../src/draw-people.js';
import { PROPS } from '../src/draw-props.js';
import { createZombiePainter, drawTurned } from '../src/draw-zombies.js';
import { createMap } from '../src/map.js';
import { startNight } from '../src/night.js';
import { NUMBERS, SHAPES, createPen } from '../src/pen.js';
import { createTown } from '../src/state.js';

// Draws something and gives back the points where its shapes lie.
function drawn(draw) {
  const pen = createPen();
  draw(pen);
  const shapes = SHAPES.flatMap((shape) => {
    const list = pen.lists[shape];
    assert.equal(list.length % NUMBERS, 0);
    return Array.from({ length: list.length / NUMBERS }, (_, i) => Array.from(list.slice(i * NUMBERS, (i + 1) * NUMBERS)));
  });
  for (const shape of shapes) assert.ok(shape.every(Number.isFinite), `numbers only: ${shape}`);
  return shapes;
}
const nothing = { add() {} };
const mark = (...values) => assert.ok(values.every(Number.isFinite));

test('every survivor can be drawn in every pose', () => {
  for (const survivor of Object.keys(SURVIVORS)) {
    const body = { survivor, x: 500, y: 300, angle: 1, walked: 40, shoveWait: 0, grab: null, light: true };
    for (const mode of ['sneak', 'walk', 'run']) {
      for (const more of [{ moving: true }, { moving: false }, { shoveWait: 99 }, { grab: { by: [1] } }]) {
        assert.ok(drawn((pen) => drawSurvivor(pen, { ...body, mode, ...more }, 3)).length > 20);
      }
    }
    assert.ok(drawn((pen) => drawTurned(pen, { ...body, mode: 'walk' }, 'fuel')).length > 20);
  }
});

test('figures stand on the ground where the rules have them', () => {
  const at = drawn((pen) => drawSurvivor(pen, { survivor: 'dani', x: 500, y: 300, angle: 2, mode: 'walk', moving: false, walked: 0 }))
    .map((shape) => shape.slice(9, 12));
  assert.ok(at.every(([x, , z]) => Math.hypot(x - 500, z - 300) < 40));
  assert.ok(Math.min(...at.map((p) => p[1])) >= 0);
});

test('only zombies in a clear line of sight are drawn', () => {
  const map = createMap();
  const town = createTown(4, map);
  startNight(town, map, 'dani');
  const [first] = town.zombies;
  town.zombies = [first];
  Object.assign(town.player, { x: 40 * 32, y: 43 * 32 });
  const count = (x, y) => {
    Object.assign(first, { x: x * 32, y: y * 32, state: 'idle' });
    const paint = createZombiePainter(map);
    return drawn((pen) => paint(pen, mark, town, 0.1)).length;
  };
  assert.ok(count(44, 43) > 20, 'on the same street');
  assert.equal(count(28, 24), 0, 'behind houses');
});

test('zombies can be drawn in every state', () => {
  const map = createMap();
  const town = createTown(4, map);
  startNight(town, map, 'dani');
  const paint = createZombiePainter(map);
  ['idle', 'look', 'track', 'hunt', 'lunge', 'hold', 'stagger', 'caught', 'down'].forEach((state, i) => (
    Object.assign(town.zombies[i], { state, timer: 1, x: town.player.x + 30 + i * 4, y: town.player.y - 60, was: i % 2 ? 'boris' : null })));
  for (let i = 0; i < 9; i++) assert.ok(drawn((pen) => paint(pen, mark, town, 0.1)).length > 100);
});

test('everything in town can be drawn, whatever state it is in', () => {
  const map = createMap();
  for (const seed of [1, 2, 3, 4]) {
    const town = createTown(seed, map);
    startNight(town, map, 'viktor');
    town.doors.forEach((door, i) => { door.state = ['closed', 'locked', 'open', 'broken'][(i + seed) % 4]; });
    town.parts.forEach((part, i) => Object.assign(part, { where: 'ground', x: 100 + i * 20, y: 50 }));
    town.traps.forEach((trap, i) => Object.assign(trap, { where: i ? 'set' : 'ground', holds: i ? null : 3, x: 90, y: 90 }));
    town.flares.push({ x: 40, y: 40, left: 5 });
    town.thrown.push({ x: 40, y: 40, left: 0.3, total: 0.6, kind: 'flare' }, { x: 40, y: 40, left: 0.3, total: 0.6, kind: 'bottle' });
    const shapes = drawn((pen) => {
      drawSpots(pen, mark, town, map);
      drawDevices(pen, nothing, town, map, 2);
      drawKeepsakes(pen, mark, nothing, town, 2);
      drawDoors(pen, town, map);
      drawBlocks(pen, mark, town, map);
      drawTraps(pen, mark, town);
      drawGroundParts(pen, mark, nothing, town, 2);
      drawBottles(pen, mark, nothing, town, 2);
      drawFlares(pen, nothing, nothing, town, 2);
      drawGuard(pen, mark, town.guard, map, seed % 2 === 0);
    });
    assert.ok(shapes.length > 300);
  }
  for (const prop of map.props) if (PROPS[prop.kind]) assert.ok(drawn((pen) => PROPS[prop.kind](pen, prop.w * 32, prop.h * 32, prop)).length > 2);
  for (const id of ['fuel', 'chains', 'keys', 'battery', 'belt']) assert.ok(drawn((pen) => drawPart(pen, id, 0, 0)).length > 1);
});
