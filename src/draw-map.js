// The map in the morning report: the town from far above, and the way
// someone went through it.
import { SURVIVORS, TILE } from './config.js';
import { GROUND, THINGS } from './map.js';
import { capital, partName } from './words.js';

const COLOR = {
  [GROUND.SNOW]: '#1a2438', [GROUND.ROAD]: '#2b3850', [GROUND.PAVING]: '#26324a', [GROUND.FLOOR]: '#3a4a68', [GROUND.STAIRS]: '#3a4a68' };
const SOLID = { forest: '#0c1220', fence: '#4c5c7a' };
// Yellow is the living, red the bite, and pale what was left of them.
const TRAIL = { alive: '#f3dfae', bite: '#ff8d86', turned: '#eef0f3' };

export const MAP_WIDTH = 640;
export const mapHeight = (map) => Math.round(MAP_WIDTH * (map.height / map.width));

export function drawRouteMap(ctx, town, map) {
  const size = MAP_WIDTH / map.width; // of a tile
  drawTiles(ctx, map, size);
  ctx.font = '600 10px "Segoe UI", system-ui, sans-serif';
  ctx.textAlign = 'center';
  for (const { id, name, x, y, w } of map.places) {
    ctx.fillStyle = id === 'school' ? TRAIL.alive : '#9fadc4';
    ctx.fillText(name, (x + w / 2) * size, y * size - 3);
  }
  drawTrail(ctx, town.route, size / TILE);
  drawMarks(ctx, town, size / TILE);
}

function drawTiles(ctx, map, size) {
  for (let y = 0; y < map.height; y++) {
    for (let x = 0; x < map.width; x++) {
      const i = y * map.width + x;
      const thing = map.things[i];
      ctx.fillStyle = SOLID[thing] ?? (THINGS[thing].opaque ? '#55688c' : COLOR[map.ground[i]]);
      ctx.fillRect(x * size, y * size, size + 0.5, size + 0.5);
    }
  }
}

function drawTrail(ctx, { points, marks }, scale) {
  const start = (kind) => marks.find((m) => m.kind === kind)?.at ?? Infinity;
  const count = points.length / 2;
  const [bite, turned] = [Math.min(start('bite'), start('turned')), start('turned')];
  ctx.lineWidth = 2;
  ctx.lineJoin = 'round';
  for (const [from, to, color, dash] of [[1, bite, TRAIL.alive, []], [bite, turned, TRAIL.bite, []], [turned, Infinity, TRAIL.turned, [3, 3]]]) {
    if (from > count) continue;
    ctx.strokeStyle = color;
    ctx.setLineDash(dash);
    ctx.beginPath();
    for (let i = from - 1; i < Math.min(to, count); i++) ctx.lineTo(points[i * 2] * scale, points[i * 2 + 1] * scale);
    ctx.stroke();
  }
  ctx.setLineDash([]);
}

function drawMarks(ctx, town, scale) {
  const { points, marks } = town.route;
  const { survivor, outcome } = town.report;
  // Someone who turned and stayed there needs only one of the two labels.
  const stayed = (m) => m.kind === 'turned' && Math.hypot(m.x - points.at(-2), m.y - points.at(-1)) < TILE * 3;
  const labels = marks.filter((m) => outcome === 'home' || !stayed(m)).map(({ kind, part, x, y }) => ({ x, y,
    text: { took: part && capital(partName(part)), bite: 'Bitten', turned: 'Turned', delivered: 'Passed through' }[kind],
    color: { bite: TRAIL.bite, turned: TRAIL.turned }[kind] ?? TRAIL.alive }));
  if (outcome !== 'home') labels.push({ x: points.at(-2), y: points.at(-1), text: `${SURVIVORS[survivor].name} was last here`, color: TRAIL.turned, last: true });
  const taken = [];
  ctx.textAlign = 'left';
  ctx.font = '600 12px "Segoe UI", system-ui, sans-serif';
  for (const { x, y, text, color, last } of labels) {
    const [px, py] = [x * scale, y * scale];
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.arc(px, py, last ? 5 : 3.5, 0, Math.PI * 2);
    ctx.fill();
    // To the right if there is room, and below any label that is there already
    const width = ctx.measureText(text).width;
    const left = px + 9 + width > MAP_WIDTH ? px - 9 - width : px + 9;
    let top = py - 6;
    while (taken.some((t) => left < t.left + t.width + 4 && t.left < left + width + 4 && Math.abs(t.top - top) < 14)) top += 14;
    taken.push({ left, top, width });
    ctx.lineWidth = 3;
    ctx.strokeStyle = '#05070d';
    ctx.strokeText(text, left, top + 10);
    ctx.fillText(text, left, top + 10);
  }
}
