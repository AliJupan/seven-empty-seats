// What the game says about people, places and parts. Only words, no drawing.
import { NIGHT, PARTS, SURVIVORS } from './config.js';
import { atSchool, helps } from './jobs.js';
import { placeAt } from './map.js';
import { restLeft } from './night.js';
import { whereabouts } from './parts.js';
import { tieLines } from './story.js';
import { trapsAtHome, trapsInTown } from './traps.js';

const ABOUT = {
  boris: { best: 'Market: shoves everyone around him over', cost: 'Slow, and too wide for windows' },
  dani: { best: 'Gas station: fast on his feet, and at searching', cost: 'Loud, and a heavy part slows him a lot' },
  teo: { best: 'Apartments: picks locks silently', cost: 'Too weak to break free from a grab' },
  elena: { best: 'Police: knows the alarm code. Three bullets', cost: 'Every shot is heard far away' },
  viktor: { best: 'Factory: stops the machines. Opens any lock', cost: 'Heavy steps, and a bit slow' },
  mira: { best: 'Own bandage, works twice as long. Finds medicine fast', cost: 'Shoves only one zombie away' },
  petrov: { best: 'Never panics. Can ring the church bell safely', cost: 'Very slow, and can\'t climb' },
  ana: { best: 'Feels zombies through walls', cost: 'Shoves only one zombie away' },
};
// What the group loses with them
const JOB = {
  boris: 'The gate is weaker on the last night',
  dani: 'Zombies wait closer to the gate',
  teo: 'Nobody starts with a bottle',
  elena: 'Nobody covers you near the gate',
  viktor: 'Fitting parts takes three times as long',
  mira: 'A bite gives two minutes, not three',
  petrov: 'Everyone needs a night more to rest',
  ana: 'Nobody hears where the parts and old friends are',
};
// What each is good for on the last night
const ESCAPE_ABOUT = {
  boris: { best: 'Holds the gate best', cost: 'Slow, also with the engine' },
  dani: { best: 'Fastest between the gate and the bus', cost: 'Holds the gate only fairly well' },
  teo: { best: 'Starts the engine twice as fast', cost: 'Weak at the gate, and can\'t break free' },
  elena: { best: 'Three bullets for whoever gets in', cost: 'No help with the engine' },
  viktor: { best: 'Starts the engine fastest, mends the gate best', cost: 'A bit slow between the two' },
  mira: { best: 'Lasts longest after a bite', cost: 'Weak at the gate' },
  petrov: { best: 'Never panics', cost: 'Very slow between the gate and the bus' },
  ana: { best: 'Knows where they are gathering', cost: 'Weak at the gate' },
};
const DANGER = {
  'Gas station': 'Close, but nowhere to hide',
  'Market square': 'The biggest horde, around a crate',
  'Police station': 'Far. A locked door with an alarm',
  'Old factory': 'Farthest. Noisy machines',
  'Apartment block': 'Dark, with a rusty back door',
};

// What a turned survivor can still do, for those who meet them
export const STILL = {
  boris: 'Reaches further, holds on hardest',
  dani: 'Still sprints. Run, don\'t walk',
  teo: 'Still makes no sound',
  elena: 'Still in body armor. Gets up fast',
  viktor: 'Breaks doors in a few blows',
  mira: 'Very hard to put down: shove three times',
  petrov: 'Slow, but his groan calls the others',
  ana: 'Feels you move through walls. Stand still',
};

export const partName = (id) => PARTS[id].name;
export const isAre = (id) => (PARTS[id].plural ? 'are' : 'is');
export const capital = (text) => text[0].toUpperCase() + text.slice(1);

// What to know about one person before they go: what they are good and bad at,
// what losing them means, and how they get along with the others.
export function personText(town, id) {
  const about = (town.escape ? ESCAPE_ABOUT : ABOUT)[id];
  const gone = !helps(town, id);
  if (gone) return { best: STILL[id], cost: '', job: JOB[id], ties: [] };
  const alone = id === 'teo' && town.bonds.file === 'kept' && atSchool(town, 'elena'); // otherwise the ties say so
  return { ...about, job: JOB[id], ties: town.escape ? [] : [
    ...(alone ? [{ done: false, text: 'Elena: "He\'s on his own out there."' }] : []), ...tieLines(town, id)] };
}

// What the group keeps at the school, and what it left in town
export function stashLine(town, map) {
  const { bandages, flares, medicine } = town.stash;
  const kept = [[bandages, 'bandage'], [flares, 'flare'], [medicine, 'dose'], [trapsAtHome(town).length, 'trap']].filter(([n]) => n)
    .map(([n, name]) => `${n} ${name}${n > 1 ? 's' : ''}${name === 'dose' ? ' of medicine' : ''}`);
  const left = trapsInTown(town).map((t) => placeAt(map, t.x, t.y)?.name ?? 'Streets');
  return [kept.length && `At the school: ${kept.join(', ')}`, left.length && `Traps left in town: ${left.join(', ')}`].filter(Boolean).join(' · ');
}

export function passText({ night }) {
  const left = NIGHT.pass - night;
  return left > 0 ? `Snow closes the pass in ${left + 1} nights` : 'Snow closes the pass in the morning';
}

export function whereText(town, map, part) {
  const { place, holder } = whereabouts(town, map, part);
  if (part.where === 'home') return 'Safe at the school';
  if (part.where === 'hidden' && !helps(town, 'ana')) return 'Somewhere in town. Nobody is at the radio';
  if (!helps(town, 'ana')) return part.where === 'zombie' ? `Held by what used to be ${SURVIVORS[holder].name}, somewhere` : 'Dropped somewhere in town';
  if (part.where === 'zombie') return `Held by what used to be ${SURVIVORS[holder].name}. Last seen: ${place}`;
  if (part.where === 'ground') return `Lying on the ground. ${place}`;
  return `${place}. ${DANGER[place]}`;
}

export function stateText(town, map, id) {
  const { status, wentOut } = town.survivors[id];
  const { stays } = town.survivors[id];
  if (status !== 'turned' && stays?.night === town.night) return stays.why === 'grief' ? 'Sits by the radio. Not tonight' : 'Has lost too much. Not tonight';
  if (status !== 'turned') return `Resting. Ready again on night ${town.night + restLeft(town, id)}`;
  if (!helps(town, 'ana')) return `Turned on night ${wentOut}`;
  const old = town.zombies.find((z) => z.was === id);
  return `Turned on night ${wentOut}. Last seen: ${placeAt(map, old.x, old.y)?.name ?? 'Streets'}`;
}
