// Footprints in the snow: boots for the living, and long scrapes for those
// who drag their feet.
import { sky } from './sky.js';

const WIDTHS = { boris: 1.3, viktor: 1.15, teo: 0.85, mira: 0.95 };

export function drawTracks(mark, box, town) {
  const { tracks } = sky(town);
  town.prints.forEach(({ x, y, angle, at, deep, who }, i) => {
    if (x < box.x0 || y < box.y0 || x > box.x1 || y > box.y1) return;
    const age = at === null ? 0.25 : (town.time - at) / tracks;
    const dark = Math.max(0, 1 - age) * (deep ? 0.78 : 0.4);
    if (dark < 0.02) return;
    const size = WIDTHS[who] ?? 1;
    const beside = (along, aside) => [x + (Math.cos(angle) * along - Math.sin(angle) * aside) * size, y + (Math.sin(angle) * along + Math.cos(angle) * aside) * size];
    if (who) {
      mark(...beside(-2, -5), angle, 13 * size, 3 * size, 2, dark);
      mark(...beside(4, 5), angle, 7 * size, 3 * size, 2, dark);
    } else mark(...beside(0, i % 2 ? 4.5 : -4.5), angle, 7, 3, 1, dark);
  });
}
