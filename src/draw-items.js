// Bus parts, and the crates that may hide them.
import { TILE } from './config.js';
import { carriedPart } from './parts.js';

export function drawSpots(ctx, town, map) {
  for (const place of map.places) {
    place.spots.forEach(([tx, ty], i) => {
      const open = town.searched.includes(`${place.id}-${i}`);
      const x = tx * TILE;
      const y = ty * TILE;
      ctx.fillStyle = '#8a6a43';
      ctx.fillRect(x + 3, y + 3, 26, 26);
      ctx.fillStyle = open ? '#1d1610' : '#a98555';
      ctx.fillRect(x + 6, y + 6, 20, 20);
      ctx.strokeStyle = '#4b3722';
      ctx.lineWidth = 2;
      ctx.strokeRect(x + 4, y + 4, 24, 24);
      if (open) return;
      ctx.beginPath();
      ctx.moveTo(x + 6, y + 6);
      ctx.lineTo(x + 26, y + 26);
      ctx.moveTo(x + 26, y + 6);
      ctx.lineTo(x + 6, y + 26);
      ctx.stroke();
    });
  }
}

export function drawGroundParts(ctx, town) {
  for (const part of town.parts) {
    if (part.where === 'ground') drawPart(ctx, part.id, part.x, part.y);
  }
}

// On the back of whoever has it, the player or a zombie.
export function drawHeldPart(ctx, id, body) {
  drawPart(ctx, id, body.x - Math.cos(body.angle) * 13, body.y - Math.sin(body.angle) * 13);
}

export function drawCarried(ctx, town) {
  const part = carriedPart(town);
  if (part) drawHeldPart(ctx, part.id, town.player);
}

export function drawPart(ctx, id, x, y) {
  ctx.save();
  ctx.translate(x, y);
  LOOK[id](ctx);
  ctx.restore();
}

const LOOK = {
  fuel(ctx) {
    box(ctx, -8, -10, 16, 20, 3, '#c9a02c');
    box(ctx, -5, -7, 10, 3, 1, '#6e5614');
    box(ctx, 3, -13, 5, 5, 1, '#3a3f49');
  },
  chains(ctx) {
    ctx.strokeStyle = '#c3cad6';
    ctx.lineWidth = 2;
    for (const [x, y] of [[-5, -3], [1, -5], [6, 0], [2, 5], [-4, 4]]) {
      ctx.beginPath();
      ctx.arc(x, y, 3.5, 0, Math.PI * 2);
      ctx.stroke();
    }
  },
  keys(ctx) {
    ctx.strokeStyle = '#e2c46a';
    ctx.lineWidth = 2.5;
    ctx.beginPath();
    ctx.arc(-4, 0, 4, 0, Math.PI * 2);
    ctx.moveTo(0, 0);
    ctx.lineTo(9, 0);
    ctx.lineTo(9, 4);
    ctx.moveTo(5, 0);
    ctx.lineTo(5, 3);
    ctx.stroke();
  },
  battery(ctx) {
    box(ctx, -10, -6, 20, 13, 2, '#39506e');
    box(ctx, -8, -9, 5, 4, 1, '#c3cad6');
    box(ctx, 3, -9, 5, 4, 1, '#c3cad6');
  },
  belt(ctx) {
    ctx.strokeStyle = '#15181f';
    ctx.lineWidth = 6;
    ctx.beginPath();
    ctx.ellipse(0, 0, 9, 6, 0.4, 0, Math.PI * 2);
    ctx.stroke();
    ctx.strokeStyle = '#8c97a8';
    ctx.lineWidth = 2;
    ctx.stroke();
  },
};

function box(ctx, x, y, w, h, radius, color) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.roundRect(x, y, w, h, radius);
  ctx.fill();
}
