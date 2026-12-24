// Everything standing or lying around: the bus, cars, stalls, furniture.
// Each is drawn with the pen on the middle of its place, w wide and d deep.
import { TILE } from './config.js';
import { pick } from './draw-ground.js';
import { LEFT_BEHIND } from './draw-litter.js';

const SNOW = '#a9bdd8';
const wood = { stuff: 'wood' };
const metal = { stuff: 'metal' };

// Snow lying on something flat
const heap = (pen, x, y, z, rx, rz, high = 3.5) => pen.ball(x, y, z, rx, high, rz, SNOW, { stuff: 'snow' });

function wheel(pen, x, y, z, r, wide) { // it rolls along x
  pen.save();
  pen.move(x, y, z);
  pen.roll(Math.PI / 2);
  pen.disc(0, -wide / 2, 0, r, wide, '#15181f');
  pen.disc(0, -wide / 2 - 0.5, 0, r * 0.55, wide + 1, '#7b8797', metal);
  pen.restore();
}

export const PROPS = {
  // Its front looks up the map, to the gate.
  bus(pen, w, d) {
    const [W, H] = [w - 14, 74];
    const yellow = '#c98f2e';
    const paint = { stuff: 'paint' };
    pen.save();
    pen.turn(-Math.PI / 2); // x runs to the front, z to its right side
    const L = d - 6;
    pen.box(0, 12, 0, L, 34, W, yellow, paint);
    pen.box(-2, 46, 0, L - 5, 24, W - 2, yellow, { ...paint, topX: 0.985, topZ: 0.9 });
    pen.box(-3, 69, 0, L - 12, 5, W - 12, '#dcb566', { ...paint, topX: 0.97, topZ: 0.82, snowy: true });
    pen.box(0, 10, 0, L + 2, 7, W + 2, '#3a3f49', metal);
    pen.box(0, 30, 0, L + 1, 3.5, W + 1.5, '#f0e2bd', paint);
    // Glass all around
    pen.box(L / 2 - 1.5, 41, 0, 3, 25, W - 13, '#16202e', { stuff: 'glass' });
    pen.box(L / 2 - 1, 41, 0, 3, 25, 2.5, '#8c6723', paint);
    pen.box(-L / 2 + 1, 44, 0, 3, 18, W - 30, '#16202e', { stuff: 'glass' });
    for (let i = 0; i < 6; i++) {
      for (const side of [-1, 1]) pen.box(-L / 2 + 30 + i * 39, 45, side * (W / 2 - 1.8), 31, 19, 3, '#16202e', { stuff: 'glass' });
    }
    pen.box(L / 2 - 32, 13, W / 2, 26, 52, 2.5, '#16202e', { stuff: 'glass' }); // the door
    pen.box(L / 2 - 32, 13, W / 2 + 0.4, 2, 52, 3, '#8c6723', paint);
    for (const x of [L / 2 - 62, -L / 2 + 52]) {
      for (const side of [-1, 1]) {
        pen.box(x, 10, side * (W / 2 - 3), 38, 18, 8, '#1a1d25');
        wheel(pen, x, 13, side * (W / 2 - 4), 14, 11);
      }
    }
    // The front: grille, bumper, mirrors and headlights
    pen.box(L / 2, 18, 0, 3, 12, W * 0.44, '#2a2f3a', metal);
    for (let i = 0; i < 4; i++) pen.box(L / 2 + 1, 19.5 + i * 2.8, 0, 3, 1.1, W * 0.42, '#8f9aab', metal);
    pen.box(L / 2 + 2, 9, 0, 7, 7, W + 2, '#59616f', { ...metal, snowy: true });
    for (const side of [-1, 1]) {
      pen.save();
      pen.move(L / 2 - 1, 24, side * W * 0.36);
      pen.lean(Math.PI / 2);
      pen.disc(0, 0, 0, 7.5, 4, '#59616f', metal);
      pen.disc(0, 1, 0, 6, 4, '#ffe2a4', { stuff: 'light', glow: 5 });
      pen.restore();
      pen.bar([L / 2 - 5, 56, side * (W / 2 - 2)], [L / 2 + 6, 58, side * (W / 2 + 9)], 1, '#2a2f3a', metal);
      pen.box(L / 2 + 6, 48, side * (W / 2 + 9), 3, 14, 7, '#2a2f3a', metal);
    }
    pen.box(L / 2 - 3, 67, 0, 4, 7, W * 0.5, '#efe3c4', { stuff: 'light', glow: 0.25 });
    for (const x of [60, -20, -100]) pen.box(x, 73, 0, 22, 3, 28, '#a57a2a', paint);
    // Snow that the group hasn't cleared yet
    heap(pen, 20, 74, 5, 36, 25, 6);
    heap(pen, -62, 74, -4, 32, 28, 7);
    heap(pen, -112, 73, 12, 18, 14, 5);
    pen.restore();
  },

  // Drawn facing right, then turned to fit the street
  car(pen, w, d, prop) {
    pen.save();
    if (w < d) pen.turn(Math.PI / 2);
    const color = ['#59667f', '#35597a', '#66775a'][(prop.x + prop.y) % 3];
    const dark = ['#3b4458', '#25405a', '#475440'][(prop.x + prop.y) % 3];
    const paint = { stuff: 'paint' };
    for (const x of [-37, 36]) for (const z of [-22, 22]) wheel(pen, x, 7.5, z, 8.5, 8);
    pen.box(0, 6, 0, 120, 14, 48, color, paint);
    pen.box(-2, 20, 0, 114, 4, 46, color, { ...paint, topX: 0.96, topZ: 0.94 });
    pen.box(-6, 24, 0, 68, 14, 43, '#111824', { stuff: 'glass', topX: 0.68, topZ: 0.84 });
    pen.box(-6, 37.5, 0, 45, 2.5, 36, color, { ...paint, topX: 0.92, topZ: 0.92, snowy: true });
    for (const x of [-27, 0, 17]) for (const z of [-1, 1]) pen.bar([x - 1, 24, z * 21], [x * 0.68 - 2, 38, z * 18], 1.1, dark, paint);
    pen.box(59, 6, 0, 5, 6, 50, '#454c5a', metal);
    pen.box(-60, 6, 0, 5, 6, 50, '#454c5a', metal);
    for (const z of [-17, 17]) {
      pen.ball(60, 16, z, 2.5, 3.5, 4.5, z < 0 ? '#aab4c4' : '#2a303a', { stuff: 'glass' });
      pen.box(-60, 14, z, 2, 5, 8, '#4d3a36', { stuff: 'glass' });
    }
    heap(pen, -6, 39, -4, 21, 15, 5);
    heap(pen, 46, 23.5, -5, 12, 17, 4);
    heap(pen, -52, 23, 3, 8, 18, 3.5);
    // The driver left in a hurry.
    pen.move(9, 0, 23);
    pen.turn(0.95);
    pen.box(-14, 7, 0, 28, 15, 2.4, color, paint);
    pen.box(-14, 22, 0, 25, 13, 1.4, '#111824', { stuff: 'glass', topX: 0.8 });
    pen.restore();
  },

  pump(pen, w, d) {
    pen.box(0, 0, 0, w - 2, 5, d + 6, '#8d97a8', { stuff: 'concrete', snowy: true });
    for (const x of [-17, 17]) {
      pen.box(x, 5, 0, 21, 40, 15, '#2f6488', { stuff: 'paint' });
      pen.box(x, 45, 0, 24, 5, 18, '#cfd8e6', { stuff: 'paint', snowy: true });
      pen.box(x, 27, 0, 16, 12, 16.5, '#0f1722', { stuff: 'glass' });
      pen.box(x, 10, 0, 17, 11, 16, '#25506e', { stuff: 'paint' });
      pen.box(x + 11.5, 20, 0, 3, 12, 5, '#1b1f28', metal);
    }
    pen.limb([[29, 30, 0], [33, 12, 7], [29, 3, 16], [38, 1.5, 24]], 1.4, '#14171f'); // a hose left hanging
    pen.box(41, 0.5, 25, 8, 3, 3, '#9aa6b8', metal);
  },

  stall(pen, w, d, prop) {
    const [color, pale] = [['#a07735', '#d8d0ba'], ['#3f6c92', '#c4d1e2'], ['#5d7d4a', '#c8d1bd']][(prop.x + prop.y) % 3];
    for (const x of [-1, 1]) {
      pen.box(x * (w / 2 - 4), 0, d / 2 - 5, 3.5, 40, 3.5, '#5b452c', wood);
      pen.box(x * (w / 2 - 4), 0, -d / 2 + 5, 3.5, 50, 3.5, '#5b452c', wood);
    }
    pen.box(0, 0, d / 2 - 16, w - 8, 17, 22, '#6a5033', wood);
    pen.box(0, 17, d / 2 - 15, w - 4, 2, 27, '#7d5f3d', wood);
    for (let i = 0; i < 6; i++) {
      const fruit = ['#7f9a4d', '#b8892f', '#9b5f33', '#77704f'][Math.floor(pick(prop.x + i, prop.y, 1) * 4)];
      const x = -w / 2 + 16 + i * 19;
      pen.box(x, 19, d / 2 - 14, 15, 4.5, 18, '#4a3823', wood);
      for (let j = 0; j < 4; j++) pen.ball(x - 3.5 + (j % 2) * 7, 23.5, d / 2 - 18 + (j >> 1) * 8, 3.2, 2.8, 3.2, fruit);
    }
    // Striped cloth, sloping down to the front, with snow weighing on it
    const slope = Math.atan2(11, d - 6);
    pen.save();
    pen.move(0, 51, -d / 2 + 2);
    pen.roll(Math.PI / 2 + slope);
    for (let i = 0; i < w / 16; i++) {
      const x = -w / 2 + 8 + i * 16;
      pen.box(x, 0, 0, 16, d + 1, 1.6, i % 2 ? pale : color, { stuff: 'cloth' });
      pen.box(x, d + 0.5, 2.5, 15.6, 1.2, 5.5, i % 2 ? pale : color, { stuff: 'cloth' });
    }
    for (let i = 0; i < 4; i++) {
      const r = pick(prop.x, prop.y, 10 + i);
      pen.ball(-w / 2 + 16 + i * 32, 13 + r * 20, -1, 14 + r * 7, 9 + r * 6, 3.4, SNOW, { stuff: 'snow' });
    }
    pen.restore();
  },

  shelf(pen, w, d, prop) {
    const long = Math.max(w, d);
    pen.save();
    if (w < d) pen.turn(Math.PI / 2);
    for (const x of [-1, 1]) pen.box(x * (long / 2 - 2), 0, 0, 3, 43, 24, '#4a3826', wood);
    pen.box(0, 0, 0, long - 4, 43, 2, '#3b2c1e', wood);
    for (const y of [3, 16, 29]) pen.box(0, y, 0, long - 4, 2, 23, '#6a5338', wood);
    pen.box(0, 42, 0, long, 2, 25, '#6a5338', wood);
    for (let level = 0; level < 4; level++) {
      for (let i = 0; i < long / 11 - 1; i++) {
        for (const side of [-1, 1]) {
          const r = pick(prop.x + i, prop.y + side + 1 + level * 3, 3);
          if (r < 0.42 + (level === 3 ? 0.12 : 0)) continue; // already taken
          const color = ['#b07a4a', '#7f8ea6', '#7f9058', '#c0a060', '#5a7694'][Math.floor(r * 50) % 5];
          const at = [-long / 2 + 9 + i * 11, [5, 18, 31, 44][level], side * 6.5];
          if (r > 0.72) pen.disc(...at, 3.4, 6 + r * 3, color, { stuff: 'paint' });
          else pen.box(...at, 8, 5 + r * 7, 7, color);
        }
      }
    }
    pen.restore();
  },

  pew(pen, w) {
    pen.box(0, 12, 3, w - 6, 3, 14, '#7c5738', wood); // the seat
    pen.box(0, 13, -5, w - 6, 16, 2.6, '#8c6442', wood); // the back
    for (const x of [-1, 1]) pen.box(x * (w / 2 - 4), 0, 0, 4, 27, 18, '#5e4229', wood);
  },

  altar(pen, w, d) {
    pen.box(0, 0, 0, w + 6, 4, d + 8, '#8a8378', { stuff: 'concrete' });
    pen.box(0, 4, 0, w - 4, 20, d - 6, '#7a746a', { stuff: 'concrete' });
    pen.box(0, 24, 0, w, 2, d - 2, '#dadde4', { stuff: 'cloth' });
    pen.box(0, 12, d / 2 - 2, 30, 12, 1.5, '#dadde4', { stuff: 'cloth' });
    pen.box(0, 26, -4, 3.5, 26, 3.5, '#c5a155', metal);
    pen.box(0, 41, -4, 15, 3.5, 3.5, '#c5a155', metal);
    for (const x of [-32, 32]) {
      pen.disc(x, 26, 0, 4.5, 2, '#a9adb8', metal);
      pen.disc(x, 28, 0, 1.8, 11, '#ece7da');
    }
  },

  desk(pen, w, d, prop) {
    const long = Math.max(w, d);
    pen.save();
    if (w < d) pen.turn(Math.PI / 2);
    pen.box(0, 20, 0, long - 4, 3, 28, '#8a6b4a', wood);
    for (const x of [-1, 1]) pen.box(x * (long / 2 - 10), 0, 0, 14, 20, 24, '#6a4f34', wood);
    for (let i = 0; i < long / 22 - 1; i++) {
      const x = -long / 2 + 16 + i * 22;
      if (pick(prop.x + i, prop.y, 2) > 0.5) pen.box(x, 23, 1, 11, 1.4, 8, '#d0d6df');
      else {
        pen.disc(x, 23, -4, 4, 1, '#6d7684', metal);
        pen.bar([x, 24, -4], [x + 4, 34, -2], 0.9, '#6d7684', metal);
        pen.ball(x + 5, 34, -1, 4, 2.6, 4, '#6d7684', metal);
      }
    }
    pen.restore();
  },

  // Still running after all this time
  machine(pen, w, d, prop) {
    const color = ['#5f7389', '#66795a', '#8a7558'][(prop.x + prop.y) % 3];
    const paint = { stuff: 'paint' };
    pen.box(0, 0, 0, w - 4, 6, d - 6, '#343b46', { stuff: 'concrete' });
    pen.box(-w / 2 + 34, 6, 0, 54, 28, d - 16, color, paint);
    pen.box(-w / 2 + 34, 34, 0, 48, 4, d - 22, '#39434f', metal);
    pen.box(w / 2 - 32, 6, 0, 50, 24, d - 14, color, paint);
    // Wheels on the front, and the belt that joins them
    for (const x of [-w / 2 + 34, w / 2 - 34]) {
      pen.save();
      pen.move(x, 22, d / 2 - 7);
      pen.roll(Math.PI / 2);
      pen.disc(0, -2, 0, 14, 7, '#20262f', metal);
      pen.ring(0, 4, 0, 14, 14, 4, '#93a0b2', metal);
      pen.disc(0, 0, 0, 4, 7, '#93a0b2', metal);
      pen.restore();
    }
    for (const y of [8, 34.5]) pen.box(0, y, d / 2 - 4, w - 68, 2, 5, '#14181f');
    for (const z of [-12, 4]) {
      pen.bar([w / 2 - 20, 30, z], [w / 2 - 20, 46, z], 3.6, '#5b6675', metal);
      pen.bar([w / 2 - 20, 45, z], [-w / 2 + 40, 45, z], 3.2, '#5b6675', metal);
      pen.bar([-w / 2 + 40, 46, z], [-w / 2 + 40, 34, z], 3.2, '#5b6675', metal);
    }
    pen.box(w / 2 - 12, 30, d / 2 - 14, 15, 17, 6, '#20262f', metal);
    pen.disc(w / 2 - 12, 47, d / 2 - 14, 3, 2, '#d3dbe6', metal);
  },

  stack(pen, w, d, prop) {
    for (let ty = 0; ty < d / TILE; ty++) {
      for (let tx = 0; tx < w / TILE; tx++) {
        const r = pick(prop.x + tx, prop.y + ty, 3);
        const high = r > 0.6 ? 3 : r > 0.25 ? 2 : 1;
        for (let i = 0; i < high; i++) {
          pen.save();
          pen.move((tx + 0.5) * TILE - w / 2, i * 24, (ty + 0.5) * TILE - d / 2);
          pen.turn((pick(prop.x + tx, prop.y + ty, 4 + i) - 0.5) * 0.2);
          box(pen, 28, 23, 28, i % 2 ? '#8a7050' : '#7a6246');
          pen.restore();
        }
      }
    }
  },

  bed(pen, w, d) {
    pen.box(0, 0, 0, w - 8, 9, d - 6, '#5a4430', wood);
    pen.box(0, 0, -d / 2 + 4, w - 6, 28, 4, '#6d5339', wood);
    pen.box(0, 0, d / 2 - 4, w - 6, 16, 4, '#6d5339', wood);
    pen.box(0, 9, 0, w - 13, 7, d - 14, '#bfc5cf', { stuff: 'cloth', topX: 0.96, topZ: 0.98 });
    pen.ball(2, 17, -d / 2 + 18, 17, 4.5, 9, '#dde2ea', { stuff: 'cloth' });
    pen.box(-2, 13, 14, w - 9, 5.5, d - 48, '#4f6a8c', { stuff: 'cloth', topX: 0.95, topZ: 0.94 }); // blanket
    pen.save();
    pen.move(-4, 18, -10);
    pen.turn(0.16);
    pen.ball(0, 0, 0, w * 0.42, 3.4, 6, '#7690b4', { stuff: 'cloth' });
    pen.restore();
  },
};

