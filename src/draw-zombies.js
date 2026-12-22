// Zombies from above: hunched, grey and ragged. Only the ones in a clear
// line from the player are drawn. The rest are heard (see effects.js).
import { TILE } from './config.js';
import { drawHeldPart } from './draw-items.js';
import { box, ground, limb, line, oval, solid } from './shapes.js';
import { castRay } from './sight.js';

const CLOTHES = ['#4a5348', '#4d4a56', '#5a4f45', '#3f4d57'];
const WAS = { boris: '#7d3f38', dani: '#2f7d83', teo: '#4d4a68' }; // still in their own clothes
const SIZE = { boris: 1.3, dani: 1.05, teo: 0.85 };
const SKIN = '#93a290';

export function inSight(map, player, body) {
  const distance = Math.hypot(body.x - player.x, body.y - player.y);
  if (distance > TILE * 40) return false;
  const angle = Math.atan2(body.y - player.y, body.x - player.x);
  return castRay(map, player.x, player.y, angle, distance) >= distance;
}

export function createZombiePainter(map) {
  const shown = new Map(); // how far each one has faded in, by id
  const poses = new Map(); // where its arms are, and how far it has fallen

  return function drawZombies(ctx, town, elapsed) {
    for (const zombie of town.zombies) {
      // A zombie's eyes find the others anywhere.
      const target = town.player.turned || inSight(map, town.player, zombie) ? 1 : 0;
      const now = shown.get(zombie.id) ?? target;
      const alpha = now + Math.sign(target - now) * Math.min(Math.abs(target - now), elapsed * 6);
      shown.set(zombie.id, alpha);
      const pose = poses.get(zombie.id) ?? poseOf(zombie);
      poses.set(zombie.id, ease(pose, poseOf(zombie), elapsed));
      if (alpha === 0) continue;
      drawZombie(ctx, zombie, alpha, pose);
      const part = zombie.was && town.parts.find((p) => p.where === 'zombie' && p.by === zombie.id);
      if (part && alpha > 0.5) drawHeldPart(ctx, part.id, zombie);
    }
  };
}

// The one the player is steering
export function drawTurned(ctx, player) {
  const zombie = { ...player, id: 0, was: player.survivor, state: player.shoveWait > 0.6 ? 'lunge' : 'hunt' };
  drawZombie(ctx, zombie, 1, poseOf(zombie));
}

function poseOf({ state }) {
  const reach = { lunge: 21, hold: 20, hunt: 15, stagger: -4 }[state] ?? 7;
  return { reach, lean: { lunge: 5, hold: 4, hunt: 2, stagger: -4 }[state] ?? 0, fallen: state === 'down' ? 1 : 0 };
}

// Moves the pose towards another one, so nothing snaps into place.
function ease(pose, goal, elapsed) {
  const share = 1 - Math.exp(-elapsed * 14);
  return Object.fromEntries(Object.entries(pose).map(([key, value]) => [key, value + (goal[key] - value) * share]));
}

function drawZombie(ctx, zombie, alpha, pose) {
  const clothes = WAS[zombie.was] ?? CLOTHES[zombie.id % CLOTHES.length];
  ctx.save();
  ctx.globalAlpha = alpha;
  ctx.translate(zombie.x, zombie.y);
  if (pose.fallen < 0.5) ground(ctx, 12);
  ctx.rotate(zombie.angle);
  if (zombie.was) ctx.scale(1, SIZE[zombie.was]);
  if (pose.fallen >= 0.5) lying(ctx, zombie, clothes, pose.fallen);
  else standing(ctx, zombie, clothes, pose);
  ctx.restore();
}

// On its back, arms and legs spread
function lying(ctx, zombie, clothes, fallen) {
  const spread = 0.5 + fallen * 0.5;
  oval(ctx, 1, 2, 19, 14, 'rgba(10, 16, 30, 0.25)');
  limb(ctx, [[-4, -4], [-11, -8 * spread], [-18, -6]], 5, '#2b2f36');
  limb(ctx, [[-4, 4], [-10, 9 * spread], [-17, 10 * spread]], 5, '#2b2f36');
  limb(ctx, [[4, -7], [3, -13 * spread], [9, -18 * spread]], 4, SKIN);
  limb(ctx, [[4, 7], [8, 13 * spread], [5, 18 * spread]], 4, SKIN);
  solid(ctx, 0, 0, 11, 8, clothes);
  rags(ctx, zombie);
  KEPT[zombie.was]?.(ctx);
  solid(ctx, 13, 0, 6, 5.5, SKIN);
  oval(ctx, 14, -2, 1.3, 1.1, '#20261f');
  oval(ctx, 14, 2, 1.3, 1.1, '#20261f');
  oval(ctx, 10.5, 0, 1.2, 2, '#2a302a');
}

