// The ground of the town: snow, streets, paving and floors.
import { TILE } from './config.js';
import { GROUND, scatter } from './map.js';
import { box, line, oval } from './shapes.js';

const SNOW = [169, 188, 212];
const ROAD = [80, 91, 113];
const PAVING = [120, 132, 156];

// A steady "random" number for detail n of a tile
export const pick = (x, y, n) => scatter(x * 7 + n * 131, y * 13 + n * 57);

const at = (map, x, y) => map.ground[y * map.width + x];
const inTown = (map, x, y) => x >= 0 && y >= 0 && x < map.width && y < map.height;
const isRoad = (map, x, y) => inTown(map, x, y) && at(map, x, y) === GROUND.ROAD;

export function paintGround(ctx, map, tx, ty) {
  const x = tx * TILE;
  const y = ty * TILE;
  const type = at(map, tx, ty);
  if (type === GROUND.FLOOR || type === GROUND.STAIRS) {
    const kind = type === GROUND.STAIRS ? 'stairs' : map.interiors.find((r) => (
      tx >= r.x && ty >= r.y && tx < r.x + r.w && ty < r.y + r.h)).floor;
    FLOOR[kind](ctx, x, y, tx, ty);
  } else if (type === GROUND.SNOW) snow(ctx, x, y, tx, ty);
  else if (type === GROUND.ROAD) road(ctx, map, x, y, tx, ty);
  else paving(ctx, x, y, tx, ty);
}

// Snow that has blown over the edges of streets and squares
export function paintEdges(ctx, map, tx, ty) {
  const type = at(map, tx, ty);
  if (type !== GROUND.ROAD && type !== GROUND.PAVING) return;
  for (const [dx, dy] of [[0, -1], [0, 1], [-1, 0], [1, 0]]) {
    if (!inTown(map, tx + dx, ty + dy) || at(map, tx + dx, ty + dy) !== GROUND.SNOW) continue;
    for (let i = 0; i < 5; i++) {
      const r = pick(tx * 3 + dx, ty * 3 + dy, i);
      const along = (i + 0.5) * (TILE / 5);
      const x = tx * TILE + (dx ? (dx > 0 ? TILE : 0) : along);
      const y = ty * TILE + (dy ? (dy > 0 ? TILE : 0) : along);
      const deep = 4 + r * 9;
      oval(ctx, x + 1.5, y + 2, dx ? deep : 7, dy ? deep : 7, 'rgba(40, 52, 78, 0.22)');
      oval(ctx, x, y, dx ? deep : 7, dy ? deep : 7, 'rgb(172, 190, 214)');
    }
  }
}

function snow(ctx, x, y, tx, ty) {
  shaded(ctx, x, y, tx, ty, SNOW, 0.09);
  const r = pick(tx, ty, 1);
  if (r < 0.13) { // a drift, lit from above
    const w = 6 + pick(tx, ty, 20) * 13;
    const h = w * (0.25 + pick(tx, ty, 21) * 0.25);
    const [px, py] = [x + pick(tx, ty, 22) * TILE, y + pick(tx, ty, 23) * TILE];
    const turn = -0.5 + pick(tx, ty, 24) * 0.5; // the wind blows one way
    oval(ctx, px + 1, py + 2.5, w, h, 'rgba(120, 142, 176, 0.25)', turn);
    oval(ctx, px, py, w * 0.95, h * 0.9, 'rgba(200, 215, 235, 0.5)', turn);
  }
  for (let i = 0; i < 3; i++) {
    ctx.fillStyle = `rgba(240, 247, 255, ${0.2 + pick(tx, ty, 6 + i) * 0.5})`;
    ctx.fillRect(x + pick(tx, ty, 9 + i) * TILE, y + pick(tx, ty, 12 + i) * TILE, 1.2, 1.2);
  }
  if (r > 0.95) { // dry grass sticking out
    for (let i = 0; i < 5; i++) {
      line(ctx, [[x + 12 + i * 2, y + 20], [x + 8 + i * 4 + r, y + 12 - (i % 2) * 3]], 1, 'rgba(94, 84, 66, 0.7)');
    }
  }
}

