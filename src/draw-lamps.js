// Street lamps. Their light is cold, because warm light means safety.
import { TILE } from './config.js';
import { visibleShape } from './sight.js';

const ARM = 20; // pixels from the wall to the bulb
const RADIUS = 210;
const HIGH = 50;

const bulb = ({ x, y, dx, dy }) => ({ x: x * TILE + dx * ARM, y: y * TILE + dy * ARM });

export function lampArm(pen, lamp) {
  const { x, y } = bulb(lamp);
  const wall = [lamp.x * TILE - lamp.dx * 3, HIGH, lamp.y * TILE - lamp.dy * 3];
  pen.box(wall[0], HIGH - 7, wall[2], 9, 16, 9, '#2c3648', { stuff: 'metal' });
  pen.limb([wall, [x - lamp.dx * 6, HIGH + 7, y - lamp.dy * 6], [x, HIGH + 5, y]], 1.7, '#4a5870', { stuff: 'metal' });
  pen.save();
  pen.move(x, HIGH - 1, y);
  pen.cone(0, 0, 0, 8.5, 9, '#2c3648', { stuff: 'metal', snowy: true });
  pen.restore();
  if (lamp.state === 'dead') pen.ball(x, HIGH - 1, y, 4, 4, 4, '#414c5e', { stuff: 'glass' });
}

// Every lamp that is lit at this moment, as { x, y, radius, points, power }
export function createLampLight(map) {
  const lit = map.lamps.filter((lamp) => lamp.state !== 'dead').map((lamp, i) => {
    const at = bulb(lamp);
    return { ...at, radius: RADIUS, flickers: lamp.state === 'flickering', seed: i * 1.7,
      points: visibleShape(map, at.x, at.y, 0, Math.PI * 2, RADIUS, 180) };
  });
  return (time) => lit.map((lamp) => {
    const t = time + lamp.seed;
    // Mostly on, with short stutters. Never fast enough to strobe.
    const stutter = Math.sin(t * 0.7) > 0.55 ? 0.55 + 0.45 * Math.sin(t * 6) ** 2 : 1;
    return Object.assign(lamp, { power: lamp.flickers ? stutter : 1 });
  });
}

// The bulbs themselves
export function drawBulbs(pen, glow, lamps) {
  for (const { x, y, power } of lamps) {
    pen.ball(x, HIGH - 1, y, 4, 4, 4, '#dcecff', { stuff: 'light', glow: 3 * power });
    glow.add(x, HIGH - 2, y, 27, [0.16 * power, 0.27 * power, 0.52 * power]);
  }
}
