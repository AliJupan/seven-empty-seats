// Straight lines through the town, for light now and for zombies' eyes later.
import { TILE } from './config.js';
import { thingAt } from './map.js';

// Distance from (x, y) along an angle until something opaque, at most max.
export function castRay(map, x, y, angle, max) {
  const dx = Math.cos(angle);
  const dy = Math.sin(angle);
  let tx = Math.floor(x / TILE);
  let ty = Math.floor(y / TILE);
  const stepX = Math.sign(dx);
  const stepY = Math.sign(dy);
  const perX = dx === 0 ? Infinity : TILE / Math.abs(dx);
  const perY = dy === 0 ? Infinity : TILE / Math.abs(dy);
  let nextX = dx === 0 ? Infinity : ((stepX > 0 ? tx + 1 : tx) * TILE - x) / dx;
  let nextY = dy === 0 ? Infinity : ((stepY > 0 ? ty + 1 : ty) * TILE - y) / dy;

  for (;;) {
    const distance = Math.min(nextX, nextY);
    if (distance >= max) return max;
    if (nextX < nextY) {
      tx += stepX;
      nextX += perX;
    } else {
      ty += stepY;
      nextY += perY;
    }
    if (thingAt(map, tx, ty).opaque) return distance;
  }
}

// Outline of everything visible between two angles. "into" lets light reach
// slightly into a wall, so its face can be seen.
export function visibleShape(map, x, y, from, to, max, rays, into = 12) {
  const points = [];
  for (let i = 0; i <= rays; i++) {
    const angle = from + ((to - from) * i) / rays;
    const length = Math.min(max, castRay(map, x, y, angle, max) + into);
    points.push({ x: x + Math.cos(angle) * length, y: y + Math.sin(angle) * length });
  }
  return points;
}