function road(ctx, map, x, y, tx, ty) {
  shaded(ctx, x, y, tx, ty, ROAD, 0.12);
  const across = isRoad(map, tx - 1, ty) && isRoad(map, tx + 1, ty) && ty >= 40 && ty < 44;
  // Tire tracks in the frozen slush, running on from tile to tile
  const wave = (t, n) => Math.sin(t * 0.35 + n) * 3;
  for (const [lane, offset] of [[0, 26], [1, 12], [2, 24], [3, 10]]) {
    if (across && ty === 40 + lane) {
      line(ctx, [[x - 1, y + offset + wave(tx, lane)], [x + TILE + 1, y + offset + wave(tx + 1, lane)]], 6, 'rgba(38, 46, 64, 0.35)');
      line(ctx, [[x - 1, y + offset - 5 + wave(tx, lane)], [x + TILE + 1, y + offset - 5 + wave(tx + 1, lane)]], 2, 'rgba(170, 188, 214, 0.22)');
    }
    if (!across && isRoad(map, tx - lane, ty) && !isRoad(map, tx - lane - 1, ty)) {
      line(ctx, [[x + offset + wave(ty, lane), y - 1], [x + offset + wave(ty + 1, lane), y + TILE + 1]], 6, 'rgba(38, 46, 64, 0.35)');
      line(ctx, [[x + offset - 5 + wave(ty, lane), y - 1], [x + offset - 5 + wave(ty + 1, lane), y + TILE + 1]], 2, 'rgba(170, 188, 214, 0.22)');
    }
  }
  // Worn paint down the middle
  const worn = 0.16 + pick(tx, ty, 2) * 0.26;
  if (across && ty === 42 && tx % 2) box(ctx, x + 3, y - 2, 24, 4, 1, `rgba(214, 222, 234, ${worn})`);
  if (!across && isRoad(map, tx - 2, ty) && !isRoad(map, tx - 3, ty) && ty % 2) {
    box(ctx, x - 2, y + 3, 4, 24, 1, `rgba(214, 222, 234, ${worn})`);
  }
  const r = pick(tx, ty, 3);
  if (r < 0.12) oval(ctx, x + pick(tx, ty, 22) * TILE, y + pick(tx, ty, 23) * TILE, 6 + r * 80, 3 + r * 30, 'rgba(164, 183, 209, 0.3)', r * 9);
  else if (r > 0.9) crack(ctx, x, y, r, 'rgba(26, 32, 46, 0.55)');
}

function paving(ctx, x, y, tx, ty) {
  if (ty < 40 && tx > 35 && tx < 80) { // the old market square: round stones
    ctx.fillStyle = '#5f6b83';
    ctx.fillRect(x, y, TILE, TILE);
    for (let i = 0; i < 16; i++) {
      const row = Math.floor(i / 4);
      const light = Math.round(pick(tx * 4 + (i % 4), ty * 4 + row, 1) * 26);
      box(ctx, x + (i % 4) * 8 + (row % 2) * 2 - 0.5, y + row * 8 + 0.8, 7, 6.6, 2.6, `rgb(${108 + light}, ${120 + light}, ${144 + light})`);
    }
  } else {
    shaded(ctx, x, y, tx, ty, PAVING, 0.08);
    ctx.fillStyle = 'rgba(46, 56, 78, 0.38)';
    if (tx % 2 === 0) ctx.fillRect(x, y, 1.5, TILE);
    if (ty % 2 === 0) ctx.fillRect(x, y, TILE, 1.5);
    if (pick(tx, ty, 5) > 0.93) crack(ctx, x, y, pick(tx, ty, 4), 'rgba(40, 48, 68, 0.6)');
    if (ty > 44 && pick(tx, ty, 7) < 0.05) oval(ctx, x + 14, y + 16, 13, 9, 'rgba(24, 28, 40, 0.35)', 0.4); // oil
  }
  const r = pick(tx, ty, 3);
  if (r < 0.2) oval(ctx, x + pick(tx, ty, 22) * TILE, y + pick(tx, ty, 23) * TILE, 6 + r * 50, 3 + r * 24, 'rgba(172, 190, 214, 0.36)', r * 7);
}

