// Shoving zombies away, being grabbed, and getting free.
import { GRAB, OLD_SELF, SHOVE, SURVIVORS, TOUGH, ZOMBIE } from './config.js';
import { bite, turn } from './bite.js';
import { makeNoise } from './noise.js';
import { putDown } from './parts.js';

// A shove would only knock one out of its trap.
const HELPLESS = ['down', 'caught'];

export function gapBetween(player, zombie) {
  return Math.hypot(zombie.x - player.x, zombie.y - player.y) - SURVIVORS[player.survivor].radius - ZOMBIE.radius;
}

export function shovesNeeded(town) {
  const { player } = town;
  const who = SURVIVORS[player.survivor];
  if (who.breakFree === null) return Infinity;
  const grip = town.zombies
    .filter((z) => z.was && player.grab.by.includes(z.id))
    .reduce((sum, z) => sum + OLD_SELF[z.was].grip, 0);
  return who.breakFree + (player.grab.by.length - 1) * who.extraHands + grip;
}

export function shove(town, events) {
  const { player } = town;
  const who = SURVIVORS[player.survivor];
  if (player.grab) {
    player.grab.shoves++;
    if (player.grab.shoves >= shovesNeeded(town)) letGo(town);
    return;
  }
  if (player.shoveWait > 0) return;
  player.shoveWait = who.shove.cooldown ?? SHOVE.cooldown;
  events.push({ type: 'shove' });
  makeNoise(town, events, player.x, player.y, SHOVE.noise, 'shove');
  town.zombies
    .filter((z) => !HELPLESS.includes(z.state) && gapBetween(player, z) <= SHOVE.reach && inFront(player, z))
    .sort((a, b) => gapBetween(player, a) - gapBetween(player, b))
    .slice(0, who.shove.hits)
    .forEach((z) => {
      if (z.was) makeNoise(town, events, player.x, player.y, TOUGH.noise, 'shove');
      knockDown(town, z);
    });
}

function inFront(player, zombie) {
  const angle = Math.atan2(zombie.y - player.y, zombie.x - player.x) - player.angle;
  return Math.abs(Math.atan2(Math.sin(angle), Math.cos(angle))) <= (SURVIVORS[player.survivor].shove.halfAngle ?? SHOVE.halfAngle);
}

function knockDown(town, zombie) {
  const { player } = town;
  const angle = Math.atan2(zombie.y - player.y, zombie.x - player.x);
  zombie.state = 'down';
  zombie.timer = SURVIVORS[player.survivor].shove.down;
  zombie.angle = angle + Math.PI;
  if (zombie.was) {
    // The first shove only makes them stagger. One more soon after works,
    // or two for Mira.
    const { shoves, downShare } = OLD_SELF[zombie.was];
    zombie.shoved = zombie.staggered > 0 ? (zombie.shoved ?? 1) + 1 : 1;
    if (zombie.shoved >= shoves) {
      zombie.timer *= downShare;
      zombie.staggered = 0;
    } else {
      zombie.staggered = TOUGH.window;
      zombie.state = 'stagger';
      zombie.timer = TOUGH.stagger;
    }
  }
  zombie.pushX = Math.cos(angle) * SHOVE.push;
  zombie.pushY = Math.sin(angle) * SHOVE.push;
  const part = town.parts.find((p) => p.where === 'zombie' && p.by === zombie.id);
  if (part && zombie.state === 'down') putDown(part, zombie);
}

export const grabTime = (player) => GRAB.time + (SURVIVORS[player.survivor].grabTime ?? 0);

export function grab(town, events, zombie) {
  const { player } = town;
  zombie.state = 'hold';
  if (player.grab) {
    player.grab.by.push(zombie.id);
    return;
  }
  player.grab = { by: [zombie.id], left: grabTime(player), shoves: 0 };
  player.work = null;
  events.push({ type: 'grab' });
}

export function updateGrab(town, events, dt) {
  const { player } = town;
  player.shoveWait = Math.max(0, player.shoveWait - dt);
  player.safe = Math.max(0, player.safe - dt);
  if (!player.grab) return;
  player.grab.left -= dt;
  if (player.grab.left > 0) return;
  // The first failure is a bite, the second is the end.
  letGo(town);
  if (player.bitten) turn(town, events, true);
  else bite(town, events);
}

export function letGo(town) {
  const { player } = town;
  for (const zombie of town.zombies) {
    const holding = player.grab.by.includes(zombie.id);
    if (holding || (!HELPLESS.includes(zombie.state) && gapBetween(player, zombie) < GRAB.clearRange)) {
      knockDown(town, zombie);
    }
  }
  player.grab = null;
  player.safe = GRAB.safeTime;
}
