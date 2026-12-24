// The survivors as they walk, sneak, run, shove and struggle.
import { SHOVE, SURVIVORS } from './config.js';
import { PEOPLE, drawBody } from './draw-body.js';

const metal = { stuff: 'metal' };

// time only moves their breathing, so pictures can leave it out.
export function drawSurvivor(pen, player, time = 0, height = 0) {
  const { survivor, mode, moving } = player;
  const pace = { sneak: 6, walk: 9, run: 13 }[mode] ?? 9;
  const wait = player.shoveWait ?? 0;
  const push = wait > 0 ? Math.max(0, 1 - ((SURVIVORS[survivor].shove.cooldown ?? SHOVE.cooldown) - wait) / 0.25) : 0; // 1 as a shove lands
  const step = player.walked / pace;
  const swing = moving ? Math.sin(step) : 0;
  const sneaks = mode === 'sneak';
  const runs = mode === 'run' && moving;
  const breath = Math.sin(time * 2.2) * 0.4;
  const struggle = player.grab ? Math.sin(time * 38) * 0.16 : 0;

  pen.save();
  pen.move(player.x, height, player.y);
  pen.turn(player.angle + struggle); // the figure faces x before turning
  drawBody(pen, PEOPLE[survivor], {
    step,
    stride: moving ? { sneak: 7, walk: 9.5, run: 15 }[mode] : 0,
    crouch: sneaks ? 1 : 0,
    lean: (runs ? 0.26 : 0.05) + push * 0.24 + (player.grab ? -0.1 : 0),
    twist: swing * 0.1,
    nod: runs ? 0.05 : 0,
    // The left arm swings, and the right one holds the flashlight. Both go
    // out in a shove.
    arms: [
      [2 + swing * (runs ? 13 : 7) + push * 17 + (player.grab ? 12 : 0), 20.5 + breath + (runs ? 5 : 0) + push * 13 + (player.grab ? 13 : 0), push * 4],
      [12 + push * 8, 29 + breath + push * 4, 4.5],
    ],
    holds: [survivor === 'petrov' && !push ? (own) => cane(own, swing) : null, (own) => flashlight(own, player.light !== false)],
  });
  pen.restore();
}

function flashlight(pen, on) {
  pen.save();
  pen.move(-3, 0.6, 0);
  pen.lean(Math.PI / 2);
  pen.disc(0, 0, 0, 1.9, 11, '#232833', metal);
  pen.disc(0, 10, 0, 3.1, 4, '#3a4252', metal);
  pen.disc(0, 13.4, 0, 2.7, 1, on ? '#ffe3a6' : '#59616f', on ? { stuff: 'light', glow: 9 } : metal);
  pen.restore();
}

function cane(pen, swing) {
  pen.bar([3, 1, 0], [6 + swing * 5, -20.5, -2], 1, '#b88a50', { stuff: 'wood' });
  pen.ball(2.5, 1.2, 0, 3, 1.4, 1.4, '#8a6434', { stuff: 'wood' });
}

// The soft dark patch under someone, longer on the side away from the moon
export function shadowUnder(mark, { x, y }, size = 14, dark = 0.5) {
  mark(x, y, 0, size, size * 0.9, 0, dark);
  mark(x + 9, y + 8, 0.72, size * 1.5, size * 0.8, 0, dark * 0.42);
}
