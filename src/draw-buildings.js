// Houses, the school, and the walls, windows and fences of the town.
import { TILE } from './config.js';
import { pick } from './draw-ground.js';

const WALL = 54; // how high things are, in pixels of the town
export const DOORWAY = 45;
const FENCE = 38;
const HOUSE = 66;

const HOUSES = [
  // No red tiles: a bare patch in the snow would look like blood.
  { tiles: '#46536b', wall: '#8b8880', wood: '#5a4c40', trim: '#6b6a66' },
  { tiles: '#59544f', wall: '#a59a86', wood: '#5e4732', trim: '#7d7464' },
  { tiles: '#43605a', wall: '#8a97a0', wood: '#455257', trim: '#6b757c' },
];
const STONE = '#5a616e';
const GLASS = '#141c2a';

// Calls each(length) with the pen on the outside of a wall: x points away
// from the house, and z runs along the wall.
function sides(pen, w, d, each) {
  for (const [angle, out, long, name] of [[Math.PI / 2, d / 2, w, 'south'], [-Math.PI / 2, d / 2, w, 'north'], [0, w / 2, d, 'east'], [Math.PI, w / 2, d, 'west']]) {
    pen.save();
    pen.turn(angle);
    pen.move(out, 0, 0);
    each(long, name);
    pen.restore();
  }
}

export function house(pen, prop) {
  const look = HOUSES[(prop.x * 3 + prop.y) % HOUSES.length];
  const [w, d] = [prop.w * TILE, prop.h * TILE];
  pen.save();
  pen.move((prop.x + prop.w / 2) * TILE, 0, (prop.y + prop.h / 2) * TILE);
  pen.box(0, 0, 0, w, HOUSE, d, look.wall, { stuff: 'plaster' });
  pen.box(0, 0, 0, w + 3, 8, d + 3, STONE, { stuff: 'concrete' });
  for (const x of [-1, 1]) for (const z of [-1, 1]) pen.box((x * w) / 2, 0, (z * d) / 2, 7, HOUSE, 7, look.trim, { stuff: 'plaster' });
  let n = 0;
  sides(pen, w, d, (long, side) => {
    const count = Math.max(1, Math.floor(long / 58));
    const step = long / count;
    const door = side === 'south' || side === 'north' ? Math.floor(count / 2) : -1;
    for (let i = 0; i < count; i++) {
      const z = -long / 2 + step * (i + 0.5);
      const r = pick(prop.x + i, prop.y + n, 4);
      if (i === door) frontDoor(pen, z, look);
      else window(pen, z, 21, 24, 27, look, r < 0.25 ? 'boarded' : r > 0.6 ? 'shutters' : '', r);
    }
    n += 7;
  });
  roof(pen, w, d, HOUSE, look.tiles, look.wood, Math.min(62, Math.min(w, d) * 0.23 + 8));
  chimney(pen, w * 0.18, -d * 0.2, HOUSE + 8);
  if (w * d > 60000) chimney(pen, -w * 0.28, d * 0.14, HOUSE + 8);
  pen.restore();
}

function frontDoor(pen, z, look) {
  pen.box(1, 0, z, 4, 42, 27, look.trim, { stuff: 'wood' });
  pen.box(2, 1, z, 4, 38, 21, look.wood, { stuff: 'wood' });
  pen.ball(5, 19, z + 7, 1.3, 1.3, 1.3, '#b5bcc8', { stuff: 'metal' });
  pen.box(7, 0, z, 16, 5, 32, STONE, { stuff: 'concrete', snowy: true });
  pen.box(6, 44, z, 14, 2.5, 34, look.wood, { stuff: 'wood', snowy: true });
}

