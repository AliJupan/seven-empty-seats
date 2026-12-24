// The bus parts. A part is always in exactly one place, given by "where":
// hidden (in a spot), ground, carried (by the player), zombie or home.
import { LAYOUT, PARTS, PARTS_NEEDED, SURVIVORS, TILE } from './config.js';
import { takeFind } from './finds.js';
import { placeAt } from './map.js';
import { random } from './random.js';

export function hideParts(town, map) {
  const pick = (list) => list.splice(Math.floor(random(town) * list.length), 1)[0];
  const heavy = Object.keys(PARTS).filter((id) => PARTS[id].heavy);
  const light = Object.keys(PARTS).filter((id) => !PARTS[id].heavy);
  const places = map.places.filter((p) => p.spots.length > 0);
  // One heavy part each game, so that it matters who fetches it.
  for (let i = 0; i < PARTS_NEEDED; i++) {
    const place = pick(places);
    const spots = town.spots.filter((id) => id.startsWith(`${place.id}-`));
    const amid = place.horde && spots.findIndex((id) => place.horde.includes(Number(id.split('-')[1])));
    const [open] = place.horde ? spots.splice(amid, 1) : [];
    const spot = open && random(town) < LAYOUT.hordePart ? open : pick(spots);
    const [x, y] = place.spots[Number(spot.split('-')[1])];
    town.parts.push({
      id: pick(i === 0 ? heavy : light),
      where: 'hidden',
      spot,
      by: null, // id of the zombie holding it
      from: null, // which old self held it last
      x: (x + 0.5) * TILE,
      y: (y + 0.5) * TILE,
    });
  }
}

export const carriedPart = (town) => town.parts.find((p) => p.where === 'carried') ?? null;
export const allHome = (town) => town.parts.every((p) => p.where === 'home');

export function carrySpeed(town) {
  const part = carriedPart(town);
  return part && PARTS[part.id].heavy ? SURVIVORS[town.player.survivor].heavySpeed : 1;
}

export function takePart(town, events, part) {
  part.where = 'carried';
  part.by = null;
  events.push({ type: 'took', part: part.id });
}

export function dropPart(town, events) {
  const part = carriedPart(town);
  if (!part || town.player.grab) return;
  putDown(part, town.player);
  events.push({ type: 'dropped', part: part.id });
}

export function putDown(part, { x, y }) {
  Object.assign(part, { where: 'ground', by: null, x, y });
}

export function givePartToZombie(part, zombie) {
  Object.assign(part, { where: 'zombie', by: zombie.id, from: zombie.was ?? null });
}

// Everything in a spot is found at once, and a spot is only searched once.
export function searchSpot(town, events, spot) {
  town.searched.push(spot);
  const part = town.parts.find((p) => p.where === 'hidden' && p.spot === spot);
  const thing = town.finds[spot];
  if (!part && thing) takeFind(town, events, thing);
  else if (!part) events.push({ type: 'nothing' });
  else if (carriedPart(town)) {
    putDown(part, town.player);
    events.push({ type: 'found', part: part.id });
  } else takePart(town, events, part);
}

// Where the group believes a part is: { place, holder }.
export function whereabouts(town, map, part) {
  const holder = part.where === 'zombie' ? town.zombies.find((z) => z.id === part.by) : null;
  const { x, y } = holder ?? part;
  return { place: placeAt(map, x, y)?.name ?? 'Streets', holder: holder?.was ?? null };
}
