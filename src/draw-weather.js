// Drifting fog and breath in the cold. The snow itself falls on the graphics
// card (see shaders.js). Only for the eye: it never hides anything the rules
// know about, and nothing of it is saved.
import { TILE } from './config.js';
import { GROUND } from './map.js';
import { sky } from './sky.js';

const BANKS = 9; // of fog
const PER_FLAKE = 3; // there is more room for snow in space than on paper

export function createWeather(map) {
  const banks = Array.from({ length: BANKS }, () => ({
    x: Math.random(), y: Math.random(), size: 170 + Math.random() * 170, speed: 5 + Math.random() * 8 }));
  let puffs = [];
  let untilBreath = 1;
  let outside = 1; // fades the fog out as the player goes indoors

  const inside = (x, y) => {
    const ground = map.ground[Math.floor(y / TILE) * map.width + Math.floor(x / TILE)];
    return ground === GROUND.FLOOR || ground === GROUND.STAIRS;
  };

  function draw(puff, view, town, time, dt) {
    const { player } = town;
    outside += ((inside(player.x, player.y) ? 0 : 1) - outside) * (1 - Math.exp(-dt * 3));
    if (!player.turned) {
      const { x0, y0, x1, y1 } = view.ground;
      for (const bank of banks) {
        const x = wrap(bank.x * 2000 + time * bank.speed, x0, x1 - x0, bank.size);
        const y = wrap(bank.y * 2000 + time * 2, y0, y1 - y0, bank.size);
        const thick = 0.05 * outside;
        puff.add(x, 30, y, bank.size, [0.05 * thick, 0.075 * thick, 0.13 * thick], thick);
      }
    }
    if (town.phase === 'night' && !player.turned) breathe(puff, player, dt);
  }

  // Only the living breathe, and faster when they run or are held.
  function breathe(puff, player, dt) {
    untilBreath -= dt;
    if (untilBreath <= 0) {
      const effort = player.grab || (player.moving && player.mode === 'run');
      untilBreath = effort ? 0.9 : 2.4;
      if (!inside(player.x, player.y)) {
        for (let i = 0; i < 5; i++) {
          puffs.push({ x: player.x + Math.cos(player.angle) * 9, y: player.y + Math.sin(player.angle) * 9, height: 44,
            angle: player.angle + (Math.random() - 0.5) * 0.7, speed: 14 + Math.random() * 16, age: -i * 0.07 });
        }
      }
    }
    for (const p of puffs) {
      p.age += dt;
      if (p.age < 0) continue;
      const slow = Math.exp(-p.age * 2);
      p.x += (Math.cos(p.angle) * p.speed * slow + 6) * dt;
      p.y += Math.sin(p.angle) * p.speed * slow * dt;
      p.height += 9 * dt;
      const thick = Math.max(0, 0.3 * (1 - p.age / 1.3));
      puff.add(p.x, p.height, p.y, 3 + p.age * 10, [0.2 * thick, 0.24 * thick, 0.31 * thick], thick);
    }
    puffs = puffs.filter((p) => p.age < 1.3);
  }

  return { draw };
}

// What the scene needs to know about tonight
export function weatherLook(town) {
  const { flakes, wind, dark } = sky(town);
  return { flakes: flakes * PER_FLAKE, wind, thick: 0.016 + wind * 0.0035, dark };
}

// Repeats a position so that it is always on screen, or just outside it.
function wrap(at, start, size, margin) {
  const span = size + margin * 2;
  return start - margin + ((((at - start + margin) % span) + span) % span);
}