// kind: boarded, shutters, lit or nothing
export function window(pen, z, y, w, h, look, kind = '', r = 0.5) {
  pen.box(0.6, y - 2, z, 3, h + 4, w + 4, look.wood, { stuff: 'wood' });
  if (kind === 'lit') pen.box(1.2, y, z, 3, h, w, '#ffc46a', { stuff: 'light', glow: 2.1 });
  else pen.box(1.2, y, z, 3, h, w, GLASS, { stuff: 'glass' });
  pen.box(2, y, z, 3, h, 1.8, look.wood);
  pen.box(2, y + h * 0.56, z, 3, 1.8, w, look.wood);
  pen.box(3.5, y - 4, z, 7, 2.4, w + 9, look.trim ?? look.wood, { snowy: true });
  if (kind === 'boarded') {
    for (const [at, turn] of [[0.22, 0.2], [0.5, -0.13], [0.8, 0.1 + r * 0.3]]) {
      pen.save();
      pen.move(4, y + h * at, z);
      pen.roll(turn + Math.PI / 2);
      pen.box(0, -w / 2 - 4, 0, 1.6, w + 8, 5.5, '#7a6248', { stuff: 'wood' });
      pen.restore();
    }
  }
  if (kind === 'shutters') {
    for (const side of [-1, 1]) pen.box(2.4, y - 1, z + side * (w / 2 + 6.5), 2, h + 2, 9, look.wood, { stuff: 'wood' });
  }
}

function roof(pen, w, d, y, tiles, wood, high) {
  const over = 9;
  const [W, D] = [w + over * 2, d + over * 2];
  const inset = Math.min(W, D) * 0.42;
  pen.box(0, y - 2, 0, W - 2, 5, D - 2, wood, { stuff: 'wood' });
  const long = W >= D;
  pen.box(0, y + 3, 0, W, high, D, tiles, { stuff: 'tiles', snowy: true,
    topX: long ? (W - inset * 2) / W : 0.012, topZ: long ? 0.012 : (D - inset * 2) / D });
  // The snow that has slid down to the edge, and the ice that hangs from it
  for (const [x, z, a, b] of [[0, D / 2 - 2, W * 0.94, 7], [0, -D / 2 + 2, W * 0.94, 7], [W / 2 - 2, 0, 7, D * 0.94], [-W / 2 + 2, 0, 7, D * 0.94]]) {
    pen.box(x, y + 2, z, a, 4.5, b, '#a9bdd8', { stuff: 'snow', topX: a > b ? 0.99 : 0.4, topZ: a > b ? 0.4 : 0.99 });
  }
  for (let i = 0; i < W / 11; i++) {
    const r = pick(i, Math.round(w + d), 6);
    if (r < 0.35) continue;
    pen.save();
    pen.move(-W / 2 + 6 + i * 11, y, D / 2 - 2);
    pen.lean(Math.PI);
    pen.cone(0, 0, 0, 1.3, 4 + r * 11, '#b9d2ea', { stuff: 'glass' });
    pen.restore();
  }
}

function chimney(pen, x, z, y) {
  pen.box(x, y, z, 20, 40, 20, '#6b5750', { stuff: 'brick' });
  pen.box(x, y + 38, z, 25, 5, 25, '#575f6c', { stuff: 'concrete', snowy: true });
  pen.box(x, y + 43, z, 12, 3, 12, '#14161c');
}

