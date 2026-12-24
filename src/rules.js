// Moves the whole town forward in time. Returns what happened, so the
// drawing side can show it.
import { swing, updateBite } from './bite.js';
import { shove, updateGrab } from './combat.js';
import { takeMedicine, updateDevices } from './devices.js';
import { updateEscape } from './escape.js';
import { updateFlares, useBandage } from './finds.js';
import { updateGuard } from './guard.js';
import { shoot } from './gun.js';
import { updateUse } from './interact.js';
import { updateNight } from './night.js';
import { updateFootsteps } from './noise.js';
import { carrySpeed } from './parts.js';
import { updatePlayer } from './player.js';
import { followRoute } from './route.js';
import { throwThing, updateThrown } from './throw.js';
import { layPrints } from './tracks.js';
import { updateTraps } from './traps.js';
import { updateZombies } from './zombies.js';

const STEP = 1 / 60; // longest time simulated at once
const STILL = { dx: 0, dy: 0, run: false, sneak: false };
// Presses that count once
const NO_PRESS = { shove: false, usePressed: false, drop: false, giveIn: false, throwing: false, light: false, bandage: false, flare: false, shoot: false, medicine: false };
const HELPLESS = { ...STILL, ...NO_PRESS, use: false, trap: false };

const nightEnded = ({ phase }) => phase === 'report' || phase === 'over';

export function updateTown(town, map, intent, elapsed) {
  const events = [];
  const steps = Math.max(1, Math.ceil(elapsed / STEP - 1e-6));
  const dt = elapsed / steps;
  for (let i = 0; i < steps; i++) {
    // A key press counts once, however many steps this frame has.
    let now = i === 0 ? intent : { ...intent, ...NO_PRESS };
    if (town.player.turned?.waking > 0) now = { ...now, ...HELPLESS };
    const held = Boolean(town.player.grab);
    updatePlayer(town.player, held ? { ...now, ...STILL } : now, dt, map, carrySpeed(town));
    if (now.shove) {
      if (town.player.turned) swing(town, map, events);
      else shove(town, events);
    }
    if (now.shoot) shoot(town, map, events);
    if (now.light && !town.player.turned) {
      town.player.light = !town.player.light;
      events.push({ type: 'light' });
    }
    if (now.throwing) throwThing(town, map, events, now, 'bottle');
    if (now.flare) throwThing(town, map, events, now, 'flare');
    if (now.bandage) useBandage(town, events);
    if (now.medicine) takeMedicine(town, events);
    updateThrown(town, events, dt);
    updateFlares(town, events, dt);
    updateGrab(town, events, dt);
    if (nightEnded(town)) break;
    updateUse(town, map, events, now, dt);
    if (nightEnded(town)) break;
    updateEscape(town, map, events, dt);
    updateDevices(town, map, events, dt);
    updateFootsteps(town, events, dt);
    layPrints(town, map);
    updateZombies(town, map, events, dt);
    updateTraps(town, map, events);
    if (town.phase !== 'night') break;
    if (!town.escape) updateGuard(town, map, events, dt);
    updateBite(town, events, now, dt);
    if (town.phase !== 'night') break;
    updateNight(town, events, dt);
    if (town.phase !== 'night') break;
  }
  followRoute(town, events);
  return events;
}
