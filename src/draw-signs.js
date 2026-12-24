// Road signs: wooden boards on a post, tipped back so they can be read from
// above. Their words are painted on one picture that all of them share.
import { TILE } from './config.js';
import { box } from './shapes.js';

const LINE = 21; // from one board to the next
const FACE = 18; // how high a board is
const FOOT = 30; // where the lowest one hangs
const TIP = 0.85; // radians back from upright
const SHARP = 3;
const FONT = '600 13px "Segoe UI", system-ui, sans-serif';

export function boards(map) {
  const all = map.signs.flatMap((sign) => sign.lines.map((text, i) => ({ sign, text, i })));
  const canvas = document.createElement('canvas');
  canvas.width = 160 * SHARP;
  canvas.height = Math.max(1, all.length) * (FACE + 2) * SHARP;
  const ctx = canvas.getContext('2d');
  ctx.scale(SHARP, SHARP);
  ctx.font = FONT;
  ctx.textBaseline = 'middle';
  const [height, out] = [canvas.height / SHARP, []];
  all.forEach(({ sign, text, i }, row) => {
    const y = row * (FACE + 2) + 1;
    const wide = ctx.measureText(text).width + 16;
    box(ctx, 0, y, wide, FACE, 2, '#5b4227');
    box(ctx, 1, y + 1, wide - 2, FACE - 2, 1.5, '#8a6a43');
    ctx.fillStyle = 'rgba(38, 26, 14, 0.35)';
    for (const at of [5, 11]) ctx.fillRect(2, y + at, wide - 4, 0.8);
    ctx.fillStyle = '#fff6df';
    ctx.fillText(text, 8, y + FACE / 2 + 0.5);
    box(ctx, 0, y, wide, 2.6, 1.3, '#d2deed');

    // Upright at its foot, then tipped away from the camera
    const up = (sign.lines.length - 1 - i) * LINE;
    const at = (share) => [FOOT + (up + share * FACE) * Math.cos(TIP), sign.y * TILE + 4 - (up + share * FACE) * Math.sin(TIP)];
    const [x0, x1] = [sign.x * TILE - wide / 2, sign.x * TILE + wide / 2];
    const corner = (x, share) => [x, ...at(share), 0, Math.sin(TIP), Math.cos(TIP), (x === x0 ? 0 : wide) / 160, (y + FACE * (1 - share)) / height];
    out.push(...corner(x0, 0), ...corner(x1, 0), ...corner(x1, 1), ...corner(x0, 0), ...corner(x1, 1), ...corner(x0, 1));
  });
  return { canvas, data: new Float32Array(out) };
}

export function signPost(pen, sign) {
  const high = FOOT + sign.lines.length * LINE * Math.cos(TIP);
  const [x, z] = [sign.x * TILE, sign.y * TILE];
  const back = sign.lines.length * LINE * Math.sin(TIP);
  pen.box(x, 0, z - 1, 5, FOOT + 4, 5, '#6a4f30', { stuff: 'wood' });
  pen.bar([x, FOOT, z + 1], [x, high - 2, z + 1 - back], 2.4, '#6a4f30', { stuff: 'wood' });
  pen.bar([x, 0, z - 2 - back * 0.8], [x, high - 6, z - back * 0.8], 2, '#6a4f30', { stuff: 'wood' });
}
