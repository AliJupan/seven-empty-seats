// Moves the whole town forward in time. Returns what happened, so the
// drawing side can show it.
import { shove, updateGrab } from './combat.js';
import { updateUse } from './interact.js';
import { updateNight } from './night.js';
import { updateFootsteps } from './noise.js';
import { carrySpeed } from './parts.js';
import { updatePlayer } from './player.js';
import { updateZombies } from './zombies.js';

const STEP = 1 / 60; // longest time simulated at once
const STILL = { dx: 0, dy: 0, run: false, sneak: false };

export function updateTown(town, map, intent, elapsed) {
  const events = [];
  const steps = Math.max(1, Math.ceil(elapsed / STEP - 1e-6));
  const dt = elapsed / steps;
  for (let i = 0; i < steps; i++) {
    // A key press counts once, however many steps this frame has.
    const now = i === 0 ? intent : { ...intent, shove: false, usePressed: false, drop: false };
    const held = Boolean(town.player.grab);
    updatePlayer(town.player, held ? { ...now, ...STILL } : now, dt, map, carrySpeed(town));
    if (now.shove) shove(town, events);
    updateGrab(town, events, dt);
    updateUse(town, map, events, now, dt);
    updateFootsteps(town, events, dt);
    updateZombies(town, map, events, dt);
    if (town.phase !== 'night') break;
    updateNight(town, events, dt);
    if (town.phase !== 'night') break;
  }
  return events;
}
