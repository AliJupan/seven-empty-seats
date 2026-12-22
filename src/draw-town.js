// Draws the town itself. It never changes, so it is painted once in large
// squares, which are then reused every frame.
import { TILE } from './config.js';
import { paintBuildingShadow, paintFence, paintGate, paintHouse, paintSchool, paintWall, paintWindow } from './draw-buildings.js';
import { paintEdges, paintGround } from './draw-ground.js';
import { paintLamp } from './draw-lamps.js';
import { paintBareTree, paintFir, paintForestFloor } from './draw-nature.js';
import { PROPS, paintLeftBehind, paintRugs, paintSign } from './draw-props.js';

const CHUNK = 12; // tiles per square

export function createTownPainter(map) {
  const chunks = new Map();
  let scale = 0;

  // One square a frame just outside the screen, so walking never stutters.
  function paintAhead(view, size, pixels) {
    const last = (length) => Math.ceil((length * TILE) / size) - 1;
    for (let cy = Math.max(0, Math.floor(view.y / size) - 1); cy <= Math.min(last(map.height), Math.floor((view.y + view.height) / size) + 1); cy++) {
      for (let cx = Math.max(0, Math.floor(view.x / size) - 1); cx <= Math.min(last(map.width), Math.floor((view.x + view.width) / size) + 1); cx++) {
        const key = `${cx},${cy}`;
        if (chunks.has(key)) continue;
        chunks.set(key, paintChunk(map, cx, cy, scale, pixels));
        return;
      }
    }
  }

  return function drawTown(ctx, view) {
    if (scale !== view.scale) {
      chunks.clear();
      scale = view.scale;
    }
    const size = CHUNK * TILE;
    const pixels = Math.round(size * scale);
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.fillStyle = '#05070d';
    ctx.fillRect(0, 0, ctx.canvas.width, ctx.canvas.height);

    let painted = false;
    const lastX = Math.min(Math.ceil((map.width * TILE) / size) - 1, Math.floor((view.x + view.width) / size));
    const lastY = Math.min(Math.ceil((map.height * TILE) / size) - 1, Math.floor((view.y + view.height) / size));
    for (let cy = Math.max(0, Math.floor(view.y / size)); cy <= lastY; cy++) {
      for (let cx = Math.max(0, Math.floor(view.x / size)); cx <= lastX; cx++) {
        const key = `${cx},${cy}`;
        if (!chunks.has(key)) {
          chunks.set(key, paintChunk(map, cx, cy, scale, pixels));
          painted = true;
        }
        ctx.drawImage(chunks.get(key),
          Math.round((cx * size - view.x) * scale), Math.round((cy * size - view.y) * scale));
      }
    }
    if (!painted) paintAhead(view, size, pixels);
  };
}

function paintChunk(map, cx, cy, scale, pixels) {
  const canvas = document.createElement('canvas');
  canvas.width = pixels;
  canvas.height = pixels;
  const ctx = canvas.getContext('2d');
  ctx.scale(scale, scale);
  ctx.translate(-cx * CHUNK * TILE, -cy * CHUNK * TILE);

  // One extra tile on each side, for things that stick out over the edge.
  const eachTile = (paint) => {
    for (let y = Math.max(0, cy * CHUNK - 1); y < Math.min(map.height, (cy + 1) * CHUNK + 1); y++) {
      for (let x = Math.max(0, cx * CHUNK - 1); x < Math.min(map.width, (cx + 1) * CHUNK + 1); x++) {
        paint(x, y, map.things[y * map.width + x]);
      }
    }
  };
  const inView = (x, y, w, h) => x < (cx + 1) * CHUNK + 1 && x + w > cx * CHUNK - 1
    && y < (cy + 1) * CHUNK + 1 && y + h > cy * CHUNK - 1;
  const props = map.props.filter((prop) => inView(prop.x, prop.y, prop.w, prop.h));
  const buildings = props.filter((prop) => prop.kind === 'house' || prop.kind === 'school');

  eachTile((x, y) => paintGround(ctx, map, x, y));
  eachTile((x, y) => paintEdges(ctx, map, x, y));
  paintRugs(ctx);
  for (const prop of buildings) paintBuildingShadow(ctx, prop);
  for (const room of map.interiors) if (inView(room.x, room.y, room.w, room.h)) paintWallShade(ctx, map, room);
  paintLeftBehind(ctx, inView);
  for (const prop of props) {
    const paint = { ...PROPS, house: paintHouse, school: paintSchool }[prop.kind];
    paint(ctx, prop.x * TILE, prop.y * TILE, prop.w * TILE, prop.h * TILE, prop);
  }
  eachTile((x, y, thing) => THING[thing]?.(ctx, map, x, y));
  eachTile((x, y, thing) => thing === 'forest' && paintFir(ctx, x, y));
  for (const lamp of map.lamps) if (inView(lamp.x - 1, lamp.y - 1, 2, 2)) paintLamp(ctx, lamp);
  for (const sign of map.signs) if (inView(sign.x - 3, sign.y - 1, 6, 4)) paintSign(ctx, sign);
  return canvas;
}

const THING = {
  forest: (ctx, map, x, y) => paintForestFloor(ctx, map, x, y),
  tree: (ctx, map, x, y) => paintBareTree(ctx, x, y),
  wall: paintWall,
  window: paintWindow,
  fence: paintFence,
  gate: paintGate,
};

// Walls darken the floor beside them, and shade the ground outside.
function paintWallShade(ctx, map, room) {
  const [x0, x1] = [room.x + room.w, room.y + room.h];
  ctx.fillStyle = 'rgba(22, 32, 58, 0.24)';
  ctx.fillRect(x0 * TILE, room.y * TILE + 10, 12, room.h * TILE);
  ctx.fillRect(room.x * TILE + 10, x1 * TILE, room.w * TILE - 10, 12);
  for (let y = room.y; y < room.y + room.h; y++) {
    for (let x = room.x; x < room.x + room.w; x++) {
      const wall = (tx, ty) => ['wall', 'window'].includes(map.things[ty * map.width + tx]);
      if (wall(x, y)) continue;
      ctx.fillStyle = 'rgba(10, 10, 18, 0.32)';
      if (wall(x, y - 1)) ctx.fillRect(x * TILE, y * TILE, TILE, 7);
      if (wall(x - 1, y)) ctx.fillRect(x * TILE, y * TILE, 7, TILE);
    }
  }
}
