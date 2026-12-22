// Everything standing or lying around: cars, stalls, furniture, litter.
import { TILE } from './config.js';
import { pick } from './draw-ground.js';
import { box, line, oval } from './shapes.js';

const SHADOW = 'rgba(20, 28, 50, 0.4)';
const SNOW = '#c6d5e8';

export const PROPS = {
  bus(ctx, x, y, w, h) {
    box(ctx, x + 12, y + 12, w - 6, h - 2, 12, SHADOW);
    for (const wy of [40, h - 66]) { // wheels
      box(ctx, x + 2, y + wy, 8, 30, 3, '#14171f');
      box(ctx, x + w - 10, y + wy, 8, 30, 3, '#14171f');
    }
    box(ctx, x + 6, y, w - 12, h - 2, 11, '#7c5a1c');
    box(ctx, x + 8, y + 2, w - 16, h - 6, 10, '#c5933a');
    box(ctx, x + 11, y + 12, w - 22, 17, 4, '#1d2634'); // windshield
    line(ctx, [[x + 18, y + 26], [x + 34, y + 15]], 2, 'rgba(170, 200, 232, 0.45)');
    for (let i = 0; i < 6; i++) { // side windows
      box(ctx, x + 8, y + 40 + i * 37, 5, 28, 1, '#1d2634');
      box(ctx, x + w - 13, y + 40 + i * 37, 5, 28, 1, '#1d2634');
    }
    box(ctx, x + 17, y + 36, w - 34, h - 52, 6, '#d3a349');
    for (const wy of [64, 150, 232]) { // roof hatches
      box(ctx, x + w / 2 - 13, y + wy, 26, 20, 2, '#8c6723');
      box(ctx, x + w / 2 - 11, y + wy + 2, 22, 16, 2, '#b98a34');
    }
    // Snow that the group hasn't cleared yet
    box(ctx, x + 19, y + 92, w - 40, 48, 14, SNOW);
    box(ctx, x + 22, y + 178, w - 50, 44, 14, SNOW);
    oval(ctx, x + w - 30, y + 262, 14, 9, SNOW);
    box(ctx, x + 11, y, 16, 6, 2, '#fff2c4');
    box(ctx, x + w - 27, y, 16, 6, 2, '#fff2c4');
  },

  // Drawn facing right, then turned to fit the street
  car(ctx, x, y, w, h, prop) {
    ctx.save();
    if (w < h) {
      ctx.translate(x + w, y);
      ctx.rotate(Math.PI / 2);
    } else ctx.translate(x, y);
    const color = ['#5a5f6b', '#3d566b', '#5b6650'][(prop.x + prop.y) % 3];
    const dark = ['#444852', '#2d4152', '#454e3d'][(prop.x + prop.y) % 3];
    box(ctx, 9, 12, 120, 52, 14, SHADOW);
    for (const wx of [18, 88]) {
      box(ctx, wx, 5, 22, 7, 2, '#12151c');
      box(ctx, wx, 52, 22, 7, 2, '#12151c');
    }
    box(ctx, 3, 8, 122, 48, 14, dark);
    box(ctx, 5, 10, 118, 44, 13, color);
    box(ctx, 30, 13, 66, 38, 8, '#161d2a'); // all the glass
    box(ctx, 44, 15, 36, 34, 5, color);
    line(ctx, [[84, 18], [92, 30], [85, 38], [93, 46]], 1, 'rgba(200, 220, 240, 0.65)'); // broken windshield
    line(ctx, [[92, 30], [96, 24]], 1, 'rgba(200, 220, 240, 0.65)');
    box(ctx, 41, 14, 37, 27, 9, SNOW);
    box(ctx, 7, 14, 20, 34, 8, SNOW);
    oval(ctx, 109, 24, 9, 9, SNOW);
    oval(ctx, 113, 43, 7, 4, 'rgba(92, 66, 44, 0.6)'); // rust
    box(ctx, 119, 14, 5, 9, 2, '#9aa6b8');
    box(ctx, 119, 41, 5, 9, 2, '#39404d');
    box(ctx, 3, 14, 4, 8, 1, '#4d3a36');
    box(ctx, 3, 42, 4, 8, 1, '#4d3a36');
    // The driver left in a hurry.
    ctx.translate(70, 54);
    ctx.rotate(0.9);
    box(ctx, -26, -2, 28, 5, 2, dark);
    box(ctx, -22, -1, 14, 2.5, 1, '#1d2634');
    ctx.restore();
  },

  pump(ctx, x, y, w, h) {
    box(ctx, x + 4, y + 7, w, h - 4, 6, SHADOW);
    box(ctx, x + 1, y + 3, w - 2, h - 6, 5, '#8d97a8');
    box(ctx, x + 3, y + 5, w - 6, h - 10, 4, '#6e788b');
    for (const px of [8, w - 28]) {
      box(ctx, x + px, y + 7, 20, 17, 2, '#22405a');
      box(ctx, x + px + 1.5, y + 8.5, 17, 14, 1.5, '#3d6c8c');
      box(ctx, x + px + 4, y + 11, 12, 5, 0.5, '#0f1722');
      box(ctx, x + px, y + 5, 20, 5, 2.5, SNOW);
    }
    line(ctx, [[x + 27, y + 18], [x + 33, y + 25], [x + 40, y + 31], [x + 44, y + 36]], 2, '#14171f'); // a hose left hanging
    box(ctx, x + 42, y + 34, 7, 3, 1, '#9aa6b8');
  },

  stall(ctx, x, y, w, h, prop) {
    box(ctx, x + 9, y + 10, w, h, 2, SHADOW);
    box(ctx, x + 2, y + h - 14, w - 4, 13, 1, '#5b452c'); // the counter
    for (let i = 0; i < 7; i++) {
      const color = ['#6f7f52', '#a08748', '#8a7358', '#5f5a49'][Math.floor(pick(prop.x + i, prop.y, 1) * 4)];
      box(ctx, x + 6 + i * 17, y + h - 11, 13, 9, 1, '#3e2f1e');
      for (let j = 0; j < 4; j++) oval(ctx, x + 9 + i * 17 + (j % 2) * 6, y + h - 8.5 + (j >> 1) * 4, 2.6, 2.2, color);
    }
    const [color, pale] = [['#8a6b3c', '#b9b3a2'], ['#3f5f7a', '#aebacb'], ['#566b4c', '#b3bba9']][(prop.x + prop.y) % 3];
    const deep = h - 16;
    for (let i = 0; i < w / 16; i++) { // cloth, hanging in scallops
      ctx.fillStyle = i % 2 ? pale : color;
      ctx.fillRect(x + i * 16, y, 16, deep);
      oval(ctx, x + i * 16 + 8, y + deep, 8, 5, i % 2 ? pale : color);
      ctx.fillStyle = 'rgba(16, 22, 38, 0.16)';
      ctx.fillRect(x + i * 16 + 11, y, 5, deep + 2);
    }
    ctx.fillStyle = 'rgba(16, 22, 38, 0.22)';
    ctx.fillRect(x, y + deep * 0.55, w, deep * 0.45);
    const tear = w * (0.2 + pick(prop.x, prop.y, 2) * 0.5);
    ctx.fillStyle = '#1a2030';
    ctx.beginPath();
    for (const [px, py] of [[tear, deep], [tear + 5, deep - 16], [tear + 11, deep - 9], [tear + 14, deep + 1]]) ctx.lineTo(x + px, y + py);
    ctx.fill();
    for (let i = 0; i < 4; i++) { // snow weighing it down
      const r = pick(prop.x, prop.y, 10 + i);
      oval(ctx, x + 14 + i * 32 + r * 10, y + 11 + r * 8, 15 + r * 6, 7 + r * 3, 'rgba(200, 215, 234, 0.92)');
    }
    box(ctx, x, y - 1, w, 7, 3, SNOW);
  },

  shelf(ctx, x, y, w, h, prop) {
    box(ctx, x + 5, y + 6, w - 4, h - 4, 2, 'rgba(8, 8, 12, 0.4)');
    box(ctx, x + 2, y + 2, w - 4, h - 4, 2, '#33261a');
    box(ctx, x + 4, y + 4, w - 8, h - 8, 1, '#5a4631');
    const along = w > h;
    for (let i = 0; i < Math.max(w, h) / 9 - 1; i++) {
      for (const side of [0, 1]) {
        const r = pick(prop.x + i, prop.y + side, 3);
        if (r < 0.35) continue; // already taken
        const color = ['#8d6a4a', '#76808f', '#6e7a55', '#a08a58', '#566a80'][Math.floor(r * 50) % 5];
        const [px, py] = along ? [6 + i * 9, 6 + side * 11] : [6 + side * 11, 6 + i * 9];
        box(ctx, x + px, y + py, 7.5, 7.5, r > 0.7 ? 3.7 : 1, color);
        box(ctx, x + px + 1.5, y + py + 1.5, 3, 2, 1, 'rgba(255, 255, 255, 0.2)');
      }
    }
  },

  pew(ctx, x, y, w, h) {
    box(ctx, x + 4, y + 9, w, h - 8, 2, 'rgba(8, 8, 12, 0.4)');
    box(ctx, x + 1, y + 5, w - 2, h - 9, 2, '#33241a');
    box(ctx, x + 2, y + 6, w - 4, 6, 1.5, '#7b5636'); // the back
    box(ctx, x + 2, y + 13, w - 4, 11, 1.5, '#64452c'); // the seat
    line(ctx, [[x + 8, y + 18], [x + w - 10, y + 17]], 0.8, 'rgba(30, 18, 10, 0.5)');
  },

  altar(ctx, x, y, w, h) {
    box(ctx, x + 5, y + 6, w, h, 2, 'rgba(8, 8, 12, 0.4)');
    box(ctx, x + 1, y + 2, w - 2, h - 4, 2, '#4a382a');
    box(ctx, x + 5, y + 4, w - 10, h - 8, 1, '#d3d6dc'); // cloth
    box(ctx, x + w / 2 - 1.5, y + 7, 3, 17, 0.5, '#a98a4a');
    box(ctx, x + w / 2 - 6, y + 11, 12, 3, 0.5, '#a98a4a');
    for (const cx of [14, w - 14]) {
      oval(ctx, x + cx, y + 16, 5, 5, '#8b8f99');
      oval(ctx, x + cx, y + 16, 2.8, 2.8, '#ece7da');
    }
  },

  desk(ctx, x, y, w, h, prop) {
    box(ctx, x + 5, y + 6, w - 3, h - 3, 2, 'rgba(8, 8, 12, 0.4)');
    box(ctx, x + 2, y + 2, w - 4, h - 4, 2, '#3a2c1f');
    box(ctx, x + 4, y + 4, w - 8, h - 8, 1.5, '#7a5f42');
    for (let i = 0; i < Math.max(w, h) / 22 - 1; i++) {
      const along = w > h;
      const [px, py] = along ? [10 + i * 22, 9] : [9, 10 + i * 22];
      if (pick(prop.x + i, prop.y, 2) > 0.5) box(ctx, x + px, y + py, 11, 8, 0.5, '#c4cad3');
      else line(ctx, [[x + px, y + py + 3], [x + px + 10, y + py + 7]], 2.4, '#8d97a8');
    }
  },

  // Still running after all this time
  machine(ctx, x, y, w, h, prop) {
    box(ctx, x + 8, y + 9, w - 2, h - 2, 5, 'rgba(8, 8, 12, 0.45)');
    box(ctx, x + 2, y + 2, w - 4, h - 4, 5, '#2b323c');
    box(ctx, x + 4, y + 4, w - 8, h - 8, 4, ['#566272', '#5b6656', '#6a5f52'][(prop.x + prop.y) % 3]);
    box(ctx, x + 10, y + 10, 46, h - 20, 3, '#39434f');
    for (const gx of [33, 88]) { // wheels and their belt
      oval(ctx, x + gx, y + 32, 16, 16, '#1c222b');
      oval(ctx, x + gx, y + 32, 12, 12, '#7b8797');
      for (let i = 0; i < 6; i++) line(ctx, [[x + gx, y + 32], [x + gx + Math.cos(i * 1.047) * 11, y + 32 + Math.sin(i * 1.047) * 11]], 2, '#49535f');
      oval(ctx, x + gx, y + 32, 4, 4, '#222933');
    }
    line(ctx, [[x + 33, y + 16.5], [x + 88, y + 16.5]], 3, '#14181f');
    line(ctx, [[x + 33, y + 47.5], [x + 88, y + 47.5]], 3, '#14181f');
    line(ctx, [[x + 112, y + 8], [x + 112, y + h - 8]], 6, '#39434f'); // pipes
    line(ctx, [[x + 124, y + 8], [x + 124, y + h - 8]], 6, '#39434f');
    line(ctx, [[x + 111, y + 8], [x + 111, y + h - 8]], 1.6, '#93a0b2');
    line(ctx, [[x + 123, y + 8], [x + 123, y + h - 8]], 1.6, '#93a0b2');
    box(ctx, x + 134, y + 14, 16, 22, 1.5, '#1c222b');
    oval(ctx, x + 142, y + 21, 4, 4, '#d3dbe6');
    line(ctx, [[x + 142, y + 21], [x + 144, y + 18.5]], 1, '#1c222b');
  },

  stack(ctx, x, y, w, h, prop) {
    box(ctx, x + 7, y + 8, w - 2, h - 2, 2, 'rgba(8, 8, 12, 0.45)');
    for (let ty = 0; ty < h / TILE; ty++) {
      for (let tx = 0; tx < w / TILE; tx++) {
        const light = Math.round(pick(prop.x + tx, prop.y + ty, 3) * 20);
        const [px, py] = [x + tx * TILE, y + ty * TILE];
        box(ctx, px + 1, py + 1, 30, 30, 1.5, '#2f251a');
        box(ctx, px + 2.5, py + 2.5, 27, 27, 1, `rgb(${92 + light}, ${76 + light}, ${56 + light})`);
        line(ctx, [[px + 4, py + 11], [px + 28, py + 11]], 1.2, 'rgba(30, 20, 12, 0.6)');
        line(ctx, [[px + 4, py + 20], [px + 28, py + 20]], 1.2, 'rgba(30, 20, 12, 0.6)');
      }
    }
  },

  bed(ctx, x, y, w, h) {
    box(ctx, x + 6, y + 7, w - 6, h - 6, 3, 'rgba(8, 8, 12, 0.4)');
    box(ctx, x + 3, y + 3, w - 6, h - 6, 3, '#3f2f20');
    box(ctx, x + 6, y + 6, w - 12, h - 12, 3, '#b7bdc8');
    box(ctx, x + 12, y + 9, w - 24, 17, 6, '#d6dbe4');
    line(ctx, [[x + 20, y + 14], [x + 30, y + 20], [x + 38, y + 15]], 1.2, 'rgba(90, 100, 122, 0.5)');
    ctx.fillStyle = '#51657f'; // blanket, thrown back
    ctx.beginPath();
    for (const [px, py] of [[5, 40], [w * 0.6, 33], [w - 5, 48], [w - 5, h - 5], [5, h - 5]]) ctx.lineTo(x + px, y + py);
    ctx.fill();
    line(ctx, [[x + 6, y + 41], [x + w * 0.6, y + 34], [x + w - 6, y + 49]], 4, '#7d90aa');
    line(ctx, [[x + 18, y + 54], [x + 24, y + h - 12]], 1.2, 'rgba(20, 28, 46, 0.4)');
    line(ctx, [[x + 42, y + 58], [x + 38, y + h - 10]], 1.2, 'rgba(20, 28, 46, 0.4)');
  },
};

