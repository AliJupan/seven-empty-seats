// The town layout. It never changes during a game, so it isn't saved: only
// what happens in it (see state.js) is.
import { TILE } from './config.js';

export const WIDTH = 156;
export const HEIGHT = 84;

export const GROUND = { SNOW: 0, ROAD: 1, PAVING: 2, FLOOR: 3, STAIRS: 4 };

// blocks: nobody can walk through. opaque: light and sight stop here.
export const THINGS = {
  none: { blocks: false, opaque: false },
  forest: { blocks: true, opaque: true },
  wall: { blocks: true, opaque: true },
  building: { blocks: true, opaque: true },
  window: { blocks: true, opaque: false, climbable: true },
  tree: { blocks: true, opaque: false },
  fence: { blocks: true, opaque: false },
  gate: { blocks: true, opaque: false },
  door: { blocks: true, opaque: true, breakable: true }, // only while shut
  barred: { blocks: true, opaque: false, breakable: true }, // the gate on the last night
  low: { blocks: true, opaque: false }, // cars, stalls, shelves, pumps
};

export function createMap() {
  const ground = new Array(WIDTH * HEIGHT).fill(GROUND.SNOW);
  const things = new Array(WIDTH * HEIGHT).fill('none');
  const props = []; // furniture and buildings, for drawing
  const interiors = []; // rooms where no moonlight reaches

  const fill = (grid, x, y, w, h, value) => {
    for (let ty = y; ty < y + h; ty++) {
      for (let tx = x; tx < x + w; tx++) grid[ty * WIDTH + tx] = value;
    }
  };
  const lay = (type, x, y, w, h) => fill(ground, x, y, w, h, type);
  const put = (type, x, y, w = 1, h = 1) => fill(things, x, y, w, h, type);
  const prop = (kind, x, y, w, h, thing = 'low') => {
    put(thing, x, y, w, h);
    props.push({ kind, x, y, w, h });
  };
  const room = (x, y, w, h, floor) => {
    lay(GROUND.FLOOR, x, y, w, h);
    put('wall', x, y, w, h);
    put('none', x + 1, y + 1, w - 2, h - 2);
    interiors.push({ x, y, w, h, floor });
  };

  // Mountains and forest close the town in, with a ragged edge.
  for (let y = 0; y < HEIGHT; y++) {
    for (let x = 0; x < WIDTH; x++) {
      const edge = Math.min(x, y, WIDTH - 1 - x, HEIGHT - 1 - y);
      if (edge < 3 || (edge < 5 && scatter(x, y) < 0.45)) put('forest', x, y);
    }
  }

  // Streets
  lay(GROUND.ROAD, 5, 40, 146, 4);
  lay(GROUND.ROAD, 82, 6, 4, 34);
  lay(GROUND.ROAD, 67, 44, 4, 34);
  lay(GROUND.ROAD, 19, 44, 4, 14);
  lay(GROUND.PAVING, 86, 35, 24, 3);
  put('none', 5, 40, 146, 4);

  // School: a closed yard. Nobody gets back in without the gate.
  put('fence', 8, 50, 27, 27);
  put('none', 9, 51, 25, 25);
  put('gate', 19, 50, 4, 1);
  prop('school', 11, 58, 17, 15, 'building');
  prop('bus', 30, 55, 3, 9);

  // Gas station: open ground with nowhere to hide
  lay(GROUND.PAVING, 40, 47, 24, 25);
  room(52, 58, 11, 10, 'tiles');
  put('none', 52, 62, 1, 2);
  put('window', 55, 58, 3, 1);
  prop('shelf', 55, 61, 5, 1);
  prop('shelf', 55, 64, 5, 1);
  for (const [x, y] of [[44, 53], [44, 59], [44, 65]]) prop('pump', x, y, 2, 1);

  // Market square: stalls around a hall, with shops on three sides
  lay(GROUND.PAVING, 40, 14, 33, 26);
  prop('house', 38, 7, 17, 7, 'building');
  prop('house', 57, 7, 18, 7, 'building');
  prop('house', 35, 14, 5, 14, 'building');
  prop('house', 73, 14, 5, 14, 'building');
  room(49, 17, 15, 9, 'stone');
  put('none', 55, 25, 2, 1);
  put('none', 49, 20, 1, 2);
  put('window', 60, 25, 2, 1);
  put('window', 63, 20, 1, 2);
  prop('shelf', 52, 19, 1, 4);
  prop('shelf', 59, 19, 1, 4);
  for (const [x, y] of [[42, 17], [42, 21], [67, 17], [67, 21], [42, 29], [49, 29], [59, 29],
    [66, 29], [45, 34], [54, 34], [63, 34]]) prop('stall', x, y, 4, 2);

  // Apartment block: one narrow stair with rooms on both sides, a locked front
  // door, and a rusty one at the back that everyone hears
  room(90, 11, 19, 24, 'wood');
  put('wall', 97, 11, 1, 24);
  put('wall', 100, 11, 1, 24);
  put('none', 98, 34, 2, 1);
  put('none', 98, 11, 2, 1);
  put('wall', 98, 19, 1, 3);
  lay(GROUND.STAIRS, 99, 19, 1, 3);
  put('wall', 90, 18, 8, 1);
  put('wall', 90, 26, 8, 1);
  put('wall', 100, 18, 9, 1);
  put('wall', 100, 26, 9, 1);
  for (const y of [15, 24, 30]) {
    put('none', 97, y);
    put('none', 100, y);
  }
  for (const y of [12, 19, 27]) {
    prop('bed', 91, y, 2, 3);
    prop('shelf', 106, y, 1, 4);
  }

  // Church: one door, benches, and the rope of the bell
  room(8, 8, 13, 11, 'stone');
  put('none', 13, 18, 2, 1);
  lay(GROUND.PAVING, 12, 19, 4, 2);
  prop('altar', 13, 9, 3, 1);
  for (const y of [11, 13, 15]) {
    prop('pew', 9, y, 4, 1);
    prop('pew', 16, y, 4, 1);
  }

  // Viktor's garage
  room(23, 25, 9, 11, 'concrete');
  put('none', 26, 35, 2, 1);
  lay(GROUND.PAVING, 25, 36, 4, 4);
  prop('car', 26, 28, 2, 4);
  prop('shelf', 24, 26, 4, 1);
  prop('desk', 30, 27, 1, 4);

  // Pharmacy
  room(75, 49, 11, 12, 'tiles');
  put('none', 75, 56, 1, 2);
  put('window', 75, 51, 1, 2);
  lay(GROUND.PAVING, 71, 50, 4, 9);
  for (const x of [78, 81]) prop('shelf', x, 51, 1, 4);
  prop('desk', 80, 57, 1, 3);

  // Police station: one locked door with an alarm, an office, and three cells
  room(94, 64, 17, 12, 'tiles');
  put('none', 101, 64, 2, 1);
  lay(GROUND.PAVING, 98, 61, 8, 3);
  put('wall', 94, 69, 17, 1);
  put('wall', 100, 69, 1, 7);
  put('wall', 105, 69, 1, 7);
  for (const x of [97, 102, 107]) put('none', x, 69);
  prop('desk', 97, 66, 3, 1);
  prop('desk', 104, 66, 3, 1);
  prop('bed', 98, 72, 2, 3);
  prop('shelf', 104, 72, 1, 3);
  prop('shelf', 106, 72, 1, 3);

  // Old factory: machines in rows, set off against each other
  room(118, 10, 32, 24, 'concrete');
  put('none', 126, 33, 2, 1);
  put('none', 118, 20, 1, 2);
  lay(GROUND.PAVING, 118, 34, 32, 6);
  [13, 18, 23, 28].forEach((y, i) => {
    for (const x of [121, 129, 137]) prop('machine', x + (i % 2) * 4, y, 5, 2);
  });
  prop('stack', 145, 13, 3, 3);
  prop('stack', 121, 19, 2, 2);
  prop('stack', 145, 24, 2, 3);

  // Homes with nothing in them, which shape the streets
  for (const [x, y, w, h] of [[23, 8, 9, 12], [8, 23, 11, 12], [90, 48, 12, 11], [105, 48, 9, 11],
    [75, 65, 15, 11], [118, 48, 12, 11], [134, 48, 12, 11], [116, 64, 13, 12], [133, 64, 14, 12]]) {
    prop('house', x, y, w, h, 'building');
  }

  // Cars left where they stopped
  for (const [x, y, w, h] of [[32, 40, 4, 2], [60, 42, 4, 2], [83, 22, 2, 4], [94, 41, 4, 2],
    [68, 57, 2, 4], [121, 40, 4, 2], [136, 35, 4, 2]]) prop('car', x, y, w, h);

  // A door's condition is part of the town state. This is where they are.
  // creak: how far opening it is heard. thin: easier and quieter to smash.
  const doors = [
    { id: 'gas', x: 52, y: 62, w: 1, h: 2, start: 'closed' },
    { id: 'hall-south', x: 55, y: 25, w: 2, h: 1, start: 'closed' },
    { id: 'hall-west', x: 49, y: 20, w: 1, h: 2, start: 'closed' },
    { id: 'flats', x: 98, y: 34, w: 2, h: 1, start: 'locked' },
    { id: 'flats-back', x: 98, y: 11, w: 2, h: 1, start: 'closed', creak: 230 },
    { id: 'flat-1', x: 97, y: 30, w: 1, h: 1, start: 'closed', thin: true },
    { id: 'flat-2', x: 100, y: 30, w: 1, h: 1, start: 'closed', thin: true },
    { id: 'flat-3', x: 97, y: 24, w: 1, h: 1, start: 'closed', thin: true },
    { id: 'flat-4', x: 100, y: 24, w: 1, h: 1, start: 'closed', thin: true },
    { id: 'flat-5', x: 97, y: 15, w: 1, h: 1, start: 'closed', thin: true },
    { id: 'flat-6', x: 100, y: 15, w: 1, h: 1, start: 'closed', thin: true },
    { id: 'church', x: 13, y: 18, w: 2, h: 1, start: 'closed' },
    { id: 'garage', x: 26, y: 35, w: 2, h: 1, start: 'closed' },
    { id: 'pharmacy', x: 75, y: 56, w: 1, h: 2, start: 'closed' },
    { id: 'police', x: 101, y: 64, w: 2, h: 1, start: 'locked', code: 'elena' },
    { id: 'cell-1', x: 97, y: 69, w: 1, h: 1, start: 'closed', thin: true },
    { id: 'cell-2', x: 102, y: 69, w: 1, h: 1, start: 'closed', thin: true },
    { id: 'cell-3', x: 107, y: 69, w: 1, h: 1, start: 'closed', thin: true },
    { id: 'factory', x: 126, y: 33, w: 2, h: 1, start: 'closed' },
    { id: 'factory-west', x: 118, y: 20, w: 1, h: 2, start: 'closed' },
    { id: 'gate', x: 19, y: 50, w: 4, h: 1, start: null }, // a door only on the last night
  ];

  const places = [
    { id: 'school', name: 'School', x: 8, y: 45, w: 27, h: 32, spots: [] },
    { id: 'gas', name: 'Gas station', x: 40, y: 47, w: 24, h: 25, spots: [[61, 60], [61, 66], [58, 66], [53, 59], [53, 66], [47, 70]] },
    { id: 'market', name: 'Market square', x: 40, y: 14, w: 33, h: 26, spots: [[51, 18], [62, 18], [57, 23], [51, 24], [57, 18], [71, 36], [46, 25], [67, 25], [58, 27]],
      horde: [6, 7, 8] }, // spots out in the open. One is used, and the horde stands around it
    { id: 'apartments', name: 'Apartment block', x: 90, y: 11, w: 19, h: 24, spots: [[95, 13], [94, 22], [103, 13], [95, 32], [103, 32], [103, 20]] },
    { id: 'police', name: 'Police station', x: 94, y: 61, w: 17, h: 15, spots: [[95, 74], [99, 70], [101, 74], [104, 70], [109, 74], [109, 65]] },
    { id: 'factory', name: 'Old factory', x: 118, y: 10, w: 32, h: 30, spots: [[119, 11], [148, 11], [148, 32], [119, 31], [134, 16], [148, 21]] },
    { id: 'church', name: 'Church', x: 8, y: 8, w: 13, h: 13, spots: [] },
    { id: 'garage', name: 'Viktor\'s garage', x: 23, y: 25, w: 9, h: 13, spots: [] },
    { id: 'pharmacy', name: 'Pharmacy', x: 71, y: 49, w: 15, h: 12, spots: [] },
  ];
  // See devices.js
  const devices = { bell: { x: 19, y: 9 }, alarm: { x: 95, y: 65 }, machines: { x: 124, y: 32 }, medicine: { x: 84, y: 50 } };
  // What people left behind. See bonds.js
  const keepsakes = { envelope: { x: 30, y: 33 }, file: { x: 109, y: 67 }, parcel: { x: 57, y: 59 }, tape: { x: 9, y: 9 }, scarf: { x: 91, y: 32 } };
  for (const { x, y } of [...Object.values(devices), ...Object.values(keepsakes)]) put('low', x, y);
  // Which door leads to which crate in the apartments
  const rooms = { 'apartments-0': 'flat-5', 'apartments-1': 'flat-3', 'apartments-2': 'flat-6',
    'apartments-3': 'flat-1', 'apartments-4': 'flat-2', 'apartments-5': 'flat-4' };

  // Where the army may have closed a street. There is always a way around.
  const blocks = [
    { id: 'school-road', x: 28, y: 36, w: 1, h: 11 },
    { id: 'market-west', x: 38, y: 28, w: 1, h: 12 },
    { id: 'market-east', x: 74, y: 28, w: 1, h: 12 },
    { id: 'north-road', x: 78, y: 27, w: 12, h: 1 },
    { id: 'shop-lane', x: 55, y: 10, w: 2, h: 1 },
    { id: 'east-lane', x: 86, y: 53, w: 4, h: 1 },
    { id: 'factory-road', x: 114, y: 36, w: 1, h: 11 },
  ];

  const signs = [
    { x: 26, y: 45, lines: ['Gas station →', 'Market →', '← School'] },
    { x: 17.5, y: 37, lines: ['↑ Church', 'Garage →'] },
    { x: 65, y: 45, lines: ['← Gas station', '↑ Market', 'Apartments →', '← School'] },
    { x: 73, y: 45, lines: ['Pharmacy ↓', 'Police →'] },
    { x: 80, y: 38, lines: ['Apartments ↗', '← Market', '← School'] },
    { x: 103.5, y: 45, lines: ['Police ↓', 'Factory →', '← School'] },
    { x: 116, y: 38, lines: ['Factory ↗', '← School'] },
  ];

  // Street lamps on house walls. dx, dy: which way the arm reaches out.
  // state: on, flickering or dead. They change nothing but the light.
  const lamps = [
    { x: 40, y: 24.5, dx: 1, dy: 0, state: 'on' },
    { x: 73, y: 18, dx: -1, dy: 0, state: 'flickering' },
    { x: 48, y: 14, dx: 0, dy: 1, state: 'dead' },
    { x: 52, y: 60.5, dx: -1, dy: 0, state: 'on' },
    { x: 97.4, y: 35, dx: 0, dy: 1, state: 'flickering' },
    { x: 78, y: 26, dx: 1, dy: 0, state: 'on' },
    { x: 75, y: 54, dx: -1, dy: 0, state: 'on' },
    { x: 75, y: 70, dx: -1, dy: 0, state: 'dead' },
    { x: 27.5, y: 36, dx: 0, dy: 1, state: 'on' },
    { x: 109, y: 48, dx: 0, dy: -1, state: 'on' },
    { x: 103.6, y: 64, dx: 0, dy: -1, state: 'on' },
    { x: 129, y: 34, dx: 0, dy: 1, state: 'flickering' },
    { x: 143, y: 34, dx: 0, dy: 1, state: 'on' },
    { x: 15.8, y: 19, dx: 0, dy: 1, state: 'on' },
    { x: 124, y: 48, dx: 0, dy: -1, state: 'dead' },
  ];

  // Bare trees on open snow, away from anything they could block
  for (let y = 5; y < HEIGHT - 5; y++) {
    for (let x = 5; x < WIDTH - 5; x++) {
      if (scatter(x + 500, y) > 0.05 || ground[y * WIDTH + x] !== GROUND.SNOW) continue;
      let clear = true;
      for (let ny = y - 1; ny <= y + 1; ny++) {
        for (let nx = x - 1; nx <= x + 1; nx++) {
          if (things[ny * WIDTH + nx] !== 'none') clear = false;
        }
      }
      const inYard = x > 8 && x < 34 && y > 50 && y < 76;
      if (clear && !inYard) put('tree', x, y);
    }
  }

  // Without the crates and roadblocks, which layout.js puts in
  const bare = [...things];
  return { width: WIDTH, height: HEIGHT, ground, things, bare, props, interiors, doors, devices, keepsakes, places, rooms, blocks, signs, lamps, version: 0,
    guard: { x: 21 * TILE, y: 51.6 * TILE },
    gate: { x: 19, y: 50, w: 4, h: 1 },
    busFront: { x: 30, y: 55, w: 3, h: 2 }, // the engine and the driver's door
    yard: { x: 28 * TILE, y: 54.5 * TILE },
    start: { x: 21 * TILE, y: 48.5 * TILE } };
}

