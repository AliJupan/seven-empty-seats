// Survivors seen from above. Each has a shape you can recognize.
import { SHOVE } from './config.js';
import { box, ground, limb, line, oval, solid } from './shapes.js';

const SKIN = '#d9b08c';
const BOOT = '#1c1f29';

// time only moves their breathing, so pictures can leave it out.
export function drawSurvivor(ctx, player, time = 0) {
  const pace = { sneak: 6, walk: 9, run: 13 }[player.mode] ?? 9;
  const pose = {
    stride: player.moving ? Math.sin(player.walked / pace) : 0,
    reach: player.mode === 'run' && player.moving ? 1.25 : 1,
    push: Math.max(0, 1 - (SHOVE.cooldown - (player.shoveWait ?? 0)) / 0.25), // 1 as a shove lands
    breath: 1 + Math.sin(time * 2.2) * 0.02,
  };
  if (!(player.shoveWait > 0)) pose.push = 0;
  ctx.save();
  ctx.translate(player.x, player.y);
  ground(ctx, 14);
  ctx.rotate(player.angle); // the figure faces right before turning
  if (player.grab) ctx.rotate(Math.sin(time * 38) * 0.13); // struggling
  ctx.scale(pose.breath, pose.breath);
  pose.lens = player.light === false ? '#59616f' : '#fff1c4';
  LOOK[player.survivor](ctx, pose);
  ctx.restore();
}

const LOOK = {
  boris(ctx, pose) {
    feet(ctx, pose, 7, 5.5);
    arms(ctx, pose, { shoulder: 15, x: 12, size: 4.6, width: 7, sleeve: '#6b332d' });
    lean(ctx, pose, 0.05);
    solid(ctx, 0, 0, 10, 18, '#7d3f38'); // very wide shoulders
    solid(ctx, 5, 0, 6, 11, '#d3ccbd'); // butcher's apron
    line(ctx, [[2, -9], [-5, -5]], 1.6, '#b9b2a4');
    line(ctx, [[2, 9], [-5, 5]], 1.6, '#b9b2a4');
    oval(ctx, 9.5, -4, 1.6, 2.4, 'rgba(90, 80, 66, 0.55)');
    head(ctx, 7.5, '#3b2a22');
    oval(ctx, 7, 0, 2.6, 5, '#3b2a22'); // beard
    ctx.restore();
  },
  dani(ctx, pose) {
    feet(ctx, pose, 5, 4.2);
    arms(ctx, pose, { shoulder: 10, x: 10, size: 3.2, width: 5, sleeve: '#286a70' });
    lean(ctx, pose, 0.09);
    solid(ctx, 0, 0, 7.5, 12, '#2f7d83');
    line(ctx, [[-4, -9], [6, 6]], 2.6, '#a5651d');
    box(ctx, -16, -9, 13, 18, 4, 'rgba(8, 11, 20, 0.75)');
    box(ctx, -15, -8, 11, 16, 3, '#d58a32'); // courier bag across the back
    box(ctx, -15, -8, 5, 16, 3, '#b8721f');
    box(ctx, -9, -2, 3, 4, 1, '#f1d9a0');
    head(ctx, 6, '#1f1b1a');
    line(ctx, [[1, -6], [2.5, 0], [1, 6]], 2, '#e3b04f'); // headband
    ctx.restore();
  },
  teo(ctx, pose) {
    feet(ctx, pose, 4, 3.6);
    arms(ctx, pose, { shoulder: 7.5, x: 8, size: 2.6, width: 4, sleeve: '#403d58' });
    lean(ctx, pose, 0.07);
    solid(ctx, -1, 0, 6, 9, '#4d4a68');
    solid(ctx, -1, 0, 7, 6.8, '#393652'); // hood
    oval(ctx, 2.8, 0, 3.6, 4.7, '#1d1b2c');
    oval(ctx, 3.4, 0, 2.4, 3.4, SKIN);
    line(ctx, [[-7, 0], [-1, 0]], 1, 'rgba(255, 255, 255, 0.14)');
    ctx.restore();
  },
};

// Shoulders turn with each step. Undone by the look itself.
function lean(ctx, { stride, push }, amount) {
  ctx.save();
  ctx.translate(push * 3, 0);
  ctx.rotate(stride * amount);
}

function feet(ctx, { stride, reach }, apart, size) {
  solid(ctx, stride * 9 * reach, -apart, size * 1.2, size * 0.72, BOOT);
  solid(ctx, -stride * 9 * reach, apart, size * 1.2, size * 0.72, BOOT);
}

// One arm swings, the other holds the flashlight. Both go out in a shove.
function arms(ctx, { stride, push, reach, lens }, { shoulder, x, size, width, sleeve }) {
  const swing = -stride * 6 * reach;
  const free = [x - 4 + swing + push * 13, -shoulder * (0.85 - push * 0.4)];
  limb(ctx, [[0, -shoulder * 0.8], [(free[0]) * 0.45 - 1, -shoulder * 1.05], free], width, sleeve);
  solid(ctx, free[0], free[1], size, size, SKIN);

  const held = [x + 1 + push * 9, shoulder * 0.55];
  limb(ctx, [[0, shoulder * 0.8], [x * 0.5, shoulder * 1.0], held], width, sleeve);
  box(ctx, held[0], held[1] - 2.5, 11, 5, 1.5, '#0d1018');
  box(ctx, held[0] + 1, held[1] - 1.8, 8, 1.4, 0.7, '#4a5263');
  box(ctx, held[0] + 10, held[1] - 3, 2.5, 6, 1, lens);
  solid(ctx, held[0], held[1], size, size, SKIN);
}

function head(ctx, size, hair) {
  solid(ctx, 1.8, 0, size, size, SKIN);
  solid(ctx, -1, 0, size, size, hair);
  line(ctx, [[-size * 0.7, -size * 0.35], [size * 0.3, -size * 0.45]], 1, 'rgba(255, 255, 255, 0.12)');
}