// A wooden box with slats around it, its foot on the paper
export function box(pen, w, h, d, color) {
  pen.box(0, 0, 0, w - 2, h, d - 2, color, wood);
  for (const x of [-1, 1]) {
    for (const z of [-1, 1]) pen.box(x * (w / 2 - 2), 0, z * (d / 2 - 2), 4.4, h + 0.6, 4.4, '#54401f', wood);
  }
  for (const y of [0, h - 3.6]) {
    pen.box(0, y, 0, w + 0.6, 4, d + 0.6, '#6b5230', wood);
  }
}

const LYING = {
  suitcase(pen) {
    pen.box(0, 0, 0, 26, 9, 18, '#7d5738', { stuff: 'cloth', snowy: true });
    for (const x of [-7, 7]) pen.box(x, 0, 0, 2.5, 9.6, 18.6, '#4b3524');
    pen.ring(0, 5, 10, 4, 3, 1.6, '#4b3524');
  },
  barrier(pen) { // knocked over
    pen.lean(0.12);
    pen.box(0, 3, 0, 50, 2.5, 9, '#d3dae5', wood);
    for (let i = 0; i < 4; i++) pen.box(-18 + i * 12, 3.2, 0, 6, 2.8, 9.4, '#a57a35');
    for (const x of [-17, 17]) pen.bar([x, 4, 4], [x * 1.2, 1, 15], 1.6, '#525c6e', metal);
  },
  basket(pen) {
    pen.barrel(0, 0, 0, 8, 9, 6.5, '#7a5b34', { stuff: 'cloth' });
    pen.barrel(0, 7, 0, 7, 2.4, 5.5, '#2e2214');
    for (const [x, z] of [[16, 5], [21, -1], [14, -6]]) pen.ball(x, 2.6, z, 3, 2.7, 3, '#7f9a4d');
  },
  tire(pen) {
    pen.ring(0, 3.5, 0, 12, 12, 9, '#1c2029');
    pen.disc(0, 0, 0, 8, 2, SNOW, { stuff: 'snow' });
  },
};

export function leftBehind(pen, kind, tx, ty, turn) {
  if (!LYING[kind]) return;
  pen.save();
  pen.move(tx * TILE, 0, ty * TILE);
  pen.turn(turn);
  LYING[kind](pen);
  pen.restore();
}
export { LEFT_BEHIND };

export function prop(pen, { kind, x, y, w, h, ...more }) {
  pen.save();
  pen.move((x + w / 2) * TILE, 0, (y + h / 2) * TILE);
  PROPS[kind](pen, w * TILE, h * TILE, { x, y, w, h, ...more });
  pen.restore();
}