const FLOOR = {
  tiles(ctx, x, y, tx, ty) {
    for (let i = 0; i < 4; i++) {
      const [cx, cy] = [i % 2, i >> 1];
      const dirt = Math.round(pick(tx * 2 + cx, ty * 2 + cy, 1) * 14);
      const base = (cx + cy) % 2 ? 122 : 98;
      ctx.fillStyle = `rgb(${base - dirt}, ${base + 3 - dirt}, ${base + 4 - dirt})`;
      ctx.fillRect(x + cx * 16, y + cy * 16, 15.4, 15.4);
    }
    litter(ctx, x, y, tx, ty);
  },
  stone(ctx, x, y, tx, ty) {
    const light = Math.round(pick(tx, ty, 1) * 16);
    ctx.fillStyle = '#554e46';
    ctx.fillRect(x, y, TILE, TILE);
    box(ctx, x + 0.8, y + 0.8, TILE - 1.6, TILE - 1.6, 1.5, `rgb(${112 + light}, ${102 + light}, ${90 + light})`);
    if (pick(tx, ty, 5) > 0.88) crack(ctx, x, y, pick(tx, ty, 4), 'rgba(40, 34, 28, 0.6)');
    litter(ctx, x, y, tx, ty);
  },
  wood(ctx, x, y, tx, ty) {
    for (let i = 0; i < 4; i++) {
      const light = Math.round(pick(Math.floor((tx + i) / 3), ty * 4 + i, 1) * 24);
      ctx.fillStyle = `rgb(${104 + light}, ${84 + light * 0.9}, ${62 + light * 0.7})`;
      ctx.fillRect(x, y + i * 8, TILE, 7.2);
      ctx.fillStyle = 'rgba(40, 28, 18, 0.75)';
      ctx.fillRect(x, y + i * 8 + 7.2, TILE, 0.8);
      if ((tx + i) % 3 === 0) ctx.fillRect(x, y + i * 8, 1, 8);
      ctx.fillStyle = 'rgba(50, 36, 24, 0.25)';
      ctx.fillRect(x + pick(tx, ty, i) * 16, y + i * 8 + 3, 12, 0.8);
    }
    litter(ctx, x, y, tx, ty);
  },
  concrete(ctx, x, y, tx, ty) {
    shaded(ctx, x, y, tx, ty, [104, 106, 112], 0.1);
    ctx.fillStyle = 'rgba(30, 32, 40, 0.35)';
    if (tx % 4 === 0) ctx.fillRect(x, y, 1.2, TILE);
    if (ty % 4 === 0) ctx.fillRect(x, y, TILE, 1.2);
    if (pick(tx, ty, 7) < 0.08) oval(ctx, x + 14, y + 16, 12, 8, 'rgba(20, 22, 30, 0.35)', 0.4); // oil
    if (pick(tx, ty, 5) > 0.93) crack(ctx, x, y, pick(tx, ty, 4), 'rgba(24, 26, 34, 0.6)');
    litter(ctx, x, y, tx, ty);
  },
  stairs(ctx, x, y) {
    for (let i = 0; i < 4; i++) {
      ctx.fillStyle = `rgb(${150 - i * 9}, ${136 - i * 9}, ${116 - i * 8})`;
      ctx.fillRect(x, y + i * 8, TILE, 8);
      ctx.fillStyle = 'rgba(236, 226, 206, 0.35)';
      ctx.fillRect(x, y + i * 8, TILE, 1);
      ctx.fillStyle = 'rgba(30, 24, 18, 0.65)';
      ctx.fillRect(x, y + i * 8 + 5.6, TILE, 2.4);
    }
  },
};

// Papers and splinters on the floor
function litter(ctx, x, y, tx, ty) {
  const r = pick(tx, ty, 8);
  if (r < 0.1) {
    ctx.save();
    ctx.translate(x + 8 + r * 140, y + 16);
    ctx.rotate(r * 60);
    box(ctx, -5, -3.5, 10, 7, 0.5, 'rgba(206, 204, 194, 0.7)');
    for (let i = 0; i < 3; i++) box(ctx, -3.5, -2 + i * 1.8, 7, 0.6, 0, 'rgba(70, 70, 76, 0.6)');
    ctx.restore();
  } else if (r > 0.93) {
    for (let i = 0; i < 4; i++) {
      line(ctx, [[x + 8 + i * 5, y + 10 + ((i * 7) % 12)], [x + 12 + i * 4, y + 12 + ((i * 11) % 9)]], 1.2, 'rgba(40, 32, 26, 0.6)');
    }
  }
}

// Soft light and dark patches that run across tiles
function shaded(ctx, x, y, tx, ty, [r, g, b], amount) {
  const cells = 4;
  const size = TILE / cells;
  for (let i = 0; i < cells * cells; i++) {
    const cx = i % cells;
    const cy = Math.floor(i / cells);
    const light = 1 + (smooth(tx + cx / cells, ty + cy / cells) - 0.5) * 2 * amount;
    ctx.fillStyle = `rgb(${Math.round(r * light)}, ${Math.round(g * light)}, ${Math.round(b * light)})`;
    ctx.fillRect(x + cx * size, y + cy * size, size + 0.5, size + 0.5);
  }
}

function smooth(x, y) {
  let sum = 0;
  for (const [scale, share, n] of [[6, 0.65, 1], [1.7, 0.35, 2]]) {
    const [u, v] = [x / scale, y / scale];
    const [x0, y0] = [Math.floor(u), Math.floor(v)];
    const ease = (t) => t * t * (3 - 2 * t);
    const [fx, fy] = [ease(u - x0), ease(v - y0)];
    const top = pick(x0, y0, n) * (1 - fx) + pick(x0 + 1, y0, n) * fx;
    const low = pick(x0, y0 + 1, n) * (1 - fx) + pick(x0 + 1, y0 + 1, n) * fx;
    sum += share * (top * (1 - fy) + low * fy);
  }
  return sum;
}

function crack(ctx, x, y, r, color) {
  const bend = (r * 97) % 10;
  line(ctx, [[x + 3, y + 8 + bend], [x + 12, y + 13], [x + 17, y + 9 + bend], [x + 28, y + 20]], 1, color);
  line(ctx, [[x + 12, y + 13], [x + 15, y + 24]], 0.8, color);
}
