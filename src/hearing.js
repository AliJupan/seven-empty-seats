// How something sounds from where the player stands. No audio in here, so it
// can be tested without a browser.
import { castRay } from './sight.js';

const EAR = 420; // pixels to the side at which a sound comes from one speaker only

// { volume: 0 to 1, pan: -1 left to 1 right, muffled: behind a wall }
export function hear(map, player, x, y, range) {
  const distance = Math.hypot(x - player.x, y - player.y);
  if (distance >= range) return { volume: 0, pan: 0, muffled: false };
  const angle = Math.atan2(y - player.y, x - player.x);
  const muffled = castRay(map, player.x, player.y, angle, distance) < distance;
  return {
    volume: (1 - distance / range) ** 1.1 * (muffled ? 0.75 : 1),
    pan: Math.max(-0.9, Math.min(0.9, (x - player.x) / EAR)),
    muffled,
  };
}
