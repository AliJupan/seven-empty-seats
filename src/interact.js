// What the E key does here: one thing at a time, whichever is closest.
import { keepsakeInReach, takeKeepsake } from './bonds.js';
import { gapBetween } from './combat.js';
import { ESCAPE, NIGHT, SEARCH, STEAL, SURVIVORS, TRAP, TURNED } from './config.js';
import { deviceInReach, useDevice } from './devices.js';
import { doorInReach, updateDoorUse } from './doors.js';
import { brace, busJob, finishBusJob, gateDoor } from './escape.js';
import { hordeCrate } from './layout.js';
import { gapTo } from './map.js';
import { comeHome, deliver, driveOff, handOver } from './night.js';
import { carriedPart, dropPart, searchSpot, takePart } from './parts.js';
import { carriedTraps, roomForTrap, setTrap, takeTrap, trapInReach } from './traps.js';

// { kind: 'part' | 'steal' | 'spot' | 'gate' | 'trap' | 'door', ... }, or null.
// On the last night: 'bus' or 'brace'.
export function findTarget(town, map) {
  const { player } = town;
  if (player.grab) return null;
  const { radius } = SURVIVORS[player.survivor];

  if (town.escape) {
    if (town.phase !== 'night') return null; // the gate is a door only then
    const near = (place, reach) => gapTo(place, player.x, player.y) < radius + reach;
    if (busJob(town) && near(map.busFront, ESCAPE.reach)) return { kind: 'bus', ...busJob(town) };
    if (gateDoor(town).state !== 'broken' && near(map.gate, NIGHT.gateReach)) return { kind: 'brace' };
    return null;
  }

  if (!carriedPart(town)) {
    const part = town.parts.find((p) => p.where === 'ground'
      && Math.hypot(p.x - player.x, p.y - player.y) < radius + SEARCH.pickUpReach);
    if (part) return { kind: 'part', part };
    const victim = !player.turned && town.zombies.find((z) => canStealFrom(town, z));
    if (victim) return { kind: 'steal', zombie: victim, part: partOf(town, victim) };
  }

  let best = null;
  let bestGap = Infinity;
  const offer = (gap, reach, target) => {
    if (gap >= radius + reach || gap >= bestGap) return;
    best = target;
    bestGap = gap;
  };
  offer(gapTo(map.gate, player.x, player.y), NIGHT.gateReach, { kind: 'gate' });
  if (player.turned) return best; // a zombie can't search or turn a handle
  for (const place of map.places) {
    place.spots.forEach(([x, y], i) => {
      const spot = `${place.id}-${i}`;
      if (!town.spots.includes(spot) || town.searched.includes(spot)) return;
      offer(gapTo({ x, y, w: 1, h: 1 }, player.x, player.y), SEARCH.reach, { kind: 'spot', spot });
    });
  }
  const keepsake = !best && keepsakeInReach(town);
  if (keepsake) return { kind: 'keepsake', ...keepsake };
  const device = deviceInReach(town, map);
  if (device) return { kind: 'device', ...device };
  // Never in the way of going home or searching a crate
  const found = !best && trapInReach(town);
  if (found) offer(found.gap, TRAP.pickUpReach, { kind: 'trap', trap: found.trap });
  const door = doorInReach(town, map);
  if (door) offer(door.gap, Infinity, { kind: 'door', door: door.door });
  return best;
}

const partOf = (town, zombie) => town.parts.find((p) => p.where === 'zombie' && p.by === zombie.id);

// Only from behind, and only while it hasn't found you.
function canStealFrom(town, zombie) {
  const { player } = town;
  if (!zombie.was || !['idle', 'look', 'track'].includes(zombie.state) || !partOf(town, zombie)) return false;
  if (gapBetween(player, zombie) > STEAL.reach) return false;
  const turn = Math.atan2(player.y - zombie.y, player.x - zombie.x) - zombie.angle;
  return Math.abs(Math.atan2(Math.sin(turn), Math.cos(turn))) >= STEAL.behind;
}

export function updateUse(town, map, events, intent, dt) {
  const { player } = town;
  if (intent.drop) dropPart(town, events);
  if (!intent.trap) player.trapDone = false;
  else if (carriedTraps(town).length && !player.trapDone && !player.grab && !player.turned) {
    layTrap(town, map, events, intent, dt);
    return;
  }
  const target = findTarget(town, map);

  if (target?.kind === 'door') {
    updateDoorUse(town, map, events, intent, dt, target.door);
  } else if (target?.kind === 'keepsake') {
    if (hold(player, intent, target.id, target.time, dt)) takeKeepsake(town, events, target.id);
  } else if (target?.kind === 'device' && target.time) {
    if (hold(player, intent, target.id, target.time, dt)) useDevice(town, events, target.id);
  } else if (target?.kind === 'bus') {
    if (hold(player, intent, target.job, target.time, dt) && finishBusJob(town, events, target.job)) driveOff(town, events);
  } else if (target?.kind === 'brace') {
    if (intent.use && !player.moving) brace(town, dt);
    else player.work = null;
  } else if (target?.kind === 'part') {
    player.work = null;
    if (intent.usePressed) takePart(town, events, target.part);
  } else if (target?.kind === 'trap') {
    player.work = null;
    if (intent.usePressed) takeTrap(events, target.trap);
  } else if (target?.kind === 'steal') {
    if (hold(player, intent, 'steal', STEAL.time, dt)) takePart(town, events, target.part);
  } else if (target?.kind === 'spot') {
    const time = target.spot === hordeCrate(town, map)?.spot ? SEARCH.amid : SEARCH.time;
    if (hold(player, intent, target.spot, time * (SURVIVORS[player.survivor].search ?? 1), dt)) searchSpot(town, events, target.spot);
  } else if (target?.kind === 'gate' && (carriedPart(town) || !player.bitten && !player.turned)) {
    if (hold(player, intent, 'gate', player.turned ? TURNED.gateTime : NIGHT.gateTime, dt)) {
      if (player.turned) deliver(town, events);
      else if (player.bitten) handOver(town, events);
      else comeHome(town, events);
    }
  } else {
    player.work = null;
  }
}

// Its own key, so that it works anywhere, also beside a crate or a door.
function layTrap(town, map, events, intent, dt) {
  const { player } = town;
  if (!roomForTrap(town, map)) {
    player.work = null;
    if (player.moving) return;
    player.trapDone = true;
    events.push({ type: 'no-room' });
  } else if (hold(player, { use: intent.trap }, 'trap', TRAP.setTime, dt)) {
    player.trapDone = true;
    setTrap(town, events);
  }
}

// Counts how long a key is held for one job. True once, when it is done.
export function hold(player, intent, job, total, dt) {
  if (!intent.use || player.moving) {
    player.work = null;
    return false;
  }
  if (player.work?.job !== job) player.work = { job, time: 0, total, hits: 0 };
  player.work.time += dt;
  if (player.work.time < total) return false;
  player.work = null;
  return true;
}

