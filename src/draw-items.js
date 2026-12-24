// Bus parts, the crates that may hide them, bottles, flares and traps.
import { TILE } from './config.js';
import { box } from './draw-props.js';

const metal = { stuff: 'metal' };
const paint = { stuff: 'paint' };
const wood = { stuff: 'wood' };

export function drawSpots(pen, mark, town, map) {
  for (const place of map.places) {
    place.spots.forEach(([tx, ty], i) => {
      if (!town.spots.includes(`${place.id}-${i}`)) return;
      const open = town.searched.includes(`${place.id}-${i}`);
      const [x, y] = [(tx + 0.5) * TILE, (ty + 0.5) * TILE];
      mark(x + 3, y + 3, 0, 23, 21, 0, 0.6);
      pen.save();
      pen.move(x, 0, y);
      pen.turn(((tx * 7 + ty * 3) % 5 - 2) * 0.05);
      box(pen, 26, 21, 26, '#b98d57');
      if (open) {
        pen.box(0, 17.5, 0, 20, 3.6, 20, '#17110b');
        pen.move(12, 0, 6); // the lid leans on it
        pen.lean(-0.35);
        pen.box(2, 0, 0, 2, 26, 26, '#a67c4a', wood);
      } else {
        pen.box(0, 20.5, 0, 26, 2.5, 26, '#c79b63', wood);
        for (const turn of [0.785, -0.785]) {
          pen.save();
          pen.move(0, 23, 0);
          pen.turn(turn);
          pen.box(0, 0, 0, 31, 1.2, 3.4, '#6b5230', wood);
          pen.restore();
        }
      }
      pen.restore();
    });
  }
}

export function drawGroundParts(pen, mark, light, town, time) {
  for (const part of town.parts) {
    if (part.where !== 'ground') continue;
    mark(part.x + 2, part.y + 2, 0, 16, 13, 0, 0.55);
    drawPart(pen, part.id, part.x, part.y);
    const glint = Math.max(0, Math.sin(time * 1.6 + part.x)) ** 8;
    if (glint > 0.05) light.add(part.x, 14, part.y, 15, [0.5 * glint, 0.42 * glint, 0.24 * glint], 2);
  }
}

// On the back of the survivor who has it
export function drawCarried(pen, part, { x, y, angle, mode }) {
  pen.save();
  pen.move(x, 0, y);
  pen.turn(angle);
  pen.move(-15, mode === 'sneak' ? 19 : 26, 0);
  pen.lean(Math.PI / 2 - (mode === 'sneak' ? 0.4 : 0.1));
  drawPart(pen, part, 0, 0);
  pen.restore();
}

export function drawPart(pen, id, x, y) {
  pen.save();
  pen.move(x, 0, y);
  LOOK[id](pen);
  pen.restore();
}

const LOOK = {
  fuel(pen) {
    pen.box(0, 0, 0, 11, 20, 17, '#e0ac22', paint);
    pen.box(0, 2, 0, 12, 14, 3, '#b2840f', paint);
    pen.bar([0, 22, -5], [0, 22, 5], 1.3, '#b2840f', paint);
    for (const z of [-5, 5]) pen.bar([0, 19, z], [0, 22.5, z], 1.3, '#b2840f', paint);
    pen.bar([0, 19, 7], [0, 26, 11], 1.8, '#343a45', metal);
  },
  chains(pen) {
    for (const [x, y, z, turn] of [[-5, 2, -3, 0], [1, 3, -6, 0.6], [7, 2, 0, 1.2], [2, 3.5, 5, 0.3], [-5, 2.5, 5, 0.9], [0, 5, 0, 0.2]]) {
      pen.save();
      pen.move(x, y, z);
      pen.lean(turn);
      pen.ring(0, 0, 0, 5.4, 4, 2.4, '#d5dce8', metal);
      pen.restore();
    }
  },
  keys(pen) {
    pen.ring(-5, 2, 0, 5.5, 5.5, 1.8, '#f0cf6c', metal);
    for (const turn of [0.35, -0.3]) {
      pen.save();
      pen.move(-1, 2, 0);
      pen.turn(turn);
      pen.box(6, 0, 0, 12, 1.4, 2.2, '#f0cf6c', metal);
      pen.box(10.5, 0, 2, 2, 1.4, 3, '#f0cf6c', metal);
      pen.box(7, 0, 2, 1.6, 1.4, 2.4, '#f0cf6c', metal);
      pen.restore();
    }
    pen.box(-13, 1, 1, 9, 1.8, 6, '#a5442f'); // the tag
  },
  battery(pen) {
    pen.box(0, 0, 0, 21, 13, 13, '#2d5c8f', paint);
    pen.box(0, 13, 0, 22, 2.4, 14, '#1f2733');
    for (const x of [-6, 6]) pen.disc(x, 15, 2, 2.2, 3.4, '#d5dce8', metal);
    pen.bar([-8, 18, -3], [8, 18, -3], 1, '#10141b');
  },
  belt(pen) {
    pen.ring(0, 3, 0, 12, 8, 6, '#23272f');
    pen.ring(0, 5.4, 0, 12, 8, 1.6, '#8c97a8');
  },
};

