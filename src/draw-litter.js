// Flat things painted on the ground: papers, clothes, broken glass and rugs.
import { TILE } from './config.js';
import { pick } from './draw-ground.js';
import { box, line, oval } from './shapes.js';

// Things nobody bumps into: [kind, tile x, tile y, turn]. The flat ones are
// painted here, and the others are in draw-props.js.
export const LEFT_BEHIND = [
  ['suitcase', 29.5, 41.2, 0.5], ['clothes', 30.6, 42.1, 0], ['papers', 47, 42.6, 0], ['glass', 59.2, 43.2, 0],
  ['manhole', 74, 41.6, 0], ['manhole', 38.6, 42.4, 0], ['manhole', 84, 30, 0], ['manhole', 69, 60.5, 0],
  ['suitcase', 86.5, 36.4, 2], ['papers', 89, 37, 1], ['barrier', 80.4, 42.8, 0.3], ['glass', 92.8, 42.6, 0],
  ['clothes', 97, 36.7, 1], ['papers', 56.6, 27.6, 2], ['basket', 47.3, 27.4, 0.4], ['papers', 64.6, 32, 0],
  ['basket', 60, 32.6, 2], ['suitcase', 70.4, 51, 1.2], ['tire', 66, 56, 0], ['tire', 47.6, 67.6, 0], ['glass', 70.4, 61.6, 0],
  ['barrier', 71.5, 46.2, 1.4], ['papers', 25, 41.4, 0], ['glass', 83, 27, 0], ['clothes', 82.6, 14, 0],
  ['suitcase', 107, 42.4, 1], ['glass', 74, 52.4, 0], ['papers', 100, 62.6, 0], ['barrier', 112, 46, 0.4], ['manhole', 118.6, 42.4, 0],
  ['tire', 131, 36.5, 0], ['tire', 29.6, 37.6, 0], ['papers', 16.6, 20.4, 0], ['clothes', 131, 45, 0], ['glass', 126, 42.8, 0],
];

export function paintLeftBehind(ctx, inView) {
  LEFT_BEHIND.forEach(([kind, tx, ty, turn], i) => {
    if (!LITTER[kind] || !inView(tx - 1, ty - 1, 3, 3)) return;
    ctx.save();
    ctx.translate(tx * TILE, ty * TILE);
    ctx.rotate(turn);
    LITTER[kind](ctx, i);
    ctx.restore();
  });
}

const LITTER = {
  clothes(ctx) {
    oval(ctx, 0, 0, 10, 6, '#48596f', 0.4);
    oval(ctx, 8, 6, 7, 4, '#7d7663', -0.5);
    line(ctx, [[-8, -2], [-15, 4]], 4, '#48596f');
  },
  papers(ctx, seed) {
    for (let i = 0; i < 5; i++) {
      ctx.save();
      ctx.translate((pick(seed, i, 1) - 0.5) * 52, (pick(seed, i, 2) - 0.5) * 34);
      ctx.rotate(pick(seed, i, 3) * 6);
      box(ctx, -5, -3.5, 10, 7, 0.5, '#c4cad3');
      box(ctx, -3.5, -2, 7, 0.7, 0, '#6b7484');
      box(ctx, -3.5, 0, 5, 0.7, 0, '#6b7484');
      ctx.restore();
    }
  },
  glass(ctx, seed) {
    for (let i = 0; i < 16; i++) {
      const px = (pick(seed, i, 1) - 0.5) * 34;
      const py = (pick(seed, i, 2) - 0.5) * 22;
      line(ctx, [[px, py], [px + 2.5, py + 1.5]], 1.3, 'rgba(206, 228, 246, 0.8)');
    }
  },
  manhole(ctx) {
    oval(ctx, 0, 0, 12, 12, '#2a3140');
    oval(ctx, 0, 0, 10.5, 10.5, '#454f62');
    for (let i = -2; i <= 2; i++) line(ctx, [[-7 + Math.abs(i), i * 3.6], [7 - Math.abs(i), i * 3.6]], 1.4, '#2f3747');
  },
};

// Rugs under the furniture in the apartments
export function paintRugs(ctx) {
  for (const [tx, ty, w, h, color] of [[93, 13, 3, 3, '#48586f'], [93, 20.4, 3, 4, '#5c5a44'], [93, 28.6, 3, 4, '#4f5f58'],
    [102, 13.4, 3, 3, '#5c5a44'], [102, 20.6, 3, 4, '#48586f'], [102, 28.4, 3, 4, '#5a4c40']]) {
    const [x, y] = [tx * TILE, ty * TILE];
    box(ctx, x, y, w * TILE, h * TILE, 2, 'rgba(196, 188, 166, 0.55)');
    box(ctx, x + 3, y + 3, w * TILE - 6, h * TILE - 6, 1, color);
    ctx.strokeStyle = 'rgba(206, 198, 174, 0.4)';
    ctx.lineWidth = 2;
    ctx.strokeRect(x + 11, y + 11, w * TILE - 22, h * TILE - 22);
    ctx.beginPath();
    ctx.ellipse(x + w * 16, y + h * 16, w * 6, h * 6, 0, 0, Math.PI * 2);
    ctx.stroke();
  }
}
