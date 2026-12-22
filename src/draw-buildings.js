// Houses, the school and the walls of the places you can enter.
import { TILE } from './config.js';
import { pick } from './draw-ground.js';
import { box, line, oval } from './shapes.js';

const FRONT = 15; // height of the wall you see below a roof
const HOUSES = [
  { tiles: '#4b566b', wall: '#6d6a68', wood: '#4a4038' },
  { tiles: '#6a5149', wall: '#837b6c', wood: '#54402f' },
  { tiles: '#475a57', wall: '#6f7a80', wood: '#3f4a4c' },
];
const LIT = { north: '#cbd9ea', west: '#bccce1', south: '#a5b7cf', east: '#8d9fba' };

// Moonlight falls from the top left, so shadows lie to the lower right.
export function paintBuildingShadow(ctx, { x, y, w, h }) {
  const [x0, y0, x1, y1] = [x * TILE, y * TILE, (x + w) * TILE, (y + h) * TILE];
  for (const [far, strength] of [[24, 0.16], [14, 0.2]]) {
    ctx.fillStyle = `rgba(22, 32, 58, ${strength})`;
    ctx.beginPath();
    for (const [px, py] of [[x1, y0 + 4], [x1 + far, y0 + far], [x1 + far, y1 + far], [x0 + far, y1 + far], [x0 + 4, y1]]) ctx.lineTo(px, py);
    ctx.fill();
  }
}

export function paintHouse(ctx, x, y, w, h, prop) {
  const look = HOUSES[(prop.x * 3 + prop.y) % HOUSES.length];
  front(ctx, x, y + h - FRONT, w, look, prop);
  roof(ctx, x, y, w, h - FRONT, look.tiles, prop);
}

export function paintSchool(ctx, x, y, w, h, prop) {
  ctx.fillStyle = '#6b5a50';
  ctx.fillRect(x, y, w, h);
  front(ctx, x, y + h - FRONT, w, { wall: '#6b5a50', wood: '#473a31' }, prop);
  roof(ctx, x, y + 15, w - 15, h - FRONT - 15, '#5d4b45', prop);
  // The only warm windows in town
  const lit = (wx, wy, ww, wh) => {
    box(ctx, wx - 2, wy - 2, ww + 4, wh + 4, 1, '#3c302a');
    box(ctx, wx, wy, ww, wh, 0.5, '#ffd98a');
    box(ctx, wx + ww * 0.1, wy + wh * 0.1, ww * 0.8, wh * 0.45, 0.5, '#fff0c0');
    ctx.fillStyle = '#5a4636';
    if (ww > wh) for (const share of [1 / 3, 2 / 3]) ctx.fillRect(wx + ww * share - 1, wy, 2, wh);
    else for (const share of [1 / 3, 2 / 3]) ctx.fillRect(wx, wy + wh * share - 1, ww, 2);
  };
  for (let i = 40; i < w - 40; i += 72) lit(x + i, y + 3, 34, 9);
  for (let i = 50; i < h - 40; i += 90) lit(x + w - 12, y + i, 9, 34);
  // The bell tower
  const bx = x + w * 0.42;
  const by = y + h * 0.36;
  box(ctx, bx + 10, by + 12, 58, 58, 2, 'rgba(20, 30, 54, 0.35)');
  box(ctx, bx, by, 58, 58, 2, '#5d4b45');
  face(ctx, [[bx, by], [bx + 58, by], [bx + 29, by + 29]], LIT.north);
  face(ctx, [[bx, by], [bx, by + 58], [bx + 29, by + 29]], LIT.west);
  face(ctx, [[bx, by + 58], [bx + 58, by + 58], [bx + 29, by + 29]], LIT.south);
  face(ctx, [[bx + 58, by], [bx + 58, by + 58], [bx + 29, by + 29]], LIT.east);
  oval(ctx, bx + 29, by + 29, 4, 4, '#a98a4a');
}

