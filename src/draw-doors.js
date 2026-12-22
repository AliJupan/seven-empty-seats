// Doors change during play, so they are drawn fresh over the painted town.
import { DOOR, ESCAPE, TILE } from './config.js';
import { paintGate } from './draw-buildings.js';

export function drawDoors(ctx, town, map) {
  drawGate(ctx, town.doors.find((d) => d.id === 'gate'), map);
  for (const door of town.doors) {
    if (door.id === 'gate') continue;
    const place = map.doors.find((d) => d.id === door.id);
    ctx.save();
    ctx.translate(place.x * TILE, place.y * TILE);
    let length = place.w * TILE;
    if (place.h > place.w || isSideways(map, place)) {
      // Turn it, so every door can be drawn lying left to right.
      length = place.h * TILE;
      ctx.transform(0, 1, 1, 0, 0, 0);
    }
    PAINT[door.state](ctx, length, door);
    ctx.restore();
  }
}

// It only takes damage on the last night.
function drawGate(ctx, door, map) {
  const { x, y, w } = map.gate;
  if (door?.state !== 'broken') for (let tx = x; tx < x + w; tx++) paintGate(ctx, map, tx, y);
  if (!door) return;
  ctx.save();
  ctx.translate(x * TILE, y * TILE);
  if (door.state === 'broken') {
    PAINT.broken(ctx, w * TILE);
    ctx.translate(6, 16);
    PAINT.broken(ctx, w * TILE - 12);
  } else cracks(ctx, w * TILE, ((ESCAPE.gate - door.strength) / ESCAPE.gate) * 16);
  ctx.restore();
}

// One-tile doors sit in a wall that runs up and down.
const isSideways = (map, { x, y, w, h }) => w === h && map.things[(y - 1) * map.width + x] === 'wall';

const PAINT = {
  closed(ctx, length, door) {
    leaf(ctx, 0, 11, length, 10);
    ctx.fillStyle = '#2f2115';
    if (length > TILE) ctx.fillRect(length / 2 - 1, 11, 2, 10);
    // Cracks show how much more it can take.
    cracks(ctx, length, DOOR.strength - door.strength);
  },
  locked(ctx, length, door) {
    PAINT.closed(ctx, length, door);
    ctx.fillStyle = '#c9ced6';
    ctx.fillRect(length / 2 - 5, 12, 10, 8);
    ctx.fillStyle = '#20242e';
    ctx.fillRect(length / 2 - 1, 14, 2, 4);
  },
  open(ctx, length) {
    if (length > TILE) {
      leaf(ctx, 0, 2, 5, 28);
      leaf(ctx, length - 5, 2, 5, 28);
    } else leaf(ctx, 0, 2, 5, 28);
  },
  broken(ctx, length) {
    for (let i = 0; i < length / 10; i++) {
      ctx.save();
      ctx.translate(6 + i * 10, 10 + ((i * 7) % 13));
      ctx.rotate(i * 1.9);
      leaf(ctx, -7, -2, 14, 4);
      ctx.restore();
    }
  },
};

function cracks(ctx, length, damage) {
  ctx.strokeStyle = '#1b120b';
  ctx.lineWidth = 1.5;
  for (let i = 0; i < damage; i++) {
    const x = ((i * 0.37 + 0.2) % 1) * (length - 8);
    ctx.beginPath();
    ctx.moveTo(x, 12);
    ctx.lineTo(x + 6, 16);
    ctx.lineTo(x + 2, 20);
    ctx.stroke();
  }
}

function leaf(ctx, x, y, w, h) {
  ctx.fillStyle = '#7a5a38';
  ctx.fillRect(x, y, w, h);
  ctx.strokeStyle = '#3f2c1a';
  ctx.lineWidth = 1;
  ctx.strokeRect(x + 0.5, y + 0.5, w - 1, h - 1);
}