// The only house with warm light in it
export function school(pen, prop) {
  const [w, d] = [prop.w * TILE, prop.h * TILE];
  const look = { wall: '#93705e', wood: '#e6dccb', trim: '#c9bda9' };
  const high = 92;
  pen.save();
  pen.move((prop.x + prop.w / 2) * TILE, 0, (prop.y + prop.h / 2) * TILE);
  pen.box(0, 0, 0, w, high, d, look.wall, { stuff: 'brick' });
  pen.box(0, 0, 0, w + 4, 11, d + 4, STONE, { stuff: 'concrete' });
  pen.box(0, 45, 0, w + 3, 4, d + 3, look.trim, { stuff: 'plaster' });
  pen.box(0, high - 6, 0, w + 5, 6, d + 5, look.trim, { stuff: 'plaster' });
  sides(pen, w, d, (long, side) => {
    const count = Math.floor(long / 56);
    const step = long / count;
    for (let i = 0; i < count; i++) {
      const z = -long / 2 + step * (i + 0.5);
      const warm = side === 'north' || side === 'east';
      const middle = side === 'north' && i === Math.floor(count / 2);
      if (middle) {
        pen.box(1, 0, z, 5, 42, 44, look.trim, { stuff: 'plaster' });
        pen.box(2, 0, z, 5, 37, 36, '#4d3a2a', { stuff: 'wood' });
        pen.box(3, 4, z, 5, 30, 1.6, '#2b2018');
        pen.box(14, 0, z, 30, 5, 60, STONE, { stuff: 'concrete', snowy: true });
      } else window(pen, z, 15, 27, 26, look, warm && i % 3 !== 1 ? 'lit' : '');
      window(pen, z, 54, 27, 26, look, warm && pick(i, w, 3) > 0.62 ? 'lit' : '');
    }
  });
  roof(pen, w, d, high, '#47484f', '#4a3a30', 64);
  chimney(pen, w * 0.3, d * 0.1, high + 14);
  chimney(pen, -w * 0.34, -d * 0.05, high + 14);
  // The bell tower
  pen.move(0, 0, -d / 2 + 34);
  pen.box(0, high, 0, 62, 60, 62, look.wall, { stuff: 'brick' });
  for (const x of [-1, 1]) for (const z of [-1, 1]) pen.box(x * 27, high + 60, z * 27, 8, 32, 8, look.trim, { stuff: 'plaster' });
  pen.box(0, high + 59, 0, 66, 4, 66, look.trim, { stuff: 'plaster', snowy: true });
  pen.cone(0, high + 66, 0, 13, 22, '#a98a4a', { stuff: 'metal' });
  pen.box(0, high + 92, 0, 72, 4, 72, '#4a3a30', { stuff: 'wood' });
  pen.box(0, high + 96, 0, 74, 48, 74, '#47484f', { stuff: 'tiles', snowy: true, topX: 0.02, topZ: 0.02 });
  pen.bar([0, high + 140, 0], [0, high + 162, 0], 1, '#b8a05c', { stuff: 'metal' });
  pen.ball(0, high + 162, 0, 3, 3, 3, '#b8a05c', { stuff: 'metal' });
  pen.restore();
}

const roomAt = (map, tx, ty) => map.interiors.find((r) => tx >= r.x && ty >= r.y && tx < r.x + r.w && ty < r.y + r.h);
const BRICKS = { tiles: '#7f8894', stone: '#8d867b', wood: '#8a6f5e', concrete: '#7e828b' };

function outerWall(map, tx, ty) {
  const room = roomAt(map, tx, ty);
  return room && (tx === room.x || ty === room.y || tx === room.x + room.w - 1 || ty === room.y + room.h - 1);
}

// Rooms have no roof, so you can look into them from above.
export function wall(pen, map, tx, ty) {
  const [x, z] = [(tx + 0.5) * TILE, (ty + 0.5) * TILE];
  const color = BRICKS[roomAt(map, tx, ty)?.floor] ?? '#7e828b';
  const outer = outerWall(map, tx, ty);
  pen.box(x, 0, z, TILE, WALL, TILE, color, { stuff: 'brick' });
  pen.box(x, WALL, z, TILE + (outer ? 3 : 0), 3, TILE + (outer ? 3 : 0), '#4d5564', { stuff: 'concrete', snowy: outer });
}

// Whether the wall that something sits in runs up and down the map
const runsDown = (map, tx, ty) => ['wall', 'window'].includes(map.things[(ty - 1) * map.width + tx]) && ['wall', 'window'].includes(map.things[(ty + 1) * map.width + tx]);

