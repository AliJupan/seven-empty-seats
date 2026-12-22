// Bottles: lying around, picked up in passing, and thrown to make a noise
// somewhere else. Zombies go to the last thing they heard.
import { SURVIVORS, THROW, TILE } from './config.js';
import { canPass } from './map.js';
import { makeNoise } from './noise.js';
import { random } from './random.js';
import { castRay } from './sight.js';

export function placeBottles(town, map) {
  for (let tries = 0; town.bottles.length < THROW.inTown && tries < 5000; tries++) {
    const tx = Math.floor(random(town) * map.width);
    const ty = Math.floor(random(town) * map.height);
    const x = (tx + 0.5) * TILE;
    const y = (ty + 0.5) * TILE;
    // Where people were: streets, squares and rooms, not the open snow
    if (map.ground[ty * map.width + tx] === 0 || !canPass(map, tx, ty)) continue;
    if (Math.hypot(x - map.start.x, y - map.start.y) < 300) continue;
    if (town.bottles.some((b) => Math.hypot(b.x - x, b.y - y) < THROW.apart)) continue;
    town.bottles.push({ x, y });
  }
}

export function throwBottle(town, map, events, intent) {
  const { player } = town;
  const arm = SURVIVORS[player.survivor].throws;
  if (player.bottles === 0 || player.grab || player.turned) return;
  if (player.moving && player.mode === 'run' && !arm.running) {
    events.push({ type: 'cant-throw' });
    return;
  }
  player.bottles--;
  player.work = null;
  const wanted = Math.min(arm.range, Math.max(THROW.shortest, intent.reach ?? arm.range));
  // It breaks against the first wall in its way.
  const length = Math.max(0, castRay(map, player.x, player.y, intent.angle, wanted + 6) - 6);
  town.thrown.push({ x: player.x, y: player.y, angle: intent.angle, left: length, total: length });
  events.push({ type: 'throw' });
  if (arm.noise > 0) makeNoise(town, events, player.x, player.y, arm.noise, 'throw');
}

export function updateBottles(town, events, dt) {
  const { player } = town;
  for (const bottle of town.thrown) {
    const step = Math.min(bottle.left, THROW.speed * dt);
    bottle.x += Math.cos(bottle.angle) * step;
    bottle.y += Math.sin(bottle.angle) * step;
    bottle.left -= step;
    if (bottle.left <= 0) makeNoise(town, events, bottle.x, bottle.y, THROW.noise, 'glass');
  }
  town.thrown = town.thrown.filter((b) => b.left > 0);

  if (player.turned || player.grab || player.bottles >= THROW.most) return;
  const reach = SURVIVORS[player.survivor].radius + THROW.pickUp;
  const found = town.bottles.findIndex((b) => Math.hypot(b.x - player.x, b.y - player.y) < reach);
  if (found < 0) return;
  town.bottles.splice(found, 1);
  player.bottles++;
  events.push({ type: 'bottle' });
}