export function drawBottles(pen, mark, light, town, time) {
  town.bottles.forEach(({ x, y }, i) => {
    pen.save();
    pen.move(x, 2.8, y);
    pen.turn(i * 1.9);
    bottle(pen);
    pen.restore();
    // A small glint now and then, so they can be spotted
    const glint = Math.max(0, Math.sin(time * 1.4 + i * 2.1)) ** 12;
    if (glint > 0.05) light.add(x, 6, y, 13, [0.55 * glint, 0.75 * glint, 0.85 * glint], 2);
  });
  for (const { x, y, left, total, kind } of town.thrown) {
    const height = 6 + Math.sin((left / total) * Math.PI) * 48 + (left / total) * 22;
    mark(x, y, 0, 6, 5, 0, 0.5);
    pen.save();
    pen.move(x, height, y);
    pen.turn(time * 3);
    pen.lean(time * 16);
    if (kind === 'flare') flareStick(pen);
    else bottle(pen);
    pen.restore();
  }
}

function bottle(pen) {
  pen.save();
  pen.lean(Math.PI / 2);
  pen.disc(0, -6, 0, 2.9, 9, '#4f9c80', { stuff: 'glass' });
  pen.disc(0, 3, 0, 2.9, 2.6, '#4f9c80', { stuff: 'glass', topX: 0.42, topZ: 0.42 });
  pen.disc(0, 5.4, 0, 1.2, 3.6, '#4f9c80', { stuff: 'glass' });
  pen.disc(0, -4, 0, 3.1, 4.4, '#cfd8c4');
  pen.restore();
}

function flareStick(pen) {
  pen.save();
  pen.lean(Math.PI / 2);
  pen.disc(0, -7, 0, 2.2, 13, '#8fc2b6', paint);
  pen.disc(0, -8, 0, 2.5, 3, '#1c2a30');
  pen.restore();
}

export function drawFlares(pen, light, puff, town, time) {
  for (const { x, y, left } of town.flares) {
    pen.save();
    pen.move(x, 2.4, y);
    pen.turn(0.4);
    flareStick(pen);
    pen.restore();
    const size = Math.min(1, left) * (1 + 0.14 * Math.sin(time * 31) + 0.1 * Math.sin(time * 47));
    const [fx, fy] = [x + 8, y + 3];
    pen.ball(fx, 4, fy, 3 * size, 3 * size, 3 * size, '#e6fff6', { stuff: 'light', glow: 9 });
    light.add(fx, 6, fy, 46 * size, [0.4, 0.7, 0.6]);
    for (let i = 0; i < 5; i++) { // smoke going up
      const k = (time * 0.35 + i / 5) % 1;
      const thick = 0.3 * (1 - k) * Math.min(1, k * 6, left);
      puff.add(fx + Math.sin(i * 9 + time) * 5 + k * 22, 8 + k * 80, fy + k * 8, 7 + k * 22, [0.12 * thick, 0.2 * thick, 0.18 * thick], thick);
    }
  }
}

// Two jaws with teeth: open while it waits, closed once it has snapped, and
// around the leg of whoever it holds.
export function drawTraps(pen, mark, town) {
  for (const { where, holds, x, y } of town.traps) {
    if (where !== 'set' && where !== 'ground') continue;
    const open = where === 'set' ? 0 : holds === null ? 1.42 : 1.0;
    mark(x, y, 0, 17, 17, 0, 0.45);
    pen.save();
    pen.move(x, 1, y);
    pen.box(0, 0, 0, 30, 1.6, 4, '#4a515e', metal);
    if (!open) pen.disc(0, 1.4, 0, 5, 1.2, '#7b8494', metal);
    for (const side of [0, Math.PI]) {
      pen.save();
      pen.turn(side);
      pen.move(0, 1.4, 0);
      pen.lean(-open); // one half circle, lying to the right or standing up
      for (let i = 0; i <= 8; i++) {
        const at = (k) => [Math.sin((k / 8) * Math.PI) * 13, 0, -Math.cos((k / 8) * Math.PI) * 14];
        const [tx, , tz] = at(i);
        if (i < 8) pen.bar(at(i), at(i + 1), 1.2, '#b9c3d2', metal);
        if (i > 0 && i < 8) pen.bar([tx, 0, tz], [tx * 0.86, 4.6, tz * 0.86], 0.9, '#d5dce8', { ...metal, topX: 0.1, topZ: 0.1 });
      }
      pen.restore();
    }
    pen.limb([[0, 1, 16], [6, 0.6, 24], [2, 0.6, 32]], 0.9, '#8d97a8', metal); // its chain
    pen.restore();
  }
}
