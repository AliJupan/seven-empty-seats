// Hunting traps: meant for old selves, but any zombie can step into one.
// A trap is always in one place, given by "where": home, carried, ground, or
// set and waiting. holds: id of the zombie in it, until that one gets loose.
import { SURVIVORS, TILE, TRAP } from './config.js';
import { canPass } from './map.js';
import { makeNoise } from './noise.js';
import { putDown } from './parts.js';
import { clearWalk } from './paths.js';

export const createTraps = () => Array.from({ length: TRAP.count }, () => ({ where: 'home', x: 0, y: 0, holds: null }));

export const carriedTraps = (town) => town.traps.filter((t) => t.where === 'carried');
export const trapsAtHome = (town) => town.traps.filter((t) => t.where === 'home');
export const trapsInTown = (town) => town.traps.filter((t) => t.where === 'ground' || t.where === 'set');

// Not all at once: when someone turns with theirs, the next one needs
// another to face them.
export function packTraps(town) {
  for (const trap of trapsAtHome(town).slice(0, TRAP.each)) trap.where = 'carried';
}

export function bringTraps(town) {
  for (const trap of carriedTraps(town)) trap.where = 'home';
}

// Whoever turns leaves them where it happened, so none is ever lost.
export function dropTraps(town) {
  const { x, y } = town.player;
  for (const trap of carriedTraps(town)) Object.assign(trap, { where: 'ground', x, y });
}

// Not in a window, and not right beside another trap
export function roomForTrap(town, map) {
  const { x, y } = town.player;
  return canPass(map, Math.floor(x / TILE), Math.floor(y / TILE))
    && !trapsInTown(town).some((t) => Math.hypot(t.x - x, t.y - y) < TRAP.apart);
}

export function setTrap(town, events) {
  const { x, y } = town.player;
  Object.assign(carriedTraps(town)[0], { where: 'set', x, y });
  events.push({ type: 'trap-set' });
}

// The nearest one that can be picked up as { trap, gap }, or null
export function trapInReach(town) {
  const { player } = town;
  const gap = (t) => Math.hypot(t.x - player.x, t.y - player.y);
  const [trap] = trapsInTown(town).filter((t) => t.holds === null
    && gap(t) < SURVIVORS[player.survivor].radius + TRAP.pickUpReach).sort((a, b) => gap(a) - gap(b));
  return trap ? { trap, gap: gap(trap) } : null;
}

export function takeTrap(events, trap) {
  trap.where = 'carried';
  events.push({ type: 'trap-taken' });
}

// The living know where they put them. Only the town's zombies step in.
export function updateTraps(town, map, events) {
  for (const trap of trapsInTown(town)) {
    if (trap.holds !== null) {
      const held = town.zombies.find((z) => z.id === trap.holds);
      if (held?.state === 'caught') Object.assign(held, { x: trap.x, y: trap.y });
      else trap.holds = null;
    } else if (trap.where === 'set') {
      const zombie = town.zombies.find((z) => !['hold', 'down', 'caught'].includes(z.state)
        && Math.hypot(z.x - trap.x, z.y - trap.y) < TRAP.reach);
      if (zombie) snap(town, map, events, trap, zombie);
    }
  }
}

function snap(town, map, events, trap, zombie) {
  const { x, y } = trap;
  Object.assign(trap, { where: 'ground', holds: zombie.id });
  Object.assign(zombie, { state: 'caught', timer: zombie.was ? TRAP.holdsOldSelf : TRAP.holds, x, y, pushX: 0, pushY: 0, staggered: 0 });
  const part = town.parts.find((p) => p.where === 'zombie' && p.by === zombie.id);
  if (part) putDown(part, beside(town, map, trap));
  events.push({ type: 'caught', was: zombie.was, part: part?.id ?? null, x, y });
  makeNoise(town, events, x, y, TRAP.noise, 'snap');
}

// Where a part falls: not under the zombie but on the survivor's side of it,
// unless something is in the way.
function beside({ player }, map, { x, y }) {
  const angle = Math.atan2(player.y - y, player.x - x);
  const spot = { x: x + Math.cos(angle) * TRAP.partFalls, y: y + Math.sin(angle) * TRAP.partFalls };
  return clearWalk(map, x, y, spot.x, spot.y, 8) ? spot : { x, y };
}