// The wall towards the bottom of the screen, with dark windows
function front(ctx, x, y, w, { wall, wood }, prop) {
  ctx.fillStyle = wall;
  ctx.fillRect(x, y, w, FRONT);
  ctx.fillStyle = 'rgba(14, 18, 32, 0.35)';
  ctx.fillRect(x, y, w, 4); // under the eaves
  const count = Math.max(1, Math.floor(w / 46));
  const step = w / count;
  for (let i = 0; i < count; i++) {
    const wx = x + step * (i + 0.5) - 9;
    const r = pick(prop.x + i, prop.y, 4);
    if (i === Math.floor(count / 2)) {
      box(ctx, wx + 1, y + 2, 16, FRONT - 2, 1, '#1e1813');
      box(ctx, wx + 2.5, y + 3, 13, FRONT - 3, 0.5, wood);
      oval(ctx, wx + 13, y + 10, 1, 1, '#c0c6d0');
      continue;
    }
    box(ctx, wx, y + 3, 18, 9, 1, wood);
    box(ctx, wx + 1.5, y + 4, 15, 7, 0.5, r < 0.3 ? '#0e131e' : '#1f2c42');
    if (r >= 0.3) line(ctx, [[wx + 4, y + 9.5], [wx + 8, y + 5]], 1, 'rgba(160, 188, 224, 0.4)');
    else { // boarded up
      line(ctx, [[wx, y + 5], [wx + 18, y + 9]], 2.4, '#7a6248');
      line(ctx, [[wx, y + 10], [wx + 18, y + 6]], 2.4, '#6a5440');
    }
    box(ctx, wx - 1, y + 12, 20, 2, 1, '#c3d2e6');
  }
}

// Four slopes of tiles, most of them under snow
function roof(ctx, x, y, w, h, tiles, prop) {
  const inset = Math.min(w, h) * 0.42;
  const ridge = w >= h ? [[x + inset, y + h / 2], [x + w - inset, y + h / 2]] : [[x + w / 2, y + inset], [x + w / 2, y + h - inset]];
  const [a, b] = ridge;
  const [nw, ne, se, sw] = [[x, y], [x + w, y], [x + w, y + h], [x, y + h]];
  const slopes = w >= h
    ? { north: [nw, ne, b, a], south: [sw, se, b, a], west: [nw, sw, a], east: [ne, se, b] }
    : { north: [nw, ne, a], south: [sw, se, b], west: [nw, sw, b, a], east: [ne, se, b, a] };
  const shade = { north: 0, west: 0.06, south: 0.2, east: 0.32 };

  for (const [side, points] of Object.entries(slopes)) {
    ctx.save();
    trace(ctx, points);
    ctx.clip();
    ctx.fillStyle = tiles;
    ctx.fillRect(x, y, w, h);
    ctx.fillStyle = 'rgba(10, 14, 26, 0.35)'; // rows of tiles
    if (side === 'north' || side === 'south') for (let i = 0; i < h; i += 7) ctx.fillRect(x, y + i, w, 1.6);
    else for (let i = 0; i < w; i += 7) ctx.fillRect(x + i, y, 1.6, h);
    ctx.fillStyle = `rgba(8, 12, 26, ${shade[side]})`;
    ctx.fillRect(x, y, w, h);
    ctx.restore();
  }

  // Snow with a ragged edge and bare patches where it slid off
  const snow = new Path2D();
  const wobble = (n) => 3 + pick(prop.x + n, prop.y, 5) * 8;
  const edge = [];
  const around = [[nw, ne, 0, 1], [ne, se, -1, 0], [se, sw, 0, -1], [sw, nw, 1, 0]];
  let n = 0;
  for (const [from, to, ix, iy] of around) {
    const length = Math.hypot(to[0] - from[0], to[1] - from[1]);
    const parts = Math.max(3, Math.round(length / 15));
    for (let i = 1; i < parts; i++) {
      const deep = wobble(n++);
      edge.push([from[0] + ((to[0] - from[0]) * i) / parts + ix * deep, from[1] + ((to[1] - from[1]) * i) / parts + iy * deep]);
    }
  }
  edge.forEach(([px, py], i) => {
    const [qx, qy] = edge[(i + 1) % edge.length];
    if (i === 0) snow.moveTo((px + qx) / 2, (py + qy) / 2);
    else snow.quadraticCurveTo(px, py, (px + qx) / 2, (py + qy) / 2);
  });
  snow.closePath();
  const bare = Math.round((w * h) / 26000) + 1;
  for (let i = 0; i < bare; i++) {
    const px = x + w * (0.15 + pick(prop.x, prop.y, 30 + i) * 0.7);
    const py = y + h * (0.15 + pick(prop.x, prop.y, 40 + i) * 0.7);
    const size = 9 + pick(prop.x, prop.y, 50 + i) * 15;
    snow.moveTo(px + size, py);
    snow.ellipse(px, py, size, size * 0.6, 0, 0, Math.PI * 2);
    snow.moveTo(px + size * 1.5, py + size * 0.5);
    snow.ellipse(px + size * 0.9, py + size * 0.5, size * 0.6, size * 0.35, 0, 0, Math.PI * 2);
  }
  ctx.save();
  ctx.clip(snow, 'evenodd');
  for (const [side, points] of Object.entries(slopes)) face(ctx, points, LIT[side]);
  ctx.restore();
  line(ctx, ridge, 3, 'rgba(228, 237, 248, 0.8)');
  line(ctx, [a, b].map(([px, py]) => [px + 1, py + 2.5]), 1.5, 'rgba(70, 88, 122, 0.5)');

  // Icicles along the lower edge
  for (let i = 6; i < w - 4; i += 9) {
    const long = 2 + pick(prop.x + i, prop.y, 6) * 6;
    ctx.fillStyle = 'rgba(204, 224, 246, 0.75)';
    ctx.beginPath();
    ctx.moveTo(x + i - 1.5, y + h);
    ctx.lineTo(x + i + 1.5, y + h);
    ctx.lineTo(x + i, y + h + long);
    ctx.fill();
  }
  chimney(ctx, x + w * 0.68, y + h * 0.24);
  if (w * h > 60000) chimney(ctx, x + w * 0.22, y + h * 0.62);
}

