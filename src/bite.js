// From the bite to losing control of the zombie you became.
// player.bitten: { left } seconds until they turn, or null.
// player.turned: { left, waking } once they have, or null.
import { BITE, DOOR, SHOVE, SURVIVORS, TURNED } from './config.js';
import { bashDoor, doorInReach } from './doors.js';
import { helps } from './jobs.js';
import { clearBarrier } from './layout.js';
import { failEscape, loseControl } from './night.js';
import { makeNoise } from './noise.js';
import { dropTraps } from './traps.js';

export function bite(town, events) {
  town.player.bitten = { left: helps(town, 'mira') ? BITE.time : BITE.timeWithoutMira };
  events.push({ type: 'bite', escape: Boolean(town.escape) });
}

// Control lasts a shorter time for someone who was killed.
export function turn(town, events, killed) {
  const { player } = town;
  if (town.escape) {
    failEscape(town, events);
    return;
  }
  const extra = SURVIVORS[player.survivor].turned.extraTime ?? 0;
  player.turned = { left: (killed ? TURNED.timeIfKilled : TURNED.time) + extra, waking: TURNED.waking };
  player.work = null;
  dropTraps(town);
  events.push({ type: 'turned', killed });
}

// How fast the clock runs. Panic is running, or being held.
export function clockSpeed(player) {
  if (SURVIVORS[player.survivor].calm) return 1;
  if (player.grab) return BITE.heldSpeed;
  return player.moving && player.mode === 'run' ? BITE.runSpeed : 1;
}

export function updateBite(town, events, intent, dt) {
  const { player } = town;
  if (player.turned) {
    if (player.turned.waking > 0) {
      player.turned.waking -= dt;
      return;
    }
    const sprints = SURVIVORS[player.survivor].turned.sprint && player.moving && player.mode === 'run';
    player.turned.left -= dt * (sprints ? TURNED.sprintCost : 1);
    if (player.turned.left <= 0 || intent.giveIn) loseControl(town, events);
    return;
  }
  if (!player.bitten) return;
  const before = player.bitten.left;
  player.bitten.left -= dt * clockSpeed(player);
  for (const warning of BITE.warnings) {
    if (before > warning && player.bitten.left <= warning) events.push({ type: 'clock', left: warning });
  }
  // Someone who is being held turns once they are let go or killed.
  if (player.bitten.left <= 0 && !player.grab) turn(town, events, false);
}

// The zombie's version of a shove. It breaks doors, and the noise draws the
// others, so they can be led somewhere.
export function swing(town, map, events) {
  const { player } = town;
  if (player.shoveWait > 0 || player.turned.waking > 0) return;
  player.shoveWait = SHOVE.cooldown;
  const { silent, doorHits, clears, swingNoise } = SURVIVORS[player.survivor].turned;
  events.push({ type: 'shove' });
  const found = doorInReach(town, map);
  if (found && found.door.state !== 'open') {
    bashDoor(town, map, events, found.door, DOOR.strength / doorHits, silent ? 0 : undefined);
  }
  if (clears) clearBarrier(town, map, events);
  if (!silent) makeNoise(town, events, player.x, player.y, swingNoise ?? TURNED.swingNoise, 'swing');
}
