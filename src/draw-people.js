// Survivors seen from above. Each has a shape you can recognize.
import { SHOVE, SURVIVORS } from './config.js';
import { box, ground, limb, line, oval, solid } from './shapes.js';

const SKIN = '#d9b08c';
const BOOT = '#1c1f29';

// time only moves their breathing, so pictures can leave it out.
export function drawSurvivor(ctx, player, time = 0) {
  const pace = { sneak: 6, walk: 9, run: 13 }[player.mode] ?? 9;
  const pose = {
    stride: player.moving ? Math.sin(player.walked / pace) : 0,
    reach: player.mode === 'run' && player.moving ? 1.25 : 1,
    push: Math.max(0, 1 - ((SURVIVORS[player.survivor].shove.cooldown ?? SHOVE.cooldown) - (player.shoveWait ?? 0)) / 0.25), // 1 as a shove lands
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
  elena(ctx, pose) {
    feet(ctx, pose, 5, 4.4);
    arms(ctx, pose, { shoulder: 11, x: 10, size: 3.2, width: 5.2, sleeve: '#24365c' });
    lean(ctx, pose, 0.05);
    solid(ctx, 0, 0, 8, 13, '#2c426e');
    box(ctx, -7, -8.5, 13, 17, 3, '#161d2e'); // body armor
    box(ctx, -6, -4.5, 3.5, 9, 1, '#d6dde8'); // the word on the back
    box(ctx, 1, 8, 7, 4, 1, '#0d1018'); // holster
    head(ctx, 6, '#1a2440');
    solid(ctx, 0, 0, 6.6, 6.8, '#1f2d50'); // police cap
    box(ctx, 4.5, -5, 4, 10, 2, '#0e1424');
    oval(ctx, 3.4, 0, 1.4, 1.7, '#e3c565');
    ctx.restore();
  },
  viktor(ctx, pose) {
    feet(ctx, pose, 6, 5);
    arms(ctx, pose, { shoulder: 12.5, x: 11, size: 4.2, width: 6, sleeve: '#8b8676' });
    lean(ctx, pose, 0.05);
    solid(ctx, 0, 0, 8.5, 14.5, '#8b8676');
    box(ctx, -5, -8, 12, 16, 2.5, '#3f5f86'); // overalls
    line(ctx, [[-7, -6], [3, -5]], 2.4, '#34506f');
    line(ctx, [[-7, 6], [3, 5]], 2.4, '#34506f');
    line(ctx, [[-10, -4], [-9, 7]], 2.6, '#aeb7c4'); // wrench in the belt
    solid(ctx, -9, 8, 2.6, 2.6, '#aeb7c4');
    oval(ctx, -8.4, 8.6, 1.1, 1.1, '#3f5f86');
    head(ctx, 6.6, '#8d8a86'); // grey hair
    oval(ctx, 6.6, 0, 1.6, 4, '#77736e'); // moustache
    ctx.restore();
  },
  mira(ctx, pose) {
    feet(ctx, pose, 4.6, 4);
    arms(ctx, pose, { shoulder: 9, x: 9, size: 2.9, width: 4.6, sleeve: '#dfe6e8' });
    lean(ctx, pose, 0.06);
    solid(ctx, 0, 0, 7, 11, '#e6ecee'); // white coat
    line(ctx, [[-6, 0], [5, 0]], 1, '#b4c0c6');
    box(ctx, -13, 1, 9, 11, 2.5, '#2f8f86'); // medical bag, with a pale cross
    box(ctx, -9.4, 3.4, 2, 6.4, 0.5, '#f1f6f6');
    box(ctx, -11.6, 5.6, 6.4, 2, 0.5, '#f1f6f6');
    head(ctx, 5.8, '#6d432a');
    solid(ctx, -6.4, 0, 3.4, 3.4, '#7b4d31'); // hair tied up
    ctx.restore();
  },
  petrov(ctx, pose) {
    feet(ctx, pose, 4.6, 4.2);
    const tap = pose.stride * 4;
    line(ctx, [[7, -11], [17 + tap, -14]], 2, '#a87a45'); // cane
    arms(ctx, pose, { shoulder: 10.5, x: 9, size: 3, width: 5.4, sleeve: '#5a4938' });
    lean(ctx, pose, 0.03);
    solid(ctx, -1, 0, 8, 12, '#685541'); // long coat
    line(ctx, [[-8, 0], [-1, 0]], 1.2, '#4b3c2d');
    solid(ctx, 3, 0, 3.6, 7, '#7f8f6c'); // scarf
    head(ctx, 6, '#d8d8d4');
    solid(ctx, 0, 0, 9, 9, '#3b3f48'); // wide hat
    solid(ctx, -0.5, 0, 5.4, 5.4, '#4d525d');
    line(ctx, [[4.6, -3], [5.2, 0], [4.6, 3]], 1.4, '#a99a78');
    ctx.restore();
  },
  ana(ctx, pose) {
    feet(ctx, pose, 4.6, 4);
    arms(ctx, pose, { shoulder: 9, x: 9, size: 2.9, width: 4.8, sleeve: '#587046' });
    lean(ctx, pose, 0.06);
    solid(ctx, 0, 0, 7, 11, '#688253'); // parka
    box(ctx, -13, -6.5, 9, 13, 2, '#2b3038'); // radio on the back
    box(ctx, -11.4, -4.6, 3, 5, 0.8, '#7fd0b8');
    line(ctx, [[-11, 5], [-20, 10]], 1.3, '#c3cad6'); // antenna
    solid(ctx, -20, 10, 1.4, 1.4, '#e8edf5');
    head(ctx, 5.8, '#c08a3e');
    line(ctx, [[-0.5, -6.4], [-1.6, 0], [-0.5, 6.4]], 2, '#20242e'); // headphones
    solid(ctx, 0.5, -6.4, 2.6, 1.9, '#39404c');
    solid(ctx, 0.5, 6.4, 2.6, 1.9, '#39404c');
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