function standing(ctx, zombie, clothes, { reach, lean, fallen }) {
  // A lurch: one leg steps and the other is dragged after it.
  const step = zombie.walked / 7 + zombie.id;
  const sway = Math.sin(step);
  const drag = Math.max(-0.35, Math.sin(step + 2.4));
  const lurch = Math.abs(Math.cos(step / 2)) * 1.6;
  const crooked = ((zombie.id * 37) % 10) / 10 - 0.5; // no two stand the same way
  const size = 1 - fallen * 0.35;
  ctx.scale(size, size);
  solid(ctx, sway * 8, -5, 5, 3.2, '#1c1f29');
  solid(ctx, drag * -8, 6, 5, 3.2, '#1c1f29', 0.5);
  ctx.translate(lean + lurch, sway * 1.5);
  ctx.rotate(0.13 * sway + 0.12 + crooked * 0.2); // hunched to one side

  const left = [reach, -6 + sway * 2 + crooked * 5];
  const right = [reach - 4 - crooked * 5, 7 + sway * 2];
  limb(ctx, [[0, -9], [reach * 0.45, -12], left], 4.4, SKIN);
  limb(ctx, [[0, 9], [reach * 0.4, 12], right], 4.4, SKIN);
  limb(ctx, [[0, -9], [reach * 0.35, -11.4]], 5.6, clothes); // torn sleeves
  limb(ctx, [[0, 9], [reach * 0.22, 10.6]], 5.6, clothes);
  fingers(ctx, left);
  fingers(ctx, right);

  solid(ctx, 0, 0, 7.5, 12, clothes);
  rags(ctx, zombie);
  KEPT[zombie.was]?.(ctx);
  ctx.translate(5, 1 + crooked * 3);
  ctx.rotate(crooked * 0.9 - sway * 0.12); // the head lolls
  solid(ctx, 0.5, 0, 6, 5.5, SKIN);
  oval(ctx, 4, -2, 1.3, 1.5, '#20261f'); // sunken eyes
  oval(ctx, 4, 2, 1.3, 1.5, '#20261f');
  if (zombie.was !== 'teo') {
    solid(ctx, -2.2, 0, 4.2, 5, '#535c52');
    oval(ctx, -3, 1.5, 1.8, 1.4, SKIN); // bald patch
  }
}

function fingers(ctx, [x, y]) {
  for (const side of [-2, 0, 2]) line(ctx, [[x, y], [x + 4.5, y + side * 1.3]], 1.3, SKIN);
}

// Tears and dirt, different on each one
function rags(ctx, { id }) {
  const at = (n) => ((id * 13 + n * 29) % 11) - 5;
  oval(ctx, -2, at(1), 3.4, 2.6, 'rgba(24, 28, 26, 0.7)');
  oval(ctx, 1 + at(2) * 0.4, -at(1) * 1.2, 2, 3, 'rgba(24, 28, 26, 0.5)');
  oval(ctx, -1 + at(3) * 0.3, at(4), 1.5, 1.5, SKIN);
}

// What still tells you who it was
const KEPT = {
  boris(ctx) {
    solid(ctx, 5, 0, 5, 8, '#a8a294'); // apron
    oval(ctx, 7, 2, 2, 3, 'rgba(60, 56, 48, 0.6)');
  },
  dani(ctx) {
    box(ctx, -15, -9, 12, 17, 3, 'rgba(8, 11, 20, 0.75)');
    box(ctx, -14, -8, 10, 15, 2, '#d58a32'); // courier bag
    box(ctx, -14, -1, 10, 2, 0, '#a5651d');
  },
  teo(ctx) {
    solid(ctx, -1, 1, 7, 7, '#393652'); // hood
  },
};
