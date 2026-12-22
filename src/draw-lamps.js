// Street lamps. Their light is cold, because warm light means safety.
import { TILE } from './config.js';
import { visibleShape } from './sight.js';
import { box, line, oval } from './shapes.js';

const ARM = 20; // pixels from the wall to the bulb
const RADIUS = 210;

const bulb = ({ x, y, dx, dy }) => ({ x: x * TILE + dx * ARM, y: y * TILE + dy * ARM });

export function paintLamp(ctx, lamp) {
  const { x, y } = bulb(lamp);
  const wall = [lamp.x * TILE - lamp.dx * 3, lamp.y * TILE - lamp.dy * 3];
  line(ctx, [[wall[0] + 5, wall[1] + 7], [x + 5, y + 7]], 3, 'rgba(20, 28, 50, 0.35)');
  line(ctx, [wall, [x, y]], 3.5, '#20293a');
  line(ctx, [wall, [x, y]], 1, '#6d7b93');
  box(ctx, wall[0] - 5, wall[1] - 5, 10, 10, 2, '#20293a');
  oval(ctx, x, y, 8, 8, '#20293a');
  oval(ctx, x, y, 5.5, 5.5, lamp.state === 'dead' ? '#4a566a' : '#e6f1ff');
  oval(ctx, x - 1.5, y - 2.5, 5, 3, 'rgba(210, 223, 240, 0.85)');
}

// Calls each(lamp, power) for every lamp that is lit at this moment.
export function createLampLight(map) {
  const lit = map.lamps.filter((lamp) => lamp.state !== 'dead').map((lamp, i) => {
    const at = bulb(lamp);
    return { ...at, radius: RADIUS, flickers: lamp.state === 'flickering', seed: i * 1.7,
      points: visibleShape(map, at.x, at.y, 0, Math.PI * 2, RADIUS, 180) };
  });
  return (time, each) => {
    for (const lamp of lit) {
      const t = time + lamp.seed;
      // Mostly on, with short stutters. Never fast enough to strobe.
      const stutter = Math.sin(t * 0.7) > 0.55 ? 0.55 + 0.45 * Math.sin(t * 6) ** 2 : 1;
      each(lamp, lamp.flickers ? stutter : 1);
    }
  };
}