function chimney(ctx, x, y) {
  box(ctx, x + 6, y + 8, 24, 24, 1, 'rgba(26, 36, 62, 0.4)');
  box(ctx, x, y, 22, 22, 1, '#574a47');
  for (let i = 0; i < 3; i++) line(ctx, [[x, y + 5 + i * 6], [x + 22, y + 5 + i * 6]], 0.8, 'rgba(20, 16, 18, 0.5)');
  box(ctx, x + 5, y + 5, 12, 12, 1, '#0d1018');
  box(ctx, x - 1, y - 2, 24, 5, 2.5, '#d5e1f0');
  box(ctx, x - 2, y - 1, 5, 18, 2.5, '#c6d5e8');
}

// The top of a wall around rooms: bricks, or snow where it meets the sky
export function paintWall(ctx, map, tx, ty) {
  const x = tx * TILE;
  const y = ty * TILE;
  ctx.fillStyle = '#2b3240';
  ctx.fillRect(x, y, TILE, TILE);
  for (let i = 0; i < 4; i++) {
    for (let j = -1; j < 2; j++) {
      const light = Math.round(pick(tx * 2 + j, ty * 4 + i, 1) * 16);
      const bx = Math.max(x, x + j * 16 + (i % 2) * 8 + 0.6);
      const end = Math.min(x + TILE, x + (j + 1) * 16 + (i % 2) * 8 - 0.6);
      if (end > bx) box(ctx, bx, y + i * 8 + 0.6, end - bx, 6.8, 0.8, `rgb(${62 + light}, ${68 + light}, ${84 + light})`);
    }
  }
  // Snow lies along the outside of the outer walls.
  const room = map.interiors.find((r) => tx >= r.x && ty >= r.y && tx < r.x + r.w && ty < r.y + r.h);
  if (!room) return;
  const color = 'rgba(190, 206, 228, 0.85)';
  const deep = 9 + pick(tx, ty, 2) * 5;
  if (ty === room.y) box(ctx, x - 1, y - 1, TILE + 2, deep, 4, color);
  if (ty === room.y + room.h - 1) box(ctx, x - 1, y + TILE - deep + 1, TILE + 2, deep, 4, color);
  if (tx === room.x) box(ctx, x - 1, y - 1, deep, TILE + 2, 4, color);
  if (tx === room.x + room.w - 1) box(ctx, x + TILE - deep + 1, y - 1, deep, TILE + 2, 4, color);
}

