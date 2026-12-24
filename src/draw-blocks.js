// Army roadblocks: concrete barriers with wire on top. Which streets have
// one differs from game to game, so they are drawn on top of the town.
import { TILE } from './config.js';
import { pick } from './draw-ground.js';

export function drawBlocks(pen, mark, town, map) {
  for (const block of map.blocks) {
    if (!town.blocks.includes(block.id)) continue;
    const upright = block.h > block.w;
    const long = Math.max(block.w, block.h);
    pen.save();
    pen.move((block.x + (upright ? 0.5 : 0)) * TILE, 0, (block.y + (upright ? 0 : 0.5)) * TILE);
    if (upright) pen.turn(Math.PI / 2); // always drawn along x
    for (let i = 0; i < long; i++) {
      const [tx, ty] = [block.x + (upright ? 0 : i), block.y + (upright ? i : 0)];
      const tile = ty * map.width + tx;
      pen.save();
      pen.move((i + 0.5) * TILE, 0, 0);
      if (town.gaps.includes(tile)) rubble(pen, i);
      else {
        mark((tx + 0.5) * TILE + 4, (ty + 0.5) * TILE + 4, 0, 23, 23, 0, 0.55);
        barrier(pen, pick(block.x + i, block.y, 40), i);
      }
      pen.restore();
    }
    pen.restore();
  }
}

function barrier(pen, chance, i) {
  pen.save();
  pen.turn((chance - 0.5) * 0.14);
  pen.box(0, 0, 0, 31, 9, 23, '#8f96a3', { stuff: 'concrete' });
  pen.box(0, 9, 0, 31, 20, 17, '#8f96a3', { stuff: 'concrete', topZ: 0.6, snowy: true });
  if (i % 3 === 1) {
    for (let k = 0; k < 4; k++) pen.box(-12 + k * 8, 2, 11.8, 4.4, 6, 0.8, '#c9a13a', { stuff: 'paint' });
  }
  for (const x of [-8, 0, 8]) { // coils of wire
    pen.save();
    pen.move(x, 34, 0);
    pen.lean(1.3 + chance * 0.3);
    pen.ring(0, 0, 0, 8, 8, 1.1, '#aab6c8', { stuff: 'metal' });
    pen.restore();
  }
  pen.restore();
}

function rubble(pen, seed) {
  for (let i = 0; i < 9; i++) {
    const r = pick(i, seed, 9);
    pen.save();
    pen.move((pick(i, seed, 1) - 0.5) * 34, 0, (pick(i, seed, 2) - 0.5) * 30);
    pen.turn(r * 6);
    pen.box(0, 0, 0, 5 + r * 8, 3 + r * 5, 5 + r * 4, i % 2 ? '#8f96a3' : '#6d7480', { stuff: 'concrete' });
    pen.restore();
  }
}
