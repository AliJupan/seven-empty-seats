// The bell rope, the alarm, the switch of the machines and the medicine
// cabinet, as they are now.
import { TILE } from './config.js';

const metal = { stuff: 'metal' };
const wood = { stuff: 'wood' };

export function drawDevices(pen, light, town, map, time) {
  for (const [id, { x, y }] of Object.entries(map.devices)) {
    pen.save();
    pen.move((x + 0.5) * TILE, 0, (y + 0.5) * TILE);
    DRAW[id](pen, town.devices, time, light, (x + 0.5) * TILE, (y + 0.5) * TILE);
    pen.restore();
  }
}

const DRAW = {
  bell(pen, { bell }, time) {
    const swing = bell && bell.wait <= 0 && bell.left > 0 ? Math.sin(time * 5) * 0.5 : 0;
    for (const x of [-13, 13]) pen.box(x, 0, 0, 4, 58, 4, '#5a4229', wood);
    pen.box(0, 56, 0, 34, 4, 6, '#5a4229', wood);
    pen.save();
    pen.move(0, 56, 0);
    pen.roll(swing);
    pen.disc(0, -20, 0, 10, 17, '#c99c42', { ...metal, topX: 0.5, topZ: 0.5 });
    pen.disc(0, -22, 0, 11, 3, '#b0832f', metal);
    pen.ball(0, -23, 0, 3, 3, 3, '#6d5520', metal);
    pen.bar([0, -22, 0], [0, -50, 2], 0.9, '#dcc79a', { stuff: 'cloth' });
    pen.ball(0, -50, 2, 2, 3, 2, '#b89a68', { stuff: 'cloth' });
    pen.restore();
  },
  alarm(pen, { alarm }, time, light, x, y) {
    pen.box(0, 0, 0, 6, 26, 6, '#2b3340', metal);
    pen.box(0, 22, 0, 22, 22, 9, '#6d7b90', metal);
    for (let i = 0; i < 3; i++) pen.box(-6 + i * 6, 25, 4.6, 4, 5, 1, '#222a35');
    // White, because red is only for a bite. Slow enough not to strobe.
    const lit = alarm.state === 'ringing' ? 0.45 + 0.55 * Math.sin(time * 5) ** 2 : 0;
    pen.ball(0, 45, 0, 5, 5, 5, lit ? '#ebf4ff' : '#39434f', lit ? { stuff: 'light', glow: 5 * lit } : { stuff: 'glass' });
    if (lit) light.add(x, 45, y, 110, [0.5 * lit, 0.56 * lit, 0.66 * lit]);
    if (alarm.state === 'off') pen.limb([[-6, 24, 5], [2, 14, 9], [8, 22, 7]], 0.7, '#d8dde6', metal);
  },
  machines(pen, { machines }, time) {
    pen.box(0, 0, 0, 20, 14, 12, '#343b46', metal);
    pen.box(0, 14, 0, 26, 30, 12, '#7c8570', { stuff: 'paint' });
    for (let i = 0; i < 3; i++) {
      const on = machines.on && Math.sin(time * 2 + i * 2) > -0.3;
      pen.ball(-7 + i * 7, 38, 6, 2.2, 2.2, 1.6, on ? '#a9e3cf' : '#28303a', on ? { stuff: 'light', glow: 2.5 } : {});
    }
    pen.bar([0, 25, 6], [0, machines.on ? 33 : 18, 13], 1.6, '#dfe6f0', metal);
    pen.ball(0, machines.on ? 33 : 18, 13, 2.6, 2.6, 2.6, '#20242e');
  },
  medicine(pen, { medicine }) {
    pen.box(0, 0, 0, 28, 38, 18, '#a7b3c4', metal);
    pen.box(0, 3, 8.6, 24, 32, 1.4, medicine ? '#e8eef5' : '#3a4350', { stuff: 'paint' });
    pen.box(0, 12, 9.6, 4.4, 15, 1, '#2f9a8f');
    pen.box(0, 17.3, 9.6, 15, 4.4, 1, '#2f9a8f');
    pen.box(0, 38, 0, 5, 1, 14, '#2f9a8f');
    pen.box(0, 38, 0, 14, 1, 5, '#2f9a8f');
  },
};

// A small chest for each hidden object, or the object itself in the snow
export function drawKeepsakes(pen, mark, light, town, time) {
  for (const { where, x, y } of Object.values(town.keepsakes)) {
    if (where === 'ground') {
      mark(x, y, 0, 13, 11, 0, 0.4);
      pen.box(x, 1, y, 14, 3, 11, '#efe4c9', { stuff: 'cloth' });
    } else {
      mark(x + 2, y + 2, 0, 20, 17, 0, 0.5);
      pen.box(x, 0, y, 26, 14, 19, '#7a5537', wood);
      pen.box(x, 14, y, 27, 5, 20, where === 'hidden' ? '#8a6242' : '#1c140e', { ...wood, topX: 0.9, topZ: 0.7 });
      for (const side of [-9, 9]) pen.box(x + side, 0, y, 3, 14.6, 20, '#3a2b20', metal);
      if (where === 'hidden') pen.box(x, 9, y + 9.6, 5, 6, 2, '#eac876', metal);
    }
    // A slow glint, so it isn't taken for furniture
    const glint = where === 'hidden' || where === 'ground' ? Math.max(0, Math.sin(time * 1.6 + x)) ** 8 : 0;
    if (glint > 0.05) light.add(x, 18, y, 18, [0.6 * glint, 0.5 * glint, 0.3 * glint], 2);
  }
}
