// The guard at the school gate, who doesn't know the zombie is you.
import { GUARD, SURVIVORS } from './config.js';
import { makeNoise } from './noise.js';
import { castRay } from './sight.js';

export const createGuard = () => ({ aiming: false, timer: GUARD.reload, angle: -Math.PI / 2 });

export function updateGuard(town, map, events, dt) {
  const { guard, player } = town;
  guard.timer = Math.max(0, guard.timer - dt);
  const angle = Math.atan2(player.y - map.guard.y, player.x - map.guard.x);
  const distance = Math.hypot(player.x - map.guard.x, player.y - map.guard.y);
  const seen = player.turned && player.turned.waking <= 0 && distance < GUARD.range
    && castRay(map, map.guard.x, map.guard.y, angle, distance) >= distance;

  if (!guard.aiming) {
    if (!seen || guard.timer > 0) return;
    guard.aiming = true;
    guard.timer = GUARD.aim;
    guard.angle = angle;
    events.push({ type: 'aim' });
    return;
  }
  // The aim follows you, then stands still just before the shot: move then.
  if (seen && guard.timer > GUARD.steady) guard.angle = angle;
  if (guard.timer > 0) return;

  guard.aiming = false;
  guard.timer = GUARD.reload;
  const reach = castRay(map, map.guard.x, map.guard.y, guard.angle, GUARD.range * 1.3);
  const along = Math.cos(guard.angle - angle) * distance;
  const beside = Math.abs(Math.sin(guard.angle - angle) * distance);
  const hit = Boolean(player.turned) && along > 0 && along < reach && beside < SURVIVORS[player.survivor].radius + 3;
  if (hit) player.turned.left -= GUARD.cost * (SURVIVORS[player.survivor].turned.armor ?? 1);
  events.push({ type: 'shot', hit, x: map.guard.x, y: map.guard.y, angle: guard.angle, reach: hit ? along : reach });
  makeNoise(town, events, map.guard.x, map.guard.y, GUARD.noise, 'gun');
}
