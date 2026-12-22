// How people get along, and the five hidden objects that can change it.
//
// town.keepsakes: { envelope: { where, x, y }, ... }
// where: hidden (in its place), ground, carried or home
// town.bonds: { peace: null, made or late, together, file: null, shown or
//   kept, parcel, tape, scarf }
import { BONDS, ESCAPE, SEARCH, SURVIVORS, TILE } from './config.js';
import { helps } from './jobs.js';

export const TIES = {
  envelope: ['boris', 'viktor'],
  file: ['elena', 'teo'],
  parcel: ['petrov', 'dani'],
  tape: ['ana', 'elena'],
  scarf: ['mira', 'teo'],
};

export const createBonds = () => ({ peace: null, together: 0, file: null, parcel: false, tape: false, scarf: false });

export function createKeepsakes(map) {
  return Object.fromEntries(Object.entries(map.keepsakes).map(([id, { x, y }]) => (
    [id, { where: 'hidden', x: (x + 0.5) * TILE, y: (y + 0.5) * TILE }])));
}

const bothAlive = (town, id) => TIES[id].every((who) => helps(town, who));

// Whether two people have found their way to each other
export function close(town, id) {
  const { bonds } = town;
  return { envelope: bonds.peace === 'made', file: bonds.file === 'shown', parcel: bonds.parcel, tape: bonds.tape, scarf: bonds.scarf }[id];
}

// { id, time } of the object in reach, or null. Lying around, it takes no time.
export function keepsakeInReach(town) {
  const { player } = town;
  const reach = SURVIVORS[player.survivor].radius + 16 + SEARCH.reach;
  const id = Object.keys(town.keepsakes).find((key) => {
    const { where, x, y } = town.keepsakes[key];
    return ['hidden', 'ground'].includes(where) && Math.hypot(x - player.x, y - player.y) < reach;
  });
  return id ? { id, time: town.keepsakes[id].where === 'hidden' ? BONDS.searchTime : 0.3 } : null;
}

export function takeKeepsake(town, events, id) {
  town.keepsakes[id].where = 'carried';
  events.push({ type: 'keepsake', id });
}

// Whoever never comes home leaves them where they turned.
export function dropKeepsakes(town) {
  for (const thing of Object.values(town.keepsakes)) {
    if (thing.where === 'carried') Object.assign(thing, { where: 'ground', x: town.player.x, y: town.player.y });
  }
}

// What was brought home changes things, unless it comes too late.
// Returns the scenes for the morning: { id, finder, late, choice }.
export function bringKeepsakes(town) {
  const finder = town.player.survivor;
  return Object.keys(town.keepsakes).filter((id) => town.keepsakes[id].where === 'carried').map((id) => {
    town.keepsakes[id].where = 'home';
    const late = !bothAlive(town, id);
    // Only Elena can keep the file to herself.
    const choice = id === 'file' && finder === 'elena' && !late;
    if (!late && !choice) mend(town, id);
    return { id, finder, late, choice };
  });
}

function mend(town, id) {
  const { bonds } = town;
  if (id === 'envelope') bonds.peace = 'made';
  else if (id === 'file') bonds.file = 'shown';
  else bonds[id] = true;
  if (id === 'tape') town.survivors.elena.stays = { night: town.night + 1, why: 'grief' };
}

export function decideFile(town, show) {
  const scene = town.report?.scenes?.find((s) => s.choice);
  if (!scene) return;
  scene.choice = false;
  if (show) mend(town, 'file');
  else town.bonds.file = 'kept';
}

// After every night
export function settleBonds(town, turned) {
  const { bonds, survivors } = town;
  // Two nights at home together, and Boris and Viktor finally talk.
  const together = bothAlive(town, 'envelope') && !TIES.envelope.some((id) => survivors[id].wentOut === town.night);
  bonds.together = together ? bonds.together + 1 : 0;
  if (bonds.together >= BONDS.nightsForPeace && !bonds.peace) {
    bonds.peace = 'made';
    town.report?.scenes.push({ id: 'peace' });
  }
  // Mira and Teo are siblings.
  if (TIES.scarf.includes(turned) && !bonds.scarf) {
    const other = TIES.scarf.find((id) => id !== turned);
    if (helps(town, other)) survivors[other].stays = { night: town.night + 1, why: 'mourning' };
  }
}

// Boris brings back what Viktor died carrying, and takes over his work.
export function broughtFromViktor(town, part) {
  if (part?.from === 'viktor' && town.player.survivor === 'boris' && !town.bonds.peace) {
    town.bonds.peace = 'late';
    return [{ id: 'late' }];
  }
  return [];
}

// How much longer it takes to fit a part to the bus
export function fitFactor(town) {
  const { peace } = town.bonds;
  if (helps(town, 'viktor')) return helps(town, 'boris') && !peace ? BONDS.notSpeaking : 1;
  return helps(town, 'boris') && peace ? BONDS.borisRepairs : ESCAPE.notesTime;
}

export const covers = (town, id) => id !== 'teo' || close(town, 'file');

// Dani listens to Mr. Petrov, even when he isn't there, once he has read
// what was in the parcel.
export const hush = (town, id) => (id === 'dani' && (close(town, 'parcel') || helps(town, 'petrov')) ? BONDS.quietDani : 1);

// Seconds an old self hesitates before someone it loved, or 0
export function hesitation(town, was) {
  const { survivor } = town.player;
  const tie = Object.keys(TIES).find((id) => TIES[id].includes(was) && TIES[id].includes(survivor));
  if (!tie) return 0;
  if (tie === 'scarf') return town.bonds.scarf || town.keepsakes.scarf.where === 'carried' ? BONDS.hesitateScarf : BONDS.hesitate;
  return close(town, tie) ? BONDS.hesitate : 0;
}