// Flat things nobody bumps into: [kind, tile x, tile y, turn]
const LEFT_BEHIND = [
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
    if (!inView(tx - 1, ty - 1, 3, 3)) return;
    ctx.save();
    ctx.translate(tx * TILE, ty * TILE);
    ctx.rotate(turn);
    LITTER[kind](ctx, i);
    ctx.restore();
  });
}

const LITTER = {
  suitcase(ctx) {
    box(ctx, -11, -6, 26, 18, 2, 'rgba(20, 28, 50, 0.35)');
    box(ctx, -13, -9, 26, 18, 2, '#4b3524');
    box(ctx, -12, -8, 24, 16, 1.5, '#775537');
    box(ctx, -7, -9, 2.5, 18, 0, '#4b3524');
    box(ctx, 5, -9, 2.5, 18, 0, '#4b3524');
    box(ctx, -11, -8, 13, 5, 2.5, 'rgba(202, 216, 235, 0.85)');
  },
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
  barrier(ctx) { // knocked over
    box(ctx, -23, -2, 50, 9, 1, 'rgba(20, 28, 50, 0.35)');
    box(ctx, -25, -5, 50, 9, 1, '#c3cbd8');
    for (let i = 0; i < 4; i++) box(ctx, -21 + i * 12, -5, 6, 9, 0, '#8a6b3c');
    line(ctx, [[-17, 4], [-20, 13]], 3, '#525c6e');
    line(ctx, [[17, 4], [20, 13]], 3, '#525c6e');
  },
  basket(ctx) {
    oval(ctx, 2, 3, 11, 8, 'rgba(20, 28, 50, 0.35)');
    oval(ctx, 0, 0, 10, 7.5, '#5e4629');
    oval(ctx, 0, 0, 7.5, 5, '#2e2214');
    for (const [px, py] of [[16, 5], [21, -1], [14, -6]]) oval(ctx, px, py, 3, 3, '#6f7f52');
  },
  tire(ctx) {
    oval(ctx, 2, 3, 11, 11, 'rgba(20, 28, 50, 0.35)');
    oval(ctx, 0, 0, 11, 11, '#161a22');
    oval(ctx, 0, 0, 5.5, 5.5, '#5c677c');
    ctx.strokeStyle = 'rgba(190, 206, 228, 0.6)';
    ctx.lineWidth = 2.5;
    ctx.beginPath();
    ctx.arc(0, 0, 8.5, 3.4, 5.6);
    ctx.stroke();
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

export function paintSign(ctx, sign) {
  const x = sign.x * TILE;
  const y = sign.y * TILE;
  ctx.font = '600 13px "Segoe UI", system-ui, sans-serif';
  ctx.textBaseline = 'middle';
  box(ctx, x + 3, y - 4, 5, sign.lines.length * 21 + 14, 1, 'rgba(20, 28, 50, 0.35)');
  box(ctx, x - 2.5, y - 8, 5, sign.lines.length * 21 + 14, 1, '#3f2f1e');
  sign.lines.forEach((text, i) => {
    const width = ctx.measureText(text).width + 16;
    const left = x - width / 2;
    box(ctx, left + 2, y + i * 21 + 3, width, 18, 2, 'rgba(20, 28, 50, 0.4)');
    box(ctx, left, y + i * 21, width, 18, 2, '#3f2f1e');
    box(ctx, left + 1, y + i * 21 + 1, width - 2, 16, 1.5, '#6a5134');
    ctx.fillStyle = 'rgba(38, 26, 14, 0.35)';
    ctx.fillRect(left + 2, y + i * 21 + 6, width - 4, 0.8);
    ctx.fillRect(left + 2, y + i * 21 + 12, width - 4, 0.8);
    ctx.fillStyle = '#f0e6cf';
    ctx.fillText(text, left + 8, y + i * 21 + 9.5);
    box(ctx, left - 1, y + i * 21 - 2, width + 2, 3.5, 1.7, '#d2deed');
  });
}