// A window you can climb through, with some glass left in it
export function brokenWindow(pen, map, tx, ty) {
  const color = BRICKS[roomAt(map, tx, ty)?.floor] ?? '#7e828b';
  pen.save();
  pen.move((tx + 0.5) * TILE, 0, (ty + 0.5) * TILE);
  if (!runsDown(map, tx, ty)) pen.turn(Math.PI / 2); // x now goes through the wall
  pen.box(0, 0, 0, TILE, 17, TILE, color, { stuff: 'brick' });
  pen.box(0, 17, 0, TILE + 4, 2.5, TILE, '#6b5a45', { stuff: 'wood', snowy: true });
  pen.box(0, 47, 0, TILE, WALL - 47, TILE, color, { stuff: 'brick' });
  pen.box(0, WALL, 0, TILE + 3, 3, TILE, '#4d5564', { stuff: 'concrete', snowy: true });
  for (const z of [-15, 15]) pen.box(0, 19, z, 5, 28, 2.5, '#6b5a45', { stuff: 'wood' });
  for (const [z, h, lean] of [[-10, 9, 0.2], [-4, 5, -0.2], [8, 11, -0.25], [12, 7, 0.1]]) {
    pen.save();
    pen.move(0, 19, z);
    pen.roll(lean);
    pen.box(0, 0, 0, 1, h, 5, '#9cc4da', { stuff: 'glass', topZ: 0.1 });
    pen.restore();
  }
  pen.restore();
}

// What is left of the wall above a door
export function lintel(pen, map, door) {
  const color = BRICKS[roomAt(map, door.x, door.y)?.floor] ?? '#7e828b';
  const [x, z] = [(door.x + door.w / 2) * TILE, (door.y + door.h / 2) * TILE];
  const [w, d] = [door.w * TILE, door.h * TILE];
  const outer = outerWall(map, door.x, door.y);
  pen.box(x, DOORWAY, z, w, WALL - DOORWAY, d, color, { stuff: 'brick' });
  pen.box(x, DOORWAY - 2, z, w, 2.5, d, '#4a3b2c', { stuff: 'wood' });
  pen.box(x, WALL, z, w + (outer ? 3 : 0), 3, d + (outer ? 3 : 0), '#4d5564', { stuff: 'concrete', snowy: outer });
}

export function fence(pen, map, tx, ty) {
  const [x, z] = [(tx + 0.5) * TILE, (ty + 0.5) * TILE];
  const at = (dx, dy) => ['fence', 'gate'].includes(map.bare[(ty + dy) * map.width + tx + dx]);
  const steel = '#6d7a90';
  pen.box(x, 0, z, 5, FENCE + 4, 5, '#39445a', { stuff: 'metal' });
  pen.box(x, FENCE + 4, z, 7, 3, 7, '#b6c8de', { stuff: 'snow', topX: 0.5, topZ: 0.5 });
  for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
    if (!at(dx, dy)) continue;
    const [w, d] = [dx ? 16 : 1.2, dy ? 16 : 1.2];
    pen.box(x + dx * 8, 3, z + dy * 8, w, FENCE - 4, d, steel, { stuff: 'wire' });
    pen.box(x + dx * 8, FENCE - 1, z + dy * 8, dx ? 16 : 2.4, 2.4, dy ? 16 : 2.4, '#4b5870', { stuff: 'metal', snowy: true });
    pen.box(x + dx * 8, 0, z + dy * 8, dx ? 16 : 6, 4, dy ? 16 : 6, '#a9bdd8', { stuff: 'snow', topX: dx ? 1 : 0.3, topZ: dy ? 1 : 0.3 });
  }
}

// The posts of the school gate. Its two wings are drawn with the doors.
export function gatePosts(pen, { x, y, w }) {
  for (const px of [x * TILE - 2, (x + w) * TILE + 2]) {
    pen.box(px, 0, (y + 0.5) * TILE, 13, 52, 13, '#8a7a6c', { stuff: 'brick' });
    pen.box(px, 52, (y + 0.5) * TILE, 17, 4, 17, '#5a616e', { stuff: 'concrete', snowy: true });
  }
}
