// The town itself. It never changes, so everything solid in it is handed to
// the graphics card once, in squares that are only drawn when they are near
// the screen. Its ground is painted on canvases, which lie flat under it.
import { CAMERA, TILE } from './config.js';
import { brokenWindow, fence, gatePosts, house, lintel, school, wall } from './draw-buildings.js';
import { paintEdges, paintGround } from './draw-ground.js';
import { lampArm } from './draw-lamps.js';
import { LEFT_BEHIND, paintLeftBehind, paintRugs } from './draw-litter.js';
import { bareTree, fir, mountains, paintForestFloor } from './draw-nature.js';
import { leftBehind, prop } from './draw-props.js';
import { boards, signPost } from './draw-signs.js';
import { buffer, paintedTexture } from './gl.js';
import { NUMBERS, SHAPES, createPen } from './pen.js';

const CHUNK = 12; // tiles per square
const SHARP = 2; // painted dots for each pixel of the town
const KEPT = 40; // squares of painted ground to hold on to
const BEYOND = 5; // tiles of forest past the edge of the map

export function createTown3D(gl, map, createBatch) {
  const pieces = buildPieces(map, createBatch);
  const ground = createGround(gl, map);
  const signs = createBoards(gl, map);

  // Those that may show in a rectangle of the town. Tall things reach up the
  // screen, so the ones below it count as well.
  const near = ({ x0, y0, x1, y1 }) => pieces.filter((p) => p.x1 > x0 && p.x0 < x1 && p.y1 > y0 && p.y0 < y1);
  return {
    ground,
    signs,
    draw: (box) => near(box).forEach((p) => p.batch.draw()),
    drawAll: () => pieces.forEach((p) => p.batch.draw()),
  };
}

function buildPieces(map, createBatch) {
  const pens = new Map();
  const at = (key) => {
    if (!pens.has(key)) pens.set(key, createPen());
    return pens.get(key);
  };
  const by = (tx, ty) => at(`${Math.floor(tx / CHUNK)},${Math.floor(ty / CHUNK)}`);

  for (let ty = 0; ty < map.height; ty++) {
    for (let tx = 0; tx < map.width; tx++) {
      const thing = map.bare[ty * map.width + tx];
      if (THING[thing]) THING[thing](by(tx, ty), map, tx, ty);
    }
  }
  for (let ty = -BEYOND; ty < map.height + BEYOND; ty++) {
    for (let tx = -BEYOND; tx < map.width + BEYOND; tx++) {
      if (tx >= 0 && ty >= 0 && tx < map.width && ty < map.height) continue;
      if ((tx + ty) % 2 === 0) fir(by(tx, ty), tx, ty, 1.35);
    }
  }
  map.props.forEach((p, i) => {
    if (p.kind === 'house') house(at(`house ${i}`), p);
    else if (p.kind === 'school') school(at('school'), p);
    else prop(by(p.x, p.y), p);
  });
  for (const door of map.doors) if (door.id !== 'gate') lintel(by(door.x, door.y), map, door);
  gatePosts(by(map.gate.x, map.gate.y), map.gate);
  for (const lamp of map.lamps) lampArm(by(lamp.x, lamp.y), lamp);
  for (const sign of map.signs) signPost(by(sign.x, sign.y), sign);
  for (const [kind, tx, ty, turn] of LEFT_BEHIND) leftBehind(by(tx, ty), kind, tx, ty, turn);
  mountains(at('mountains'), map.width * TILE, map.height * TILE);

  return [...pens.values()].filter((pen) => pen.count).map((pen) => {
    const batch = createBatch();
    batch.fill(pen);
    batch.keep();
    return { batch, ...extent(pen) };
  });
}

const THING = {
  wall,
  window: brokenWindow,
  fence,
  forest: (pen, map, tx, ty) => fir(pen, tx, ty),
  tree: (pen, map, tx, ty) => bareTree(pen, tx, ty),
};

// The rectangle that everything a pen drew stands on
function extent({ lists }) {
  const out = { x0: Infinity, y0: Infinity, x1: -Infinity, y1: -Infinity };
  for (const shape of SHAPES) {
    const list = lists[shape];
    for (let i = 0; i < list.length; i += NUMBERS) {
      const wide = Math.abs(list[i]) + Math.abs(list[i + 3]) + Math.abs(list[i + 6]);
      const deep = Math.abs(list[i + 2]) + Math.abs(list[i + 5]) + Math.abs(list[i + 8]);
      out.x0 = Math.min(out.x0, list[i + 9] - wide);
      out.x1 = Math.max(out.x1, list[i + 9] + wide);
      out.y0 = Math.min(out.y0, list[i + 11] - deep);
      out.y1 = Math.max(out.y1, list[i + 11] + deep);
    }
  }
  return out;
}

// --- the ground ---

