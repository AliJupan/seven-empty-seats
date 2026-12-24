// Bus parts, and the crates that may hide them.
import { TILE } from './config.js';
import { carriedPart } from './parts.js';

export function drawSpots(ctx, town, map) {
  for (const place of map.places) {
    place.spots.forEach(([tx, ty], i) => {
      if (!town.spots.includes(`${place.id}-${i}`)) return;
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

export function drawBottles(ctx, town, time) {
  town.bottles.forEach(({ x, y }, i) => {
    bottle(ctx, x, y, i * 1.9);
    // A small glint now and then, so they can be spotted
    const glint = Math.max(0, Math.sin(time * 1.4 + i * 2.1)) ** 12;
    if (glint < 0.05) return;
    ctx.fillStyle = `rgba(225, 245, 255, ${glint})`;
    ctx.fillRect(x - 5, y - 0.6, 10, 1.2);
    ctx.fillRect(x - 0.6, y - 5, 1.2, 10);
  });
  for (const flying of town.thrown) {
    const height = Math.sin((flying.left / flying.total) * Math.PI);
    ctx.fillStyle = 'rgba(10, 16, 30, 0.35)';
    ctx.fillRect(flying.x - 3, flying.y - 1, 6, 3);
    if (flying.kind === 'flare') flareStick(ctx, flying.x, flying.y - height * 26, time * 16);
    else bottle(ctx, flying.x, flying.y - height * 26, time * 16);
  }
}

export function drawFlares(ctx, town, time) {
  for (const { x, y, left } of town.flares) {
    flareStick(ctx, x, y, 0.4);
    const size = Math.min(1, left) * (5 + Math.sin(time * 31) + Math.sin(time * 47));
    ctx.fillStyle = 'rgba(200, 255, 236, 0.5)';
    ctx.beginPath();
    ctx.arc(x + 8, y + 3, size + 3, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = '#ffffff';
    ctx.beginPath();
    ctx.arc(x + 8, y + 3, size * 0.6, 0, Math.PI * 2);
    ctx.fill();
  }
}

// Two jaws with teeth: open while it waits, closed once it has snapped.
// Those that hold a zombie go on top of it, around the leg it drags.
export function drawTraps(ctx, town, onTop = false) {
  for (const { where, holds, ...trap } of town.traps) {
    if (where !== 'set' && where !== 'ground' || (holds !== null) !== onTop) continue;
    const { angle } = town.zombies.find((z) => z.id === holds) ?? { angle: null };
    const x = trap.x - (angle === null ? 0 : Math.cos(angle) * 13);
    const y = trap.y - (angle === null ? 0 : Math.sin(angle) * 13);
    const open = where === 'set';
    const wide = open ? 11 : holds === null ? 4 : 8;
    ctx.save();
    ctx.translate(x, y);
    ctx.fillStyle = 'rgba(10, 16, 30, 0.35)';
    ctx.beginPath();
    ctx.ellipse(1, 2, wide + 3, 14, 0, 0, Math.PI * 2);
    ctx.fill();
    box(ctx, -wide - 2, -2, wide * 2 + 4, 4, 1.5, '#3a3f49'); // the plate they turn on
    if (open) box(ctx, -4, -4, 8, 8, 2, '#59606d');
    ctx.strokeStyle = '#a9b3c2';
    ctx.lineWidth = 2.6;
    ctx.beginPath();
    ctx.ellipse(0, 0, wide, 12, 0, 0, Math.PI * 2);
    ctx.stroke();
    ctx.lineWidth = 1.6;
    ctx.beginPath();
    for (let i = 0; i < 12; i++) {
      const angle = ((i + 0.5) / 12) * Math.PI * 2;
      const [dx, dy] = [Math.cos(angle), Math.sin(angle)];
      ctx.moveTo(dx * wide, dy * 12);
      ctx.lineTo(dx * wide * (open ? 0.62 : 0.2), dy * (open ? 7.5 : 10));
    }
    ctx.stroke();
    ctx.restore();
  }
}

function flareStick(ctx, x, y, turn) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(turn);
  box(ctx, -8, -2.5, 16, 5, 2, '#1c2a30');
  box(ctx, -7, -1.8, 10, 3.6, 1.4, '#7fb0a4');
  ctx.restore();
}

function bottle(ctx, x, y, turn) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(turn);
  box(ctx, -7, -3.2, 11, 6.4, 2, '#12241f');
  box(ctx, -6.2, -2.4, 9.4, 4.8, 1.6, '#4f8f78');
  box(ctx, 3, -1.4, 5, 2.8, 0.8, '#4f8f78');
  box(ctx, -4.5, -1.6, 6, 1, 0.5, 'rgba(225, 245, 238, 0.7)');
  ctx.restore();
}
