// Things that help, found in crates. What is brought home unused goes to
// whoever goes out next.
import { FINDS, SURVIVORS } from './config.js';
import { makeNoise } from './noise.js';

export function takeFind(town, events, thing) {
  const { player } = town;
  if (thing === 'supplies') {
    player.bandages++;
    player.flares++;
    player.medicine++;
  } else if (thing === 'bandage') player.bandages++;
  else if (thing === 'flare') player.flares++;
  else player.bottles += FINDS.bottles;
  events.push({ type: 'find', thing });
}

// A bandage buys time after a bite, once for each person.
export function useBandage(town, events) {
  const { player } = town;
  if (!player.bitten || player.turned || player.grab) return;
  if (player.bandages === 0 || player.bandaged) return;
  player.bandages--;
  player.bandaged = true;
  const time = FINDS.bandageTime + (SURVIVORS[player.survivor].bandageBonus ?? 0);
  player.bitten.left += time;
  events.push({ type: 'bandaged', time });
}

export function lightFlare(town, { x, y }) {
  town.flares.push({ x, y, left: FINDS.flareTime, next: 0 });
}

// A burning flare hisses on, so whatever comes to it stays there.
export function updateFlares(town, events, dt) {
  for (const flare of town.flares) {
    flare.left -= dt;
    flare.next -= dt;
    if (flare.next > 0) continue;
    flare.next += FINDS.flareEvery;
    makeNoise(town, events, flare.x, flare.y, FINDS.flareNoise, 'flare');
  }
  town.flares = town.flares.filter((f) => f.left > 0);
}

export function takeStash(town) {
  const { player, stash } = town;
  player.bandages = stash.bandages + (SURVIVORS[player.survivor].bandages ?? 0);
  player.flares = stash.flares;
  player.medicine = stash.medicine;
  town.stash = { bandages: 0, flares: 0, medicine: 0 };
}

export function fillStash(town) {
  const { bandages, flares, medicine } = town.player;
  town.stash = { bandages, flares, medicine };
}