// A steady "random" number from 0 to 1 for a tile, the same every time.
export function scatter(x, y) {
  let n = Math.imul(x, 374761393) + Math.imul(y, 668265263);
  n = Math.imul(n ^ (n >>> 13), 1274126177);
  return ((n ^ (n >>> 16)) >>> 0) / 4294967296;
}

export function thingAt(map, tx, ty) {
  if (tx < 0 || ty < 0 || tx >= map.width || ty >= map.height) return THINGS.forest;
  return THINGS[map.things[ty * map.width + tx]];
}

export function canPass(map, tx, ty, climbs) {
  const thing = thingAt(map, tx, ty);
  return !thing.blocks || Boolean(climbs && thing.climbable);
}

// Distance in pixels from a point to a rectangle of tiles.
export function gapTo(place, x, y) {
  const nearX = Math.max(place.x * TILE, Math.min(x, (place.x + place.w) * TILE));
  const nearY = Math.max(place.y * TILE, Math.min(y, (place.y + place.h) * TILE));
  return Math.hypot(x - nearX, y - nearY);
}

export function placeAt(map, x, y) {
  const tx = x / TILE;
  const ty = y / TILE;
  return map.places.find((p) => tx >= p.x && ty >= p.y && tx < p.x + p.w && ty < p.y + p.h) ?? null;
}
