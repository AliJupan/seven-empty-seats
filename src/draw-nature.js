// Trees: the firs that close the town in, and bare ones standing alone.
import { TILE } from './config.js';
import { pick } from './draw-ground.js';

export function paintForestFloor(ctx, map, tx, ty) {
  // Only where the forest is thick. At its edge the trees stand in the snow.
  const forest = (x, y) => x < 0 || y < 0 || x >= map.width || y >= map.height || map.things[y * map.width + x] === 'forest';
  if (![[1, 0], [-1, 0], [0, 1], [0, -1]].every(([dx, dy]) => forest(tx + dx, ty + dy))) return;
  ctx.fillStyle = '#2a3b4b';
  ctx.fillRect(tx * TILE, ty * TILE, TILE, TILE);
}

// Four skirts of branches, each smaller than the one below, under snow
export function fir(pen, tx, ty, size = 1) {
  const r = pick(tx, ty, 1);
  const wide = (17 + r * 7) * size;
  const high = (78 + r * 52) * size;
  pen.save();
  pen.move((tx + 0.5) * TILE + (pick(tx, ty, 2) - 0.5) * 11, 0, (ty + 0.5) * TILE + (pick(tx, ty, 3) - 0.5) * 11);
  pen.turn(r * 6);
  pen.lean((pick(tx, ty, 4) - 0.5) * 0.09);
  pen.disc(0, 0, 0, 3 * size, high * 0.3, '#3a2d25', { stuff: 'wood' });
  const greens = ['#26403f', '#2b4a45', '#2f514a', '#35594f'];
  for (let i = 0; i < 4; i++) {
    pen.turn(0.4);
    pen.cone(0, high * (0.11 + i * 0.2), 0, wide * (1 - i * 0.21), high * (0.42 - i * 0.03), greens[i], { stuff: 'fir', snowy: true });
  }
  pen.restore();
}

export function bareTree(pen, tx, ty) {
  const r = pick(tx, ty, 1);
  const bark = '#4d423d';
  const high = 34 + r * 16;
  pen.save();
  pen.move((tx + 0.5) * TILE, 0, (ty + 0.5) * TILE);
  pen.turn(r * 6);
  pen.ball(0, 0, 0, 12, 4.5, 11, '#a9bdd8', { stuff: 'snow' });
  pen.bar([0, 0, 0], [1.5, high, 1], 4, bark, { stuff: 'wood', topX: 0.6, topZ: 0.6 });
  for (let i = 0; i < 6; i++) {
    const angle = (i * Math.PI) / 3 + (pick(tx, ty, 10 + i) - 0.5) * 0.7;
    const long = 14 + pick(tx, ty, 20 + i) * 9;
    const from = high * (0.55 + (i % 3) * 0.2);
    const out = (share, up, aside = 0) => [Math.cos(angle + aside) * long * share, from + up, Math.sin(angle + aside) * long * share];
    pen.bar(out(0, 0), out(0.6, 9), 1.9, bark, { stuff: 'wood', topX: 0.6, topZ: 0.6 });
    for (const [share, up, aside] of [[1.25, 21, 0.1], [1.05, 13, 0.62], [1, 17, -0.55]]) pen.bar(out(0.6, 9), out(share, up, aside), 1, bark, { stuff: 'wood', topX: 0.3, topZ: 0.3 });
    const [mx, my, mz] = out(0.42, 8);
    pen.ball(mx, my, mz, 3.4, 1.4, 3.4, '#b6c8de', { stuff: 'snow' });
  }
  pen.restore();
}

// Far away, and only seen from the menu
export function mountains(pen, width, height) {
  for (let i = 0; i < 34; i++) {
    const angle = (i / 34) * Math.PI * 2;
    const r = pick(i, 3, 1);
    const far = 1.16 + pick(i, 3, 2) * 0.5;
    const size = 900 + r * 900;
    pen.save();
    pen.move(width / 2 + Math.cos(angle) * width * 0.75 * far, -40, height / 2 + Math.sin(angle) * height * 1.35 * far);
    pen.turn(r * 9);
    pen.cone(0, 0, 0, size, 620 + r * 700, '#3c4a63', { stuff: 'concrete', snowy: true });
    pen.restore();
  }
}
