// The guard at the school gate, who doesn't know the zombie is you.
import { covers } from './bonds.js';
import { COVER, GUARD, SURVIVORS } from './config.js';
import { atSchool } from './jobs.js';
import { makeNoise } from './noise.js';
import { putDown } from './parts.js';
import { castRay } from './sight.js';

// covered: how many shots Elena has fired for someone coming home
export const createGuard = () => ({ covered: 0, aiming: false, timer: GUARD.reload, angle: -Math.PI / 2 });

export function updateGuard(town, map, events, dt) {
  const { guard, player } = town;
  guard.timer = Math.max(0, guard.timer - dt);
  if (!player.turned) {
    if (atSchool(town, 'elena') && covers(town, player.survivor)) cover(town, map, events);
    return;
  }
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

// Elena shoots at what hunts a survivor close to the gate.
function cover(town, map, events) {
  const { guard, player } = town;
  const { x, y } = map.guard;
  if (guard.timer > 0 || (guard.covered ?? 0) >= COVER.bullets || Math.hypot(player.x - map.start.x, player.y - map.start.y) > COVER.near) return;
  const seen = town.zombies.map((zombie) => ({ zombie, angle: Math.atan2(zombie.y - y, zombie.x - x), distance: Math.hypot(zombie.x - x, zombie.y - y) }))
    .filter(({ zombie, angle, distance }) => ['hunt', 'lunge', 'look', 'track'].includes(zombie.state) && distance < COVER.range
      && castRay(map, x, y, angle, distance) >= distance)
    .sort((a, b) => Math.hypot(a.zombie.x - player.x, a.zombie.y - player.y) - Math.hypot(b.zombie.x - player.x, b.zombie.y - player.y));
  if (seen.length === 0) return;
  const [{ zombie, angle, distance }] = seen;
  Object.assign(zombie, { state: 'down', timer: COVER.down, pushX: Math.cos(angle) * 90, pushY: Math.sin(angle) * 90 });
  const part = town.parts.find((p) => p.where === 'zombie' && p.by === zombie.id);
  if (part) putDown(part, zombie);
  guard.covered = (guard.covered ?? 0) + 1;
  guard.timer = COVER.every;
  guard.angle = angle;
  events.push({ type: 'shot', hit: false, x, y, angle, reach: distance });
  // It draws nobody new to the gate.
  makeNoise(town, events, x, y, 0, 'gun');
}
