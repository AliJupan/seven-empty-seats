// Falling snow, drifting fog and breath in the cold. Only for the eye: it
// never hides anything the rules know about, and nothing of it is saved.
import { LIGHT, TILE, WEATHER } from './config.js';
import { GROUND } from './map.js';
import { castRay } from './sight.js';
import { sky } from './sky.js';

const FLAKES = Math.max(...['snow', 'blizzard', 'clear'].map((name) => WEATHER[name].flakes));
const BANKS = 7; // of fog
const WIND = { x: 22, y: 34 }; // pixels per second

export function createWeather(map) {
  const flakes = Array.from({ length: FLAKES }, () => ({
    x: Math.random(), y: Math.random(), depth: 0.5 + Math.random(), sway: Math.random() * 6 }));
  const banks = Array.from({ length: BANKS }, () => ({
    x: Math.random(), y: Math.random(), size: 260 + Math.random() * 260, speed: 5 + Math.random() * 8 }));
  const fog = paintFog();
  let puffs = [];
  let untilBreath = 1;
  let outside = 1; // fades the fog out as the player goes indoors

  const inside = (x, y) => {
    const ground = map.ground[Math.floor(y / TILE) * map.width + Math.floor(x / TILE)];
    return ground === GROUND.FLOOR || ground === GROUND.STAIRS;
  };

  function draw(ctx, view, town, time, dt) {
    const { player } = town;
    const { flakes: many, wind, light } = sky(town);
    const alive = town.phase === 'night' && !player.turned;
    view.apply(ctx);
    outside += ((inside(player.x, player.y) ? 0 : 1) - outside) * (1 - Math.exp(-dt * 3));
    if (!player.turned) {
      ctx.globalAlpha = outside;
      for (const bank of banks) {
        const x = wrap(bank.x * 2000 + time * bank.speed, view.x, view.width, bank.size);
        const y = wrap(bank.y * 2000 + time * 2, view.y, view.height, bank.size);
        ctx.drawImage(fog, x - bank.size, y - bank.size * 0.6, bank.size * 2, bank.size * 1.2);
      }
      ctx.globalAlpha = 1;
    }
    if (alive) breathe(ctx, player, dt);

    // Each flake keeps its place in the town as the camera moves.
    for (const flake of flakes.slice(0, many)) {
      const x = wrap(flake.x * 3000 + time * WIND.x * wind * flake.depth + Math.sin(time * 1.3 + flake.sway) * 9, view.x, view.width, 10);
      const y = wrap(flake.y * 3000 + time * WIND.y * (1 + wind) / 2 * flake.depth, view.y, view.height, 10);
      if (inside(x, y)) continue;
      const lit = alive && player.light ? brightness(player, x, y, LIGHT.flashlightRange * light) : 0;
      ctx.fillStyle = lit > 0 ? `rgba(255, 244, 216, ${0.3 + lit * 0.6})` : 'rgba(190, 208, 236, 0.3)';
      ctx.beginPath();
      ctx.arc(x, y, 0.7 + flake.depth * 0.9, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  // 1 close to the flashlight, 0 outside its beam or behind a wall
  function brightness(player, x, y, range) {
    const distance = Math.hypot(x - player.x, y - player.y);
    if (distance >= range) return 0;
    const angle = Math.atan2(y - player.y, x - player.x);
    const aside = Math.atan2(Math.sin(angle - player.angle), Math.cos(angle - player.angle));
    const edge = 1 - Math.abs(aside) / LIGHT.flashlightHalfAngle;
    if (edge <= 0 || castRay(map, player.x, player.y, angle, distance) < distance) return 0;
    return Math.min(1, edge * 2.5) * (1 - distance / range);
  }

  // Only the living breathe, and faster when they run or are held.
  function breathe(ctx, player, dt) {
    untilBreath -= dt;
    if (untilBreath <= 0) {
      const effort = player.grab || (player.moving && player.mode === 'run');
      untilBreath = effort ? 0.9 : 2.4;
      if (!inside(player.x, player.y)) {
        for (let i = 0; i < 4; i++) {
          puffs.push({ x: player.x + Math.cos(player.angle) * 12, y: player.y + Math.sin(player.angle) * 12,
            angle: player.angle + (Math.random() - 0.5) * 0.7, speed: 14 + Math.random() * 16, age: -i * 0.07 });
        }
      }
    }
    for (const puff of puffs) {
      puff.age += dt;
      if (puff.age < 0) continue;
      const slow = Math.exp(-puff.age * 2);
      puff.x += (Math.cos(puff.angle) * puff.speed * slow + WIND.x * 0.3) * dt;
      puff.y += (Math.sin(puff.angle) * puff.speed * slow + WIND.y * 0.1) * dt;
      ctx.fillStyle = `rgba(222, 232, 246, ${Math.max(0, 0.17 * (1 - puff.age / 1.3))})`;
      ctx.beginPath();
      ctx.arc(puff.x, puff.y, 2.5 + puff.age * 8, 0, Math.PI * 2);
      ctx.fill();
    }
    puffs = puffs.filter((puff) => puff.age < 1.3);
  }

  return { draw };
}

// Repeats a position so that it is always on screen, or just outside it.
function wrap(at, start, size, margin) {
  const span = size + margin * 2;
  return start - margin + ((((at - start + margin) % span) + span) % span);
}

function paintFog() {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 256;
  const ctx = canvas.getContext('2d');
  const paint = ctx.createRadialGradient(128, 128, 0, 128, 128, 128);
  paint.addColorStop(0, 'rgba(150, 172, 208, 0.12)');
  paint.addColorStop(0.5, 'rgba(150, 172, 208, 0.06)');
  paint.addColorStop(1, 'rgba(150, 172, 208, 0)');
  ctx.fillStyle = paint;
  ctx.fillRect(0, 0, 256, 256);
  return canvas;
}
