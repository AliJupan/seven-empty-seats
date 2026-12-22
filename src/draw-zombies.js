// Zombies from above: hunched, grey and ragged. Only the ones in a clear
// line from the player are drawn. The rest are heard (see effects.js).
import { TILE } from './config.js';
import { drawHeldPart } from './draw-items.js';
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

  return function drawZombies(ctx, town, elapsed) {
    for (const zombie of town.zombies) {
      // A zombie's eyes find the others anywhere.
      const target = town.player.turned || inSight(map, town.player, zombie) ? 1 : 0;
      const now = shown.get(zombie.id) ?? target;
      const alpha = now + Math.sign(target - now) * Math.min(Math.abs(target - now), elapsed * 6);
      shown.set(zombie.id, alpha);
      if (alpha === 0) continue;
      drawZombie(ctx, zombie, alpha);
      const part = zombie.was && town.parts.find((p) => p.where === 'zombie' && p.by === zombie.id);
      if (part && alpha > 0.5) drawHeldPart(ctx, part.id, zombie);
    }
  };
}

// The one the player is steering
export function drawTurned(ctx, player) {
  drawZombie(ctx, { ...player, id: 0, was: player.survivor, state: player.shoveWait > 0.6 ? 'lunge' : 'hunt' }, 1);
}

function drawZombie(ctx, zombie, alpha) {
  const clothes = WAS[zombie.was] ?? CLOTHES[zombie.id % CLOTHES.length];
  const sway = Math.sin(zombie.walked / 7);
  ctx.save();
  ctx.globalAlpha = alpha;
  ctx.translate(zombie.x, zombie.y);
  ctx.rotate(zombie.angle);
  if (zombie.was) ctx.scale(1, SIZE[zombie.was]);

  if (zombie.state === 'down') {
    // On its back, arms and legs spread
    limb(ctx, -4, -4, -17, -7, 5, '#2b2f36');
    limb(ctx, -4, 4, -17, 6, 5, '#2b2f36');
    limb(ctx, 4, -7, 9, -17, 4, SKIN);
    limb(ctx, 4, 7, 7, 17, 4, SKIN);
    ellipse(ctx, 0, 0, 11, 8, clothes);
    ellipse(ctx, 13, 0, 6, 5.5, SKIN);
    ctx.restore();
    return;
  }

  const reach = { lunge: 19, hold: 20, hunt: 14, stagger: -4 }[zombie.state] ?? 7;
  ellipse(ctx, 2, 3, 12, 12, 'rgba(10, 16, 30, 0.4)');
  ellipse(ctx, sway * 7, -5, 4, 3, '#1c1f29');
  ellipse(ctx, -sway * 7, 5, 4, 3, '#1c1f29');
  limb(ctx, 2, -9, reach, -6 + sway * 2, 4.5, SKIN);
  limb(ctx, 1, 9, reach - 3, 7 + sway * 2, 4.5, SKIN);
  ctx.rotate(0.15 * sway + 0.12); // hunched to one side
  ellipse(ctx, 0, 0, 7.5, 12, clothes);
  ellipse(ctx, -2, 6, 3.5, 3, '#2f342f'); // torn cloth
  KEPT[zombie.was]?.(ctx);
  ellipse(ctx, 5, 1, 6, 5.5, SKIN);
  ellipse(ctx, 2, 1, 4.5, 5, '#5d665c');
  ctx.restore();
}

// What still tells you who it was
const KEPT = {
  boris(ctx) {
    ellipse(ctx, 5, 0, 5, 8, '#b9b2a4'); // apron
  },
  dani(ctx) {
    ctx.fillStyle = '#d58a32'; // courier bag
    ctx.fillRect(-14, -8, 10, 15);
    ctx.fillStyle = '#a5651d';
    ctx.fillRect(-14, -1, 10, 2);
  },
  teo(ctx) {
    ellipse(ctx, -3, 1, 6, 7, '#393652'); // hood
  },
};

function limb(ctx, x0, y0, x1, y1, width, color) {
  ctx.strokeStyle = color;
  ctx.lineWidth = width;
  ctx.lineCap = 'round';
  ctx.beginPath();
  ctx.moveTo(x0, y0);
  ctx.lineTo(x1, y1);
  ctx.stroke();
}

function ellipse(ctx, x, y, rx, ry, color) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2);
  ctx.fill();
}
