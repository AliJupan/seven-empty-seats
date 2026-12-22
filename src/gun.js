// Elena's gun: a few bullets, each of them loud.
import { letGo } from './combat.js';
import { GUN, ZOMBIE } from './config.js';
import { makeNoise } from './noise.js';
import { putDown } from './parts.js';
import { castRay } from './sight.js';

export function shoot(town, map, events) {
  const { player } = town;
  if (player.bullets === 0 || player.turned || player.shoveWait > 0) return;
  player.bullets--;
  player.shoveWait = GUN.cooldown;
  player.work = null;
  const { x, y, angle } = player;
  const held = player.grab?.by[0];
  const reach = castRay(map, x, y, angle, GUN.range);
  const inLine = town.zombies.filter((z) => {
    const along = (z.x - x) * Math.cos(angle) + (z.y - y) * Math.sin(angle);
    const beside = Math.abs((z.y - y) * Math.cos(angle) - (z.x - x) * Math.sin(angle));
    return z.state !== 'down' && along > 0 && along < reach && beside < ZOMBIE.radius + GUN.slack;
  });
  const distance = (z) => Math.hypot(z.x - x, z.y - y);
  // Whoever holds her is too close to miss.
  const target = held !== undefined ? town.zombies.find((z) => z.id === held)
    : inLine.sort((a, b) => distance(a) - distance(b))[0];
  if (held !== undefined) letGo(town);
  if (target) {
    Object.assign(target, { state: 'down', timer: target.was ? GUN.downOldSelf : GUN.down, pushX: Math.cos(angle) * 120, pushY: Math.sin(angle) * 120 });
    const part = town.parts.find((p) => p.where === 'zombie' && p.by === target.id);
    if (part) putDown(part, target);
  }
  events.push({ type: 'shot', hit: false, x, y, angle, reach: target ? Math.min(reach, distance(target)) : reach });
  makeNoise(town, events, x, y, GUN.noise, 'gun');
}
