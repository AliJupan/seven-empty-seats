// Army roadblocks: concrete barriers with wire on top. Which streets have
// one differs from game to game, so they are drawn over the painted town.
import { TILE } from './config.js';
import { pick } from './draw-ground.js';
import { box, line, oval } from './shapes.js';

export function drawBlocks(ctx, town, map) {
  for (const block of map.blocks) {
    if (!town.blocks.includes(block.id)) continue;
    const upright = block.h > block.w;
    const length = Math.max(block.w, block.h);
    ctx.save();
    ctx.translate(block.x * TILE, block.y * TILE);
    if (upright) ctx.transform(0, 1, 1, 0, 0, 0); // always drawn left to right
    for (let i = 0; i < length; i++) {
      const tile = (block.y + (upright ? i : 0)) * map.width + block.x + (upright ? 0 : i);
      if (town.gaps.includes(tile)) rubble(ctx, i * TILE);
      else {
        barrier(ctx, i * TILE, pick(block.x + i, block.y, 40), i);
        wire(ctx, i * TILE);
      }
    }
    ctx.restore();
  }
}

function barrier(ctx, x, chance, i) {
  ctx.save();
  ctx.translate(x + TILE / 2, TILE / 2);
  ctx.rotate((chance - 0.5) * 0.14);
  box(ctx, -15, -5, 32, 18, 3, 'rgba(8, 14, 30, 0.35)');
  box(ctx, -15.5, -9, 31, 18, 2.5, '#565c67');
  box(ctx, -15.5, -5, 31, 9, 2, '#858c98');
  if (i % 3 === 1) for (let k = 0; k < 4; k++) box(ctx, -13 + k * 7, -4, 4, 7, 0.5, '#b0903c');
  oval(ctx, -4 + chance * 6, -5, 9 + chance * 4, 3.4, 'rgba(214, 226, 242, 0.9)');
  ctx.restore();
}

function rubble(ctx, x) {
  for (let i = 0; i < 5; i++) box(ctx, x + 2 + i * 6, 6 + ((i * 11) % 17), 6, 4.5, 1, i % 2 ? '#6d7480' : '#565c67');
}

function wire(ctx, from) {
  const coils = [];
  for (let x = from; x <= from + TILE; x += 1.6) {
    coils.push([x + Math.cos(x * 0.62) * 4, TILE / 2 + Math.sin(x * 0.62) * 6]);
  }
  line(ctx, coils, 0.9, 'rgba(190, 200, 214, 0.6)');
}