function createGround(gl, map) {
  const size = CHUNK * TILE;
  const chunks = new Map();
  let turn = 0;

  // One square: x, y, z, the way it faces, and the place in its picture
  const flat = (x0, y0, x1, y1, height) => new Float32Array([[x0, y0, 0, 0], [x0, y1, 0, 1], [x1, y1, 1, 1], [x0, y0, 0, 0], [x1, y1, 1, 1], [x1, y0, 1, 0]]
    .flatMap(([x, y, u, v]) => [x, height, y, 0, 1, 0, u, v]));
  const make = (data) => {
    const lines = gl.createVertexArray();
    gl.bindVertexArray(lines);
    buffer(gl, [3, 3, 2], data);
    gl.bindVertexArray(null);
    return lines;
  };
  const square = make(flat(0, 0, size, size, 0));
  const around = make(flat(-9000, -9000, map.width * TILE + 9000, map.height * TILE + 9000, -1.5));

  function painted(cx, cy) {
    const key = `${cx},${cy}`;
    let chunk = chunks.get(key);
    if (!chunk) {
      chunk = { texture: paintedTexture(gl, paintChunk(map, cx, cy)), used: turn };
      chunks.set(key, chunk);
      if (chunks.size > KEPT) {
        const [old] = [...chunks.entries()].sort((a, b) => a[1].used - b[1].used)[0];
        gl.deleteTexture(chunks.get(old).texture);
        chunks.delete(old);
      }
    }
    return chunk;
  }

  function squares({ x0, y0, x1, y1 }, spare) {
    const out = [];
    for (let cy = Math.max(0, Math.floor(y0 / size) - spare); cy <= Math.min(Math.ceil(map.height / CHUNK) - 1, Math.floor(y1 / size) + spare); cy++) {
      for (let cx = Math.max(0, Math.floor(x0 / size) - spare); cx <= Math.min(Math.ceil(map.width / CHUNK) - 1, Math.floor(x1 / size) + spare); cx++) out.push([cx, cy]);
    }
    return out;
  }

  return {
    // Draws what is in the box with a program that knows about light.
    draw(program, box) {
      turn++;
      let fresh = 0;
      gl.bindVertexArray(square);
      program.set({ uPlain: 0 });
      for (const [cx, cy] of squares(box, 0)) {
        fresh += chunks.has(`${cx},${cy}`) ? 0 : 1;
        const chunk = painted(cx, cy);
        chunk.used = turn;
        program.set({ uShift: [cx * size, 0, cy * size], uPicture: { unit: 0, texture: chunk.texture } });
        gl.drawArrays(gl.TRIANGLES, 0, 6);
      }
      gl.bindVertexArray(around);
      program.set({ uPlain: 1, uShift: [0, 0, 0] });
      gl.drawArrays(gl.TRIANGLES, 0, 6);
      // One square a frame just outside the screen, so walking never stutters
      if (fresh) return;
      const next = squares(box, 1).find(([cx, cy]) => !chunks.has(`${cx},${cy}`));
      if (next && chunks.size < KEPT) painted(...next).used = turn;
    },
  };
}

function paintChunk(map, cx, cy) {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = CHUNK * TILE * SHARP;
  const ctx = canvas.getContext('2d');
  ctx.scale(SHARP, SHARP);
  ctx.translate(-cx * CHUNK * TILE, -cy * CHUNK * TILE);

  // One extra tile on each side, for things that stick out over the edge.
  const eachTile = (paint) => {
    for (let y = Math.max(0, cy * CHUNK - 1); y < Math.min(map.height, (cy + 1) * CHUNK + 1); y++) {
      for (let x = Math.max(0, cx * CHUNK - 1); x < Math.min(map.width, (cx + 1) * CHUNK + 1); x++) {
        paint(x, y, map.bare[y * map.width + x]);
      }
    }
  };
  const inView = (x, y, w, h) => x < (cx + 1) * CHUNK + 1 && x + w > cx * CHUNK - 1
    && y < (cy + 1) * CHUNK + 1 && y + h > cy * CHUNK - 1;

  ctx.fillStyle = '#a9bcd4';
  ctx.fillRect(cx * CHUNK * TILE, cy * CHUNK * TILE, CHUNK * TILE, CHUNK * TILE);
  eachTile((x, y) => paintGround(ctx, map, x, y));
  eachTile((x, y) => paintEdges(ctx, map, x, y));
  paintRugs(ctx);
  eachTile((x, y, thing) => shadeBeside(ctx, map, x, y, thing));
  paintLeftBehind(ctx, inView);
  eachTile((x, y, thing) => thing === 'forest' && paintForestFloor(ctx, map, x, y));
  return canvas;
}

// The ground is darker where something stands on it.
const TALL = ['wall', 'window', 'building', 'low'];
function shadeBeside(ctx, map, tx, ty, thing) {
  if (TALL.includes(thing)) return;
  const [x, y] = [tx * TILE, ty * TILE];
  for (const [dx, dy] of [[0, -1], [0, 1], [-1, 0], [1, 0]]) {
    const beside = map.bare[(ty + dy) * map.width + tx + dx];
    if (!TALL.includes(beside)) continue;
    const deep = beside === 'low' ? 8 : 13;
    const from = [x + (dx > 0 ? TILE : 0), y + (dy > 0 ? TILE : 0)];
    const paint = ctx.createLinearGradient(from[0], from[1], from[0] - dx * deep, from[1] - dy * deep);
    paint.addColorStop(0, 'rgba(8, 10, 20, 0.5)');
    paint.addColorStop(1, 'rgba(8, 10, 20, 0)');
    ctx.fillStyle = paint;
    ctx.fillRect(x, y, TILE, TILE);
  }
}

// --- the boards of the road signs, which have words on them ---

function createBoards(gl, map) {
  const { canvas, data } = boards(map);
  const texture = paintedTexture(gl, canvas);
  const lines = gl.createVertexArray();
  gl.bindVertexArray(lines);
  buffer(gl, [3, 3, 2], data);
  gl.bindVertexArray(null);
  return {
    draw(program) {
      program.set({ uPlain: 0, uShift: [0, 0, 0], uPicture: { unit: 0, texture } });
      gl.bindVertexArray(lines);
      gl.drawArrays(gl.TRIANGLES, 0, data.length / 8);
    },
  };
}

// The part of the town that this picture can show
export const nearCamera = (view, far = CAMERA.reach) => {
  const { x0, y0, x1, y1 } = view.ground;
  const [x, , z] = view.eye;
  return { x0: Math.max(x0, x - far) - 90, x1: Math.min(x1, x + far) + 90, y0: Math.max(y0, z - far) - 40, y1: Math.min(Math.max(y1, z), z + far) + 150 };
};
