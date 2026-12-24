// Doors change during play, so they are drawn fresh in every picture.
import { DOOR, ESCAPE, TILE } from './config.js';
import { DOORWAY } from './draw-buildings.js';
import { pick } from './draw-ground.js';

const wood = { stuff: 'wood' };
const metal = { stuff: 'metal' };
const THICK = 6;

export function drawDoors(pen, town, map) {
  drawGate(pen, town.doors.find((d) => d.id === 'gate'), map);
  for (const door of town.doors) {
    if (door.id === 'gate') continue;
    const place = map.doors.find((d) => d.id === door.id);
    pen.save();
    pen.move((place.x + place.w / 2) * TILE, 0, (place.y + place.h / 2) * TILE);
    // Turned, so that every door can be drawn along x.
    if (place.h > place.w || isSideways(map, place)) pen.turn(Math.PI / 2);
    DRAW[door.state](pen, Math.max(place.w, place.h) * TILE, door);
    pen.restore();
  }
}

// One-tile doors sit in a wall that runs up and down.
const isSideways = (map, { x, y, w, h }) => w === h && map.bare[(y - 1) * map.width + x] === 'wall';

const wings = (long) => (long > TILE ? [-1, 1] : [-1]);

// One wing, hanging from its hinge at one end. ajar: how far it is open
function leaf(pen, long, side, ajar) {
  const wide = long > TILE ? long / 2 : long;
  pen.save();
  pen.move((side * long) / 2, 0, 0);
  pen.turn(side < 0 ? -ajar : Math.PI + ajar);
  pen.box(wide / 2, 0, 0, wide - 1, DOORWAY - 2, THICK, '#8f6a42', wood);
  for (const y of [7, 32]) pen.box(wide / 2, y, 0, wide - 3, 5, THICK + 1.6, '#6f5030', wood);
  pen.ball(wide - 5, 20, 4.4, 1.8, 1.8, 1.8, '#c9ced6', metal);
  pen.ball(wide - 5, 20, -4.4, 1.8, 1.8, 1.8, '#c9ced6', metal);
  pen.restore();
}

const DRAW = {
  closed(pen, long, door) {
    for (const side of wings(long)) leaf(pen, long, side, 0);
    // Cracks show how much more it can take.
    cracks(pen, long, DOORWAY, DOOR.strength - door.strength);
  },
  locked(pen, long, door) {
    DRAW.closed(pen, long, door);
    for (const z of [-THICK / 2 - 2, THICK / 2 + 2]) {
      pen.box(0, 15, z, 11, 9, 3, '#d8dee8', metal);
      pen.box(0, 23, z, 6, 6, 1.6, '#aeb7c4', metal);
      pen.box(0, 17, z, 2, 4, 3.6, '#20242e');
    }
    for (const y of [22, 25]) pen.bar([-long * 0.3, y, THICK / 2 + 1.4], [long * 0.3, 47 - y, THICK / 2 + 1.4], 0.9, '#aeb7c4', metal);
  },
  open(pen, long) {
    for (const side of wings(long)) leaf(pen, long, side, 1.45);
  },
  broken(pen, long) {
    planks(pen, long, 1);
  },
};

function planks(pen, long, seed) {
  for (let i = 0; i < long / 8; i++) {
    const r = pick(i, seed, 7);
    pen.save();
    pen.move(-long / 2 + 5 + i * 8, 0.4 + (i % 3) * 1.6, (r - 0.5) * 24);
    pen.turn(i * 1.9);
    pen.box(0, 0, 0, 20 + r * 8, 2.4, 6, i % 2 ? '#8f6a42' : '#75552f', wood);
    pen.restore();
  }
  for (const side of [-1, 1]) pen.box(side * (long / 2 - 3), 0, 0, 5, 16, THICK, '#75552f', { ...wood, topX: 0.3 });
}

function cracks(pen, long, high, damage) {
  for (let i = 0; i < damage; i++) {
    const x = (((i * 0.37 + 0.2) % 1) - 0.5) * (long - 10);
    const y = 8 + ((i * 17) % (high - 22));
    for (const z of [-THICK / 2 - 0.4, THICK / 2 + 0.4]) {
      pen.bar([x, y, z], [x + 5, y + 7, z], 0.9, '#140d07');
      pen.bar([x + 5, y + 7, z], [x + 1, y + 14, z], 0.9, '#140d07');
    }
  }
}

// It only takes damage on the last night.
function drawGate(pen, door, map) {
  const { x, y, w } = map.gate;
  const long = w * TILE;
  pen.save();
  pen.move((x + w / 2) * TILE, 0, (y + 0.5) * TILE);
  if (door?.state === 'broken') {
    planks(pen, long, 2);
    pen.move(4, 0, 12);
    planks(pen, long - 14, 3);
  } else {
    for (const side of [-1, 1]) {
      for (let i = 0; i < 8; i++) {
        const light = 98 + Math.round(pick(i, side + 5, 1) * 26);
        pen.box(side * (long / 4) - long / 4 + 4 + i * 8, 1, 0, 7.4, 41 + (i % 2) * 2, 5, [(light / 215) ** 2.2, (light / 290) ** 2.2, (light / 470) ** 2.2], wood);
      }
      for (const high of [9, 31]) pen.box(side * (long / 4), high, 0, long / 2 - 2, 4.4, 8, '#3f444f', metal);
      pen.bar([side * 4, 11, 3.6], [side * (long / 2 - 4), 32, 3.6], 1.8, '#3f444f', metal);
    }
    pen.box(0, 43, 0, long, 2.4, 6, '#a9bdd8', { stuff: 'snow' });
    if (door) cracks(pen, long, 44, ((ESCAPE.gate - door.strength) / ESCAPE.gate) * 18);
  }
  pen.restore();
}
