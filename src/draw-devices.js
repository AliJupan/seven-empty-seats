// The bell rope, the alarm, the switch of the machines and the medicine
// cabinet, as they are now.
import { TILE } from './config.js';
import { box, line, oval } from './shapes.js';

export function drawDevices(ctx, town, map, time) {
  for (const [id, { x, y }] of Object.entries(map.devices)) {
    ctx.save();
    ctx.translate(x * TILE, y * TILE);
    PAINT[id](ctx, town.devices, time);
    ctx.restore();
  }
}

const PAINT = {
  bell(ctx, { bell }, time) {
    const swing = bell && bell.wait <= 0 && bell.left > 0 ? Math.sin(time * 5) * 6 : 0;
    oval(ctx, 19, 20, 15, 14, 'rgba(8, 8, 12, 0.4)');
    oval(ctx, 16 + swing, 16, 14, 14, '#5e4a1f');
    oval(ctx, 16 + swing, 16, 11.5, 11.5, '#b58f3e');
    oval(ctx, 14 + swing, 13, 6, 5, 'rgba(255, 240, 190, 0.35)');
    line(ctx, [[16 + swing, 16], [16, 31]], 3, '#c9b48a');
    oval(ctx, 16, 31, 3, 3, '#a48d62');
  },
  alarm(ctx, { alarm }, time) {
    box(ctx, 5, 3, 22, 26, 2, '#1c2430');
    box(ctx, 7, 5, 18, 22, 1.5, '#5e6b7e');
    // White, because red is only for a bite. Slow enough not to strobe.
    const lit = alarm.state === 'ringing' ? 0.45 + 0.55 * Math.sin(time * 5) ** 2 : 0;
    oval(ctx, 16, 11, 5, 5, lit ? `rgba(235, 244, 255, ${lit})` : '#2a333f');
    for (let i = 0; i < 3; i++) box(ctx, 10 + i * 4.5, 20, 3, 4, 0.5, '#222a35');
    if (alarm.state === 'off') line(ctx, [[9, 24], [14, 30], [20, 26]], 1.4, '#c9ced6');
  },
  machines(ctx, { machines }, time) {
    box(ctx, 3, 3, 26, 26, 2, '#1c2430');
    box(ctx, 5, 5, 22, 22, 1.5, '#69705f');
    for (let i = 0; i < 3; i++) {
      const on = machines.on && Math.sin(time * 2 + i * 2) > -0.3;
      oval(ctx, 10 + i * 6, 10, 2.2, 2.2, on ? '#a9e3cf' : '#28303a');
    }
    line(ctx, machines.on ? [[16, 21], [16, 14.5]] : [[16, 18], [16, 25]], 3.4, '#d3dbe6');
  },
  medicine(ctx, { medicine }) {
    box(ctx, 2, 4, 28, 24, 2, '#8c98a8');
    box(ctx, 4, 6, 24, 20, 1.5, medicine ? '#dfe6ee' : '#3a4350');
    box(ctx, 14, 8, 4, 16, 0.5, '#2f8f86');
    box(ctx, 8, 14, 16, 4, 0.5, '#2f8f86');
  },
};

// A small chest for each hidden object, or the object itself in the snow
export function drawKeepsakes(ctx, town, time) {
  for (const { where, x, y } of Object.values(town.keepsakes)) {
    ctx.save();
    ctx.translate(x - 16, y - 16);
    if (where === 'ground') box(ctx, 9, 10, 14, 11, 1, '#e8dcc0');
    else {
      box(ctx, 5, 7, 24, 21, 2, 'rgba(8, 8, 12, 0.4)');
      box(ctx, 3, 5, 26, 21, 2, '#3a2b20');
      box(ctx, 5, 7, 22, 17, 1.5, where === 'hidden' ? '#71523a' : '#241a13');
      if (where === 'hidden') {
        line(ctx, [[5, 15], [27, 15]], 1.2, '#3a2b20');
        box(ctx, 13.5, 13, 5, 4, 1, '#d9b765');
      }
    }
    // A slow glint, so it isn't taken for furniture
    const glint = where === 'hidden' || where === 'ground' ? Math.max(0, Math.sin(time * 1.6 + x)) ** 8 : 0;
    if (glint > 0.05) oval(ctx, 16, 15, 7, 7, `rgba(255, 236, 178, ${0.35 * glint})`);
    ctx.restore();
  }
}
