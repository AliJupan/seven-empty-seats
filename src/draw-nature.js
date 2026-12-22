// Trees: the firs that close the town in, and bare ones standing alone.
import { TILE } from './config.js';
import { pick } from './draw-ground.js';
import { line, oval } from './shapes.js';

export function paintForestFloor(ctx, map, tx, ty) {
  // Only where the forest is thick. At its edge the trees stand in the snow.
  const forest = (x, y) => x < 0 || y < 0 || x >= map.width || y >= map.height || map.things[y * map.width + x] === 'forest';
  if (![[1, 0], [-1, 0], [0, 1], [0, -1]].every(([dx, dy]) => forest(tx + dx, ty + dy))) return;
  ctx.fillStyle = '#141f29';
  ctx.fillRect(tx * TILE, ty * TILE, TILE, TILE);
}

export function paintFir(ctx, tx, ty) {
  const r = pick(tx, ty, 1);
  const x = (tx + 0.5) * TILE + (pick(tx, ty, 2) - 0.5) * 11;
  const y = (ty + 0.5) * TILE + (pick(tx, ty, 3) - 0.5) * 11;
  const size = 17 + r * 7;
  const turn = r * 6;
  oval(ctx, x + 5, y + 7, size, size * 0.95, 'rgba(6, 10, 20, 0.4)');
  // Rings of branches, each higher and lighter, with snow on their tips
  ring(ctx, x, y, size, turn, 11, '#1b2f35');
  ring(ctx, x - 0.5, y - 1, size * 0.8, turn + 0.3, 10, '#8fa6bf');
  ring(ctx, x + 0.5, y + 0.5, size * 0.74, turn + 0.3, 10, '#26424a');
  ring(ctx, x - 1, y - 1.5, size * 0.52, turn + 0.7, 8, '#b4c7dc');
  ring(ctx, x, y - 0.3, size * 0.45, turn + 0.7, 8, '#315159');
  oval(ctx, x - 1, y - 1.5, size * 0.17, size * 0.15, '#dce7f4');
}

function ring(ctx, x, y, radius, turn, points, color) {
  ctx.fillStyle = color;
  ctx.beginPath();
  for (let i = 0; i < points * 2; i++) {
    const angle = turn + (i * Math.PI) / points;
    const out = radius * (i % 2 ? 0.62 : 1);
    ctx.lineTo(x + Math.cos(angle) * out, y + Math.sin(angle) * out);
  }
  ctx.fill();
}

export function paintBareTree(ctx, tx, ty) {
  const r = pick(tx, ty, 1);
  const x = (tx + 0.5) * TILE;
  const y = (ty + 0.5) * TILE;
  oval(ctx, x, y, 13, 12, 'rgba(196, 211, 232, 0.7)'); // snow piled around the trunk
  const branches = [];
  for (let i = 0; i < 6; i++) {
    const angle = r * 6 + (i * Math.PI) / 3 + (pick(tx, ty, 10 + i) - 0.5) * 0.7;
    const long = 15 + pick(tx, ty, 20 + i) * 7;
    const mid = [x + Math.cos(angle) * long * 0.5, y + Math.sin(angle) * long * 0.5];
    branches.push([3, [[x, y], mid]]);
    branches.push([1.8, [mid, [x + Math.cos(angle + 0.12) * long, y + Math.sin(angle + 0.12) * long]]]);
    branches.push([1.3, [mid, [x + Math.cos(angle + 0.62) * long * 0.85, y + Math.sin(angle + 0.62) * long * 0.85]]]);
    branches.push([1.3, [mid, [x + Math.cos(angle - 0.55) * long * 0.8, y + Math.sin(angle - 0.55) * long * 0.8]]]);
  }
  for (const [width, points] of branches) line(ctx, points.map(([px, py]) => [px + 4, py + 6]), width, 'rgba(30, 42, 68, 0.28)');
  for (const [width, points] of branches) line(ctx, points, width, '#3b3331');
  for (const [width, points] of branches) line(ctx, points.map(([px, py]) => [px - 0.6, py - 0.9]), width * 0.4, 'rgba(214, 226, 242, 0.75)');
  oval(ctx, x, y, 5.5, 5.5, '#2c2625');
  oval(ctx, x - 0.5, y - 0.5, 4, 4, '#4f4440');
  oval(ctx, x - 1.5, y - 1.8, 2.8, 2, '#cddaeb');
}