export function paintWindow(ctx, map, tx, ty) {
  const x = tx * TILE;
  const y = ty * TILE;
  paintWall(ctx, map, tx, ty);
  box(ctx, x + 1, y + 1, TILE - 2, TILE - 2, 1, '#3e3226');
  box(ctx, x + 5, y + 5, TILE - 10, TILE - 10, 1, '#5f8da8');
  box(ctx, x + 5, y + 5, TILE - 10, 9, 1, '#83b2cb');
  line(ctx, [[x + 9, y + 23], [x + 20, y + 9]], 2, 'rgba(226, 242, 252, 0.6)');
  line(ctx, [[x + 15, y + 24], [x + 24, y + 13]], 1, 'rgba(226, 242, 252, 0.45)');
}

export function paintFence(ctx, map, tx, ty) {
  const x = tx * TILE;
  const y = ty * TILE;
  const across = ['fence', 'gate'].includes(map.things[ty * map.width + tx + 1]) || ['fence', 'gate'].includes(map.things[ty * map.width + tx - 1]);
  const down = map.things[(ty + 1) * map.width + tx] === 'fence' || map.things[(ty - 1) * map.width + tx] === 'fence';
  const left = map.things[ty * map.width + tx - 1] === 'fence' || !down ? 0 : 16;
  const right = ['fence', 'gate'].includes(map.things[ty * map.width + tx + 1]) || !down ? TILE : 16;
  if (across) {
    ctx.fillStyle = 'rgba(28, 38, 60, 0.3)';
    ctx.fillRect(x + left, y + 22, right - left, 7);
    for (let i = left; i < right; i += 6) line(ctx, [[x + i, y + 10], [x + i + 6, y + 21]], 0.8, '#59667e');
    for (let i = left; i < right; i += 6) line(ctx, [[x + i + 6, y + 10], [x + i, y + 21]], 0.8, '#59667e');
    line(ctx, [[x + left, y + 10], [x + right, y + 10]], 2, '#39455a');
    line(ctx, [[x + left, y + 9], [x + right, y + 9]], 1.2, 'rgba(206, 220, 238, 0.8)');
    line(ctx, [[x + left, y + 21], [x + right, y + 21]], 1.6, '#39455a');
  }
  if (down) {
    line(ctx, [[x + 16, y], [x + 16, y + TILE]], 3, '#39455a');
    line(ctx, [[x + 15, y], [x + 15, y + TILE]], 1.2, 'rgba(206, 220, 238, 0.7)');
  }
  box(ctx, x + 12, y + 8, 8, 16, 1.5, '#262f40');
  oval(ctx, x + 16, y + 9, 4.5, 3, '#cfdcec');
}

export function paintGate(ctx, map, tx, ty) {
  const x = tx * TILE;
  const y = ty * TILE;
  ctx.fillStyle = 'rgba(28, 38, 60, 0.35)';
  ctx.fillRect(x, y + 20, TILE, 9);
  for (let i = 0; i < 4; i++) {
    const light = Math.round(pick(tx * 4 + i, ty, 1) * 20);
    box(ctx, x + i * 8 + 0.4, y + 7 + (i % 2), 7.2, 16, 1, `rgb(${98 + light}, ${72 + light}, ${42 + light})`);
  }
  ctx.fillStyle = '#39332c'; // iron bands
  ctx.fillRect(x, y + 10, TILE, 2.4);
  ctx.fillRect(x, y + 18, TILE, 2.4);
  for (let i = 0; i < 4; i++) oval(ctx, x + 4 + i * 8, y + 11.2, 1, 1, '#a2aab8');
  box(ctx, x, y + 5.5, TILE, 3, 1.5, 'rgba(210, 223, 240, 0.85)');
}

function trace(ctx, points) {
  ctx.beginPath();
  for (const [x, y] of points) ctx.lineTo(x, y);
  ctx.closePath();
}

function face(ctx, points, color) {
  ctx.fillStyle = color;
  trace(ctx, points);
  ctx.fill();
}
